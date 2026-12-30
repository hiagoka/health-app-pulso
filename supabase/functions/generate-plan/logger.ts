/**
 * Log estruturado por invocação da função. `console.log` de uma linha JSON é
 * o padrão de log das Edge Functions do Supabase — o runtime coleta stdout e
 * ele fica pesquisável/agrupável no painel de logs (e no Sentry quando
 * configurado no Bloco I, sem mudar este contrato).
 */
export interface InvocationLogEntry {
  event: 'generate_plan_invocation';
  latencyMs: number;
  retries: number;
  fallbackUsed: boolean;
  success: boolean;
  /** true quando devolveu o plano grátis já guardado, sem chamar a IA. */
  savedPlanReturned?: boolean;
  /** O que o plano entregue ainda descumpre das regras de `planQuality.ts`. */
  planProblems?: string[];
  /** Quantos exercícios saíram do plano entregue por forçarem o lugar com dor. */
  painfulRemoved?: number;
  /** Quantas cargas a IA pediu acima do teto de `startingLoad.ts`. */
  loadsLowered?: number;
  /** Motivo do erro: payload de onboarding inválido, por ex., ou, com `success: true`, a falha ao guardar o plano grátis. Nunca inclui a resposta da IA nem a API key. */
  errorReason?: string;
}

export function logInvocation(entry: InvocationLogEntry): void {
  console.log(JSON.stringify(entry));
}
