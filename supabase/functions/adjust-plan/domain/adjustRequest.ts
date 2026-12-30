import { z } from 'zod';

import { DorSchema, HistoricoSchema, PesoSchema } from '../../generate-plan/domain/onboarding.ts';
import { TrainingPlanSchema } from '../../generate-plan/domain/plan.ts';

/**
 * Contrato de entrada da Edge Function `adjust-plan`: o plano atual, um
 * resumo da semana de treinos (já calculado pelo app a partir do SwiftData)
 * e um feedback livre opcional do usuário.
 *
 * O servidor não tem o histórico de séries (só a tabela `workout_sessions`,
 * que guarda o JSON cru), então o resumo vem pronto no body.
 */

export const FEEDBACK_MAX_LENGTH = 500;

export const ExerciseSummarySchema = z.object({
  name: z.string().min(1),
  plannedSets: z.number().int().min(0),
  completedSets: z.number().int().min(0),
  /** Média da carga registrada, em kg. `null` quando nenhuma série foi feita. */
  avgLoadKg: z.number().min(0).nullable(),
  avgReps: z.number().min(0).nullable(),
  /** Média do RPE (Borg CR10, 1 a 10). `null` quando nenhuma série tem RPE. */
  avgRpe: z.number().min(1).max(10).nullable(),
});
export type ExerciseSummary = z.infer<typeof ExerciseSummarySchema>;

export const DaySummarySchema = z.object({
  dayIndex: z.number().int().min(1),
  /** `true` quando há uma sessão concluída desse dia na semana. */
  completed: z.boolean(),
  exercises: z.array(ExerciseSummarySchema),
});
export type DaySummary = z.infer<typeof DaySummarySchema>;

export const WeekSummarySchema = z.object({
  sessionsCompleted: z.number().int().min(0),
  sessionsPlanned: z.number().int().min(1),
  days: z.array(DaySummarySchema),
});
export type WeekSummary = z.infer<typeof WeekSummarySchema>;

export const AdjustRequestSchema = z.object({
  plan: TrainingPlanSchema,
  summary: WeekSummarySchema,
  feedback: z.string().trim().max(
    FEEDBACK_MAX_LENGTH,
    `Feedback com no máximo ${FEEDBACK_MAX_LENGTH} caracteres`,
  )
    .nullable().optional(),
  /** A dor ou lesão do perfil. Só limita as trocas: não pausa nada sozinha. */
  dor: DorSchema,
  /** O peso do corpo e os pesos já usados limitam a carga das trocas. */
  pesoKg: PesoSchema,
  historico: HistoricoSchema,
});
export type AdjustRequest = z.infer<typeof AdjustRequestSchema>;
