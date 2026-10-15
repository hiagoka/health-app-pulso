import type { AiClient } from './aiClient.ts';
import type { StructuredOutputSpec } from './outputSpec.ts';

/**
 * Client de IA fake, determinístico e offline — para os testes de contrato
 * (handler.test.ts). Nunca chama rede, nunca gasta uma ANTHROPIC_API_KEY
 * real.
 *
 * `responses[i]` é devolvido na (i+1)-ésima chamada; se houver mais chamadas
 * que respostas configuradas, a última resposta é reusada (clamp). Um item
 * `instanceof Error` faz `generatePlan` rejeitar com esse erro, simulando
 * falha de rede/HTTP da IA.
 */
export class FakeAiClient implements AiClient {
  private calls = 0;

  constructor(private readonly responses: readonly unknown[]) {
    if (responses.length === 0) {
      throw new Error('FakeAiClient precisa de ao menos uma resposta configurada');
    }
  }

  get callCount(): number {
    return this.calls;
  }

  generatePlan(prompt: string): Promise<unknown> {
    return this.next(prompt);
  }

  generateStructured(prompt: string, _spec: StructuredOutputSpec): Promise<unknown> {
    return this.next(prompt);
  }

  /** Último prompt recebido, para os testes inspecionarem. */
  get lastPrompt(): string | undefined {
    return this.prompts.at(-1);
  }

  private readonly prompts: string[] = [];

  private next(prompt: string): Promise<unknown> {
    this.prompts.push(prompt);
    const index = Math.min(this.calls, this.responses.length - 1);
    this.calls += 1;
    const response = this.responses[index];
    if (response instanceof Error) {
      return Promise.reject(response);
    }
    return Promise.resolve(response);
  }
}
