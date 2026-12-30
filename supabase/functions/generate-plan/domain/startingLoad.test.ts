import { assertEquals } from '@std/assert';

import { OnboardingSchema } from './onboarding.ts';
import { startingLoadLimit } from './startingLoad.ts';

import type { CargaUsada, OnboardingData } from './onboarding.ts';

const base: OnboardingData = {
  objetivo: 'forca',
  nivel: 'intermediario',
  diasDisponiveis: 4,
  equipamento: ['maquinas_academia'],
  pesoKg: 80,
};
const usou = (nome: string, cargaKg: number, repeticoes = 12): CargaUsada => ({
  nome,
  cargaKg,
  repeticoes,
});
const teto = (name: string, reps: string, extra: Partial<OnboardingData> = {}) =>
  startingLoadLimit(name, reps, { ...base, ...extra });

Deno.test('carga inicial — parte do que a pessoa usou num exercício parecido', () => {
  const historico = [usou('Puxada alta frente', 20), usou('Supino reto com halteres', 10.5)];
  // Os casos que apareceram de verdade: a IA pediu 50 e 70 kg.
  assertEquals(teto('Puxada alta na maquina', '6-10', { historico }), 20);
  assertEquals(teto('Supino reto com barra', '3-6', { historico }), 22.5);
  // Nome igual vale mais que parecido, e o mesmo tipo de peso mais que o outro.
  const supinos = [usou('Supino com halteres', 10), usou('Supino máquina', 40), usou('Supino', 50)];
  assertEquals(teto('SUPINO', '12', { historico: supinos }), 50);
  assertEquals(teto('Supino inclinado com halteres', '12', { historico: supinos }), 10);
  assertEquals(teto('Supino inclinado', '12', { historico: supinos }), 40);
  assertEquals(teto('Supino com halteres', '12', { historico: [usou('Supino', 50)] }), 20);
});

Deno.test('carga inicial — quem já levanta muito não é limitado pelo nível', () => {
  assertEquals(teto('Supino reto', '8', { historico: [usou('Supino reto', 100, 8)] }), 100);
  assertEquals(teto('Supino reto', '3-5', { historico: [usou('Supino reto', 100, 8)] }), 110);
});

Deno.test('carga inicial — com mais repetições que antes, começa mais leve', () => {
  assertEquals(teto('Supino', '12-15', { historico: [usou('Supino', 80, 5)] }), 65);
});

Deno.test('carga inicial — sem histórico, limita pelo nível e pelo peso do corpo', () => {
  assertEquals(teto('Levantamento terra', '3-6'), 40);
  assertEquals(teto('Levantamento terra', '3-6', { nivel: 'iniciante' }), 22.5);
  assertEquals(teto('Levantamento terra', '3-6', { nivel: 'avancado' }), 70);
  assertEquals(teto('Levantamento terra', '3-6', { pesoKg: undefined }), 30);
  // Histórico de outro movimento não diz nada sobre este.
  assertEquals(teto('Levantamento terra', '3-6', { historico: [usou('Rosca direta', 5)] }), 40);
  // Um halter é o peso de cada mão.
  assertEquals(teto('Supino com halteres', '10'), 12);
  assertEquals(teto('Agachamento goblet com halter', '10'), 16);
});

Deno.test('carga inicial — não confunde movimentos de nome parecido', () => {
  assertEquals(teto('Agachamento búlgaro', '10'), 20);
  assertEquals(teto('Panturrilha no leg press', '10'), 40);
  assertEquals(teto('Levantamento terra romeno', '10'), 30);
  assertEquals(teto('Tríceps testa', '10'), 16);
  assertEquals(teto('Mesa flexora', '10'), 20);
  // Na máquina que ajuda, menos peso é mais difícil.
  assertEquals(teto('Barra fixa no graviton', '10'), null);
});

Deno.test('OnboardingSchema — um item ruim no histórico não impede o plano', () => {
  const parsed = OnboardingSchema.parse({
    ...base,
    historico: [usou('Supino', 40), usou('Remada', 9999), { nome: '' }, null],
  });
  assertEquals(parsed.historico, [usou('Supino', 40)]);
  assertEquals(OnboardingSchema.parse({ ...base, historico: 'x' }).historico, undefined);
  assertEquals(OnboardingSchema.parse(base).historico, undefined);
});
