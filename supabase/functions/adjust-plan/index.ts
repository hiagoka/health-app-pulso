import { getUserId } from '../_shared/auth.ts';
import { AnthropicAiClient } from '../generate-plan/aiClient.ts';
import { GeminiAiClient } from '../generate-plan/geminiClient.ts';
import { createSupabaseEntitlementGateway } from '../generate-plan/entitlementGateway.ts';
import { FALLBACK_HEADER, handleAdjustPlan } from './handler.ts';

import type { AiClient } from '../generate-plan/aiClient.ts';

/**
 * Edge Function `adjust-plan`.
 *
 * Recebe o plano atual, o resumo da semana de treinos e um feedback livre
 * opcional, e devolve o plano ajustado pela IA (premium apenas). Reaproveita
 * os clients de IA e o gateway de entitlement de `generate-plan`. A key da IA
 * (`AI_PROVIDER` / `ANTHROPIC_API_KEY` / `GEMINI_API_KEY`) vem do `.env`
 * DESTA função, nunca do client. Ver README.md.
 *
 * O usuário vem do JWT, igual ao `generate-plan` (ver `../_shared/auth.ts`).
 */

/**
 * Ler um comentário leva poucos segundos. Desistir cedo de uma chamada travada
 * deixa as 3 tentativas caberem no tempo que o app espera.
 */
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
  const result = await handleAdjustPlan(rawBody, userId, { aiClient, entitlement });

  if (result.status === 200) {
    return jsonResponse(200, result.body, {
      [FALLBACK_HEADER]: String(result.body.meta.fallbackUsed),
    });
  }

  return jsonResponse(result.status, result.body);
});
