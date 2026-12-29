import SwiftUI

/// Os últimos treinos: poucos à vista, o resto sob demanda.
struct RecentWorkoutsCard: View {
    let sessoes: [SessaoRecente]

    private static let visiveis = 3
    @State private var expandido = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("ÚLTIMOS TREINOS")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.textMuted)

            ForEach(expandido ? sessoes : Array(sessoes.prefix(Self.visiveis))) { sessao in
                linha(sessao)
            }

            if sessoes.count > Self.visiveis {
                Button(expandido ? "Ver menos" : "Ver mais") {
                    withAnimation(.smooth) { expandido.toggle() }
                }
                .font(Theme.Typography.label)
                .foregroundStyle(Theme.Colors.primaryText)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private func linha(_ sessao: SessaoRecente) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(spacing: 0) {
                Text(sessao.concluidaEm, format: .dateTime.day())
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.text)
                Text(sessao.concluidaEm, format: .dateTime.month(.abbreviated))
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: 56, height: 56)
            .background(Theme.Colors.surfaceElevated, in: RoundedRectangle(cornerRadius: Theme.Radius.md))

            VStack(alignment: .leading, spacing: 2) {
                Text(sessao.foco)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.text)
                Text(detalhe(sessao))
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Ex.: "50 min, 1.890 kg".
    private func detalhe(_ sessao: SessaoRecente) -> String {
        let minutos = String(localized: "\(max(1, Int(sessao.duracao / 60))) min")
        return sessao.volumeKg > 0 ? "\(minutos), \(sessao.volumeKg.volumeDisplay)" : minutos
    }
}

#Preview {
    ScrollView {
        RecentWorkoutsCard(
            sessoes: ResumoProgresso(plano: .exemplo, sessoes: SessaoTreino.exemploHistorico()).recentes
        )
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
