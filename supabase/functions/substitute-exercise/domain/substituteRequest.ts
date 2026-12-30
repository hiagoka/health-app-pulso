import { z } from 'zod';

import {
  DorSchema,
  EquipamentoSchema,
  HistoricoSchema,
  NivelSchema,
  ObjetivoSchema,
  PesoSchema,
} from '../../generate-plan/domain/onboarding.ts';
import { ExerciseSchema } from '../../generate-plan/domain/plan.ts';
import { MusculoSchema } from '../../generate-plan/domain/planQuality.ts';

/**
 * Contrato de entrada da Edge Function `substitute-exercise`. Diferente do
 * `adjust-plan`, aqui o equipamento do usuário vai no request: sem ele a IA
 * poderia sugerir uma barra para quem só tem halteres. O app tem esse dado no
 * onboarding salvo no SwiftData.
 */

export const REASON_MAX_LENGTH = 300;
export const MAX_OTHER_EXERCISES = 20;
export const MAX_SEEN = 40;

/** Quantas opções o app mostra. */
export const OPTIONS_SHOWN = 4;
/** Pedimos algumas a mais, porque o código pode recusar uma ou outra. */
export const OPTIONS_ASKED = 6;
/** Quantas variações do mesmo movimento cabem entre as opções. */
export const MAX_PER_MOVEMENT = 2;

export const SubstituteRequestSchema = z.object({
  /** O exercício a trocar, como está no plano. */
  exercise: ExerciseSchema,
  /** Foco muscular do dia em que o exercício está (ex.: "Peito e tríceps"). */
  dayFocus: z.string().min(1),
  /** Nomes dos outros exercícios do mesmo dia, para a IA não repetir. */
  otherExercises: z.array(z.string().min(1)).max(MAX_OTHER_EXERCISES),
  /** Opções que o usuário já viu e não quis, para virem outras. */
  seen: z.array(z.string().min(1)).max(MAX_SEEN).optional(),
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
  /** O peso do corpo e os pesos já usados limitam a carga das opções. */
  pesoKg: PesoSchema,
  historico: HistoricoSchema,
});
export type SubstituteRequest = z.infer<typeof SubstituteRequestSchema>;

/** Uma opção, sem `order` (a posição do original é mantida) e sem `id` (quem atribui é o app). */
export const SubstituteOptionSchema = z.object({
  /** O movimento base ("remada"), só para o código variar as opções. */
  movement: z.string().optional(),
  /** O músculo principal da opção. */
  muscle: MusculoSchema.optional(),
  name: z.string().min(1, 'name é obrigatório e não pode ser vazio'),
  sets: z.number().int().min(1, 'sets deve ser inteiro >= 1'),
  reps: z.string().min(1, 'reps não pode ser vazio'),
  loadKg: z.number().min(0, 'loadKg não pode ser negativo'),
  restSeconds: z.number().min(0).nullable().optional(),
  notes: z.string().nullable().optional(),
});
export type SubstituteOption = z.infer<typeof SubstituteOptionSchema>;

/** O que se pede à IA. */
export const SubstituteOutputSchema = z.object({
  /** Movimentos que forçam o lugar com dor, para o código conferir as opções. */
  avoid: z.array(z.string().trim().min(3)).optional(),
  /** O músculo principal do exercício original. */
  muscle: MusculoSchema.optional(),
  options: z.array(SubstituteOptionSchema).min(1),
});

/** O que se aceita dela: uma opção malformada não derruba as outras. */
export const LooseSubstituteOutputSchema = SubstituteOutputSchema.extend({
  options: z.array(z.unknown()),
});
