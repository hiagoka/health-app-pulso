import type { AiClient } from './aiClient.ts';
import { AnthropicAiClient } from './aiClient.ts';
import { FALLBACK_HEADER, handleGeneratePlan } from './handler.ts';
import { GeminiAiClient } from './geminiClient.ts';
import { createSupabaseEntitlementGateway } from './entitlementGateway.ts';
import { getUserId } from '../_shared/auth.ts';

/**
 * Edge Function `generate-plan`.
 *
 * Recebe o payload de onboarding, gera o plano de treino via IA (com retry e
 * fallback — ver handler.ts) e devolve o `TrainingPlan` em JSON. No Postgres,
 * grava só a geração grátis: a marca de uso e o plano, para uma nova tentativa.
 *
 * `AI_PROVIDER` escolhe o provedor: 'anthropic' (padrão) ou 'gemini'. A key
 * da IA (`ANTHROPIC_API_KEY` ou `GEMINI_API_KEY`) só existe aqui — nunca no
 * client. Ver README.md para como configurar.
 *
 * O usuário vem do JWT do Supabase Auth (login anônimo, ver
 * `../_shared/auth.ts`). Quem não é premium só gera plano uma vez; da segunda
 * tentativa em diante, recebe o plano guardado — ver `handler.ts`.
 */

/**
 * Um plano leva de 2 a 5 segundos. Desistir cedo de uma chamada travada deixa
 * as 3 tentativas caberem nos 60 segundos que o app espera.
 */
const AI_TIMEOUT_MS = 15_000;

function createAiClient(): AiClient {
  return Deno.env.get('AI_PROVIDER') === 'gemini'
    ? new GeminiAiClient({ timeoutMs: AI_TIMEOUT_MS })
    : new AnthropicAiClient({ timeoutMs: AI_TIMEOUT_MS });
}

const CORS_HEADERS: Record<string, string> = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
  'access-control-expose-headers': FALLBACK_HEADER,
};

function jsonResponse(status: number, body: unknown, extraHeaders: Record<string, string> = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'content-type': 'application/json',
      ...CORS_HEADERS,
      ...extraHeaders,
    },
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
  const result = await handleGeneratePlan(rawBody, userId, { aiClient, entitlement });

  if (result.status === 200) {
    return jsonResponse(200, result.body, {
      [FALLBACK_HEADER]: String(result.body.meta.fallbackUsed),
    });
  }

  return jsonResponse(result.status, result.body);
});
