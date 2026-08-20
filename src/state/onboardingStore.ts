import { create } from 'zustand';

import type { Equipamento, Nivel, Objetivo } from '@/domain/onboarding';

interface OnboardingState {
  objetivo: Objetivo | null;
  nivel: Nivel | null;
  diasDisponiveis: number | null;
  equipamento: Equipamento[];
  setObjetivo: (objetivo: Objetivo) => void;
  setNivel: (nivel: Nivel) => void;
  setDiasDisponiveis: (dias: number) => void;
  toggleEquipamento: (item: Equipamento) => void;
  reset: () => void;
}

const initialState = {
  objetivo: null,
  nivel: null,
  diasDisponiveis: null,
  equipamento: [] as Equipamento[],
};

export const useOnboardingStore = create<OnboardingState>((set) => ({
  ...initialState,
  setObjetivo: (objetivo) => set({ objetivo }),
  setNivel: (nivel) => set({ nivel }),
  setDiasDisponiveis: (diasDisponiveis) => set({ diasDisponiveis }),
  toggleEquipamento: (item) =>
    set((state) => ({
      equipamento: state.equipamento.includes(item)
        ? state.equipamento.filter((e) => e !== item)
        : [...state.equipamento, item],
    })),
  reset: () => set(initialState),
}));
