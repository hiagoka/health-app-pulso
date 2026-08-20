import { StyleSheet, Text, View } from 'react-native';

import { SelectableChip } from '@/components/SelectableChip';
import type { Equipamento } from '@/domain/onboarding';
import { EQUIPAMENTO_OPTIONS } from '@/features/onboarding/options';
import { colors, spacing, typography } from '@/theme';

interface StepEquipamentoProps {
  value: Equipamento[];
  onToggle: (value: Equipamento) => void;
}

export function StepEquipamento({ value, onToggle }: StepEquipamentoProps) {
  return (
    <View>
      <Text style={styles.title}>Quais equipamentos você tem?</Text>
      <Text style={styles.subtitle}>Selecione todos que estiverem disponíveis.</Text>
      <View style={styles.options}>
        {EQUIPAMENTO_OPTIONS.map((option) => (
          <SelectableChip
            key={option.value}
            label={option.label}
            selected={value.includes(option.value)}
            onPress={() => onToggle(option.value)}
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
