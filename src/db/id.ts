/**
 * Gerador de id local, usado pelos repositórios para as chaves primárias que
 * o domínio não carrega (training_plans.id, plan_days.id e, quando ausente
 * na entrada, exercises.id). Não depende de `crypto.randomUUID`: nem todo
 * runtime Hermes/JSC embarca o polyfill, e o mesmo código roda sem
 * diferença em produção e em teste (Node puro, via node:sqlite).
 *
 * Não é criptograficamente único, unicidade local (device único, sem
 * colaboração multiusuário no v1) basta. Um contador em módulo garante que
 * duas chamadas no mesmo milissegundo nunca colidam.
 */
let counter = 0;

export function generateId(prefix: string): string {
  counter += 1;
  const time = Date.now().toString(36);
  const seq = counter.toString(36);
  const random = Math.random().toString(36).slice(2, 8);
  return `${prefix}_${time}${seq}${random}`;
}
