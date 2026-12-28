import { assertEquals } from '@std/assert';

import { handleRevenueCatWebhook } from './handler.ts';
import type { EntitlementUpsert } from './handler.ts';

const SECRET = 'segredo-de-teste';
const authorize = (header: string | null) => header === SECRET;
const fixedNow = () => new Date('2026-09-30T12:00:00.000Z');

function evento(overrides: Record<string, unknown> = {}) {
  return {
    event: {
      type: 'INITIAL_PURCHASE',
      app_user_id: 'user-1',
      entitlement_ids: ['premium'],
      expiration_at_ms: new Date('2026-10-30T12:00:00.000Z').getTime(),
      ...overrides,
    },
  };
}

function coletorDeUpserts() {
  const chamadas: EntitlementUpsert[] = [];
  const upsertEntitlement = (row: EntitlementUpsert) => {
    chamadas.push(row);
    return Promise.resolve();
  };
  return { chamadas, upsertEntitlement };
}

Deno.test('handleRevenueCatWebhook — header de autorização errado devolve 401 sem gravar nada', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento(), 'valor-errado', {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 401);
  assertEquals(chamadas.length, 0);
});

Deno.test('handleRevenueCatWebhook — sem header de autorização devolve 401', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento(), null, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 401);
  assertEquals(chamadas.length, 0);
});

Deno.test('handleRevenueCatWebhook — payload sem app_user_id devolve 400', async () => {
  const { upsertEntitlement } = coletorDeUpserts();
  const payload = { event: { type: 'INITIAL_PURCHASE', entitlement_ids: ['premium'] } };
  const result = await handleRevenueCatWebhook(payload, SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 400);
});

Deno.test('handleRevenueCatWebhook — INITIAL_PURCHASE concede premium com a data de expiração', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento({ type: 'INITIAL_PURCHASE' }), SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas, [
    {
      user_id: 'user-1',
      is_premium: true,
      expires_at: '2026-10-30T12:00:00.000Z',
      updated_at: '2026-09-30T12:00:00.000Z',
    },
  ]);
});

Deno.test('handleRevenueCatWebhook — RENEWAL e UNCANCELLATION também concedem', async () => {
  for (const type of ['RENEWAL', 'UNCANCELLATION']) {
    const { chamadas, upsertEntitlement } = coletorDeUpserts();
    const result = await handleRevenueCatWebhook(evento({ type }), SECRET, {
      upsertEntitlement,
      authorize,
      now: fixedNow,
    });

    assertEquals(result.status, 200);
    assertEquals(chamadas[0]?.is_premium, true);
  }
});

Deno.test('handleRevenueCatWebhook — EXPIRATION revoga premium', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento({ type: 'EXPIRATION' }), SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas[0]?.is_premium, false);
});

Deno.test('handleRevenueCatWebhook — CANCELLATION só atualiza a expiração, não mexe em is_premium', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento({ type: 'CANCELLATION' }), SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas.length, 1);
  assertEquals('is_premium' in chamadas[0], false);
  assertEquals(chamadas[0].expires_at, '2026-10-30T12:00:00.000Z');
});

Deno.test('handleRevenueCatWebhook — BILLING_ISSUE estende o acesso até o fim da carência', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const payload = evento({
    type: 'BILLING_ISSUE',
    grace_period_expiration_at_ms: new Date('2026-11-15T12:00:00.000Z').getTime(),
  });
  await handleRevenueCatWebhook(payload, SECRET, { upsertEntitlement, authorize, now: fixedNow });

  assertEquals(chamadas, [
    {
      user_id: 'user-1',
      expires_at: '2026-11-15T12:00:00.000Z',
      updated_at: '2026-09-30T12:00:00.000Z',
    },
  ]);
});

Deno.test('handleRevenueCatWebhook — BILLING_ISSUE sem carência mantém a data da assinatura', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const payload = evento({ type: 'BILLING_ISSUE', grace_period_expiration_at_ms: null });
  await handleRevenueCatWebhook(payload, SECRET, { upsertEntitlement, authorize, now: fixedNow });

  assertEquals(chamadas[0]?.expires_at, '2026-10-30T12:00:00.000Z');
});

Deno.test('handleRevenueCatWebhook — CANCELLATION por erro de cobrança não apaga a carência', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const payload = evento({ type: 'CANCELLATION', cancel_reason: 'BILLING_ERROR' });
  const result = await handleRevenueCatWebhook(payload, SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas.length, 0);
});

Deno.test('handleRevenueCatWebhook — CANCELLATION por outro motivo continua atualizando a data', async () => {
  for (const cancel_reason of ['UNSUBSCRIBE', 'CUSTOMER_SUPPORT']) {
    const { chamadas, upsertEntitlement } = coletorDeUpserts();
    const payload = evento({ type: 'CANCELLATION', cancel_reason });
    await handleRevenueCatWebhook(payload, SECRET, { upsertEntitlement, authorize, now: fixedNow });
    assertEquals(chamadas[0]?.expires_at, '2026-10-30T12:00:00.000Z');
  }
});

Deno.test('handleRevenueCatWebhook — evento que só atualiza a data, sem data, não grava nada', async () => {
  for (const type of ['CANCELLATION', 'BILLING_ISSUE', 'SUBSCRIPTION_PAUSED']) {
    const { chamadas, upsertEntitlement } = coletorDeUpserts();
    const payload = evento({ type, expiration_at_ms: null });
    const result = await handleRevenueCatWebhook(payload, SECRET, {
      upsertEntitlement,
      authorize,
      now: fixedNow,
    });
    assertEquals(result.status, 200);
    assertEquals(chamadas.length, 0);
  }
});

Deno.test('handleRevenueCatWebhook — evento de um entitlement diferente é ignorado (200, sem gravar)', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(
    evento({ entitlement_ids: ['outro_produto'] }),
    SECRET,
    {
      upsertEntitlement,
      authorize,
      now: fixedNow,
    },
  );

  assertEquals(result.status, 200);
  assertEquals(chamadas.length, 0);
});

Deno.test('handleRevenueCatWebhook — evento TEST do painel é ignorado (200, sem gravar)', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento({ type: 'TEST' }), SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas.length, 0);
});

Deno.test('handleRevenueCatWebhook — tipo de evento desconhecido é reconhecido e ignorado', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento({ type: 'INVOICE_ISSUANCE' }), SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas.length, 0);
});

Deno.test('handleRevenueCatWebhook — expiration_at_ms ausente grava expires_at nulo', async () => {
  const { chamadas, upsertEntitlement } = coletorDeUpserts();
  const result = await handleRevenueCatWebhook(evento({ expiration_at_ms: null }), SECRET, {
    upsertEntitlement,
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 200);
  assertEquals(chamadas[0]?.expires_at, null);
});

Deno.test('handleRevenueCatWebhook — falha ao gravar devolve 502 com a mensagem', async () => {
  const result = await handleRevenueCatWebhook(evento(), SECRET, {
    upsertEntitlement: () => Promise.reject(new Error('conexão com o banco recusada')),
    authorize,
    now: fixedNow,
  });

  assertEquals(result.status, 502);
  if (result.status === 502) {
    assertEquals(result.body.error.includes('conexão com o banco recusada'), true);
  }
});
