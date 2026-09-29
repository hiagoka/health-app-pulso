import type { AiClient } from './aiClient.ts';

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

/**
 * Schema de saída estruturada no formato que a Gemini API aceita — um
 * subconjunto do OpenAPI 3.0, NÃO o JSON Schema completo que `z.toJSONSchema`
 * gera para a Anthropic (sem `$ref`, `nullable` funciona diferente). Por
 * isso é escrito à mão aqui, espelhando `AiPlanResponseSchema`
 * (domain/aiPlanResponse.ts) campo a campo, em vez de derivado do Zod.
 *
 * `version`, `status` e `generatedAt` ficam de fora de propósito — são
 * opcionais em `AiPlanResponseSchema` e `parseAiPlan` já preenche default;
 * pedir menos campos reduz a chance de o modelo errar algum.
 */
const RESPONSE_SCHEMA = {
  type: 'OBJECT',
  properties: {
    goal: {
      type: 'STRING',
      enum: ['perda_peso', 'ganho_massa', 'condicionamento', 'forca', 'saude_geral'],
    },
    level: {
      type: 'STRING',
      enum: ['iniciante', 'intermediario', 'avancado'],
    },
    daysPerWeek: { type: 'INTEGER' },
    days: {
      type: 'ARRAY',
      items: {
        type: 'OBJECT',
        properties: {
          dayIndex: { type: 'INTEGER' },
          focus: { type: 'STRING' },
          exercises: {
            type: 'ARRAY',
            items: {
              type: 'OBJECT',
              properties: {
                order: { type: 'INTEGER' },
                name: { type: 'STRING' },
                sets: { type: 'INTEGER' },
                reps: { type: 'STRING' },
                loadKg: { type: 'NUMBER' },
                restSeconds: { type: 'INTEGER' },
                notes: { type: 'STRING' },
              },
              required: ['order', 'name', 'sets', 'reps', 'loadKg'],
            },
          },
        },
        required: ['dayIndex', 'focus', 'exercises'],
      },
    },
  },
  required: ['goal', 'level', 'daysPerWeek', 'days'],
} as const;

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

  async generatePlan(prompt: string): Promise<unknown> {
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
            responseSchema: RESPONSE_SCHEMA,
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
