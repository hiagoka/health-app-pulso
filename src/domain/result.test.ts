import { z } from 'zod';

import { parseWithResult } from './result';
import {
  aiPlanSchemaCases,
  invalidEnumRawAiPlan,
  missingFieldRawAiPlan,
  numberOutOfRangeRawAiPlan,
  validRawAiPlan,
} from './__fixtures__/aiPlan';
import { runSchemaMatrix } from './__fixtures__/schemaMatrix';

describe('parseWithResult', () => {
  const schema = z.object({
    nome: z.string().min(1),
    idade: z.number().int().min(0).max(150),
    tipo: z.enum(['a', 'b', 'c']),
  });

  it('devolve { success: true, data } com o dado tipado no sucesso', () => {
    const result = parseWithResult(schema, { nome: 'Ana', idade: 30, tipo: 'b' });
    expect(result).toEqual({ success: true, data: { nome: 'Ana', idade: 30, tipo: 'b' } });
  });

  it('devolve { success: false, error } com string não-vazia na falha', () => {
    const result = parseWithResult(schema, { nome: '', idade: -1, tipo: 'z' });
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(typeof result.error).toBe('string');
      expect(result.error.length).toBeGreaterThan(0);
    }
  });

  it('achata o ZodError em "caminho: mensagem" separado por "; "', () => {
    const result = parseWithResult(schema, { nome: 'ok', idade: 999, tipo: 'nope' });
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(result.error).toContain('idade:');
      expect(result.error).toContain('tipo:');
      expect(result.error).toContain('; ');
    }
  });

  it('usa "(raiz)" quando o issue não tem caminho', () => {
    const result = parseWithResult(z.string(), 123);
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(result.error.startsWith('(raiz):')).toBe(true);
    }
  });

  it('nunca lança, mesmo com schema que quebra no parse', () => {
    const explosivo = z.string().refine(() => {
      throw new Error('boom no refine');
    });
    let result: ReturnType<typeof parseWithResult<string>>;
    expect(() => {
      result = parseWithResult(explosivo, 'x');
    }).not.toThrow();
    expect(result!.success).toBe(false);
    if (!result!.success) {
      expect(result!.error).toContain('boom no refine');
    }
  });

  it('nunca lança com entradas não-objeto (null, undefined, primitivos)', () => {
    for (const input of [null, undefined, 0, '', NaN, [], Symbol('s')]) {
      expect(() => parseWithResult(schema, input)).not.toThrow();
      expect(parseWithResult(schema, input).success).toBe(false);
    }
  });
});

describe('fixtures aiPlan — sanidade do shape assumido', () => {
  it('validRawAiPlan tem >= 2 dias e >= 2 exercícios por dia', () => {
    expect(validRawAiPlan.days.length).toBeGreaterThanOrEqual(2);
    for (const day of validRawAiPlan.days) {
      expect(day.exercises.length).toBeGreaterThanOrEqual(2);
    }
  });

  it('cada variante quebrada difere do válido no ponto documentado', () => {
    expect(missingFieldRawAiPlan.days[0].exercises[0].name).toBeUndefined();
    expect(validRawAiPlan.days[0].exercises[0].name).toBeDefined();
    expect(invalidEnumRawAiPlan.level).toBe('expert');
    expect(numberOutOfRangeRawAiPlan.days[0].exercises[0].sets).toBeLessThan(1);
  });

  it('os helpers devolvem objetos frescos (não compartilham referência)', () => {
    const a = aiPlanSchemaCases();
    const b = aiPlanSchemaCases();
    expect(a.missingField).not.toBe(b.missingField);
    expect(a.valid).toEqual(validRawAiPlan);
  });
});

// Smoke: prova que runSchemaMatrix + fixtures casam com um schema realista.
// Este NÃO é o schema de domínio (isso é da Forja em aiPlanResponse.ts) —
// é um schema local mínimo só para exercitar o arcabouço.
describe('runSchemaMatrix (smoke com schema local)', () => {
  const RawExerciseSchema = z.object({
    order: z.number().int().min(1),
    name: z.string().min(1),
    sets: z.number().int().min(1),
    reps: z.string().min(1),
    loadKg: z.number().min(0),
    restSeconds: z.number().min(0).nullable().optional(),
    notes: z.string().nullable().optional(),
  });
  const RawDaySchema = z.object({
    dayIndex: z.number().int().min(1),
    focus: z.string().min(1),
    exercises: z.array(RawExerciseSchema).min(2),
  });
  const RawAiPlanSchema = z.object({
    version: z.number().int().min(1),
    status: z.enum(['active', 'draft', 'archived']),
    generatedAt: z.string().min(1),
    goal: z.enum(['perda_peso', 'ganho_massa', 'condicionamento', 'forca', 'saude_geral']),
    level: z.enum(['iniciante', 'intermediario', 'avancado']),
    daysPerWeek: z.number().int().min(1).max(7),
    days: z.array(RawDaySchema).min(2),
  });

  runSchemaMatrix((input) => parseWithResult(RawAiPlanSchema, input), aiPlanSchemaCases());
});
