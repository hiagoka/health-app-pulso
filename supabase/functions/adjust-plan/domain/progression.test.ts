import { assertEquals } from '@std/assert';

import { mentionsPain } from './feedbackReading.ts';
import { adjustDays, applyToLoad, parseReps } from './progression.ts';

import type { Exercise, TrainingPlan } from '../../generate-plan/domain/plan.ts';
import type { LoadProfile } from '../../generate-plan/domain/startingLoad.ts';
import type { ExerciseSummary } from './adjustRequest.ts';
import type { FeedbackReading } from './feedbackReading.ts';

const supino: Exercise = {
  order: 1,
  name: 'Supino',
  sets: 4,
  reps: '8-10',
  loadKg: 40,
  restSeconds: 90,
  notes: 'Desça devagar',
};
const feito: ExerciseSummary = {
  name: 'Supino',
  plannedSets: 4,
  completedSets: 4,
  avgLoadKg: 40,
  avgReps: 9,
  avgRpe: null,
};
const normal: FeedbackReading = { overall: 'normal', pain: false, exercises: [] };

function ajustar(
  done: Partial<ExerciseSummary> | null,
  options: {
    exercise?: Partial<Exercise>;
    reading?: FeedbackReading;
    pain?: boolean;
    completed?: boolean;
    known?: Omit<LoadProfile, 'nivel'>;
  } = {},
): Exercise {
  const plan: TrainingPlan = {
    version: 1,
    status: 'active',
    generatedAt: '2026-10-01T00:00:00.000Z',
    goal: 'ganho_massa',
    level: 'intermediario',
    daysPerWeek: 1,
    days: [{
      dayIndex: 1,
      focus: 'Peito',
      exercises: [{ ...supino, ...options.exercise }, { ...supino, order: 2, name: 'Crucifixo' }],
    }],
  };
  const summary = {
    sessionsCompleted: 1,
    sessionsPlanned: 1,
    days: [{
      dayIndex: 1,
      completed: options.completed ?? true,
      exercises: done ? [{ ...feito, ...done }] : [],
    }],
  };
  const known = options.known ?? { pesoKg: 140 };
  return adjustDays(plan, summary, options.reading ?? null, options.pain, known)[0].exercises[0];
}

const citado = (
  feeling: FeedbackReading['exercises'][number]['feeling'],
  swapFor: string | null = null,
): FeedbackReading => ({ ...normal, exercises: [{ dayIndex: 1, order: 1, feeling, swapFor }] });

Deno.test('progressão — o esforço anotado decide a carga', () => {
  const casos: [number, number][] = [
    [5, 42.5],
    [6, 42.5],
    [6.5, 42.5],
    [7, 42.5],
    [7.1, 40],
    [8.9, 40],
    [9, 37.5],
    [10, 37.5],
  ];
  for (const [avgRpe, esperado] of casos) {
    assertEquals(ajustar({ avgRpe }).loadKg, esperado, `RPE ${avgRpe}`);
  }
});

Deno.test('progressão — sem esforço anotado, só sobe acima da faixa', () => {
  assertEquals(ajustar({ avgReps: 8 }).loadKg, 40);
  assertEquals(ajustar({ avgReps: 10 }).loadKg, 40);
  assertEquals(ajustar({ avgReps: 12 }).loadKg, 42.5);
});

Deno.test('progressão — séries que faltaram', () => {
  assertEquals(ajustar({ completedSets: 1 }).loadKg, 37.5);
  assertEquals(ajustar({ completedSets: 2 }).loadKg, 37.5);
  assertEquals(ajustar({ completedSets: 3, avgRpe: 6 }).loadKg, 40);
});

Deno.test('progressão — sem dados mantém o exercício intacto', () => {
  const vazio = { completedSets: 0, avgLoadKg: null, avgReps: null };
  assertEquals(ajustar(vazio), supino);
  assertEquals(ajustar(null), supino);
  assertEquals(ajustar({ avgRpe: 5 }, { completed: false }), supino);
  assertEquals(ajustar(vazio, { reading: { ...normal, overall: 'pesado' } }), supino);
  // A IA repete o geral em todos os exercícios.
  assertEquals(ajustar(vazio, { reading: { ...citado('pesado'), overall: 'pesado' } }), supino);
  // Citado de verdade, vale mesmo sem séries.
  assertEquals(ajustar(vazio, { reading: citado('pesado') }).loadKg, 37.5);
});

