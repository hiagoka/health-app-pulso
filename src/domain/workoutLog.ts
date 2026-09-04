import { z } from 'zod';

import { parseWithResult, type Result } from './result';

/**
 * Registro de uma série efetivamente executada pelo usuário durante um treino
 * (o que de fato aconteceu, não o que o plano prescreveu).
 *
 * Convenção de nomes: camelCase, consistente com ./onboarding.ts. O snake_case
 * fica restrito à DDL do SQLite (Bloco B); a conversão entre as duas pegadas é
 * responsabilidade da camada de DB, não deste módulo de domínio.
 *
 * Seam com o Bloco A.1 (Forja): `exerciseId` é uma string não-vazia que casa
 * com `Exercise.id` (string) do plan.ts dele. É o único ponto de contato — este
 * módulo NÃO importa plan.ts nem depende de nada além de `./result`.
 */
export const WorkoutLogSchema = z.object({
  /** Id do exercício executado. Casa com `Exercise.id` (string) do plan.ts (A.1). */
  exerciseId: z.string().min(1, 'exerciseId é obrigatório'),

  /** Instante de conclusão da série — string ISO 8601 (ex.: 2026-09-03T12:00:00.000Z). */
  completedAt: z.iso.datetime({ message: 'completedAt deve ser uma data-hora ISO 8601' }),

  /** Carga real levantada, em kg. `>= 0` (0 = peso corporal). */
  loadKgActual: z.number().min(0, 'loadKgActual não pode ser negativo'),

  /** Repetições efetivamente completadas na série. Inteiro `>= 0`. */
  reps: z.number().int('reps deve ser um inteiro').min(0, 'reps não pode ser negativo'),

  /** Percepção subjetiva de esforço (escala Borg CR10). Inteiro de 1 a 10. */
  rpe: z
    .number()
    .int('rpe deve ser um inteiro')
    .min(1, 'rpe mínimo é 1')
    .max(10, 'rpe máximo é 10'),

  /**
   * OCIOSO até o v3 — reservado para a integração com wearables / HealthKit.
   * Frequência cardíaca média da série, em bpm (`> 0`). Opcional; nada no v1
   * lê ou escreve este valor.
   */
  avgHeartRate: z.number().positive('avgHeartRate deve ser maior que zero').optional(),

  /**
   * OCIOSO até o v3 — reservado para a integração com wearables / HealthKit.
   * Calorias ativas gastas na série (`>= 0`). Opcional; nada no v1 lê ou
   * escreve este valor.
   */
  activeCalories: z.number().min(0, 'activeCalories não pode ser negativo').optional(),
});

export type WorkoutLog = z.infer<typeof WorkoutLogSchema>;

/**
 * Faz o parse de `input` contra `WorkoutLogSchema` e devolve `Result<WorkoutLog>`.
 *
 * NUNCA lança: delega a `parseWithResult` (safeParse + try/catch de segurança).
 * No sucesso, `data` é o `WorkoutLog` validado; na falha, `error` é sempre uma
 * string não-vazia.
 */
export function parseWorkoutLog(input: unknown): Result<WorkoutLog> {
  return parseWithResult(WorkoutLogSchema, input);
}
