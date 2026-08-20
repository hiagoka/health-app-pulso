import { useOnboardingStore } from './onboardingStore';

describe('useOnboardingStore', () => {
  beforeEach(() => {
    useOnboardingStore.getState().reset();
  });

  it('começa com estado vazio', () => {
    const state = useOnboardingStore.getState();
    expect(state.objetivo).toBeNull();
    expect(state.nivel).toBeNull();
    expect(state.diasDisponiveis).toBeNull();
    expect(state.equipamento).toEqual([]);
  });

  it('define objetivo, nível e dias disponíveis', () => {
    const { setObjetivo, setNivel, setDiasDisponiveis } = useOnboardingStore.getState();
    setObjetivo('forca');
    setNivel('avancado');
    setDiasDisponiveis(6);

    const state = useOnboardingStore.getState();
    expect(state.objetivo).toBe('forca');
    expect(state.nivel).toBe('avancado');
    expect(state.diasDisponiveis).toBe(6);
  });

  it('adiciona equipamento ao alternar', () => {
    useOnboardingStore.getState().toggleEquipamento('halteres');
    expect(useOnboardingStore.getState().equipamento).toEqual(['halteres']);
  });

  it('remove equipamento já selecionado ao alternar novamente', () => {
    const { toggleEquipamento } = useOnboardingStore.getState();
    toggleEquipamento('halteres');
    toggleEquipamento('kettlebell');
    toggleEquipamento('halteres');

    expect(useOnboardingStore.getState().equipamento).toEqual(['kettlebell']);
  });

  it('reset limpa todo o estado preenchido', () => {
    const { setObjetivo, setNivel, setDiasDisponiveis, toggleEquipamento, reset } =
      useOnboardingStore.getState();
    setObjetivo('saude_geral');
    setNivel('iniciante');
    setDiasDisponiveis(2);
    toggleEquipamento('elasticos');

    reset();

    const state = useOnboardingStore.getState();
    expect(state.objetivo).toBeNull();
    expect(state.nivel).toBeNull();
    expect(state.diasDisponiveis).toBeNull();
    expect(state.equipamento).toEqual([]);
  });
});
