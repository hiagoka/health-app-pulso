import { AiPlanResponseSchema } from './domain/aiPlanResponse.ts';
import { MusculoSchema } from './domain/planQuality.ts';

import type { StructuredOutputSpec } from './outputSpec.ts';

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
const GEMINI_PLAN_SCHEMA = {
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
    avoid: { type: 'ARRAY', items: { type: 'STRING' } },
    skippedMuscles: { type: 'ARRAY', items: { type: 'STRING', enum: MusculoSchema.options } },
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
                muscle: { type: 'STRING', enum: MusculoSchema.options },
                sets: { type: 'INTEGER' },
                reps: { type: 'STRING' },
                loadKg: { type: 'NUMBER' },
                restSeconds: { type: 'INTEGER' },
                notes: { type: 'STRING' },
              },
              required: ['order', 'name', 'muscle', 'sets', 'reps', 'loadKg'],
            },
          },
        },
        required: ['dayIndex', 'focus', 'exercises'],
      },
    },
  },
  required: ['goal', 'level', 'daysPerWeek', 'avoid', 'skippedMuscles', 'days'],
  // O que evitar vem antes dos dias, para a IA já montar o plano sabendo.
  propertyOrdering: ['goal', 'level', 'daysPerWeek', 'avoid', 'skippedMuscles', 'days'],
} as const;

/** Saída estruturada do plano de treino, usada por `generatePlan`. */
export const PLAN_OUTPUT_SPEC: StructuredOutputSpec = {
  toolName: 'emit_training_plan',
  toolDescription: 'Emite o plano de treino estruturado gerado para o usuário.',
  schema: AiPlanResponseSchema,
  geminiSchema: GEMINI_PLAN_SCHEMA,
};