Deno.test('progressão — abaixo da faixa de repetições não sobe', () => {
  assertEquals(ajustar({ avgReps: 5, avgRpe: 5 }).loadKg, 40);
});

Deno.test('progressão — parte da carga que a pessoa usou', () => {
  assertEquals(ajustar({ avgLoadKg: 50, avgRpe: 6 }).loadKg, 52.5);
  assertEquals(ajustar({ avgLoadKg: 30, avgRpe: 6 }).loadKg, 32.5);
  // Reduzir nunca deixa a carga acima do plano.
  assertEquals(ajustar({ avgLoadKg: 50, avgRpe: 9.5 }).loadKg, 40);
});

Deno.test('progressão — "foi leve" não vence os sinais de que foi demais', () => {
  const reading: FeedbackReading = { ...normal, overall: 'leve' };
  assertEquals(ajustar({}, { reading }).loadKg, 42.5);
  assertEquals(ajustar({ completedSets: 1 }, { reading }).loadKg, 37.5);
  assertEquals(ajustar({ avgRpe: 9.5 }, { reading }).loadKg, 37.5);
  assertEquals(ajustar({ avgRpe: 8 }, { reading }).loadKg, 40);
});

Deno.test('progressão — "foi pesado" reduz o que foi feito', () => {
  assertEquals(ajustar({ avgRpe: 6 }, { reading: { ...normal, overall: 'pesado' } }).loadKg, 37.5);
  // O que ele disse do exercício vale mais que o geral.
  assertEquals(
    ajustar({ avgRpe: 6 }, { reading: { ...citado('normal'), overall: 'pesado' } }).loadKg,
    42.5,
  );
});

Deno.test('progressão — dor pausa o exercício, sem mexer no resto dele', () => {
  const pausado = { ...supino, paused: true };
  const reading = citado('dor', 'Elevação frontal');
  assertEquals(ajustar({ avgRpe: 5 }, { reading, pain: true }), pausado);
  assertEquals(ajustar({ avgRpe: 9.5 }, { reading, pain: true }), pausado);
  assertEquals(ajustar(null, { reading, pain: true }), pausado);
});

Deno.test('progressão — exercício pausado não muda até o usuário voltar com ele', () => {
  const exercise = { paused: true };
  for (const reading of [citado('leve'), citado('pesado'), citado('normal', 'Supino inclinado')]) {
    assertEquals(ajustar({ avgRpe: 5 }, { exercise, reading }), { ...supino, paused: true });
  }
});

Deno.test('progressão — com dor em outro lugar, nada sobe', () => {
  assertEquals(ajustar({ avgRpe: 5 }, { pain: true }), supino);
});

Deno.test('progressão — troca pedida entra mais leve e sem a nota antiga', () => {
  const trocado = ajustar({}, { reading: citado('normal', 'Supino inclinado') });
  assertEquals(trocado.name, 'Supino inclinado');
  assertEquals(trocado.loadKg, 35);
  assertEquals(trocado.notes, null);
  // Já está no dia: não é uma troca.
  assertEquals(ajustar({}, { reading: citado('normal', 'crucifixo') }), supino);
});

Deno.test('progressão — no lugar de um movimento rejeitado, entra outro com metade da carga', () => {
  const reading = { ...citado('normal', 'Flexão de braço'), avoid: ['supino'] };
  const trocado = ajustar({}, { reading });
  assertEquals(trocado.name, 'Flexão de braço');
  assertEquals(trocado.loadKg, 20);
  // Só com o peso do corpo, sem carga nenhuma.
  reading.exercises[0].swapBodyweight = true;
  assertEquals(ajustar({}, { reading }).loadKg, 0);
});

