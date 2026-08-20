import { useRouter } from 'expo-router';
import { useState } from 'react';
import { KeyboardAvoidingView, Platform, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { PrimaryButton } from '@/components/PrimaryButton';
import { StepProgress } from '@/components/StepProgress';
import { OnboardingSchema, validateOnboardingStep } from '@/domain/onboarding';
import { StepDias } from '@/features/onboarding/steps/StepDias';
import { StepEquipamento } from '@/features/onboarding/steps/StepEquipamento';
import { StepNivel } from '@/features/onboarding/steps/StepNivel';
import { StepObjetivo } from '@/features/onboarding/steps/StepObjetivo';
import { useOnboardingStore } from '@/state/onboardingStore';
import { colors, spacing, typography } from '@/theme';

const TOTAL_STEPS = 4;

export function OnboardingWizard() {
  const router = useRouter();
  const [stepIndex, setStepIndex] = useState(0);
  const [error, setError] = useState<string | null>(null);

  const objetivo = useOnboardingStore((s) => s.objetivo);
  const nivel = useOnboardingStore((s) => s.nivel);
  const diasDisponiveis = useOnboardingStore((s) => s.diasDisponiveis);
  const equipamento = useOnboardingStore((s) => s.equipamento);
  const setObjetivo = useOnboardingStore((s) => s.setObjetivo);
  const setNivel = useOnboardingStore((s) => s.setNivel);
  const setDiasDisponiveis = useOnboardingStore((s) => s.setDiasDisponiveis);
  const toggleEquipamento = useOnboardingStore((s) => s.toggleEquipamento);

  function currentStepValue() {
    switch (stepIndex) {
      case 0:
        return objetivo;
      case 1:
        return nivel;
      case 2:
        return diasDisponiveis;
      case 3:
        return equipamento;
      default:
        return null;
    }
  }

  function currentStepKey() {
    return (['objetivo', 'nivel', 'diasDisponiveis', 'equipamento'] as const)[stepIndex];
  }

  function handleNext() {
    const result = validateOnboardingStep(currentStepKey(), currentStepValue());
    if (!result.success) {
      setError(result.error);
      return;
    }
    setError(null);

    if (stepIndex < TOTAL_STEPS - 1) {
      setStepIndex(stepIndex + 1);
      return;
    }

    const parsed = OnboardingSchema.safeParse({
      objetivo,
      nivel,
      diasDisponiveis,
      equipamento,
    });
    if (!parsed.success) {
      setError(parsed.error.issues[0]?.message ?? 'Preencha todos os campos');
      return;
    }

    router.push('/onboarding/confirmacao');
  }

  function handleBack() {
    setError(null);
    if (stepIndex === 0) {
      router.back();
      return;
    }
    setStepIndex(stepIndex - 1);
  }

  return (
    <SafeAreaView style={styles.container} edges={['top', 'bottom']}>
      <KeyboardAvoidingView
        style={styles.flex}
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      >
        <View style={styles.content}>
          <StepProgress total={TOTAL_STEPS} current={stepIndex} />

          <View style={styles.stepContainer}>
            {stepIndex === 0 && <StepObjetivo value={objetivo} onChange={setObjetivo} />}
            {stepIndex === 1 && <StepNivel value={nivel} onChange={setNivel} />}
            {stepIndex === 2 && (
              <StepDias value={diasDisponiveis} onChange={setDiasDisponiveis} />
            )}
            {stepIndex === 3 && (
              <StepEquipamento value={equipamento} onToggle={toggleEquipamento} />
            )}
          </View>

          {error && <Text style={styles.error}>{error}</Text>}
        </View>

        <View style={styles.footer}>
          <View style={styles.flex}>
            <PrimaryButton label="Voltar" variant="secondary" onPress={handleBack} />
          </View>
          <View style={styles.spacer} />
          <View style={styles.flex}>
            <PrimaryButton
              label={stepIndex === TOTAL_STEPS - 1 ? 'Concluir' : 'Avançar'}
              onPress={handleNext}
            />
          </View>
        </View>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  flex: {
    flex: 1,
  },
  content: {
    flex: 1,
    padding: spacing.lg,
    gap: spacing.lg,
  },
  stepContainer: {
    flex: 1,
  },
  error: {
    ...typography.caption,
    color: colors.danger,
  },
  footer: {
    flexDirection: 'row',
    padding: spacing.lg,
  },
  spacer: {
    width: spacing.md,
  },
});
