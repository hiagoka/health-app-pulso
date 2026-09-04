import type { TrainingPlan } from '../../../src/domain/plan.ts';

/**
 * Plano fixo de fallback — premissa 6 do planejamento.md: "se os retries
 * falharem, um fixture de fallback garante que o app nunca fique sem plano
 * num estado quebrado".
 *
 * Deliberadamente genérico e independente do perfil do usuário: full body,
 * 3 dias, só peso corporal (funciona sem nenhum equipamento). `handler.ts`
 * sinaliza `meta.fallbackUsed = true` na resposta quando este plano é usado,
 * para o app avisar o usuário e oferecer regenerar.
 */
const FALLBACK_PLAN_TEMPLATE: Omit<TrainingPlan, 'generatedAt'> = {
  version: 1,
  status: 'active',
  goal: 'saude_geral',
  level: 'iniciante',
  daysPerWeek: 3,
  days: [
    {
      dayIndex: 1,
      focus: 'Corpo inteiro A',
      exercises: [
        {
          order: 1,
          name: 'Agachamento livre (peso corporal)',
          sets: 3,
          reps: '12-15',
          loadKg: 0,
          restSeconds: 60,
          notes: null,
        },
        {
          order: 2,
          name: 'Flexão de braço',
          sets: 3,
          reps: '8-12',
          loadKg: 0,
          restSeconds: 60,
          notes: 'Apoie os joelhos se necessário',
        },
        {
          order: 3,
          name: 'Remada invertida ou com elástico',
          sets: 3,
          reps: '8-12',
          loadKg: 0,
          restSeconds: 60,
          notes: null,
        },
        {
          order: 4,
          name: 'Prancha abdominal',
          sets: 3,
          reps: '30-45s',
          loadKg: 0,
          restSeconds: 45,
          notes: null,
        },
      ],
    },
    {
      dayIndex: 2,
      focus: 'Corpo inteiro B',
      exercises: [
        {
          order: 1,
          name: 'Afundo alternado',
          sets: 3,
          reps: '10-12 por perna',
          loadKg: 0,
          restSeconds: 60,
          notes: null,
        },
        {
          order: 2,
          name: 'Elevação pélvica (glúteo ponte)',
          sets: 3,
          reps: '12-15',
          loadKg: 0,
          restSeconds: 45,
          notes: null,
        },
        {
          order: 3,
          name: 'Flexão de braço diamante',
          sets: 2,
          reps: '6-10',
          loadKg: 0,
          restSeconds: 60,
          notes: null,
        },
        {
          order: 4,
          name: 'Prancha lateral',
          sets: 2,
          reps: '20-30s por lado',
          loadKg: 0,
          restSeconds: 45,
          notes: null,
        },
      ],
    },
    {
      dayIndex: 3,
      focus: 'Corpo inteiro C',
      exercises: [
        {
          order: 1,
          name: 'Agachamento sumô (peso corporal)',
          sets: 3,
          reps: '12-15',
          loadKg: 0,
          restSeconds: 60,
          notes: null,
        },
        {
          order: 2,
          name: 'Flexão de braço inclinada',
          sets: 3,
          reps: '10-12',
          loadKg: 0,
          restSeconds: 60,
          notes: 'Mãos apoiadas em superfície elevada',
        },
        {
          order: 3,
          name: 'Superman (lombar/glúteo)',
          sets: 3,
          reps: '12-15',
          loadKg: 0,
          restSeconds: 45,
          notes: null,
        },
        {
          order: 4,
          name: 'Abdominal remador',
          sets: 3,
          reps: '15-20',
          loadKg: 0,
          restSeconds: 45,
          notes: null,
        },
      ],
    },
  ],
};

/** Cópia profunda via round-trip JSON — mesmo padrão de `__fixtures__/aiPlan.ts`. */
function deepClone<T>(value: T): T {
  return JSON.parse(JSON.stringify(value)) as T;
}

/** Devolve uma cópia fresca do plano de fallback com `generatedAt` marcado no momento da chamada. */
export function buildFallbackPlan(now: () => Date = () => new Date()): TrainingPlan {
  return {
    ...deepClone(FALLBACK_PLAN_TEMPLATE),
    generatedAt: now().toISOString(),
  };
}
