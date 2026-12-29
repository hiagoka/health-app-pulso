import { z } from 'zod';

import {
  DorSchema,
  EquipamentoSchema,
  NivelSchema,
  ObjetivoSchema,
} from '../../generate-plan/domain/onboarding.ts';
import { ExerciseSchema } from '../../generate-plan/domain/plan.ts';

/**
 * Contrato de entrada da Edge Function `substitute-exercise`. Diferente do
 * `adjust-plan`, aqui o equipamento do usuário vai no request: sem ele a IA
 * poderia sugerir uma barra para quem só tem halteres. O app tem esse dado no
 * onboarding salvo no SwiftData.
 */

export const REASON_MAX_LENGTH = 300;
export const MAX_OTHER_EXERCISES = 20;

export const SubstituteRequestSchema = z.object({
  /** O exercício a trocar, como está no plano. */
  exercise: ExerciseSchema,
  /** Foco muscular do dia em que o exercício está (ex.: "Peito e tríceps"). */
  dayFocus: z.string().min(1),
  /** Nomes dos outros exercícios do mesmo dia, para a IA não repetir. */
  otherExercises: z.array(z.string().min(1)).max(MAX_OTHER_EXERCISES),
  equipment: z.array(EquipamentoSchema).min(1, 'Selecione ao menos um equipamento'),
  goal: ObjetivoSchema,
  level: NivelSchema,
  reason: z.string().trim().max(
    REASON_MAX_LENGTH,
    `Motivo com no máximo ${REASON_MAX_LENGTH} caracteres`,
  )
    .nullable().optional(),
  /** A dor ou lesão do perfil, que vale mesmo sem ser o motivo da troca. */
  dor: DorSchema,
});
export type SubstituteRequest = z.infer<typeof SubstituteRequestSchema>;

/**
 * Saída da IA: um exercício, sem `order` (a posição do original é mantida) e
 * sem `id` (quem atribui é o app).
 */
export const SubstituteOutputSchema = z.object({
  /** Movimentos que forçam o lugar com dor, para o código conferir `name`. */
  avoid: z.array(z.string().trim().min(3)).optional(),
  name: z.string().min(1, 'name é obrigatório e não pode ser vazio'),
  sets: z.number().int().min(1, 'sets deve ser inteiro >= 1'),
  reps: z.string().min(1, 'reps não pode ser vazio'),
  loadKg: z.number().min(0, 'loadKg não pode ser negativo'),
  restSeconds: z.number().min(0).nullable().optional(),
  notes: z.string().nullable().optional(),
});
export type SubstituteOutput = z.infer<typeof SubstituteOutputSchema>;
