import { z } from 'zod';

import { toGymLoad } from './gymLoad.ts';
import { NivelSchema, ObjetivoSchema } from './onboarding.ts';
import { TrainingPlanSchema } from './plan.ts';
import { MusculoSchema, normalizeReps } from './planQuality.ts';
import { parseWithResult } from './result.ts';

import type { Result } from './result.ts';
import type { TrainingPlan } from './plan.ts';

/**
 * Schema + parser da saída CRUA da Claude API para a Edge Function
 * `generate-plan`.
 *
 * `AiPlanResponseSchema` bate o shape documentado no cabeçalho de
 * `__fixtures__/aiPlan.ts` (o payload `validRawAiPlan`). Diferenças de
 * propósito em relação a `TrainingPlanSchema`:
 *  - `version`, `status` e `generatedAt` são OPCIONAIS aqui: se a IA não
 *    mandar, `parseAiPlan` preenche defaults na normalização.
 *  - `sets` é range-checado como inteiro >= 1 (o caso `outOfRange` das
 *    fixtures — `days[0].exercises[0].sets = -3` — depende disso).
 *
 * `parseAiPlan` NUNCA lança: sempre devolve `Result<TrainingPlan>`.
 */

const AiExerciseSchema = z.object({
  order: z.number().int().min(1, 'order deve ser inteiro >= 1'),
  name: z.string().min(1, 'name é obrigatório e não pode ser vazio'),
  sets: z.number().int().min(1, 'sets deve ser inteiro >= 1'),
  reps: z.string().min(1, 'reps não pode ser vazio'),
  loadKg: z.number().min(0, 'loadKg não pode ser negativo'),
  restSeconds: z.number().min(0).nullable().optional(),
  notes: z.string().nullable().optional(),
  /** Só para conferir o plano (`planQuality.ts`): não segue para o app. */
  muscle: MusculoSchema.optional(),
});

const AiPlanDaySchema = z.object({
  dayIndex: z.number().int().min(1, 'dayIndex deve ser inteiro >= 1'),
  focus: z.string().min(1, 'focus não pode ser vazio'),
  exercises: z.array(AiExerciseSchema).min(2, 'cada dia precisa de ao menos 2 exercícios'),
});

export const AiPlanResponseSchema = z.object({
  version: z.number().int().min(1).optional(),
  status: z.enum(['active', 'draft', 'archived']).optional(),
  generatedAt: z.iso.datetime().optional(),
  goal: ObjetivoSchema,
  level: NivelSchema,
  daysPerWeek: z
    .number()
    .int('daysPerWeek deve ser inteiro')
    .min(1, 'daysPerWeek mínimo é 1')
    .max(7, 'daysPerWeek máximo é 7'),
  /** Movimentos que forçam o lugar com dor, ver `pain.ts`. Não seguem para o app. */
  avoid: z.array(z.string().trim().min(3)).optional(),
  /** Músculos sem exercício que poupe o lugar com dor. */
  skippedMuscles: z.array(MusculoSchema).optional(),
  days: z.array(AiPlanDaySchema).min(1, 'o plano precisa de ao menos 1 dia'),
});
export type AiPlanResponse = z.infer<typeof AiPlanResponseSchema>;

/**
 * Normaliza a resposta já validada num `TrainingPlan`:
 *  - ordena `days` por `dayIndex` e `exercises` por `order` (cópias, sem mutar);
 *  - preenche defaults ausentes (`version=1`, `status='active'`,
 *    `generatedAt=agora`);
 *  - materializa `restSeconds`/`notes` opcionais como `null`.
 */
function normalize(data: AiPlanResponse): TrainingPlan {
  const days = [...data.days]
    .sort((a, b) => a.dayIndex - b.dayIndex)
    .map((day) => ({
      dayIndex: day.dayIndex,
      focus: day.focus,
      exercises: [...day.exercises]
        .sort((a, b) => a.order - b.order)
        .map((exercise) => ({
          order: exercise.order,
          name: exercise.name,
          sets: exercise.sets,
          reps: normalizeReps(exercise.name, exercise.reps),
          loadKg: toGymLoad(exercise.loadKg),
          restSeconds: exercise.restSeconds ?? null,
          notes: exercise.notes ?? null,
        })),
    }));

  return {
    version: data.version ?? 1,
    status: data.status ?? 'active',
    generatedAt: data.generatedAt ?? new Date().toISOString(),
    goal: data.goal,
    level: data.level,
    daysPerWeek: data.daysPerWeek,
    days,
  };
}

/**
 * Faz o parse da saída crua da IA e devolve um `TrainingPlan` normalizado.
 *
 * Garantias:
 *  - NUNCA lança: validação via `parseWithResult` + try/catch em volta da
 *    normalização.
 *  - Na falha (schema OU normalização): `{ success: false, error }` com
 *    `error` string não-vazia.
 *  - No sucesso: `{ success: true, data }` já ordenado e re-validado contra
 *    `TrainingPlanSchema`.
 */
export function parseAiPlan(raw: unknown): Result<TrainingPlan> {
  const parsed = parseWithResult(AiPlanResponseSchema, raw);
  if (!parsed.success) {
    return parsed;
  }

  try {
    const normalized = normalize(parsed.data);
    return parseWithResult(TrainingPlanSchema, normalized);
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    return { success: false, error: message || 'Falha ao normalizar o plano da IA' };
  }
}
