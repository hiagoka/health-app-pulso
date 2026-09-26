import { z } from 'zod';

/**
 * Resultado discriminado de uma operação que pode falhar sem lançar exceção.
 *
 * Mesma pegada de `validateOnboardingStep` em ./onboarding.ts (união
 * `{ success: true } | { success: false; error: string }`), mas o caminho de
 * sucesso carrega o dado já validado e tipado.
 */
export type Result<T> = { success: true; data: T } | { success: false; error: string };

/**
 * Achata um ZodError numa string legível de uma linha:
 *
 *   'campo.caminho: mensagem; outro.campo: mensagem'
 *
 * Issues na raiz do payload (path vazio) aparecem como '(raiz): mensagem'.
 * Segmentos de path são convertidos com `String()` (nunca com template
 * literal / concatenação) para não lançar caso um segmento seja um symbol.
 */
function flattenZodError(error: z.ZodError): string {
  return error.issues
    .map((issue) => {
      const path = issue.path.length > 0
        ? issue.path.map((seg) => String(seg)).join('.')
        : '(raiz)';
      return `${path}: ${issue.message}`;
    })
    .join('; ');
}

/**
 * Faz o parse de `input` contra `schema` e devolve um `Result<T>`.
 *
 * Garantias:
 *  - NUNCA lança: usa `schema.safeParse` e um try/catch de segurança em volta.
 *  - No sucesso: `{ success: true, data }` com o dado validado.
 *  - Na falha: `{ success: false, error }` com `error` sempre uma string
 *    não-vazia (o ZodError é achatado por `flattenZodError`).
 */
export function parseWithResult<T>(schema: z.ZodType<T>, input: unknown): Result<T> {
  try {
    const parsed = schema.safeParse(input);
    if (parsed.success) {
      return { success: true, data: parsed.data };
    }
    return { success: false, error: flattenZodError(parsed.error) || 'Payload inválido' };
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    return { success: false, error: message || 'Erro de validação desconhecido' };
  }
}
