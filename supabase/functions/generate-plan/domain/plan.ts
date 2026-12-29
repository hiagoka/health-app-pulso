import { z } from 'zod';

import { NivelSchema, ObjetivoSchema } from './onboarding.ts';

/**
 * Modelo de domínio do plano de treino — camelCase, consistente com
 * `onboarding.ts` e com as fixtures de `__fixtures__/aiPlan.ts`.
 *
 * O snake_case (colunas Postgres) vive só na DDL do Bloco B; a camada de DB é
 * quem traduz nos dois sentidos. `Exercise.id` é opcional aqui porque quem
 * atribui é o banco (Bloco B) — a saída da IA nunca traz id.
 *
 * `ObjetivoSchema` / `NivelSchema` são importados de `./onboarding` de
 * propósito: fonte única de verdade dos enums de produto. O alinhamento com a
 * tabela `profiles` do Postgres é problema do v2.
 */

/** Ordem de execução dentro do dia — inteiro >= 1. */
const OrderSchema = z.number().int().min(1);

export const ExerciseSchema = z.object({
  /** Atribuído pela camada de DB (Bloco B); ausente na saída da IA. */
  id: z.string().optional(),
  order: OrderSchema,
  name: z.string().min(1, 'Nome do exercício não pode ser vazio'),
  sets: z.number().int().min(1, 'sets deve ser inteiro >= 1'),
  reps: z.string(),
  loadKg: z.number().min(0, 'loadKg não pode ser negativo'),
  restSeconds: z.number().min(0).nullable().optional(),
  notes: z.string().nullable().optional(),
  /** Fora dos treinos por causa de uma dor, até o usuário voltar com ele. */
  paused: z.boolean().optional(),
});
export type Exercise = z.infer<typeof ExerciseSchema>;

export const PlanDaySchema = z.object({
  dayIndex: z.number().int().min(1, 'dayIndex deve ser inteiro >= 1'),
  focus: z.string().min(1, 'focus não pode ser vazio'),
  exercises: z.array(ExerciseSchema).min(1, 'o dia precisa de ao menos 1 exercício'),
});
export type PlanDay = z.infer<typeof PlanDaySchema>;

export const TrainingPlanStatusSchema = z.enum(['active', 'draft', 'archived']);
export type TrainingPlanStatus = z.infer<typeof TrainingPlanStatusSchema>;

export const TrainingPlanSchema = z.object({
  version: z.number().int().min(1, 'version deve ser inteiro >= 1'),
  status: TrainingPlanStatusSchema,
  generatedAt: z.iso.datetime(),
  goal: ObjetivoSchema,
  level: NivelSchema,
  daysPerWeek: z
    .number()
    .int('daysPerWeek deve ser inteiro')
    .min(1, 'daysPerWeek mínimo é 1')
    .max(7, 'daysPerWeek máximo é 7'),
  days: z.array(PlanDaySchema).min(1, 'o plano precisa de ao menos 1 dia'),
});
export type TrainingPlan = z.infer<typeof TrainingPlanSchema>;
