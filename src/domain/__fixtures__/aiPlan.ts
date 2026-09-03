/**
 * Fixtures do payload CRU da Claude API para a Edge Function `generate-plan`.
 *
 * A.0 (arcabouço). O schema de verdade — `src/domain/aiPlanResponse.ts` — é da
 * Forja; estas fixtures existem para ela bater o schema contra um payload
 * plausível e contra três variantes quebradas.
 *
 * ─────────────────────────────────────────────────────────────────────────────
 * SHAPE ASSUMIDO PARA A SAÍDA CRUA DA IA (raw, antes de normalizar p/ TrainingPlan)
 * ─────────────────────────────────────────────────────────────────────────────
 * {
 *   version:      number        // versão do plano; 1 na primeira geração
 *   status:       string        // enum assumido: 'active' | 'draft' | 'archived'
 *   generatedAt:  string        // ISO 8601 (UTC)
 *   goal:         string        // enum = ObjetivoSchema de ./onboarding.ts
 *                               //   'perda_peso' | 'ganho_massa' | 'condicionamento'
 *                               //   | 'forca' | 'saude_geral'
 *   level:        string        // enum = NivelSchema de ./onboarding.ts
 *                               //   'iniciante' | 'intermediario' | 'avancado'
 *   daysPerWeek:  number        // inteiro em [1, 7] (espelha DiasDisponiveisSchema)
 *   days:         RawDay[]      // >= 2 itens
 * }
 *
 * RawDay {
 *   dayIndex:   number          // inteiro >= 1, sequencial dentro do plano
 *   focus:      string          // texto livre, não-vazio (ex: 'Peito e tríceps')
 *   exercises:  RawExercise[]   // >= 2 itens
 * }
 *
 * RawExercise {
 *   order:        number        // inteiro >= 1, ordem de execução no dia
 *   name:         string        // OBRIGATÓRIO, não-vazio
 *   sets:         number        // inteiro POSITIVO (>= 1)
 *   reps:         string        // faixa/alvo como texto (ex: '6-8', '10', 'AMRAP')
 *   loadKg:       number        // >= 0 (0 = peso corporal)
 *   restSeconds:  number | null // opcional; segundos de descanso
 *   notes:        string | null // opcional; dica de progressão
 * }
 *
 * Pontos onde as variantes quebradas batem (ver abaixo):
 *  - missingField      -> remove `days[0].exercises[0].name`  (campo obrigatório)
 *  - invalidEnum       -> `level = 'expert'`                  (fora de NivelSchema)
 *  - numberOutOfRange  -> `days[0].exercises[0].sets = -3`    (deve ser inteiro >= 1)
 */

/** Estrutura mutável usada só para derivar as variantes quebradas. */
interface RawExercise {
  order: number;
  name?: string;
  sets: number;
  reps: string;
  loadKg: number;
  restSeconds: number | null;
  notes: string | null;
}

interface RawDay {
  dayIndex: number;
  focus: string;
  exercises: RawExercise[];
}

interface RawAiPlan {
  version: number;
  status: string;
  generatedAt: string;
  goal: string;
  level: string;
  daysPerWeek: number;
  days: RawDay[];
}

/**
 * Payload cru plausível: 3 dias, 3/2/2 exercícios. Congelado — derive cópias
 * com os helpers abaixo, não mute direto.
 */
export const validRawAiPlan: RawAiPlan = Object.freeze({
  version: 1,
  status: 'active',
  generatedAt: '2026-09-03T12:00:00.000Z',
  goal: 'ganho_massa',
  level: 'intermediario',
  daysPerWeek: 3,
  days: [
    {
      dayIndex: 1,
      focus: 'Peito e tríceps',
      exercises: [
        {
          order: 1,
          name: 'Supino reto com barra',
          sets: 4,
          reps: '6-8',
          loadKg: 60,
          restSeconds: 120,
          notes: 'Aumente 2,5 kg quando fechar todas as séries no topo da faixa',
        },
        {
          order: 2,
          name: 'Supino inclinado com halteres',
          sets: 3,
          reps: '8-10',
          loadKg: 22,
          restSeconds: 90,
          notes: null,
        },
        {
          order: 3,
          name: 'Tríceps na polia alta',
          sets: 3,
          reps: '10-12',
          loadKg: 25,
          restSeconds: 60,
          notes: null,
        },
      ],
    },
    {
      dayIndex: 2,
      focus: 'Costas e bíceps',
      exercises: [
        {
          order: 1,
          name: 'Barra fixa pronada',
          sets: 4,
          reps: '6-8',
          loadKg: 0,
          restSeconds: 120,
          notes: 'Peso corporal; adicione carga quando passar de 8 reps limpas',
        },
        {
          order: 2,
          name: 'Remada curvada com barra',
          sets: 3,
          reps: '8-10',
          loadKg: 50,
          restSeconds: 90,
          notes: null,
        },
      ],
    },
    {
      dayIndex: 3,
      focus: 'Pernas e core',
      exercises: [
        {
          order: 1,
          name: 'Agachamento livre',
          sets: 4,
          reps: '5-8',
          loadKg: 80,
          restSeconds: 150,
          notes: null,
        },
        {
          order: 2,
          name: 'Cadeira extensora',
          sets: 3,
          reps: '10-12',
          loadKg: 40,
          restSeconds: 60,
          notes: null,
        },
      ],
    },
  ],
});

/** Cópia profunda via round-trip JSON (payload é JSON puro). */
function deepClone(plan: RawAiPlan): RawAiPlan {
  return JSON.parse(JSON.stringify(plan)) as RawAiPlan;
}

/** Novo objeto sem `days[0].exercises[0].name` — campo obrigatório faltando. */
export function makeMissingFieldRawAiPlan(): RawAiPlan {
  const plan = deepClone(validRawAiPlan);
  delete plan.days[0].exercises[0].name;
  return plan;
}

/** Novo objeto com `level` fora de NivelSchema. */
export function makeInvalidEnumRawAiPlan(): RawAiPlan {
  const plan = deepClone(validRawAiPlan);
  plan.level = 'expert';
  return plan;
}

/** Novo objeto com `days[0].exercises[0].sets` negativo — fora de faixa. */
export function makeNumberOutOfRangeRawAiPlan(): RawAiPlan {
  const plan = deepClone(validRawAiPlan);
  plan.days[0].exercises[0].sets = -3;
  return plan;
}

/** Variantes quebradas prontas, derivadas do payload válido. */
export const missingFieldRawAiPlan: RawAiPlan = makeMissingFieldRawAiPlan();
export const invalidEnumRawAiPlan: RawAiPlan = makeInvalidEnumRawAiPlan();
export const numberOutOfRangeRawAiPlan: RawAiPlan = makeNumberOutOfRangeRawAiPlan();

/**
 * Bundle no formato que `runSchemaMatrix` (./schemaMatrix.ts) espera.
 * Cada acesso devolve objetos frescos para os casos quebrados.
 */
export function aiPlanSchemaCases() {
  return {
    valid: deepClone(validRawAiPlan),
    missingField: makeMissingFieldRawAiPlan(),
    invalidEnum: makeInvalidEnumRawAiPlan(),
    outOfRange: makeNumberOutOfRangeRawAiPlan(),
  };
}
