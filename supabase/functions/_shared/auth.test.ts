import { assertEquals, assertRejects } from '@std/assert';

import { getUserId } from './auth.ts';

function request(authorization?: string, extra: Record<string, string> = {}) {
  return new Request('http://exemplo.invalid', {
    headers: { ...(authorization !== undefined && { authorization }), ...extra },
  });
}

const accept = (claims: Record<string, unknown>) => () => Promise.resolve(claims);

Deno.test('getUserId — token válido devolve o sub', async () => {
  let received: string | undefined;
  const id = await getUserId(request('Bearer abc'), (token) => {
    received = token;
    return Promise.resolve({ sub: 'user-1', role: 'authenticated', is_anonymous: true });
  });
  assertEquals(id, 'user-1');
  assertEquals(received, 'abc');
});

Deno.test('getUserId — sem Bearer devolve null sem conferir nada', async () => {
  let called = false;
  const verify = () => {
    called = true;
    return Promise.resolve(null);
  };
  for (const header of [undefined, '', 'Bearer', 'Bearer ', 'Basic abc']) {
    assertEquals(await getUserId(request(header), verify), null);
  }
  assertEquals(called, false);
});

Deno.test('getUserId — token recusado devolve null', async () => {
  assertEquals(await getUserId(request('Bearer abc'), () => Promise.resolve(null)), null);
});

Deno.test('getUserId — chaves do projeto não são de nenhum usuário', async () => {
  for (const claims of [{ role: 'anon' }, { role: 'service_role' }, { role: 'anon', sub: 'x' }]) {
    assertEquals(await getUserId(request('Bearer abc'), accept(claims)), null);
  }
});

Deno.test('getUserId — sub ausente ou vazio devolve null', async () => {
  for (const claims of [{ role: 'authenticated' }, { role: 'authenticated', sub: '' }]) {
    assertEquals(await getUserId(request('Bearer abc'), accept(claims)), null);
  }
});

Deno.test('getUserId — o header antigo é ignorado', async () => {
  const req = request('Bearer abc', { 'x-pulso-user-id': 'outra-pessoa' });
  assertEquals(await getUserId(req, accept({ role: 'authenticated', sub: 'user-1' })), 'user-1');
  assertEquals(await getUserId(request(undefined, { 'x-pulso-user-id': 'outra-pessoa' })), null);
});

Deno.test('getUserId — Auth fora do ar vira erro, não login inválido', async () => {
  await assertRejects(() =>
    getUserId(request('Bearer abc'), () => Promise.reject(new Error('fora do ar')))
  );
});
