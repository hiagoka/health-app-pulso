import { z } from 'zod';

export const ObjetivoSchema = z.enum([
  'perda_peso',
  'ganho_massa',
  'condicionamento',
  'forca',
  'saude_geral',
]);
export type Objetivo = z.infer<typeof ObjetivoSchema>;

export const NivelSchema = z.enum(['iniciante', 'intermediario', 'avancado']);
export type Nivel = z.infer<typeof NivelSchema>;

export const EquipamentoSchema = z.enum([
  'nenhum',
  'halteres',
  'barra_anilhas',
  'maquinas_academia',
  'elasticos',
  'kettlebell',
]);
export type Equipamento = z.infer<typeof EquipamentoSchema>;

export const DiasDisponiveisSchema = z
  .number()
  .int('Selecione um número de dias')
  .min(1, 'Selecione ao menos 1 dia por semana')
  .max(7, 'No máximo 7 dias por semana');

export const DOR_MAX_LENGTH = 300;

/** Dor ou lesão, nas palavras da pessoa. Dado de saúde: não vai para o log. */
export const DorSchema = z.string().trim()
  .max(DOR_MAX_LENGTH, `Conte sua dor em até ${DOR_MAX_LENGTH} caracteres`)
  .transform((text) => text === '' ? undefined : text).optional();

const HISTORICO_MAX = 40;

/** O peso que a pessoa usou num exercício da última vez, contado pelo app. */
export const CargaUsadaSchema = z.object({
  nome: z.string().trim().min(1).max(80),
  cargaKg: z.number().positive().max(500),
  repeticoes: z.number().int().min(1).max(100),
});
export type CargaUsada = z.infer<typeof CargaUsadaSchema>;

/** É só uma ajuda: um item estranho sai da lista, e não impede o plano. */
export const HistoricoSchema = z.array(CargaUsadaSchema.nullable().catch(null))
  .transform((items) => items.filter((item) => item !== null).slice(0, HISTORICO_MAX))
  .optional().catch(undefined);

export const PesoSchema = z.number().min(30, 'Peso mínimo é 30 kg')
  .max(250, 'Peso máximo é 250 kg').optional();

export const OnboardingSchema = z.object({
  objetivo: ObjetivoSchema,
  nivel: NivelSchema,
  diasDisponiveis: DiasDisponiveisSchema,
  equipamento: z.array(EquipamentoSchema).min(1, 'Selecione ao menos um equipamento'),
  /** Opcional: só ajuda a escolher as cargas do começo. */
  pesoKg: PesoSchema,
  dor: DorSchema,
  historico: HistoricoSchema,
});
export type OnboardingData = z.infer<typeof OnboardingSchema>;

// Schemas por etapa do wizard, usados para validar cada passo isoladamente
// antes de liberar o avanço.
export const OnboardingStepSchemas = {
  objetivo: OnboardingSchema.shape.objetivo,
  nivel: OnboardingSchema.shape.nivel,
  diasDisponiveis: OnboardingSchema.shape.diasDisponiveis,
  equipamento: OnboardingSchema.shape.equipamento,
} as const;

export type OnboardingStep = keyof typeof OnboardingStepSchemas;

export function validateOnboardingStep(
  step: OnboardingStep,
  value: unknown,
): { success: true } | { success: false; error: string } {
  const schema = OnboardingStepSchemas[step];
  const result = schema.safeParse(value);
  if (result.success) {
    return { success: true };
  }
  return { success: false, error: result.error.issues[0]?.message ?? 'Valor inválido' };
}
