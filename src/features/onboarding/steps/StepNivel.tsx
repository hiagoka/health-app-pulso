import { StyleSheet, Text, View } from 'react-native';

import { SelectableChip } from '@/components/SelectableChip';
import type { Nivel } from '@/domain/onboarding';
import { NIVEL_OPTIONS } from '@/features/onboarding/options';
import { colors, spacing, typography } from '@/theme';

interface StepNivelProps {
  value: Nivel | null;
  onChange: (value: Nivel) => void;
}

export function StepNivel({ value, onChange }: StepNivelProps) {
  return (
    <View>
      <Text style={styles.title}>Qual é o seu nível?</Text>
      <Text style={styles.subtitle}>Seja honesto — isso ajusta a intensidade do plano.</Text>
      <View style={styles.options}>
        {NIVEL_OPTIONS.map((option) => (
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
