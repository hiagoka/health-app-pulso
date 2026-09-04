import type { OnboardingData } from '../../domain/onboarding';
import { createInMemoryTestDriver } from '../__fixtures__/testDriver';
import { runMigrations } from '../migrations';
import { createProfileRepository, type ProfileRepository } from './profileRepository';

function onboardingFixture(): OnboardingData {
  return {
    objetivo: 'condicionamento',
    nivel: 'iniciante',
    diasDisponiveis: 3,
    equipamento: ['nenhum', 'elasticos'],
  };
}

async function setUp(): Promise<ProfileRepository> {
  const driver = createInMemoryTestDriver();
  await runMigrations(driver);
  return createProfileRepository(driver);
}

describe('profileRepository', () => {
  it('get devolve null antes de qualquer save (linha única ainda não existe)', async () => {
    const repo = await setUp();
    await expect(repo.get()).resolves.toBeNull();
  });

  it('round trip: save seguido de get devolve os mesmos dados de onboarding', async () => {
    const repo = await setUp();
    const original = onboardingFixture();

    await repo.save(original);
    const reloaded = await repo.get();

    expect(reloaded).toEqual(original);
  });

  it('save é upsert: chamar de novo substitui a linha única em vez de duplicar', async () => {
    const repo = await setUp();
    await repo.save(onboardingFixture());
    await repo.save({ ...onboardingFixture(), diasDisponiveis: 5, equipamento: ['kettlebell'] });

    const reloaded = await repo.get();
    expect(reloaded).toEqual({
      objetivo: 'condicionamento',
      nivel: 'iniciante',
      diasDisponiveis: 5,
      equipamento: ['kettlebell'],
    });
  });
});
