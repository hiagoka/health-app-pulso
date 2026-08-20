import { StyleSheet, Text, View } from 'react-native';

import { SelectableChip } from '@/components/SelectableChip';
import { DIAS_OPTIONS } from '@/features/onboarding/options';
import { colors, spacing, typography } from '@/theme';

interface StepDiasProps {
  value: number | null;
  onChange: (value: number) => void;
}

export function StepDias({ value, onChange }: StepDiasProps) {
  return (
    <View>
      <Text style={styles.title}>Quantos dias por semana?</Text>
      <Text style={styles.subtitle}>Quantos dias você consegue treinar de forma consistente.</Text>
      <View style={styles.options}>
        {DIAS_OPTIONS.map((dias) => (
          <SelectableChip
            key={dias}
            label={String(dias)}
            selected={value === dias}
            onPress={() => onChange(dias)}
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
