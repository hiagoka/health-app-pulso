import { MusculoSchema } from '../generate-plan/domain/planQuality.ts';
import { SubstituteOutputSchema } from './domain/substituteRequest.ts';

import type { StructuredOutputSpec } from '../generate-plan/outputSpec.ts';

/**
 * Saída estruturada pedida à IA: as opções de troca. O schema do Gemini é escrito
 * à mão (subconjunto do OpenAPI 3.0), espelhando `SubstituteOutputSchema`.
 */
export const SUBSTITUTE_OUTPUT_SPEC: StructuredOutputSpec = {
  toolName: 'emit_substitute_options',
  toolDescription: 'Emite as opções de exercício para o usuário escolher no lugar do original.',
  schema: SubstituteOutputSchema,
  geminiSchema: {
    type: 'OBJECT',
    properties: {
      avoid: { type: 'ARRAY', items: { type: 'STRING' } },
      muscle: { type: 'STRING', enum: MusculoSchema.options },
      options: {
        type: 'ARRAY',
        items: {
          type: 'OBJECT',
          properties: {
            movement: { type: 'STRING' },
            muscle: { type: 'STRING', enum: MusculoSchema.options },
            name: { type: 'STRING' },
            sets: { type: 'INTEGER' },
            reps: { type: 'STRING' },
            loadKg: { type: 'NUMBER' },
            restSeconds: { type: 'INTEGER' },
            notes: { type: 'STRING' },
          },
          required: ['movement', 'muscle', 'name', 'sets', 'reps', 'loadKg'],
          propertyOrdering: [
            'movement',
            'name',
            'muscle',
            'sets',
            'reps',
            'loadKg',
            'restSeconds',
            'notes',
          ],
        },
      },
    },
    required: ['avoid', 'muscle', 'options'],
    // O que evitar vem antes, para a IA já escolher sabendo.
    propertyOrdering: ['avoid', 'muscle', 'options'],
  },
};
