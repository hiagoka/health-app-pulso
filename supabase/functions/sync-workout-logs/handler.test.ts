import { assertEquals } from '@std/assert';

import { handleSyncWorkoutLogs } from './handler.ts';
import type { SessaoTreino } from './handler.ts';

const USER_ID = 'usuario-1';

const sessaoValida: SessaoTreino = {
  id: 'sessao-1',
  diaIndex: 1,
  iniciadaEm: '2026-09-29T10:00:00Z',
  concluidaEm: '2026-09-29T10:48:00Z',
  registros: [
    {
      id: 'registro-1',
      exercicioId: 'ex-1',
      numero: 1,
      cargaKg: 80,
      repeticoes: 6,
      rpe: 8,
      completedAt: '2026-09-29T10:05:00Z',
    },
  ],
};

Deno.test('payload válido chama upsert e devolve 200', async () => {
  let recebido: SessaoTreino | undefined;
  let dono: string | undefined;
  const result = await handleSyncWorkoutLogs(sessaoValida, USER_ID, {
    upsert: (sessao, userId) => {
      recebido = sessao;
      dono = userId;
      return Promise.resolve('saved');
    },
  });
  assertEquals(result, { status: 200, body: { synced: true } });
  assertEquals(recebido?.id, 'sessao-1');
  assertEquals(dono, USER_ID);
  assertEquals(recebido?.registros.length, 1);
});

Deno.test('sessão em andamento (sem concluidaEm) também é válida', async () => {
  const emAndamento = { ...sessaoValida, concluidaEm: null };
  const result = await handleSyncWorkoutLogs(emAndamento, USER_ID, {
    upsert: () => Promise.resolve('saved'),
  });
  assertEquals(result.status, 200);
});

Deno.test('payload inválido devolve 400 e não chama upsert', async () => {
  let chamou = false;
  const result = await handleSyncWorkoutLogs(
    { ...sessaoValida, diaIndex: -1 },
    USER_ID,
    {
      upsert: () => {
        chamou = true;
        return Promise.resolve('saved');
      },
    },
  );
  assertEquals(result.status, 400);
  assertEquals(chamou, false);
});

Deno.test('registro com rpe fora de 1..10 é inválido', async () => {
  const invalido = {
    ...sessaoValida,
    registros: [{ ...sessaoValida.registros[0], rpe: 11 }],
  };
  const result = await handleSyncWorkoutLogs(invalido, USER_ID, {
    upsert: () => Promise.resolve('saved'),
  });
  assertEquals(result.status, 400);
});

Deno.test('body que não é um objeto devolve 400', async () => {
  const result = await handleSyncWorkoutLogs('não é json', USER_ID, {
    upsert: () => Promise.resolve('saved'),
  });
  assertEquals(result.status, 400);
});

Deno.test('upsert que falha devolve 502 com a mensagem', async () => {
  const result = await handleSyncWorkoutLogs(sessaoValida, USER_ID, {
    upsert: () => {
      throw new Error('conexão com o banco recusada');
    },
  });
  assertEquals(result.status, 502);
  if (result.status === 502) {
    assertEquals(result.body.error.includes('conexão com o banco recusada'), true);
  }
});

Deno.test('sem x-pulso-user-id devolve 400 e não chama upsert', async () => {
  for (const semUsuario of [null, '']) {
    let chamou = false;
    const result = await handleSyncWorkoutLogs(sessaoValida, semUsuario, {
      upsert: () => {
        chamou = true;
        return Promise.resolve('saved');
      },
    });
    assertEquals(result.status, 400);
    assertEquals(chamou, false);
  }
});

Deno.test('treino que já é de outro usuário devolve 403', async () => {
  const result = await handleSyncWorkoutLogs(sessaoValida, USER_ID, {
    upsert: () => Promise.resolve('owned_by_another_user'),
  });
  assertEquals(result.status, 403);
});
