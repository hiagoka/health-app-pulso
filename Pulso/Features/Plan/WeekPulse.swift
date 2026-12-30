import SwiftUI

/// A semana como linha de batimento, um dia em cada posição: uma batida nos dias
/// de treino e a linha reta no descanso. Tocar em um dia livre marca; tocar em um
/// que já tem treino abre os treinos que podem ir para ele.
struct WeekPulse: View {
    let calendario: CalendarioSemana
    /// Com um treino aberto, hoje tem batida mesmo sem estar marcado.
    var emAndamento = false
    /// Os treinos que faltam, na ordem em que serão feitos.
    var faltam: [Treino] = []
    /// O dia de cada treino (ver `CalendarioSemana.datas`).
    var datas: [Int: Date] = [:]
    /// Marca ou desmarca um dia, para todas as semanas.
    var onMarcar: (DiaSemana) -> Void = { _ in }
    /// Põe o segundo treino no dia do primeiro, e o primeiro no lugar dele.
    var onTrocar: (Treino, Treino) -> Void = { _, _ in }

    /// A dica some depois da primeira troca.
    @AppStorage("jaTrocouTreinoDeDia") private var jaTrocou = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progresso: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(spacing: 0) {
                ForEach(Array(calendario.dias.enumerated()), id: \.element) { indice, data in
                    batida(data, indice: indice)
                }
            }
            if let dica {
                Text(dica)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .transition(.opacity)
            }
        }
        .animation(.snappy, value: calendario)
        .sensoryFeedback(.selection, trigger: calendario.diasDeTreino)
        .sensoryFeedback(.success, trigger: calendario.feitos.count) { antes, depois in depois > antes }
        .onAppear { progresso = 1 }
    }

    private var dica: LocalizedStringKey? {
        if calendario.diasDeTreino.isEmpty { return "Toque nos dias em que você treina." }
        let podeTrocar = faltam.count > 1 && faltam.contains { datas[$0.diaIndex] != nil }
        return podeTrocar && !jaTrocou ? "Toque de novo em um dia para trocar o treino." : nil
    }

    private func treino(em data: Date) -> Treino? {
        faltam.first { treino in datas[treino.diaIndex].map { calendario.distancia($0, data) == 0 } ?? false }
    }

    private func batida(_ data: Date, indice: Int) -> some View {
        let dia = calendario.diaSemana(data)
        let marcado = calendario.diasDeTreino.contains(dia)
        let feito = calendario.treinou(em: data)
        let hoje = calendario.diasAte(data) == 0
        let bate = marcado || feito || (hoje && emAndamento)
        let treino = treino(em: data)
        // O toque fica por cima: trocar o botão pelo menu não recria o desenho,
        // e a batida continua animando.
        return VStack(spacing: Theme.Spacing.xs) {
            // Achatada, a batida vira a linha reta do descanso.
            PulseLine(beats: 1)
                .scale(x: 1, y: bate ? 1 : 0)
                .trim(from: 0, to: reduceMotion ? 1 : progresso)
                .stroke(
                    cor(data, bate: bate, feito: feito),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
                .animation(.linear(duration: 0.2).delay(0.15 + Double(indice) * 0.18), value: progresso)
                .frame(height: 36)
            Text(dia.curto)
                .font(Theme.Typography.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(marcado ? Theme.Colors.primaryText : Theme.Colors.textMuted)
            Image(systemName: feito ? "checkmark" : "circle.fill")
                .font(.system(size: feito ? 11 : 5, weight: .heavy))
                .foregroundStyle(feito ? Theme.Colors.success : Theme.Colors.text)
                .opacity(feito || hoje ? 1 : 0)
                .frame(height: 12)
        }
        .frame(maxWidth: .infinity, minHeight: 60)
        .accessibilityHidden(true)
        .overlay {
            Group {
                if let treino {
                    Menu { opcoes(para: treino, dia: dia) } label: { Color.clear.contentShape(Rectangle()) }
                        .accessibilityHint("Escolhe o treino deste dia")
                } else {
                    Button { onMarcar(dia) } label: { Color.clear.contentShape(Rectangle()) }
                        .accessibilityHint(marcado ? "Desmarca o dia" : "Marca como dia de treino")
                }
            }
            .accessibilityLabel(hoje ? String(localized: "\(dia.nome), hoje") : dia.nome)
            .accessibilityValue(situacao(treino, feito: feito, marcado: marcado))
            .accessibilityAddTraits(marcado ? .isSelected : [])
        }
    }

    private func situacao(_ treino: Treino?, feito: Bool, marcado: Bool) -> String {
        if feito { return String(localized: "Treino feito") }
        if let treino { return treino.foco }
        return marcado ? String(localized: "Dia de treino") : String(localized: "Descanso")
    }

    @ViewBuilder
    private func opcoes(para atual: Treino, dia: DiaSemana) -> some View {
        Section("Treino de \(dia.nome.lowercased())") {
            ForEach(faltam) { treino in
                Button {
                    guard treino != atual else { return }
                    jaTrocou = true
                    onTrocar(atual, treino)
                } label: {
                    Text(treino.foco)
                    if treino == atual {
                        Image(systemName: "checkmark")
                    } else {
                        Text(datas[treino.diaIndex].map { calendario.nomeDisplay($0) } ?? String(localized: "Sem dia marcado"))
                    }
                }
            }
        }
        if calendario.diasDeTreino.contains(dia) {
            Button("Não treino neste dia", systemImage: "moon.zzz") { onMarcar(dia) }
        }
    }

    /// O dia que passou sem treino fica apagado, sem cobrar.
    private func cor(_ data: Date, bate: Bool, feito: Bool) -> Color {
        if feito { return Theme.Colors.successFill }
        return bate && calendario.diasAte(data) >= 0 ? Theme.Colors.primary : Theme.Colors.borderStrong
    }
}

#Preview {
    @Previewable @State var dias: Set<DiaSemana> = []
    let semana = SemanaTreinos(plano: .exemplo, sessoes: [])
    let calendario = CalendarioSemana(plano: .exemplo, semana: semana, sessoes: [], diasDeTreino: dias)
    WeekPulse(
        calendario: calendario, faltam: Plano.exemplo.treinos, datas: calendario.datas([1, 2, 3], emAndamento: nil),
        onMarcar: { dias.formSymmetricDifference([$0]) }
    )
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
