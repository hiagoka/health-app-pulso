import SwiftUI

/// Visão da semana: o progresso, o próximo treino em destaque, os outros dias
/// numa lista só e o ajuste do plano com IA (premium), que abre ali mesmo.
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    var repetidos: [Int: MusculosRepetidos] = [:]
    var calendario: CalendarioSemana?
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onOrdenar: ([Treino]) -> Void = { _ in }
    var onMarcarDia: (DiaSemana) -> Void = { _ in }
    let ajuste: PlanAdjustmentViewModel
    var onPlano: (Plano) -> Void = { _ in }
    var onPerfil: () -> Void = {}

    /// Uma troca esperando a pessoa confirmar.
    @State private var troca: TrocaDeDia?

    private static let idAjuste = "ajuste"

    private var treinos: [Treino] { plano.semPausados.treinos.sorted { $0.diaIndex < $1.diaIndex } }
    private var proximo: Treino? { treinos.first { $0.diaIndex == semana.proximoDia } }
    /// O que falta vem antes do que já foi feito.
    private var outros: [Treino] {
        faltam.filter { $0.diaIndex != semana.proximoDia }
            + sequencia.filter { semana.diasConcluidos.contains($0) && $0 != semana.proximoDia }
                .compactMap { dia in treinos.first { $0.diaIndex == dia } }
    }
    private var faltam: [Treino] {
        semana.emOrdem(treinos.map(\.diaIndex).filter { !semana.diasConcluidos.contains($0) })
            .compactMap { dia in treinos.first { $0.diaIndex == dia } }
    }
    /// O treino em andamento não muda de lugar.
    private var ordenaveis: [Treino] { faltam.filter { $0.diaIndex != semana.diaEmAndamento } }
    /// O calendário, se há dias marcados. Sem eles, a tela mostra 1, 2, 3.
    private var marcado: CalendarioSemana? { calendario?.diasDeTreino.isEmpty == false ? calendario : nil }
    private var sequencia: [Int] {
        let dias = semana.sequencia(treinos.map(\.diaIndex))
        guard let feitos = marcado?.feitos else { return dias }
        // Com os dias à vista, os feitos vão na ordem em que aconteceram.
        return dias.filter { feitos[$0] != nil }.sorted { feitos[$0, default: .now] < feitos[$1, default: .now] }
            + dias.filter { feitos[$0] == nil }
    }
    private var datas: [Int: Date] {
        marcado?.datas(faltam.map(\.diaIndex), emAndamento: semana.diaEmAndamento) ?? [:]
    }
    private func numero(_ treino: Treino) -> Int { (sequencia.firstIndex(of: treino.diaIndex) ?? 0) + 1 }
    private var emAndamento: Treino? { treinos.first { $0.diaIndex == semana.diaEmAndamento } }

    var body: some View {
        ScrollViewReader { rolagem in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    header

                    if let proximo {
                        VStack(spacing: Theme.Spacing.sm) {
                            NextWorkoutCard(
                                treino: proximo,
                                quando: quando(proximo),
                                emAndamento: semana.diaEmAndamento == proximo.diaIndex
                            ) { onComecarTreino(proximo) }
                            WorkoutPreviewRow(exercicios: proximo.exercicios)
                                .id(proximo.diaIndex)
                        }
                        .entrance(1)
                    } else {
                        // Semana fechada é a hora de ajustar a próxima.
                        VStack(spacing: Theme.Spacing.sm) {
                            if ajusteFechado, !treinos.isEmpty { WeekCompleteCard(treinos: treinos.count) }
                            ajustar
                        }
                        .entrance(1)
                    }

                    if !outros.isEmpty {
                        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                            titulo(proximo == nil ? "TREINOS DA SEMANA" : "RESTO DA SEMANA")
                            dias
                        }
                        .entrance(2)
                    }

                    if !plano.pausados.isEmpty {
                        PausedExercisesRow(exercicios: plano.pausados, falhou: ajuste.falhouAoVoltar) {
                            Task { if let novo = await ajuste.voltarComPausados(plano) { onPlano(novo) } }
                        }
                        .entrance(3)
                    }

                    if proximo != nil {
                        ajustar
                            .entrance(3)
                    }
                }
                .padding(Theme.Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .animation(.smooth, value: ajuste.estado)
            .animation(.smooth, value: semana.ordem)
            .animation(.smooth, value: calendario?.diasDeTreino)
            // No meio da semana, o cartão abre no fim da tela: leva até ele.
            .onChange(of: ajuste.estado) { _, estado in
                guard estado != .fechado, proximo != nil else { return }
                withAnimation(.smooth) { rolagem.scrollTo(Self.idAjuste, anchor: .center) }
            }
        }
        .background(Theme.Colors.background)
        .alert("Tem certeza?", isPresented: Binding { troca != nil } set: { if !$0 { troca = nil } }, presenting: troca) { troca in
            Button("Mudar mesmo assim") { onOrdenar(troca.ordem) }
            Button("Voltar", role: .cancel) {}
        } message: { troca in
            Text(troca.conflitos.map(\.avisoDisplay).joined(separator: "\n\n")
                + "\n\n" + String(localized: "Em dias seguidos, o músculo descansa pouco e você pode render menos."))
        }
    }

    /// Os dois treinos trocam de dia, depois de avisar se isso criar um conflito.
    private func trocar(_ um: Treino, com outro: Treino) {
        var nova = ordenaveis
        guard let i = nova.firstIndex(of: um), let j = nova.firstIndex(of: outro) else { return }
        nova.swapAt(i, j)
        func conflitos(_ ordem: [Treino]) -> [ConflitoOrdem] {
            ConflitoOrdem.em(ordem, emAndamento: emAndamento, repetidos: repetidos, calendario: marcado)
        }
        // O que já estava assim ela já aceitou.
        let antes = conflitos(ordenaveis)
        let novos = conflitos(nova).filter { !antes.contains($0) }
        if novos.isEmpty { onOrdenar(nova) } else { troca = TrocaDeDia(ordem: nova, conflitos: novos) }
    }

    private func titulo(_ texto: LocalizedStringKey) -> some View {
        Text(texto)
            .font(Theme.Typography.caption)
            .tracking(Theme.Typography.captionTracking)
            .foregroundStyle(Theme.Colors.textMuted)
            .accessibilityAddTraits(.isHeader)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack {
                    Text("Sua semana")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(action: onPerfil) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Theme.Colors.text)
                            .frame(width: 44, height: 44)
                            .background(Theme.Colors.surface, in: Circle())
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel("Seu perfil")
                }
                Text(PlanVoice.semana(feitos: semana.diasConcluidos.count, total: treinos.count))
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            if !treinos.isEmpty, let calendario {
                WeekPulse(
                    calendario: calendario, emAndamento: semana.diaEmAndamento != nil,
                    faltam: ordenaveis, datas: datas, onMarcar: onMarcarDia, onTrocar: { trocar($0, com: $1) }
                )
            }
        }
    }

    // MARK: Dias da semana

    private static let semDia = "–"

    /// No cartão do próximo treino. Em andamento, é agora.
    private func quando(_ treino: Treino) -> String? {
        guard let calendario = marcado else { return String(localized: "DIA \(numero(treino))") }
        guard semana.diaEmAndamento == nil else { return nil }
        return datas[treino.diaIndex].map { calendario.nomeDisplay($0).uppercased() }
    }

    private func linha(_ treino: Treino, data: Date?) -> WorkoutDayRow {
        let concluido = semana.diasConcluidos.contains(treino.diaIndex)
        var selo = "\(numero(treino))", quando = String(localized: "Dia \(numero(treino))"), situacao: String?
        if let calendario = marcado {
            selo = data.map { calendario.diaSemana($0).curto } ?? Self.semDia
            quando = data.map { calendario.diaSemana($0).nome } ?? String(localized: "Sem dia")
            if concluido, let data { situacao = String(localized: "Feito · \(calendario.diaSemana(data).nome)") }
            if !concluido, data == nil { situacao = String(localized: "Sem dia marcado") }
        }
        return WorkoutDayRow(
            treino: treino, selo: selo, quando: quando, situacao: situacao, concluido: concluido
        ) { onComecarTreino(treino) }
    }

    private var dias: some View {
        VStack(spacing: 0) {
            ForEach(Array(outros.enumerated()), id: \.element.id) { indice, treino in
                if indice > 0 {
                    Rectangle()
                        .fill(Theme.Colors.border)
                        .frame(height: 1)
                        .padding(.horizontal, Theme.Spacing.md)
                }
                linha(treino, data: datas[treino.diaIndex])
            }
        }
        .cardBackground()
    }

    private var ajustar: some View {
        PlanAdjustmentCard(
            viewModel: ajuste, plano: plano, entitlementService: entitlementService, onPlano: onPlano
        )
        .id(Self.idAjuste)
    }

    /// Com o ajuste aberto, ele ocupa o lugar do cartão da semana completa.
    private var ajusteFechado: Bool { ajuste.estado == .fechado }
}

private struct TrocaDeDia {
    let ordem: [Treino]
    let conflitos: [ConflitoOrdem]
}

#Preview("Semana começando") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(plano: .exemplo, sessoes: []),
        calendario: CalendarioSemana(
            plano: .exemplo, semana: SemanaTreinos(plano: .exemplo, sessoes: []), sessoes: [],
            diasDeTreino: [.segunda, .quarta, .sexta]
        ),
        entitlementService: MockEntitlementService.free,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}

#Preview("Um dia feito") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2),
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}

#Preview("Semana completa") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: nil),
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}
