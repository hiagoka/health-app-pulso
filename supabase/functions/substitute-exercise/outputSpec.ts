import { SubstituteOutputSchema } from './domain/substituteRequest.ts';

import type { StructuredOutputSpec } from '../generate-plan/outputSpec.ts';

/**
 * Saída estruturada pedida à IA: um exercício. O schema do Gemini é escrito
 * à mão (subconjunto do OpenAPI 3.0), espelhando `SubstituteOutputSchema`.
 */
export const SUBSTITUTE_OUTPUT_SPEC: StructuredOutputSpec = {
  toolName: 'emit_substitute_exercise',
  toolDescription: 'Emite o exercício alternativo escolhido para substituir o original.',
  schema: SubstituteOutputSchema,
  geminiSchema: {
    type: 'OBJECT',
    properties: {
      avoid: { type: 'ARRAY', items: { type: 'STRING' } },
      name: { type: 'STRING' },
      sets: { type: 'INTEGER' },
      reps: { type: 'STRING' },
      loadKg: { type: 'NUMBER' },
      restSeconds: { type: 'INTEGER' },
      notes: { type: 'STRING' },
    },
    required: ['avoid', 'name', 'sets', 'reps', 'loadKg'],
    // O que evitar vem antes, para a IA já escolher sabendo.
    propertyOrdering: ['avoid', 'name', 'sets', 'reps', 'loadKg', 'restSeconds', 'notes'],
  },
};
