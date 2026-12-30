import SwiftUI

/// Os treinos que ainda não têm dia nesta semana, cada um com um menu para
/// escolher onde colocar.
struct UnscheduledWorkoutsCard: View {
    let treinos: [Treino]
    let diasVagos: [Date]
    let calendario: CalendarioSemana
    let onEscolher: (Treino, Date) -> Void
    let onComecar: (Treino) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(treinos.count == 1 ? "1 TREINO SEM DIA" : "\(treinos.count) TREINOS SEM DIA")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.textMuted)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(treinos.enumerated()), id: \.element.id) { indice, treino in
                    if indice > 0 {
                        Rectangle()
                            .fill(Theme.Colors.border)
                            .frame(height: 1)
                            .padding(.horizontal, Theme.Spacing.md)
                    }
                    linha(treino)
                }
            }
            .cardBackground()
        }
    }

    private func linha(_ treino: Treino) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Text(treino.foco)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            Menu {
                ForEach(diasVagos, id: \.self) { data in
                    Button(calendario.nomeDisplay(data)) { onEscolher(treino, data) }
                }
                Divider()
                Button("Começar agora", systemImage: "play.fill") { onComecar(treino) }
            } label: {
                HStack(spacing: Theme.Spacing.xs) {
                    Text("Escolher dia")
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                }
                .font(Theme.Typography.label)
                .foregroundStyle(Theme.Colors.primaryText)
                .padding(.horizontal, Theme.Spacing.sm)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Escolher dia para \(treino.foco)")
        }
        .padding(.leading, Theme.Spacing.md)
        .padding(.trailing, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.sm)
    }
}

#Preview {
    let organizacao = OrganizacaoSemana.exemplo
    UnscheduledWorkoutsCard(
        treinos: Plano.exemplo.treinos, diasVagos: organizacao.diasVagos, calendario: organizacao.calendario,
        onEscolher: { _, _ in }, onComecar: { _ in }
    )
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
