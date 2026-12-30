import SwiftUI

/// A semana inteira, um dia por linha. Tocar em um dia escolhe o que fazer nele;
/// a mudança vale só para esta semana.
struct WeekAgendaCard: View {
    let agenda: AgendaSemana
    let onMudar: (AgendaSemana.Mudanca) -> Void
    let onVer: (Treino) -> Void
    let onRepetir: (Treino) -> Void

    private struct Linha: Identifiable {
        let data: Date
        var treino: Treino?
        var feito = false
        var id: String { "\(data.timeIntervalSince1970)-\(feito ? treino?.diaIndex ?? 0 : 0)" }
    }

    /// Dos dias que passaram, só os treinados.
    private var linhas: [Linha] {
        agenda.dias.flatMap { data in
            let feitos = agenda.feitos(em: data).map { Linha(data: data, treino: $0, feito: true) }
            let porFazer = agenda.treino(em: data)
            guard porFazer != nil || (feitos.isEmpty && data >= agenda.hoje) else { return feitos }
            return feitos + [Linha(data: data, treino: porFazer)]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            VStack(alignment: .leading, spacing: 2) {
                Text("ESTA SEMANA")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                    .accessibilityAddTraits(.isHeader)
                if agenda.proximo != nil {
                    Text("Toque em um dia para mudar.")
                        .font(Theme.Typography.subheadline)
                }
            }
            .foregroundStyle(Theme.Colors.textMuted)

            VStack(spacing: 0) {
                ForEach(Array(linhas.enumerated()), id: \.element.id) { indice, linha in
                    if indice > 0 {
                        Rectangle()
                            .fill(Theme.Colors.border)
                            .frame(height: 1)
                            .padding(.horizontal, Theme.Spacing.md)
                    }
                    Menu { opcoes(linha) } label: { rotulo(linha) }
                        .buttonStyle(PressableButtonStyle())
                }
            }
            .cardBackground()

            if !agenda.semDia.isEmpty {
                Text("Sem dia nesta semana: \(agenda.semDia.map(\.foco).listaDisplay).")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
        }
    }

    private func rotulo(_ linha: Linha) -> some View {
        let hoje = linha.data == agenda.hoje
        return HStack(spacing: Theme.Spacing.md) {
            Text(hoje ? String(localized: "Hoje") : agenda.diaSemana(linha.data).curto)
                .font(Theme.Typography.label)
                .foregroundStyle(hoje ? Theme.Colors.primaryText : Theme.Colors.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 44, alignment: .leading)
            Text(linha.treino?.foco ?? String(localized: "Descanso"))
                .font(Theme.Typography.body)
                .foregroundStyle(linha.treino == nil ? Theme.Colors.textMuted : Theme.Colors.text)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: linha.feito ? "checkmark" : "chevron.up.chevron.down")
                .font(.system(size: linha.feito ? 16 : 13, weight: linha.feito ? .heavy : .semibold))
                .foregroundStyle(linha.feito ? Theme.Colors.success : Theme.Colors.textMuted)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hoje ? String(localized: "Hoje") : agenda.diaSemana(linha.data).nome)
        .accessibilityValue([linha.treino?.foco ?? String(localized: "Descanso"), linha.feito ? String(localized: "feito") : nil]
            .compactMap(\.self).joined(separator: ", "))
    }

    @ViewBuilder
    private func opcoes(_ linha: Linha) -> some View {
        if linha.feito || (linha.treino != nil && linha.treino == agenda.emAndamento) {
            if let treino = linha.treino {
                Button("Ver exercícios", systemImage: "list.bullet") { onVer(treino) }
                if linha.feito { Button("Treinar de novo", systemImage: "play.fill") { onRepetir(treino) } }
            }
        } else {
            Section("O que fazer: \(agenda.nomeDisplay(linha.data).lowercased())") {
                ForEach(agenda.faltam.filter { $0 != agenda.emAndamento }) { treino in
                    Button {
                        if treino != linha.treino { onMudar(agenda.colocar(treino, em: linha.data)) }
                    } label: {
                        Text(treino.foco)
                        if treino == linha.treino {
                            Image(systemName: "checkmark")
                        } else {
                            Text(agenda.data(de: treino).map(agenda.nomeDisplay) ?? String(localized: "Sem dia"))
                        }
                    }
                }
                Button {
                    if linha.treino != nil { onMudar(agenda.descansar(em: linha.data)) }
                } label: {
                    Text("Descanso")
                    if linha.treino == nil { Image(systemName: "checkmark") }
                }
            }
            if let treino = linha.treino {
                Button("Ver exercícios", systemImage: "list.bullet") { onVer(treino) }
            }
        }
    }
}

#Preview {
    WeekAgendaCard(agenda: .exemplo(), onMudar: { _ in }, onVer: { _ in }, onRepetir: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
