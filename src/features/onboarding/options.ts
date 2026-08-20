import type { Equipamento, Nivel, Objetivo } from '@/domain/onboarding';

export const OBJETIVO_OPTIONS: { value: Objetivo; label: string }[] = [
  { value: 'perda_peso', label: 'Perda de peso' },
  { value: 'ganho_massa', label: 'Ganho de massa' },
  { value: 'condicionamento', label: 'Condicionamento' },
  { value: 'forca', label: 'Força' },
  { value: 'saude_geral', label: 'Saúde geral' },
];

export const NIVEL_OPTIONS: { value: Nivel; label: string }[] = [
  { value: 'iniciante', label: 'Iniciante' },
  { value: 'intermediario', label: 'Intermediário' },
  { value: 'avancado', label: 'Avançado' },
];

export const DIAS_OPTIONS = [1, 2, 3, 4, 5, 6, 7];

export const EQUIPAMENTO_OPTIONS: { value: Equipamento; label: string }[] = [
  { value: 'nenhum', label: 'Nenhum (peso do corpo)' },
  { value: 'halteres', label: 'Halteres' },
  { value: 'barra_anilhas', label: 'Barra e anilhas' },
  { value: 'maquinas_academia', label: 'Máquinas de academia' },
  { value: 'elasticos', label: 'Elásticos' },
  { value: 'kettlebell', label: 'Kettlebell' },
];

export function labelFor<T extends string>(options: { value: T; label: string }[], value: T) {
  return options.find((o) => o.value === value)?.label ?? value;
}
