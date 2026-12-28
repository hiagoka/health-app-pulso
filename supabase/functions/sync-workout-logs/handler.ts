import { UNAUTHENTICATED_ERROR } from '../_shared/auth.ts';
import { z } from 'zod';

/**
 * Espelha `SessaoTreino`/`RegistroSerie` do app iOS (Domain/Workout), no
 * mesmo formato que `JSONEncoder` com `dateEncodingStrategy = .iso8601`
 * produz. Validado aqui de novo porque o outbox local pode enviar uma
 * versão antiga do payload depois de um update do app; nunca confie cegamente
 * no que já foi validado no cliente.
 */
const RegistroSerieSchema = z.object({
  id: z.string().min(1),
  exercicioId: z.string().min(1),
  numero: z.number().int().min(1),
  cargaKg: z.number().min(0),
  repeticoes: z.number().int().min(0),
  rpe: z.number().int().min(1).max(10).nullable().optional(),
  completedAt: z.iso.datetime(),
});

export const SessaoTreinoSchema = z.object({
  id: z.string().min(1),
  diaIndex: z.number().int().min(1),
  iniciadaEm: z.iso.datetime(),
  concluidaEm: z.iso.datetime().nullable().optional(),
  registros: z.array(RegistroSerieSchema),
});

export type SessaoTreino = z.infer<typeof SessaoTreinoSchema>;

/** `owned_by_another_user`: já existe uma sessão com este id e outro dono. */
export type UpsertOutcome = 'saved' | 'owned_by_another_user';

/** Grava (upsert, idempotente por id) uma sessão de `userId` no Postgres. */
export type UpsertWorkoutSession = (
  sessao: SessaoTreino,
  userId: string,
) => Promise<UpsertOutcome>;

export type SyncResult =
  | { status: 200; body: { synced: true } }
  | { status: 400; body: { error: string } }
  | { status: 401; body: { error: string } }
  | { status: 403; body: { error: string } }
  | { status: 502; body: { error: string } };

/**
 * Lógica de negócio da função, sem HTTP: valida o payload da sessão e grava
 * via `deps.upsert`. `index.ts` é a única camada que conhece `Deno.serve`.
 *
 * 400 quando o payload não bate com o schema (o outbox local não deveria
 * mandar isso, mas o servidor nunca confia cegamente no cliente). 401 sem login
 * válido. 403 quando o treino já é de outro usuário. 502 quando
 * o payload é válido mas a gravação falha (rede/Postgres) — o outbox local
 * mantém o item pendente e tenta de novo depois, então isso não perde dado,
 * só adia.
 */
export async function handleSyncWorkoutLogs(
  rawBody: unknown,
  userId: string | null,
  deps: { upsert: UpsertWorkoutSession },
): Promise<SyncResult> {
  if (!userId) {
    return { status: 401, body: { error: UNAUTHENTICATED_ERROR } };
  }

  const parsed = SessaoTreinoSchema.safeParse(rawBody);
  if (!parsed.success) {
    return { status: 400, body: { error: parsed.error.issues[0]?.message ?? 'Payload inválido.' } };
  }

  try {
    const outcome = await deps.upsert(parsed.data, userId);
    if (outcome === 'owned_by_another_user') {
      return { status: 403, body: { error: 'Este treino pertence a outro usuário.' } };
    }
    return { status: 200, body: { synced: true } };
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    return { status: 502, body: { error: `Falha ao gravar a sessão: ${message}` } };
  }
}
