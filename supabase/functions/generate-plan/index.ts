import type { AiClient } from './aiClient.ts';
import { AnthropicAiClient } from './aiClient.ts';
import { FALLBACK_HEADER, handleGeneratePlan } from './handler.ts';
import { GeminiAiClient } from './geminiClient.ts';

/**
 * Edge Function `generate-plan`.
 *
 * Recebe o payload de onboarding, gera o plano de treino via IA (com retry e
 * fallback — ver handler.ts) e devolve o `TrainingPlan` em JSON. Nada é
 * gravado no Postgres no v1.
 *
 * `AI_PROVIDER` escolhe o provedor: 'anthropic' (padrão) ou 'gemini'. A key
 * da IA (`ANTHROPIC_API_KEY` ou `GEMINI_API_KEY`) só existe aqui — nunca no
 * client. Ver README.md para como configurar.
 */

function createAiClient(): AiClient {
  return Deno.env.get('AI_PROVIDER') === 'gemini' ? new GeminiAiClient() : new AnthropicAiClient();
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

  const result = await handleGeneratePlan(rawBody, { aiClient });

  if (result.status === 200) {
    return jsonResponse(200, result.body, {
      [FALLBACK_HEADER]: String(result.body.meta.fallbackUsed),
    });
  }

  return jsonResponse(result.status, result.body);
});
