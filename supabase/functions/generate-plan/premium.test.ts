import { assertEquals } from '@std/assert';

import { isPremiumActive } from './premium.ts';

const now = new Date('2026-12-28T12:00:00.000Z');
const active = (expires_at: string | null, is_premium = true) =>
  isPremiumActive({ is_premium, expires_at }, now);

Deno.test('isPremiumActive — sem data de vencimento vale a marca', () => {
  assertEquals(active(null), true);
  assertEquals(active(null, false), false);
});

Deno.test('isPremiumActive — vencimento no futuro vale', () => {
  assertEquals(active('2027-01-28T12:00:00.000Z'), true);
});

Deno.test('isPremiumActive — vencido há menos de 24 horas ainda vale', () => {
  assertEquals(active('2026-12-27T12:00:00.001Z'), true);
});

Deno.test('isPremiumActive — vencido há 24 horas ou mais não vale', () => {
  assertEquals(active('2026-12-27T12:00:00.000Z'), false);
  assertEquals(active('2026-01-01T00:00:00.000Z'), false);
});

Deno.test('isPremiumActive — revogado não vale nem com data no futuro', () => {
  assertEquals(active('2027-01-28T12:00:00.000Z', false), false);
});

Deno.test('isPremiumActive — entende a data no formato que o Postgres devolve', () => {
  assertEquals(active('2026-12-28T11:00:00+00:00'), true);
  assertEquals(active('2026-12-26T09:00:00-03:00'), false);
});