Deno.test('progressão — a carga da troca respeita o teto do exercício novo', () => {
  const exercise = { name: 'Leg press', loadKg: 120 };
  const reading = { ...citado('normal', 'Cadeira extensora'), avoid: ['leg press'] };
  // Metade de 120 seriam 60 kg.
  assertEquals(ajustar(null, { exercise, reading, known: { pesoKg: 80 } }).loadKg, 22.5);
  assertEquals(ajustar(null, { exercise, reading, known: {} }).loadKg, 18);
  const usou = (cargaKg: number) => ({
    pesoKg: 80,
    historico: [{ nome: 'Cadeira extensora', cargaKg, repeticoes: 8 }],
  });
  assertEquals(ajustar(null, { exercise, reading, known: usou(40) }).loadKg, 40);
  // O teto só abaixa: a folga da troca continua valendo.
  assertEquals(ajustar(null, { exercise, reading, known: usou(100) }).loadKg, 60);
  // Sem troca, o teto não entra: a pessoa já faz este exercício.
  assertEquals(ajustar(null, { exercise, known: {} }).loadKg, 120);
});

Deno.test('progressão — peso corporal muda repetições ou séries', () => {
  const corpo = (reps: string, sets = 3) => ({ exercise: { loadKg: 0, reps, sets } });
  const leve = { avgLoadKg: 0, avgReps: 60, avgRpe: 5 };
  assertEquals(ajustar(leve, corpo('8-12')).reps, '9-13');
  assertEquals(ajustar(leve, corpo('30-45s')).reps, '35-50s');
  assertEquals(ajustar(leve, corpo('10-12 por perna')).reps, '11-13 por perna');
  assertEquals(ajustar(leve, corpo('25-30')).reps, '25-30');
  assertEquals(ajustar(leve, corpo('até a falha')).reps, 'até a falha');
  const pesado = { avgLoadKg: 0, avgRpe: 9.5 };
  assertEquals(ajustar(pesado, corpo('8-12')).sets, 2);
  assertEquals(ajustar(pesado, corpo('8-12', 2)).sets, 2);
  assertEquals(ajustar(pesado, corpo('8-12')).loadKg, 0);
});

Deno.test('applyToLoad — só pesos da academia, e anda ao menos um', () => {
  assertEquals(applyToLoad(5, 5, 0.025), 6);
  assertEquals(applyToLoad(5, 5, -0.05), 4);
  assertEquals(applyToLoad(1, 1, -0.1), 1);
  assertEquals(applyToLoad(22, 22, 0.05), 22.5);
  assertEquals(applyToLoad(100, 100, 0.05), 105);
  assertEquals(applyToLoad(20, 20, -0.05), 19);
  // Média de séries com pesos diferentes, e plano antigo com peso quebrado.
  assertEquals(applyToLoad(40, 41.25, 0.05), 42.5);
  assertEquals(applyToLoad(10.5, 10.5, -0.05), 10);
});

Deno.test('progressão — peso leve só sobe quando ficou fácil', () => {
  const leve = { exercise: { loadKg: 5 } };
  // De 5 para 6 kg são 20% a mais.
  assertEquals(ajustar({ avgLoadKg: 5, avgRpe: 7 }, leve).loadKg, 5);
  assertEquals(ajustar({ avgLoadKg: 5, avgRpe: 6 }, leve).loadKg, 6);
  assertEquals(ajustar({ avgLoadKg: 5, avgReps: 12 }, leve).loadKg, 6);
  assertEquals(ajustar({ avgLoadKg: 14, avgRpe: 7 }, { exercise: { loadKg: 14 } }).loadKg, 15);
});

Deno.test('parseReps — formatos aceitos', () => {
  assertEquals(parseReps('8-10')?.max, 10);
  assertEquals(parseReps('12')?.min, 12);
  assertEquals(parseReps('30-45s')?.seconds, true);
  assertEquals(parseReps('10 por lado')?.seconds, false);
  assertEquals(parseReps('AMRAP'), null);
});

Deno.test('mentionsPain — reconhece relatos sem confundir palavras parecidas', () => {
  for (
    const texto of ['Senti dor no ombro', 'meu joelho DÓI', 'machuquei o punho', 'acho que é lesão']
  ) assertEquals(mentionsPain(texto), true, texto);
  for (const texto of ['Adorei o treino', 'suei como um condor', 'foi muito leve']) {
    assertEquals(mentionsPain(texto), false, texto);
  }
});
