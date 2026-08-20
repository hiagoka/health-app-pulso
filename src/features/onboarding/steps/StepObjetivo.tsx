import { StyleSheet, Text, View } from 'react-native';

import { SelectableChip } from '@/components/SelectableChip';
import type { Objetivo } from '@/domain/onboarding';
import { OBJETIVO_OPTIONS } from '@/features/onboarding/options';
import { colors, spacing, typography } from '@/theme';

interface StepObjetivoProps {
  value: Objetivo | null;
  onChange: (value: Objetivo) => void;
}

export function StepObjetivo({ value, onChange }: StepObjetivoProps) {
  return (
    <View>
      <Text style={styles.title}>Qual é o seu objetivo?</Text>
      <Text style={styles.subtitle}>Isso guia o tipo de treino que vamos montar pra você.</Text>
      <View style={styles.options}>
        {OBJETIVO_OPTIONS.map((option) => (
          <SelectableChip
            key={option.value}
            label={option.label}
            selected={value === option.value}
            onPress={() => onChange(option.value)}
          />
        ))}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  title: { ...typography.title, color: colors.text, marginBottom: spacing.xs },
  subtitle: { ...typography.subtitle, color: colors.textMuted, marginBottom: spacing.lg },
  options: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: spacing.sm,
  },
});
