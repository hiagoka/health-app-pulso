import { OnboardingSchema, validateOnboardingStep } from './onboarding';

describe('OnboardingSchema', () => {
  const validData = {
    objetivo: 'ganho_massa',
    nivel: 'intermediario',
    diasDisponiveis: 4,
    equipamento: ['halteres', 'barra_anilhas'],
  };

  it('aceita dados válidos', () => {
    const result = OnboardingSchema.safeParse(validData);
    expect(result.success).toBe(true);
  });

  it('rejeita objetivo inválido', () => {
    const result = OnboardingSchema.safeParse({ ...validData, objetivo: 'ficar_forte' });
    expect(result.success).toBe(false);
  });

  it('rejeita nível inválido', () => {
    const result = OnboardingSchema.safeParse({ ...validData, nivel: 'expert' });
    expect(result.success).toBe(false);
  });

  it('rejeita dias fora do intervalo 1-7', () => {
    expect(OnboardingSchema.safeParse({ ...validData, diasDisponiveis: 0 }).success).toBe(false);
    expect(OnboardingSchema.safeParse({ ...validData, diasDisponiveis: 8 }).success).toBe(false);
  });

  it('rejeita dias não inteiros', () => {
    const result = OnboardingSchema.safeParse({ ...validData, diasDisponiveis: 3.5 });
    expect(result.success).toBe(false);
  });

  it('rejeita equipamento vazio', () => {
    const result = OnboardingSchema.safeParse({ ...validData, equipamento: [] });
    expect(result.success).toBe(false);
  });

  it('rejeita equipamento com valor desconhecido', () => {
    const result = OnboardingSchema.safeParse({ ...validData, equipamento: ['esteira'] });
    expect(result.success).toBe(false);
  });

  it('rejeita campos faltando', () => {
    const { equipamento, ...rest } = validData;
    const result = OnboardingSchema.safeParse(rest);
    expect(result.success).toBe(false);
  });
});

describe('validateOnboardingStep', () => {
  it('valida objetivo correto', () => {
    expect(validateOnboardingStep('objetivo', 'perda_peso')).toEqual({ success: true });
  });

  it('retorna erro para objetivo nulo (etapa não preenchida)', () => {
    const result = validateOnboardingStep('objetivo', null);
    expect(result.success).toBe(false);
  });

  it('valida nível correto', () => {
    expect(validateOnboardingStep('nivel', 'avancado')).toEqual({ success: true });
  });

  it('valida dias disponíveis dentro do intervalo', () => {
    expect(validateOnboardingStep('diasDisponiveis', 5)).toEqual({ success: true });
  });

  it('retorna erro para dias disponíveis fora do intervalo', () => {
    const result = validateOnboardingStep('diasDisponiveis', 10);
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(result.error).toMatch(/7/);
    }
  });

  it('valida equipamento com ao menos um item', () => {
    expect(validateOnboardingStep('equipamento', ['nenhum'])).toEqual({ success: true });
  });

  it('retorna erro para equipamento vazio', () => {
    const result = validateOnboardingStep('equipamento', []);
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(result.error).toMatch(/equipamento/i);
    }
  });
});
