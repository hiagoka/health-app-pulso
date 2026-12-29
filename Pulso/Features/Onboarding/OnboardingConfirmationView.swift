import SwiftUI

struct OnboardingConfirmationView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    Text("Confira suas respostas")
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Colors.text)

                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        summaryRow("Objetivo", viewModel.draft.objetivo?.displayName)
                        summaryRow("Nível", viewModel.draft.nivel?.displayName)
                        summaryRow(
                            "Dias por semana",
                            viewModel.draft.diasDisponiveis.map(OnboardingDraft.diasDisplayName)
                        )
                        summaryRow(
                            "Equipamento",
                            viewModel.draft.equipamento.map(\.displayName).joined(separator: ", ")
                        )
                        summaryRow("Peso", OnboardingDraft.pesoDisplayName(viewModel.draft.pesoKg))
                        summaryRow("Dor ou lesão", OnboardingDraft.dorDisplayName(viewModel.draft.dor))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.Spacing.md)
                    .cardBackground(radius: Theme.Radius.lg)
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.lg)
                            .stroke(Theme.Colors.border, lineWidth: 1)
                    }
                }
                // Margem dentro da rolagem, para a sombra dos cartões caber.
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.lg)
            }
            .padding(.horizontal, -Theme.Spacing.lg)

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            PrimaryButton(title: "Confirmar") {
                Task { await viewModel.confirm() }
            }
            .disabled(viewModel.isSaving)
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func summaryRow(_ label: LocalizedStringKey, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(label)
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .textCase(.uppercase)
                .foregroundStyle(Theme.Colors.textMuted)
            Text(value ?? "-")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.text)
        }
    }
}

#Preview {
    let viewModel = OnboardingViewModel(repository: MockOnboardingRepository())
    viewModel.selectObjetivo(.ganhoMassa)
    viewModel.selectNivel(.intermediario)
    viewModel.selectDias(4)
    viewModel.toggleEquipamento(.halteres)
    viewModel.toggleEquipamento(.barraAnilhas)
    return NavigationStack { OnboardingConfirmationView(viewModel: viewModel) }
}
