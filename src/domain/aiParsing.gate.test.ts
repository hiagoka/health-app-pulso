/**
 * GATE agregado do parsing da saída da IA (item do Bloco I — QA/Infra).
 *
 * Trava o merge se `parseAiPlan` OU `parseWorkoutLog` puder quebrar em silêncio.
 * Contrato garantido por este arquivo, para QUALQUER entrada:
 *   1. a função NUNCA lança;
 *   2. o retorno é SEMPRE um `Result` discriminado;
 *   3. numa entrada inválida o retorno é `{ success: false, error }` com
 *      `error` uma string NÃO-VAZIA (nada de `undefined`, `''` ou só espaços).
 *
 * Se algum caso aqui falhar, o parsing regrediu — NÃO silencie o teste,
 * avise o Timoneiro.
 */
import { parseAiPlan } from './aiPlanResponse';
import { parseWorkoutLog } from './workoutLog';
import {
  makeInvalidEnumRawAiPlan,
  makeNumberOutOfRangeRawAiPlan,
  validRawAiPlan,
} from './__fixtures__/aiPlan';

/** Entradas "lixo" comuns a qualquer parser — nenhuma é um objeto de domínio. */
const GARBAGE_INPUTS: readonly [string, unknown][] = [
  ['null', null],
  ['undefined', undefined],
  ['string vazia', ''],
  ['string não-vazia', 'nope'],
  ['number', 42],
  ['number NaN', NaN],
  ['boolean', true],
  ['array vazio', []],
  ['array não-vazio', [1, 2, 3]],
  ['objeto vazio', {}],
  ['função', () => undefined],
  ['symbol', Symbol('x')],
  ['Date', new Date()],
  ['objeto sem relação', { foo: 'bar', baz: 99 }],
];

/** Cópia JSON pura de um objeto congelado — nunca muta a fixture. */
function clone<T>(value: T): T {
  return JSON.parse(JSON.stringify(value)) as T;
}

/**
 * Roda o contrato do gate sobre `parseFn` para um único `input`.
 * Falha inválida = `{ success: false, error: <string não-vazia> }`, sem throw.
 */
function assertNeverThrowsRejects(parseFn: (x: unknown) => unknown, input: unknown): void {
  const run = () => parseFn(input);
  expect(run).not.toThrow();

  const result = run() as { success: boolean; error?: unknown };
  expect(result).toBeDefined();
  expect(typeof result).toBe('object');
  expect(result).not.toBeNull();
  expect(result.success).toBe(false);
  expect(typeof result.error).toBe('string');
  expect((result.error as string).trim().length).toBeGreaterThan(0);
}

describe('GATE: parsing da IA nunca quebra em silêncio', () => {
  const parsers: readonly [string, (x: unknown) => unknown][] = [
    ['parseAiPlan', parseAiPlan],
    ['parseWorkoutLog', parseWorkoutLog],
  ];

  for (const [parserName, parseFn] of parsers) {
    describe(parserName, () => {
      describe('entradas não-objeto / sem relação', () => {
        for (const [label, input] of GARBAGE_INPUTS) {
          it(`${label} -> { success: false, error } sem lançar`, () => {
            assertNeverThrowsRejects(parseFn, input);
          });
        }
      });
    });
  }

  describe('parseAiPlan — casos estruturais específicos', () => {
    it('objeto profundamente parcial (days/exercises só com stubs)', () => {
      assertNeverThrowsRejects(parseAiPlan, {
        goal: 'ganho_massa',
        days: [{ exercises: [{}] }, { dayIndex: 2 }],
      });
    });

    it('objeto quase-válido faltando um campo obrigatório aninhado (name)', () => {
      const raw = clone(validRawAiPlan) as { days: { exercises: { name?: string }[] }[] };
      delete raw.days[0].exercises[0].name;
      assertNeverThrowsRejects(parseAiPlan, raw);
    });

    it('enum inválido (level fora de NivelSchema)', () => {
      assertNeverThrowsRejects(parseAiPlan, makeInvalidEnumRawAiPlan());
    });

    it('enum inválido (goal fora de ObjetivoSchema)', () => {
      const raw = clone(validRawAiPlan) as { goal: string };
      raw.goal = 'bulking';
      assertNeverThrowsRejects(parseAiPlan, raw);
    });

    it('número fora de faixa (sets negativo)', () => {
      assertNeverThrowsRejects(parseAiPlan, makeNumberOutOfRangeRawAiPlan());
    });

    it('número fora de faixa (daysPerWeek > 7)', () => {
      const raw = clone(validRawAiPlan) as { daysPerWeek: number };
      raw.daysPerWeek = 99;
      assertNeverThrowsRejects(parseAiPlan, raw);
    });

    it('campo com tipo errado (days como string)', () => {
      const raw = clone(validRawAiPlan) as unknown as Record<string, unknown>;
      raw.days = 'segunda, quarta, sexta';
      assertNeverThrowsRejects(parseAiPlan, raw);
    });

    it('campo com tipo errado (daysPerWeek como string numérica)', () => {
      const raw = clone(validRawAiPlan) as unknown as Record<string, unknown>;
      raw.daysPerWeek = '3';
      assertNeverThrowsRejects(parseAiPlan, raw);
    });

    it('campo com tipo errado (exercises como objeto em vez de array)', () => {
      const raw = clone(validRawAiPlan) as { days: { exercises: unknown }[] };
      raw.days[0].exercises = { '0': { order: 1, name: 'x', sets: 3, reps: '8', loadKg: 10 } };
      assertNeverThrowsRejects(parseAiPlan, raw);
    });
  });

  describe('parseWorkoutLog — casos estruturais específicos', () => {
    const validWorkoutLog = Object.freeze({
      exerciseId: 'ex_supino_reto',
      completedAt: '2026-09-03T12:00:00.000Z',
      loadKgActual: 60,
      reps: 8,
      rpe: 8,
    });

    it('objeto profundamente parcial (só exerciseId)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { exerciseId: 'ex_1' });
    });

    it('campo obrigatório faltando (sem completedAt)', () => {
      const { completedAt: _drop, ...rest } = validWorkoutLog;
      assertNeverThrowsRejects(parseWorkoutLog, rest);
    });

    it('número fora de faixa (rpe > 10)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, rpe: 42 });
    });

    it('número fora de faixa (rpe < 1)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, rpe: 0 });
    });

    it('número fora de faixa (reps negativo)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, reps: -5 });
    });

    it('número fora de faixa (loadKgActual negativo)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, loadKgActual: -1 });
    });

    it('campo com tipo errado (reps como string)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, reps: 'oito' });
    });

    it('campo com tipo errado (completedAt como number)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, completedAt: 1_725_365_000 });
    });

    it('campo com tipo errado (completedAt como data não-ISO)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, completedAt: '03/09/2026' });
    });

    it('reps não-inteiro (fracionário)', () => {
      assertNeverThrowsRejects(parseWorkoutLog, { ...validWorkoutLog, reps: 8.5 });
    });
  });

  describe('sanidade: os payloads válidos ainda passam (o gate não é cego)', () => {
    it('parseAiPlan aceita validRawAiPlan', () => {
      const result = parseAiPlan(clone(validRawAiPlan));
      expect(result.success).toBe(true);
    });

    it('parseWorkoutLog aceita uma série válida', () => {
      const result = parseWorkoutLog({
        exerciseId: 'ex_supino_reto',
        completedAt: '2026-09-03T12:00:00.000Z',
        loadKgActual: 60,
        reps: 8,
        rpe: 8,
      });
      expect(result.success).toBe(true);
    });
  });
});
