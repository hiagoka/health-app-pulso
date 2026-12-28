/**
 * Folga depois do vencimento, para o atraso do webhook de renovação não cortar
 * quem acabou de renovar.
 */
export const EXPIRATION_LEEWAY_MS = 24 * 60 * 60 * 1000;

/**
 * Se a assinatura vale agora. A data é conferida, e não só a marca, porque o
 * evento EXPIRATION pode se perder e o premium duraria para sempre. Sem data
 * de vencimento (compra vitalícia), vale a marca.
 */
export function isPremiumActive(
  row: { is_premium: boolean; expires_at: string | null },
  now: Date,
): boolean {
  if (row.is_premium !== true) return false;
  if (row.expires_at === null) return true;
  return now.getTime() < new Date(row.expires_at).getTime() + EXPIRATION_LEEWAY_MS;
}
