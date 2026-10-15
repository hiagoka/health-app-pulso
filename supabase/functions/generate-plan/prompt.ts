import type { OnboardingData } from './domain/onboarding.ts';

export const OBJETIVO_LABELS: Record<OnboardingData['objetivo'], string> = {
  perda_peso: 'perda de peso',
  ganho_massa: 'ganho de massa muscular',
  condicionamento: 'condicionamento físico geral',
  forca: 'ganho de força',
  saude_geral: 'saúde geral / manutenção',
};

export const NIVEL_LABELS: Record<OnboardingData['nivel'], string> = {
  iniciante: 'iniciante',
  intermediario: 'intermediário',
  avancado: 'avançado',
};

export const EQUIPAMENTO_LABELS: Record<OnboardingData['equipamento'][number], string> = {
  nenhum: 'nenhum equipamento (peso corporal)',
  halteres: 'halteres',
  barra_anilhas: 'barra e anilhas',
  maquinas_academia: 'máquinas de academia',
  elasticos: 'elásticos',
  kettlebell: 'kettlebell',
};

/**
 * Monta o prompt em texto a partir do payload de onboarding JÁ validado.
 *
 * A estrutura de saída não é descrita em prosa aqui: quem a garante é o
 * `input_schema` da tool forçada em `aiClient.ts` (derivado do próprio
 * `AiPlanResponseSchema`). O prompt só precisa comunicar a intenção de
 * treino — o "o quê" — nunca o formato.
 */
export function buildPrompt(onboarding: OnboardingData): string {
  const equipamentoList = onboarding.equipamento.map((item) => EQUIPAMENTO_LABELS[item]).join(', ');

  return [
    'Você é um personal trainer que monta planos de treino de musculação personalizados.',
    'Gere um plano de treino completo para um usuário com o seguinte perfil:',
    '',
    `- Objetivo principal: ${OBJETIVO_LABELS[onboarding.objetivo]}`,
    `- Nível de experiência: ${NIVEL_LABELS[onboarding.nivel]}`,
    `- Dias disponíveis por semana: ${onboarding.diasDisponiveis}`,
    `- Equipamento disponível: ${equipamentoList}`,
    '',
    `O plano deve ter exatamente ${onboarding.diasDisponiveis} dia(s) de treino, um dia por sessão semanal, com foco muscular coerente entre os dias (ex.: divisão por grupo muscular, como "Peito e Tríceps" ou "Costas e Bíceps", ou full body — escolha a divisão mais adequada ao nível e à quantidade de dias). Não use nomenclatura de push/pull/legs (empurrar, puxar) nos nomes dos dias.`,
    'Cada dia deve ter exercícios adequados ao equipamento disponível listado acima — nunca proponha um exercício que exija equipamento fora dessa lista.',
    'Séries, repetições, carga inicial (em kg; 0 para exercícios de peso corporal) e descanso entre séries devem ser realistas para o nível de experiência informado.',
    'Responda emitindo o plano estruturado através da ferramenta fornecida — não escreva o plano como texto corrido.',
  ].join('\n');
}
