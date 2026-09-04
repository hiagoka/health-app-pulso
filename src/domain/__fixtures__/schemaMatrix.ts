import type { Result } from '../result';

/**
 * Os 4 casos obrigatórios de um teste de schema da saída da IA.
 * `valid` deve passar; os outros três devem falhar de forma controlada.
 */
export interface SchemaMatrixCases {
  valid: unknown;
  missingField: unknown;
  invalidEnum: unknown;
  outOfRange: unknown;
}

/** Função de parse sob teste — normalmente `(x) => parseWithResult(Schema, x)`. */
export type SchemaParseFn = (input: unknown) => Result<unknown>;

/**
 * Roda a matriz obrigatória de testes de schema contra `parseFn`.
 *
 * Registra 4 casos `it(...)` — portanto CHAME DE DENTRO de um `describe`
 * (ou no nível de topo do arquivo) do arquivo de teste do schema:
 *
 *   import { parseWithResult } from '../result';
 *   import { AiPlanSchema } from '../aiPlanResponse';
 *   import { runSchemaMatrix } from './__fixtures__/schemaMatrix';
 *   import { aiPlanSchemaCases } from './__fixtures__/aiPlan';
 *
 *   describe('AiPlanSchema', () => {
 *     runSchemaMatrix((input) => parseWithResult(AiPlanSchema, input), aiPlanSchemaCases());
 *   });
 *
 * Asserções:
 *  - `valid`      -> `{ success: true }`
 *  - quebrados    -> `parseFn` não lança E devolve
 *                    `{ success: false, error: <string não-vazia> }`
 */
export function runSchemaMatrix(parseFn: SchemaParseFn, cases: SchemaMatrixCases): void {
  it('aceita o payload válido', () => {
    const result = parseFn(cases.valid);
    expect(result.success).toBe(true);
  });

  const brokenCases: readonly [string, unknown][] = [
    ['campo obrigatório faltando', cases.missingField],
    ['enum inválido', cases.invalidEnum],
    ['número fora de faixa', cases.outOfRange],
  ];

  for (const [label, input] of brokenCases) {
    it(`rejeita ${label} sem lançar`, () => {
      const run = () => parseFn(input);
      expect(run).not.toThrow();

      const result = run();
      expect(result.success).toBe(false);
      if (!result.success) {
        expect(typeof result.error).toBe('string');
        expect(result.error.trim().length).toBeGreaterThan(0);
      }
    });
  }
}
