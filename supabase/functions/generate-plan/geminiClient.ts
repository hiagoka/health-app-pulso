import { PLAN_OUTPUT_SPEC } from './planOutputSpec.ts';

import type { AiClient } from './aiClient.ts';
import type { StructuredOutputSpec } from './outputSpec.ts';

/**
 * Implementação alternativa de `AiClient` sobre a Gemini API do Google —
 * gratuita (AI Studio), sem custo por chamada dentro do limite da conta.
 * Escolhida via `AI_PROVIDER=gemini` no `.env` (ver `index.ts`); a
 * `AnthropicAiClient` continua sendo o padrão.
 *
 * `handler.ts` não sabe qual das duas está em uso — as duas implementam
 * `AiClient.generatePlan(prompt): Promise<unknown>`, e quem valida a saída é
 * sempre `parseAiPlan`, nunca o client.
 */

const GEMINI_API_BASE = 'https://generativelanguage.googleapis.com/v1beta/models';
/**
 * Setembro de 2026: testado de verdade contra a API (`GET /v1beta/models`
 * pra listar o que a key enxerga, depois um `generateContent` real). O
 * `gemini-3.8-flash` (o "carro-chefe" da geração 3) devolveu 503 de
 * sobrecarga nos testes; o `-lite` respondeu rápido e certo. Se a
 * disponibilidade mudar, configure `GEMINI_MODEL` no `.env` em vez de editar
 * este arquivo.
 */
const DEFAULT_MODEL = 'gemini-3.1-flash-lite';

interface GeminiAiClientOptions {
  /** Nome da env var com a key. Default: 'GEMINI_API_KEY'. */
  apiKeyEnvVar?: string;
  model?: string;
  /** Timeout da chamada HTTP, em ms. Default: 30_000. */
  timeoutMs?: number;
}

export class GeminiAiClient implements AiClient {
  private readonly apiKeyEnvVar: string;
  private readonly model: string;
  private readonly timeoutMs: number;

  constructor(options: GeminiAiClientOptions = {}) {
    this.apiKeyEnvVar = options.apiKeyEnvVar ?? 'GEMINI_API_KEY';
    this.model = options.model ?? Deno.env.get('GEMINI_MODEL') ?? DEFAULT_MODEL;
    this.timeoutMs = options.timeoutMs ?? 30_000;
  }

  generatePlan(prompt: string): Promise<unknown> {
    return this.generateStructured(prompt, PLAN_OUTPUT_SPEC);
  }

  async generateStructured(prompt: string, spec: StructuredOutputSpec): Promise<unknown> {
    const apiKey = Deno.env.get(this.apiKeyEnvVar);
    if (!apiKey) {
      throw new Error(
        `${this.apiKeyEnvVar} não configurada — ver README.md > 'Testando com o Gemini'`,
      );
    }

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), this.timeoutMs);

    let response: Response;
    try {
      response = await fetch(`${GEMINI_API_BASE}/${this.model}:generateContent`, {
        method: 'POST',
        signal: controller.signal,
        headers: {
          'content-type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: {
            responseMimeType: 'application/json',
            responseSchema: spec.geminiSchema,
          },
        }),
      });
    } finally {
      clearTimeout(timeout);
    }

    if (!response.ok) {
      const body = await response.text().catch(() => '');
      throw new Error(`Gemini API respondeu ${response.status}: ${body.slice(0, 500)}`);
    }

    const payload = await response.json();
    const text = payload?.candidates?.[0]?.content?.parts?.[0]?.text;
    if (typeof text !== 'string') {
      throw new Error('Resposta da Gemini API não trouxe texto no candidato esperado.');
    }

    try {
      return JSON.parse(text);
    } catch {
      throw new Error('Resposta da Gemini API não é um JSON válido.');
    }
  }
}
