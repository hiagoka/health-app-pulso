import SwiftUI

/// Visão da semana, como um calendário: o batimento com os sete dias em cima e,
/// embaixo, o que há no dia escolhido. Depois vêm os treinos sem dia e o ajuste
/// do plano com IA (premium), que abre ali mesmo.
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    var repetidos: [Int: MusculosRepetidos] = [:]
    let calendario: CalendarioSemana
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onMudar: (OrganizacaoSemana.Mudanca) -> Void = { _ in }
    let ajuste: PlanAdjustmentViewModel
    var onPlano: (Plano) -> Void = { _ in }
    var onPerfil: () -> Void = {}

    /// O dia tocado. `nil` até tocar em um: vale hoje.
    @State private var tocado: Date?
    /// Uma mudança esperando a pessoa confirmar.
    @State private var pendente: OrganizacaoSemana.Mudanca?

    private static let idAjuste = "ajuste"

    private var treinos: [Treino] { plano.semPausados.treinos }
    private var semanaCompleta: Bool { semana.proximoDia == nil }
    private var organizacao: OrganizacaoSemana {
        OrganizacaoSemana(plano: plano, semana: semana, calendario: calendario, repetidos: repetidos)
    }
    /// Com a semana completa, nenhum dia começa aberto.
    private var selecionado: Date? {
        if let tocado, calendario.dias.contains(tocado) { return tocado }
        return semanaCompleta ? nil : calendario.hoje
    }

    var body: some View {
        ScrollViewReader { rolagem in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    header

                    // Semana fechada é a hora de ajustar a próxima.
                    if semanaCompleta {
                        VStack(spacing: Theme.Spacing.sm) {
                            if ajusteFechado, !treinos.isEmpty, selecionado == nil { WeekCompleteCard(treinos: treinos.count) }
                            if selecionado == nil { ajustar }
                        }
                        .entrance(1)
                    }

                    if !treinos.isEmpty, let selecionado {
                        VStack(spacing: Theme.Spacing.sm) { dia(selecionado) }
                            .id(selecionado)
                            .transition(.opacity)
                            .entrance(1)
                    }

                    if !organizacao.semDia.isEmpty {
                        UnscheduledWorkoutsCard(
                            treinos: organizacao.semDia, diasVagos: organizacao.diasVagos, calendario: calendario,
                            onEscolher: { mudar(organizacao.treinar(em: $1, com: $0)) }, onComecar: comecar
                        )
                        .entrance(2)
                    }

                    if !plano.pausados.isEmpty {
                        PausedExercisesRow(exercicios: plano.pausados, falhou: ajuste.falhouAoVoltar) {
                            Task { if let novo = await ajuste.voltarComPausados(plano) { onPlano(novo) } }
                        }
                        .entrance(3)
                    }

                    if !semanaCompleta || selecionado != nil {
                        ajustar
                            .entrance(3)
                    }
                }
                .padding(Theme.Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .animation(.smooth, value: ajuste.estado)
            .animation(.smooth, value: organizacao)
            .animation(.smooth, value: selecionado)
            // Um treino feito leva de volta para hoje.
            .onChange(of: semana.diasConcluidos) { tocado = nil }
            // No meio da semana, o cartão abre no fim da tela: leva até ele.
            .onChange(of: ajuste.estado) { _, estado in
                guard estado != .fechado, selecionado != nil else { return }
                withAnimation(.smooth) { rolagem.scrollTo(Self.idAjuste, anchor: .center) }
            }
        }
        .background(Theme.Colors.background)
        .alert(
            "Tem certeza?", isPresented: Binding { pendente != nil } set: { if !$0 { pendente = nil } }, presenting: pendente
        ) { mudanca in
            Button("Mudar mesmo assim") { onMudar(mudanca) }
            Button("Voltar", role: .cancel) {}
        } message: { mudanca in
            Text(mudanca.conflitos.map(\.avisoDisplay).joined(separator: "\n\n")
                + "\n\n" + String(localized: "Em dias seguidos, o músculo descansa pouco e você pode render menos."))
        }
    }

    private func mudar(_ mudanca: OrganizacaoSemana.Mudanca) {
        if mudanca.conflitos.isEmpty { onMudar(mudanca) } else { pendente = mudanca }
    }

    private func comecar(_ treino: Treino) {
        tocado = nil
        onComecarTreino(treino)
    }

    // MARK: O dia escolhido

    @ViewBuilder
    private func dia(_ data: Date) -> some View {
        let porFazer = organizacao.treino(em: data)
        let feitos = treinos.filter { calendario.feitos[$0.diaIndex].map { calendario.distancia($0, data) == 0 } ?? false }

        if let porFazer {
            cartao(porFazer, em: data)
            WorkoutPreviewRow(exercicios: porFazer.exercicios)
        }
        ForEach(feitos) { treino in
            DayMessageCard(
                quando: String(localized: "FEITO · \(calendario.diaSemana(data).nome.uppercased())"),
                titulo: treino.foco, texto: treino.resumoDisplay, feito: true, botao: String(localized: "Treinar de novo")
            ) { comecar(treino) }
        }
        if porFazer == nil, feitos.isEmpty { semTreino(data) }
        if porFazer == nil { proximoTreino }
    }

    private func cartao(_ treino: Treino, em data: Date) -> some View {
        DayWorkoutCard(
            treino: treino,
            quando: calendario.rotuloDisplay(data),
            hoje: data == calendario.hoje,
            emAndamento: treino == organizacao.emAndamento,
            opcoes: organizacao.faltam.filter { $0 != treino }.map { outro in
                .init(treino: outro, onde: organizacao.data(de: outro).map(calendario.nomeDisplay) ?? String(localized: "Sem dia"))
            },
            onComecar: { comecar(treino) },
            onTrocar: { mudar(organizacao.trocar(treino, com: $0)) },
            onDescansar: calendario.ehDeTreino(data) ? { mudar(organizacao.descansar(em: data)) } : nil
        )
    }

    private func semTreino(_ data: Date) -> some View {
        let toda = calendario.diaSemana(data).todaSemana
        let marcado = calendario.ehDeTreino(data)
        let passou = calendario.diasAte(data) < 0
        return DayMessageCard(
            quando: calendario.rotuloDisplay(data),
            titulo: !marcado ? String(localized: "Descanso")
                : passou ? String(localized: "Passou sem treino") : String(localized: "Dia livre"),
            texto: !marcado ? String(localized: "Nenhum treino marcado para este dia.")
                : passou ? String(localized: "Sem problema, a semana continua.")
                : String(localized: "Todos os treinos da semana já têm dia."),
            botao: marcado ? String(localized: "Descansar \(toda)") : String(localized: "Treinar \(toda)")
        ) { mudar(marcado ? organizacao.descansar(em: data) : organizacao.treinar(em: data)) }
    }

    /// Em um dia sem nada por fazer, o caminho para o próximo treino.
    @ViewBuilder
    private var proximoTreino: some View {
        if let proximo = organizacao.emAndamento ?? organizacao.faltam.first, let data = organizacao.data(de: proximo) {
            Button { tocado = data } label: {
                HStack(spacing: Theme.Spacing.md) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Próximo treino · \(calendario.nomeDisplay(data))")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                        Text(proximo.foco)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.text)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textMuted)
                        .accessibilityHidden(true)
                }
                .padding(Theme.Spacing.md)
                .cardBackground()
            }
            .buttonStyle(PressableButtonStyle())
        }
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
            if !treinos.isEmpty {
                WeekPulse(organizacao: organizacao, selecionado: selecionado) { data in
                    // Com a semana completa, tocar de novo fecha o dia.
                    tocado = semanaCompleta && tocado == data ? nil : data
                }
                if calendario.diasDeTreino.isEmpty, !semanaCompleta {
                    Text("Toque em um dia para montar a sua semana.")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
            }
        }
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
    let semana = SemanaTreinos(plano: .exemplo, sessoes: [])
    PlanWeekView(
        plano: .exemplo,
        semana: semana,
        calendario: .exemplo(semana, dias: []),
        entitlementService: MockEntitlementService.free,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}

#Preview("Um dia feito") {
    PlanWeekView(
        plano: .exemplo,
        semana: .exemplo,
        calendario: .exemplo(),
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}

#Preview("Semana completa") {
    let semana = SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: nil)
    PlanWeekView(
        plano: .exemplo,
        semana: semana,
        calendario: .exemplo(semana),
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}
