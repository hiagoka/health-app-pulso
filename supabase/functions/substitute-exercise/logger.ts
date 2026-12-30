/**
 * Log estruturado por invocação, mesmo formato das outras functions (uma
 * linha JSON no stdout, coletada pelo runtime das Edge Functions).
 */
export interface InvocationLogEntry {
  event: 'substitute_exercise_invocation';
  latencyMs: number;
  retries: number;
  success: boolean;
  /** Quantas cargas a IA pediu acima do teto de `generate-plan/domain/startingLoad.ts`. */
  loadsLowered?: number;
  /** Motivo da falha quando `success: false`. Nunca inclui o motivo digitado pelo usuário, a resposta da IA nem a API key. */
  errorReason?: string;
}

export function logInvocation(entry: InvocationLogEntry): void {
  console.log(JSON.stringify(entry));
}
