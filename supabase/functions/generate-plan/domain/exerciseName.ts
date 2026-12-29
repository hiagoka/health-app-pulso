/** Para comparar nomes sem ligar para maiúsculas e acentos. */
export function normalizeName(name: string): string {
  return name.trim().normalize('NFD').replace(/\p{M}/gu, '').toLowerCase();
}

/** Se o exercício é um dos movimentos da lista, ou uma variação dele. */
export function isAvoided(name: string, avoid: string[] = []): boolean {
  return avoid.some((movement) => normalizeName(name).includes(normalizeName(movement)));
}
