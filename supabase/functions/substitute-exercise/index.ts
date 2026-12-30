import { getUserId } from '../_shared/auth.ts';
import { AnthropicAiClient } from '../generate-plan/aiClient.ts';
import { GeminiAiClient } from '../generate-plan/geminiClient.ts';
import { createSupabaseEntitlementGateway } from '../generate-plan/entitlementGateway.ts';
import { handleSubstituteExercise } from './handler.ts';

import type { AiClient } from '../generate-plan/aiClient.ts';

/**
 * Edge Function `substitute-exercise`.
 *
 * Recebe um exercício do plano (com o contexto do dia e o equipamento do
 * usuário) e devolve uma alternativa sugerida pela IA (premium apenas).
 * Reaproveita os clients de IA e o gateway de entitlement de `generate-plan`.
 * A key da IA (`AI_PROVIDER` / `ANTHROPIC_API_KEY` / `GEMINI_API_KEY`) vem do
 * `.env` DESTA função, nunca do client. Ver README.md.
 *
 * O usuário vem do JWT, igual ao `generate-plan` (ver `../_shared/auth.ts`).
 */

/** A resposta normal leva uns 3 s: travada, é melhor tentar de novo logo. */
const AI_TIMEOUT_MS = 12_000;

function createAiClient(): AiClient {
  return Deno.env.get('AI_PROVIDER') === 'gemini'
    ? new GeminiAiClient({ timeoutMs: AI_TIMEOUT_MS })
    : new AnthropicAiClient({ timeoutMs: AI_TIMEOUT_MS });
}

const CORS_HEADERS: Record<string, string> = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
};

function jsonResponse(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json', ...CORS_HEADERS },
  });
}

const aiClient = createAiClient();
const entitlement = createSupabaseEntitlementGateway();

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }

  if (req.method !== 'POST') {
    return jsonResponse(405, { error: 'Método não suportado — use POST.' });
  }

  let rawBody: unknown;
  try {
    rawBody = await req.json();
  } catch {
    return jsonResponse(400, { error: 'Body precisa ser um JSON válido.' });
  }

  const userId = await getUserId(req);
  const result = await handleSubstituteExercise(rawBody, userId, { aiClient, entitlement });
  return jsonResponse(result.status, result.body);
});
