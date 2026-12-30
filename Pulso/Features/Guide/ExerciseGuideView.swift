import SwiftUI

/// Como fazer o exercício, em formato de stories: uma dica por tela. Toque no
/// lado direito para avançar, no esquerdo para voltar, e segure para pausar.
struct ExerciseGuideView: View {
    let nome: String
    let guia: GuiaExercicio

    @State private var indice: Int
    @State private var relogio = GuideClock(agora: .now)
    @State private var toqueComecou: Date?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    /// Segurar mais que isto é pausar, e não tocar.
    private static let toqueMaximo: TimeInterval = 0.3

    init(nome: String, guia: GuiaExercicio, indice: Int = 0) {
        self.nome = nome
        self.guia = guia
        _indice = State(initialValue: indice)
    }

    private var dica: DicaGuia { guia.dicas[indice] }
    private var ultima: Bool { indice == guia.dicas.count - 1 }
    /// Sem animação, ou ouvindo a tela, cada um avança no seu tempo.
    private var avancaSozinho: Bool { !reduceMotion && !voiceOver }

    var body: some View {
        TimelineView(.animation(paused: relogio.pausado || reduceMotion)) { linha in
            let tempo = relogio.decorrido(em: linha.date)
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                barras(tempo)
                cabecalho
                conteudo(tempo)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.sm)
        }
        .background(Theme.Colors.background)
        .sensoryFeedback(.selection, trigger: indice)
        .task(id: Espera(indice: indice, relogio: relogio)) { await esperarFim() }
    }

    private func barras(_ tempo: TimeInterval) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(guia.dicas.indices, id: \.self) { i in
                let cheia = i < indice || (i == indice && !avancaSozinho)
                Capsule()
                    .fill(Theme.Colors.surfaceElevated)
                    .overlay(alignment: .leading) {
                        GeometryReader { area in
                            Capsule()
                                .fill(Theme.Colors.primary)
                                .frame(width: area.size.width
                                    * (cheia ? 1 : i == indice ? min(tempo / DicaGuia.duracao, 1) : 0))
                        }
                    }
                    .frame(height: 4)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Dica \(indice + 1) de \(guia.dicas.count)")
    }

    private var cabecalho: some View {
        HStack {
            Text(nome)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textMuted)
            Spacer(minLength: Theme.Spacing.sm)
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .background(Theme.Colors.surface, in: Circle())
                    .foregroundStyle(Theme.Colors.text)
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Fechar")
        }
    }

    private func conteudo(_ tempo: TimeInterval) -> some View {
        let fracao = reduceMotion ? 1 : dica.fracao(em: tempo)
        return VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text(dica.titulo)
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.text)
                    .accessibilityAddTraits(.isHeader)
                Text(dica.detalhe)
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .fixedSize(horizontal: false, vertical: true)

            GuideFigure(pose: dica.de.entre(dica.para, fracao), vista: dica.vista, destaque: dica.destaque)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .topLeading) {
                    if dica.tipo == .correcao { selo(certo: fracao > 0.5) }
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .overlay {
            GeometryReader { area in
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(toque(largura: area.size.width))
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAdjustableAction { direcao in
            switch direcao {
            case .increment: if !ultima { ir(para: indice + 1) }
            case .decrement: ir(para: indice - 1)
            @unknown default: break
            }
        }
    }

    private func selo(certo: Bool) -> some View {
        Label(certo ? "Assim" : "Assim não", systemImage: certo ? "checkmark" : "xmark")
            .font(Theme.Typography.label)
            .foregroundStyle(certo ? Theme.Colors.success : Theme.Colors.danger)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Theme.Colors.surface, in: Capsule())
            .accessibilityHidden(true)
    }

    private func toque(largura: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard toqueComecou == nil else { return }
                toqueComecou = .now
                relogio.pausar(em: .now)
            }
            .onEnded { gesto in
                let duracao = toqueComecou.map { Date.now.timeIntervalSince($0) } ?? 0
                toqueComecou = nil
                relogio.continuar(em: .now)
                if gesto.translation.height > 100 {
                    dismiss()
                } else if duracao < Self.toqueMaximo {
                    if gesto.location.x < largura / 3 { ir(para: indice - 1) } else { avancar() }
                }
            }
    }

    private func avancar() {
        if ultima { dismiss() } else { ir(para: indice + 1) }
    }

    private func ir(para novo: Int) {
        indice = max(0, novo)
        relogio = GuideClock(agora: .now)
    }

    private struct Espera: Equatable {
        var indice: Int
        var relogio: GuideClock
    }

    /// Na última dica, a animação continua até a pessoa fechar.
    private func esperarFim() async {
        guard avancaSozinho, !relogio.pausado, !ultima else { return }
        try? await Task.sleep(for: .seconds(max(0, DicaGuia.duracao - relogio.decorrido(em: .now))))
        guard !Task.isCancelled else { return }
        ir(para: indice + 1)
    }
}

#Preview {
    ExerciseGuideView(nome: "Agachamento livre com barra", guia: .agachamento)
}
