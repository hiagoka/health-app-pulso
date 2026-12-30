import SwiftUI

/// O treino de um dia da semana (ou o que está em andamento), com os números
/// dele e o que dá para fazer: começar, trocar por outro ou descansar.
struct DayWorkoutCard: View {
    /// Outro treino que pode vir para este dia, e onde ele está agora.
    struct Opcao: Identifiable {
        let treino: Treino
        let onde: String
        var id: Int { treino.id }
    }

    let treino: Treino
    /// Ex.: "HOJE · QUARTA".
    let quando: String
    let hoje: Bool
    let emAndamento: Bool
    var opcoes: [Opcao] = []
    let onComecar: () -> Void
    var onTrocar: (Treino) -> Void = { _ in }
    /// `nil` quando não há o que desmarcar.
    var onDescansar: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text(emAndamento ? String(localized: "EM ANDAMENTO") : quando)
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                Text(treino.foco)
                    .font(Theme.Typography.title)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ladoALado(espaco: Theme.Spacing.sm) {
                numero("\(treino.exercicios.count)", treino.exercicios.count == 1 ? "exercício" : "exercícios")
                numero("\(treino.totalSeries)", treino.totalSeries == 1 ? "série" : "séries")
                numero("~\(treino.minutosEstimados)", "minutos")
            }

            VStack(spacing: Theme.Spacing.xs) {
                PrimaryButton(
                    title: emAndamento ? "Continuar treino" : hoje ? "Começar treino" : "Fazer hoje",
                    variant: .onPrimary,
                    systemImage: "play.fill",
                    action: onComecar
                )
                if !emAndamento, !opcoes.isEmpty || onDescansar != nil {
                    ladoALado(espaco: 0) {
                        if !opcoes.isEmpty { trocar }
                        if let onDescansar {
                            Button(action: onDescansar) { rotulo("Descansar", "moon.zzz.fill") }
                                .buttonStyle(PressableButtonStyle())
                        }
                    }
                }
            }
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.primary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.primary)
    }

    private var trocar: some View {
        Menu {
            ForEach(opcoes) { opcao in
                Button { onTrocar(opcao.treino) } label: {
                    Text(opcao.treino.foco)
                    Text(opcao.onde)
                }
            }
        } label: {
            rotulo("Trocar treino", "arrow.left.arrow.right")
        }
    }

    private func rotulo(_ texto: LocalizedStringKey, _ icone: String) -> some View {
        Label(texto, systemImage: icone)
            .font(Theme.Typography.label)
            .foregroundStyle(Theme.Colors.onPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private func ladoALado(espaco: CGFloat, @ViewBuilder _ conteudo: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: espaco))
        return layout { conteudo() }
    }

    private func numero(_ valor: String, _ rotulo: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor)
                .font(Theme.Typography.title2)
            Text(rotulo)
                .font(Theme.Typography.subheadline)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Theme.Spacing.lg) {
            DayWorkoutCard(
                treino: .exemplo, quando: "HOJE · QUARTA", hoje: true, emAndamento: false,
                opcoes: [.init(treino: Plano.exemplo.treinos[1], onde: "Amanhã")], onComecar: {}, onDescansar: {}
            )
            DayWorkoutCard(treino: .exemplo, quando: "QUINTA", hoje: false, emAndamento: false, onComecar: {})
            DayWorkoutCard(treino: .exemplo, quando: "", hoje: true, emAndamento: true, onComecar: {})
        }
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
