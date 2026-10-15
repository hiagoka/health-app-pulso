import type { z } from 'zod';

/**
 * Descreve a saída estruturada que se pede à IA numa chamada. Os dois
 * provedores recebem o mesmo contrato por formas diferentes: a Anthropic como
 * `input_schema` de uma tool forçada (derivado do Zod), o Gemini como
 * `responseSchema`, um subconjunto do OpenAPI 3.0 escrito à mão (o JSON Schema
 * que o Zod gera não serve, ver `geminiClient.ts`).
 */
export interface StructuredOutputSpec {
  /** Nome da tool forçada na Anthropic. */
  toolName: string;
  toolDescription: string;
  schema: z.ZodType;
  geminiSchema: Record<string, unknown>;
}
