import { z } from 'zod';

import type { StructuredOutputSpec } from '../../generate-plan/outputSpec.ts';

/**
 * O que a IA entendeu do feedback do usuário. Ela só interpreta o texto: carga
 * e volume quem calcula é `progression.ts`, para o mesmo treino dar sempre o
 * mesmo resultado.
 */
export const FeedbackReadingSchema = z.object({
  /** Como a semana foi no geral. */
  overall: z.enum(['leve', 'normal', 'pesado']),
  /** O usuário relatou dor, lesão ou desconforto em alguma parte do corpo. */
  pain: z.boolean(),
  /** A parte do corpo que dói. `null` quando o usuário não disse. */
  painArea: z.string().trim().nullable().optional(),
  /** Só os exercícios que o feedback cita ou atinge. */
  exercises: z.array(z.object({
    dayIndex: z.number().int().min(1),
    order: z.number().int().min(1),
    feeling: z.enum(['leve', 'normal', 'pesado', 'dor']),
    /** Nome da variação, quando o usuário pediu para trocar. */
    swapFor: z.string().trim().min(1).nullable().optional(),
    /** O exercício novo usa só o peso do corpo, como a flexão de braço. */
    swapBodyweight: z.boolean().nullable().optional(),
  })),
  /** Movimentos que o usuário não quer fazer, como "supino". */
  avoid: z.array(z.string().trim().min(3)).optional(),
  /** Movimentos que forçam o lugar com dor do perfil: não servem para troca. */
  strains: z.array(z.string().trim().min(3)).optional(),
});
export type FeedbackReading = z.infer<typeof FeedbackReadingSchema>;
export type Feeling = FeedbackReading['exercises'][number]['feeling'];

export const FEEDBACK_OUTPUT_SPEC: StructuredOutputSpec = {
  toolName: 'emit_feedback_reading',
  toolDescription: 'Emite a interpretação estruturada do feedback do usuário sobre a semana.',
  schema: FeedbackReadingSchema,
  geminiSchema: {
    type: 'OBJECT',
    properties: {
      overall: { type: 'STRING', enum: ['leve', 'normal', 'pesado'] },
      pain: { type: 'BOOLEAN' },
      painArea: { type: 'STRING', nullable: true },
      exercises: {
        type: 'ARRAY',
        items: {
          type: 'OBJECT',
          properties: {
            dayIndex: { type: 'INTEGER' },
            order: { type: 'INTEGER' },
            feeling: { type: 'STRING', enum: ['leve', 'normal', 'pesado', 'dor'] },
            swapFor: { type: 'STRING', nullable: true },
            swapBodyweight: { type: 'BOOLEAN', nullable: true },
          },
          required: ['dayIndex', 'order', 'feeling'],
        },
      },
      avoid: { type: 'ARRAY', items: { type: 'STRING' } },
      strains: { type: 'ARRAY', items: { type: 'STRING' } },
    },
    required: ['overall', 'pain', 'painArea', 'strains', 'avoid', 'exercises'],
    // O que limita as trocas vem antes delas.
    propertyOrdering: ['overall', 'pain', 'painArea', 'strains', 'avoid', 'exercises'],
  },
};

/** A IA entendeu que há dor, no geral ou em algum exercício. */
export function reportsPain(reading: FeedbackReading): boolean {
  return reading.pain || reading.exercises.some((e) => e.feeling === 'dor');
}

export { isAvoided, normalizeName } from '../../generate-plan/domain/exerciseName.ts';

/**
 * Rede de segurança para quando a IA não percebe um relato de dor. Um falso
 * positivo ("sem dor") só deixa o ajuste mais cauteloso.
 */
const PAIN_WORDS =
  /(^|[^\p{L}])(dor|dores|dolorid\p{L}*|d[oó]i|doem|doeu|doeram|doendo|doer|les[aãoõ]\p{L}*|machu[cq]\p{L}*|fisgad\p{L}*|incomod\p{L}*)(?!\p{L})/iu;

export function mentionsPain(feedback: string): boolean {
  return PAIN_WORDS.test(feedback);
}
