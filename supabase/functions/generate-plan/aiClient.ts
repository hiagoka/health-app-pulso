import { z } from 'zod';

import { AiPlanResponseSchema } from '../../../src/domain/aiPlanResponse.ts';

/**
 * Client de IA injetável. `handler.ts` só conhece esta interface — nunca o
 * SDK/fetch da Anthropic diretamente — para poder rodar o teste de contrato
 * com um `FakeAiClient` determinístico e offline (ver aiClient.fake.ts),
 * sem gastar uma `ANTHROPIC_API_KEY` real.
 */
export interface AiClient {
  /**
   * Pede à IA um plano estruturado a partir do prompt já montado.
   * Devolve o JSON cru (unknown) — quem valida contra `AiPlanResponseSchema`
   * é o caller (`parseAiPlan`), não o client.
   *
   * Pode rejeitar (erro de rede, HTTP não-2xx, resposta sem tool_use, JSON
   * malformado etc.) — cabe ao caller decidir o retry.
   */
  generatePlan(prompt: string): Promise<unknown>;
}

const ANTHROPIC_API_URL = 'https://api.anthropic.com/v1/messages';
const ANTHROPIC_VERSION = '2023-06-01';
const DEFAULT_MODEL = 'claude-sonnet-5';
const DEFAULT_MAX_TOKENS = 4096;

/** Nome da tool forçada — usada tanto no request quanto para achar o bloco de resposta. */
const TOOL_NAME = 'emit_training_plan';

/**
 * `input_schema` da tool é derivado de `AiPlanResponseSchema` via
 * `z.toJSONSchema` (Zod 4) — fonte única de verdade do shape esperado, sem
 * duplicar o schema à mão aqui. `$schema` é removido porque a Anthropic API
 * não usa essa chave.
 */
function buildToolInputSchema(): Record<string, unknown> {
  const jsonSchema = z.toJSONSchema(AiPlanResponseSchema) as Record<string, unknown>;
  const { $schema: _$schema, ...rest } = jsonSchema;
  return rest;
}

interface AnthropicAiClientOptions {
  /** Nome da env var com a key. Default: 'ANTHROPIC_API_KEY'. */
  apiKeyEnvVar?: string;
  model?: string;
  maxTokens?: number;
  /** Timeout da chamada HTTP, em ms. Default: 30_000 (mesmo orçamento do risco de latência do planejamento.md). */
  timeoutMs?: number;
}

/**
 * Implementação real: chama a Messages API da Anthropic forçando o uso de
 * uma tool (`tool_choice: { type: 'tool', name: TOOL_NAME }`) cujo
 * `input_schema` é o próprio `AiPlanResponseSchema`. Isso pede saída
 * estruturada da IA sem depender do modelo "se comportar" e devolver JSON
 * cru em texto.
 */
export class AnthropicAiClient implements AiClient {
  private readonly apiKeyEnvVar: string;
  private readonly model: string;
  private readonly maxTokens: number;
  private readonly timeoutMs: number;

  constructor(options: AnthropicAiClientOptions = {}) {
    this.apiKeyEnvVar = options.apiKeyEnvVar ?? 'ANTHROPIC_API_KEY';
    this.model = options.model ?? Deno.env.get('ANTHROPIC_MODEL') ?? DEFAULT_MODEL;
    this.maxTokens = options.maxTokens ?? DEFAULT_MAX_TOKENS;
    this.timeoutMs = options.timeoutMs ?? 30_000;
  }

  async generatePlan(prompt: string): Promise<unknown> {
    const apiKey = Deno.env.get(this.apiKeyEnvVar);
    if (!apiKey) {
      throw new Error(
        `${this.apiKeyEnvVar} não configurada — ver README.md > 'Configurando a ANTHROPIC_API_KEY'`,
      );
    }

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), this.timeoutMs);

    let response: Response;
    try {
      response = await fetch(ANTHROPIC_API_URL, {
        method: 'POST',
        signal: controller.signal,
        headers: {
          'content-type': 'application/json',
          'x-api-key': apiKey,
          'anthropic-version': ANTHROPIC_VERSION,
        },
        body: JSON.stringify({
          model: this.model,
          max_tokens: this.maxTokens,
          messages: [{ role: 'user', content: prompt }],
          tools: [
            {
              name: TOOL_NAME,
              description: 'Emite o plano de treino estruturado gerado para o usuário.',
              input_schema: buildToolInputSchema(),
            },
          ],
          tool_choice: { type: 'tool', name: TOOL_NAME },
        }),
      });
    } finally {
      clearTimeout(timeout);
    }

    if (!response.ok) {
      const body = await response.text().catch(() => '');
      throw new Error(`Anthropic API respondeu ${response.status}: ${body.slice(0, 500)}`);
    }

    const payload = await response.json();
    const toolUseBlock = Array.isArray(payload?.content)
      ? payload.content.find(
        (block: unknown): block is { type: 'tool_use'; input: unknown } =>
          typeof block === 'object' &&
          block !== null &&
          (block as { type?: unknown }).type === 'tool_use',
      )
      : undefined;

    if (!toolUseBlock) {
      throw new Error('Resposta da Anthropic API não trouxe um bloco tool_use com o plano.');
    }

    return toolUseBlock.input;
  }
}
