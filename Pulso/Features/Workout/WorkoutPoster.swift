import SwiftUI

/// O treino como pôster, para guardar e postar. O mesmo desenho ocupa a tela
/// de resumo e vira a imagem compartilhada.
struct WorkoutPoster: View {
    let foco: String
    let data: Date
    let resultado: ResultadoTreino
    /// Identifica o treino, para o eletro ser só dele.
    let semente: String
    var recorde: (nome: String, cargaKg: Double)?
    /// 0 antes da animação de entrada, 1 com tudo desenhado.
    var progresso: Double = 1
    /// Assinatura do app, só na imagem compartilhada.
    var assinado = false

    private var temVolume: Bool { resultado.volumeKg > 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            topo
            Spacer(minLength: 0)
            batimento
            Spacer(minLength: 0)
            numero
            rodape
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    /// A cor é o prêmio: dourado com recorde, rosa com o treino fechado, verde
    /// quando ficou algo para a próxima.
    static func cor(_ resultado: ResultadoTreino) -> Color {
        if !resultado.recordes.isEmpty { return Theme.Colors.energyFill }
        return resultado.completo ? Theme.Colors.primary : Theme.Colors.successFill
    }

    /// O texto do pôster é sempre em português, então a data também.
    private var dataDisplay: String {
        data.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_BR")))
            .replacingOccurrences(of: ".", with: "")
    }

    private var topo: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("\(foco) · \(dataDisplay)")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .textCase(.uppercase)
                .fixedSize(horizontal: false, vertical: true)
            Text(WorkoutVoice.conclusao(fracaoFeita: resultado.fracaoFeita, recordes: resultado.recordes.count))
                .font(Theme.Typography.largeTitle)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let recorde {
                Label("\(recorde.nome), \(recorde.cargaKg.formatted()) kg", systemImage: "trophy.fill")
                    .font(Theme.Typography.label)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var batimento: some View {
        WorkoutHeartbeat(
            desenho: HeartbeatPattern(intensidades: resultado.intensidades, semente: semente),
            progresso: progresso
        )
            .frame(minHeight: 90, maxHeight: 190)
            // Fica com a altura que puder antes dos espaços em volta.
            .layoutPriority(1)
            // De borda a borda, como se continuasse fora do pôster.
            .padding(.horizontal, -Theme.Spacing.lg)
    }

    private var numero: some View {
        let valor = temVolume ? resultado.volumeKg : Double(resultado.minutos)
        let mostrado = progresso > 0 ? valor : 0
        return VStack(alignment: .leading, spacing: 0) {
            Text(mostrado.formatted(.number.precision(.fractionLength(0))))
                .font(Theme.Typography.poster)
                .monospacedDigit()
                .contentTransition(.numericText(value: mostrado))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                // Encolhe só se faltar largura; na altura, quem cede é a linha.
                .fixedSize(horizontal: false, vertical: true)
            Text(temVolume ? "kg levantados" : "minutos de treino")
                .font(Theme.Typography.body)
                .fixedSize(horizontal: false, vertical: true)
            if let comparacao = WorkoutVoice.comparacao(volumeKg: resultado.volumeKg) {
                Text(comparacao)
                    .font(Theme.Typography.title3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Theme.Spacing.sm)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var rodape: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(numeros.joined(separator: " · "))
                .font(Theme.Typography.label)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Theme.Spacing.sm)
            if assinado {
                Text(verbatim: "PULSO")
                    .font(Theme.Typography.title3)
            }
        }
    }

    private var numeros: [String] {
        let series = resultado.completo
            ? (resultado.seriesFeitas == 1 ? String(localized: "1 série") : String(localized: "\(resultado.seriesFeitas) séries"))
            : String(localized: "\(resultado.seriesFeitas) de \(resultado.seriesPlanejadas) séries")
        return temVolume ? [String(localized: "\(resultado.minutos) min"), series] : [series]
    }
}

extension WorkoutPoster {
    /// Imagem de 1080 × 1920, o formato dos stories.
    @MainActor
    func imagem() -> UIImage? {
        var poster = self
        poster.progresso = 1
        poster.assinado = true
        let renderer = ImageRenderer(
            content: poster
                // O Instagram cobre as pontas com os controles dele.
                .padding(.vertical, 60)
                .frame(width: 360, height: 640)
                .background(Self.cor(resultado))
                .environment(\.dynamicTypeSize, .large)
        )
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

#Preview("Recorde") {
    WorkoutPoster(
        foco: "Peito e tríceps",
        data: .now,
        resultado: ResultadoTreino(treino: .exemplo, sessao: .exemploConcluida, historico: [.exemploAnterior]),
        semente: "exemplo",
        recorde: ("Supino reto", 42.5),
        assinado: true
    )
    .padding(.vertical, Theme.Spacing.xl)
    .background(Theme.Colors.energyFill)
}
