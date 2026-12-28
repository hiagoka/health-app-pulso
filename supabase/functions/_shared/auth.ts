import { createClient, isAuthError, isAuthRetryableFetchError } from 'npm:@supabase/supabase-js@2';

import type { SupabaseClient } from 'npm:@supabase/supabase-js@2';

/** Corpo do 401 das functions que exigem login. */
export const UNAUTHENTICATED_ERROR = 'Login ausente ou inválido.';

/**
 * Confere a assinatura e a validade do token e devolve o conteúdo dele, ou
 * `null` se o token não vale. Lança quando não foi possível conferir (Auth
 * fora do ar), para uma falha nossa nunca parecer um login inválido.
 */
export type VerifyToken = (token: string) => Promise<Record<string, unknown> | null>;

/**
 * Id de quem está chamando, lido do JWT do Supabase Auth, nunca de algo que o
 * client possa escrever por conta própria. `null` quando não há login válido.
 *
 * A chave anônima do app também é um JWT assinado, mas não é de ninguém: por
 * isso o papel precisa ser `authenticated`, que inclui o login anônimo.
 */
export async function getUserId(
  req: Request,
  verify: VerifyToken = verifyWithSupabase,
): Promise<string | null> {
  const token = /^Bearer\s+(\S+)$/i.exec(req.headers.get('authorization') ?? '')?.[1];
  if (!token) return null;

  const claims = await verify(token);
  if (claims?.role !== 'authenticated') return null;
  return typeof claims.sub === 'string' && claims.sub !== '' ? claims.sub : null;
}

let cachedClient: SupabaseClient | undefined;

/** Lê o env só na primeira chamada, pra `deno check`/`deno test` não dependerem dele. */
function client(): SupabaseClient {
  if (!cachedClient) {
    const url = Deno.env.get('SUPABASE_URL');
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
    if (!url || !anonKey) {
      throw new Error('SUPABASE_URL / SUPABASE_ANON_KEY não configuradas.');
    }
    cachedClient = createClient(url, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
  }
  return cachedClient;
}

async function verifyWithSupabase(token: string): Promise<Record<string, unknown> | null> {
  const { data, error } = await client().auth.getClaims(token);
  if (error) {
    const authIsDown = isAuthRetryableFetchError(error) || (error.status ?? 0) >= 500;
    if (authIsDown || !isAuthError(error)) throw error;
    return null;
  }
  return data?.claims ?? null;
}
