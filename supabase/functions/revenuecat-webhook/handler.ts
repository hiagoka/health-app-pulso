import { z } from 'zod';

/**
 * Espelha só os campos do evento de webhook da RevenueCat que esta função
 * usa de verdade. A RevenueCat manda bem mais campos (app_id, transaction_id,
 * price, etc.) — ignorados aqui de propósito, pra `type` novos que a
 * RevenueCat adicionar no futuro não quebrarem o parse. Ver "Event types and
 * fields" na documentação da RevenueCat.
 */
const WebhookPayloadSchema = z.object({
  event: z.object({
    type: z.string().min(1),
    app_user_id: z.string().min(1),
    entitlement_ids: z.array(z.string()).optional(),
    /** Milissegundos desde epoch, ou `null`/ausente para eventos sem expiração. */
    expiration_at_ms: z.number().nullable().optional(),
    /** Só em BILLING_ISSUE: até quando a loja mantém o acesso enquanto tenta cobrar. */
    grace_period_expiration_at_ms: z.number().nullable().optional(),
    cancel_reason: z.string().nullable().optional(),
  }),
});

/** Identificador do entitlement configurado no painel da RevenueCat. */
export const PREMIUM_ENTITLEMENT_ID = 'premium';

/** Eventos que concedem (ou renovam) o acesso premium. */
const EVENTOS_QUE_CONCEDEM = new Set([
  'INITIAL_PURCHASE',
  'RENEWAL',
  'UNCANCELLATION',
  'PRODUCT_CHANGE',
  'NON_RENEWING_PURCHASE',
  'SUBSCRIPTION_EXTENDED',
  'TEMPORARY_ENTITLEMENT_GRANT',
  'TRANSFER',
]);

/** Único evento que de fato encerra o acesso — CANCELLATION só desliga a renovação automática, o acesso continua até expirar. */
const EVENTOS_QUE_REVOGAM = new Set(['EXPIRATION']);

/** Não mudam is_premium, só a data de expiração prevista. */
const EVENTOS_QUE_SO_ATUALIZAM_EXPIRACAO = new Set([
  'CANCELLATION',
  'BILLING_ISSUE',
  'SUBSCRIPTION_PAUSED',
]);

export interface EntitlementUpsert {
  user_id: string;
  /** Omitido = não mexe no valor atual da coluna (ver EVENTOS_QUE_SO_ATUALIZAM_EXPIRACAO). */
  is_premium?: boolean;
  /** Omitido = não mexe no valor atual da coluna. */
  expires_at?: string | null;
  updated_at: string;
}

/** Grava (upsert por user_id) o resultado do evento. */
export type UpsertEntitlement = (row: EntitlementUpsert) => Promise<void>;

/** Verifica o header Authorization contra o secret configurado. */
export type Authorize = (header: string | null) => boolean;

export interface RevenueCatWebhookDeps {
  upsertEntitlement: UpsertEntitlement;
  authorize: Authorize;
  now?: () => Date;
}

export type WebhookResult =
  | { status: 200; body: { received: true } }
  | { status: 400; body: { error: string } }
  | { status: 401; body: { error: string } }
  | { status: 502; body: { error: string } };

/**
 * Lógica de negócio da função, sem HTTP: autoriza, valida o payload do
 * evento e atualiza `entitlements` via `deps.upsertEntitlement`. `index.ts`
 * é a única camada que conhece `Deno.serve`.
 *
 * 401 quando o header de autorização não bate com o secret configurado — a
 * RevenueCat reenvia o evento depois, então recusar aqui não perde dado. 400
 * quando o payload não tem o formato mínimo esperado. Eventos de teste do
 * painel (`type: 'TEST'`) ou de um entitlement que não é o nosso premium são
 * reconhecidos com 200 mas não tocam a tabela.
 */
export async function handleRevenueCatWebhook(
  rawBody: unknown,
  authorizationHeader: string | null,
  deps: RevenueCatWebhookDeps,
): Promise<WebhookResult> {
  if (!deps.authorize(authorizationHeader)) {
    return { status: 401, body: { error: 'Header de autorização inválido ou ausente.' } };
  }

  const parsed = WebhookPayloadSchema.safeParse(rawBody);
  if (!parsed.success) {
    return { status: 400, body: { error: parsed.error.issues[0]?.message ?? 'Payload inválido.' } };
  }

  const { event } = parsed.data;
  const now = deps.now ?? (() => new Date());

  // Chega logo depois de BILLING_ISSUE, sobre a mesma falha, mas sem a data da
  // carência: gravá-lo encurtaria o prazo que BILLING_ISSUE acabou de gravar.
  const repeteBillingIssue = event.type === 'CANCELLATION' &&
    event.cancel_reason === 'BILLING_ERROR';

  const relevante = event.type !== 'TEST' && !repeteBillingIssue &&
    (event.entitlement_ids ?? []).includes(PREMIUM_ENTITLEMENT_ID);
  if (!relevante) {
    return { status: 200, body: { received: true } };
  }

  const vencimentos = [event.expiration_at_ms, event.grace_period_expiration_at_ms]
    .filter((ms) => ms != null);
  const expiresAt = vencimentos.length > 0
    ? new Date(Math.max(...vencimentos)).toISOString()
    : null;
  const updatedAt = now().toISOString();

  let row: EntitlementUpsert | undefined;
  if (EVENTOS_QUE_CONCEDEM.has(event.type)) {
    row = {
      user_id: event.app_user_id,
      is_premium: true,
      expires_at: expiresAt,
      updated_at: updatedAt,
    };
  } else if (EVENTOS_QUE_REVOGAM.has(event.type)) {
    row = {
      user_id: event.app_user_id,
      is_premium: false,
      expires_at: expiresAt,
      updated_at: updatedAt,
    };
  } else if (EVENTOS_QUE_SO_ATUALIZAM_EXPIRACAO.has(event.type) && expiresAt !== null) {
    // Sem data não há o que atualizar, e gravar nulo daria acesso sem fim.
    row = { user_id: event.app_user_id, expires_at: expiresAt, updated_at: updatedAt };
  }
  // Tipo de evento não reconhecido (ex.: INVOICE_ISSUANCE, EXPERIMENT_ENROLLMENT,
  // ou um tipo novo que a RevenueCat adicione no futuro): reconhecido, ignorado.

  if (row) {
    try {
      await deps.upsertEntitlement(row);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      return { status: 502, body: { error: `Falha ao gravar o entitlement: ${message}` } };
    }
  }

  return { status: 200, body: { received: true } };
}
