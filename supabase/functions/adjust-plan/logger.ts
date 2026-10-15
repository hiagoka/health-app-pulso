/**
 * Log estruturado por invocação, mesmo formato do `generate-plan`
 * (uma linha JSON no stdout, coletada pelo runtime das Edge Functions).
 */
export interface InvocationLogEntry {
  event: 'adjust_plan_invocation';
  latencyMs: number;
  retries: number;
  fallbackUsed: boolean;
  success: boolean;
  /** Motivo do erro quando `success: false`. Nunca inclui o feedback do usuário, a resposta da IA nem a API key. */
  errorReason?: string;
}

export function logInvocation(entry: InvocationLogEntry): void {
  console.log(JSON.stringify(entry));
}
