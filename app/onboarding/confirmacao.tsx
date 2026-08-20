import { useRouter } from 'expo-router';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { PrimaryButton } from '@/components/PrimaryButton';
import {
  DIAS_OPTIONS,
  EQUIPAMENTO_OPTIONS,
  NIVEL_OPTIONS,
  OBJETIVO_OPTIONS,
  labelFor,
} from '@/features/onboarding/options';
import { useOnboardingStore } from '@/state/onboardingStore';
import { colors, radius, spacing, typography } from '@/theme';

export default function ConfirmacaoScreen() {
  const router = useRouter();
  const objetivo = useOnboardingStore((s) => s.objetivo);
  const nivel = useOnboardingStore((s) => s.nivel);
  const diasDisponiveis = useOnboardingStore((s) => s.diasDisponiveis);
  const equipamento = useOnboardingStore((s) => s.equipamento);
  const reset = useOnboardingStore((s) => s.reset);

  function handleRecomecar() {
    reset();
    router.replace('/');
  }

  return (
    <SafeAreaView style={styles.container} edges={['top', 'bottom']}>
      <ScrollView contentContainerStyle={styles.content}>
        <Text style={styles.title}>Tudo pronto!</Text>
        <Text style={styles.subtitle}>Plano será gerado aqui.</Text>

        <View style={styles.summary}>
          <SummaryRow
            label="Objetivo"
            value={objetivo ? labelFor(OBJETIVO_OPTIONS, objetivo) : '-'}
          />
          <SummaryRow label="Nível" value={nivel ? labelFor(NIVEL_OPTIONS, nivel) : '-'} />
          <SummaryRow
            label="Dias por semana"
            value={
              diasDisponiveis != null && DIAS_OPTIONS.includes(diasDisponiveis)
                ? String(diasDisponiveis)
                : '-'
            }
          />
          <SummaryRow
            label="Equipamento"
            value={
              equipamento.length > 0
                ? equipamento.map((e) => labelFor(EQUIPAMENTO_OPTIONS, e)).join(', ')
                : '-'
            }
          />
        </View>
      </ScrollView>

      <View style={styles.footer}>
        <PrimaryButton label="Recomeçar" variant="secondary" onPress={handleRecomecar} />
      </View>
    </SafeAreaView>
  );
}

function SummaryRow({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.row}>
      <Text style={styles.rowLabel}>{label}</Text>
      <Text style={styles.rowValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    padding: spacing.lg,
    gap: spacing.lg,
  },
  title: { ...typography.title, color: colors.text },
  subtitle: { ...typography.subtitle, color: colors.textMuted },
  summary: {
    backgroundColor: colors.surface,
    borderRadius: radius.lg,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.md,
    gap: spacing.md,
  },
  row: {
    gap: spacing.xs,
  },
  rowLabel: {
    ...typography.caption,
    color: colors.textMuted,
  },
  rowValue: {
    ...typography.body,
    color: colors.text,
  },
  footer: {
    padding: spacing.lg,
  },
});
