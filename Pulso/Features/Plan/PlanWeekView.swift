import SwiftUI

/// Visão da semana: o progresso, o próximo treino em destaque, os outros dias
/// numa lista só e o ajuste do plano com IA (premium), que abre ali mesmo.
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    var repetidos: [Int: MusculosRepetidos] = [:]
    /// `nil` até a pessoa escolher os dias em que treina.
    var calendario: CalendarioSemana?
    var diasDeTreino: Set<DiaSemana> = []
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onOrdenar: ([Treino]) -> Void = { _ in }
    var onEscolherDias: (Set<DiaSemana>) -> Void = { _ in }
    let ajuste: PlanAdjustmentViewModel
    var onPlano: (Plano) -> Void = { _ in }
    var onPerfil: () -> Void = {}

    /// A ordem que está sendo montada. `nil` fora da edição.
    @State private var novaOrdem: [Treino]?
    @State private var conflitos: [ConflitoOrdem] = []
    @State private var confirmando = false
    @State private var escolhendoDias = false

    private static let idAjuste = "ajuste"
    private static let idDias = "dias"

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
    /// `Binding($novaOrdem)` derrubaria o app: a lista ainda lê o valor enquanto
    /// some da tela, já com `nil`.
    private var ordemEditada: Binding<[Treino]> {
        Binding { novaOrdem ?? [] } set: { if novaOrdem != nil { novaOrdem = $0 } }
    }
    /// O treino em andamento não muda de lugar.
    private var ordenaveis: [Treino] { faltam.filter { $0.diaIndex != semana.diaEmAndamento } }
    private var sequencia: [Int] {
        let dias = semana.sequencia(treinos.map(\.diaIndex))
        guard let feitos = calendario?.feitos else { return dias }
        // Com os dias à vista, os feitos vão na ordem em que aconteceram.
        return dias.filter { feitos[$0] != nil }.sorted { feitos[$0, default: .now] < feitos[$1, default: .now] }
            + dias.filter { feitos[$0] == nil }
    }
    private var datas: [Int: Date] {
        calendario?.datas(faltam.map(\.diaIndex), emAndamento: semana.diaEmAndamento) ?? [:]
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
                            tituloDosDias
                            if novaOrdem != nil {
                                WeekOrderList(treinos: ordemEditada, marcaProximo: emAndamento == nil, quando: diaNaOrdemNova)
                                    .cardBackground()
                            } else {
                                dias
                            }
                        }
                        .id(Self.idDias)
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
            // Todos os treinos à vista na hora de arrastar.
            .onChange(of: novaOrdem == nil) { _, fechou in
                guard !fechou else { return }
                withAnimation(.smooth) { rolagem.scrollTo(Self.idDias, anchor: .center) }
            }
            // Um treino feito ou começado muda o que dá para ordenar.
            .onChange(of: semana) { novaOrdem = nil }
            // No meio da semana, o cartão abre no fim da tela: leva até ele.
            .onChange(of: ajuste.estado) { _, estado in
                guard estado != .fechado, proximo != nil else { return }
                withAnimation(.smooth) { rolagem.scrollTo(Self.idAjuste, anchor: .center) }
            }
        }
        .background(Theme.Colors.background)
        .alert("Tem certeza?", isPresented: $confirmando) {
            Button("Mudar mesmo assim") { salvarOrdem() }
            Button("Voltar", role: .cancel) {}
        } message: {
            Text(conflitos.map(\.avisoDisplay).joined(separator: "\n\n")
                + "\n\n" + String(localized: "Em dias seguidos, o músculo descansa pouco e você pode render menos."))
        }
    }

    private var tituloDosDias: some View {
        HStack(spacing: Theme.Spacing.md) {
            titulo(novaOrdem != nil ? "ARRASTE PARA ORDENAR" : proximo == nil ? "TREINOS DA SEMANA" : "RESTO DA SEMANA")
                .frame(maxWidth: .infinity, alignment: .leading)
            if novaOrdem != nil {
                botaoDeOrdem("Cancelar", cor: Theme.Colors.textMuted) { novaOrdem = nil }
                botaoDeOrdem("Pronto", cor: Theme.Colors.primaryText, acao: conferirOrdem)
            } else if ordenaveis.count > 1 {
                botaoDeOrdem("Mudar ordem", cor: Theme.Colors.primaryText) { novaOrdem = ordenaveis }
            }
        }
    }

    private func botaoDeOrdem(_ texto: LocalizedStringKey, cor: Color, acao: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy, acao) } label: {
            Text(texto)
                .font(Theme.Typography.label)
                .foregroundStyle(cor)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func conferirOrdem() {
        guard let nova = novaOrdem, nova != ordenaveis else {
            novaOrdem = nil
            return
        }
        conflitos = ConflitoOrdem.em(nova, emAndamento: emAndamento, repetidos: repetidos, calendario: calendario)
        if conflitos.isEmpty { salvarOrdem() } else { confirmando = true }
    }

    private func salvarOrdem() {
        guard let nova = novaOrdem else { return }
        novaOrdem = nil
        onOrdenar(nova)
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
                if !treinos.isEmpty { botaoDosDias }
            }
            if !treinos.isEmpty { WeekPulse(dias: sequencia, semana: semana, nomes: nomesDasBatidas) }
        }
    }

    /// Os dias em que a pessoa treina, ou o convite para escolher.
    private var botaoDosDias: some View {
        Button { escolhendoDias = true } label: {
            HStack(spacing: Theme.Spacing.xs) {
                Text(calendario == nil
                    ? String(localized: "Escolher meus dias")
                    : DiaSemana.emOrdem().filter(diasDeTreino.contains).map(\.curto).listaDisplay)
                Image(systemName: "pencil")
                    .accessibilityHidden(true)
            }
            .font(Theme.Typography.label)
            .foregroundStyle(Theme.Colors.primaryText)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityHint("Muda os dias da semana em que você treina")
        .sheet(isPresented: $escolhendoDias) {
            TrainingDaysView(quantidade: plano.treinos.count, atuais: diasDeTreino, onSalvar: onEscolherDias)
        }
    }

    // MARK: Dias da semana

    private static let semDia = "–"

    private var nomesDasBatidas: [String] {
        guard let calendario else { return [] }
        let datas = datas
        return sequencia.map { datas[$0].map { calendario.diaSemana($0).curto } ?? Self.semDia }
    }

    /// No cartão do próximo treino. Em andamento, é agora.
    private func quando(_ treino: Treino) -> String? {
        guard let calendario else { return String(localized: "DIA \(numero(treino))") }
        guard semana.diaEmAndamento == nil else { return nil }
        return datas[treino.diaIndex].map { calendario.nomeDisplay($0).uppercased() }
    }

    private func linha(_ treino: Treino, data: Date?) -> WorkoutDayRow {
        let concluido = semana.diasConcluidos.contains(treino.diaIndex)
        var selo = "\(numero(treino))", quando = String(localized: "Dia \(numero(treino))"), situacao: String?
        if let calendario {
            selo = data.map { calendario.diaSemana($0).curto } ?? Self.semDia
            quando = data.map { calendario.diaSemana($0).nome } ?? String(localized: "Sem dia")
            if concluido, let data { situacao = String(localized: "Feito · \(calendario.diaSemana(data).nome)") }
            if !concluido, data == nil { situacao = String(localized: "Sem dia nesta semana") }
        }
        return WorkoutDayRow(
            treino: treino, selo: selo, quando: quando, situacao: situacao, concluido: concluido
        ) { onComecarTreino(treino) }
    }

    private func diaNaOrdemNova(_ treino: Treino) -> String? {
        guard let calendario, let novaOrdem else { return nil }
        let datas = calendario.datas(novaOrdem.map(\.diaIndex), emAndamento: semana.diaEmAndamento)
        return datas[treino.diaIndex].map(calendario.nomeDisplay) ?? String(localized: "Sem dia nesta semana")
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

#Preview("Semana começando") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(plano: .exemplo, sessoes: []),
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
