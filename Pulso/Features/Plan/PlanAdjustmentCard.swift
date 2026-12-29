import SwiftUI

/// O ajuste com IA dentro da tela da semana: uma linha que, ao tocar, vira o
/// cartão da proposta e, depois de aceita, volta a ser uma linha com o
/// desfazer. Abrir é premium.
struct PlanAdjustmentCard: View {
    let viewModel: PlanAdjustmentViewModel
    let plano: Plano
    let entitlementService: any EntitlementService
    /// O plano passou a ser outro: aceito ou desfeito.
    let onPlano: (Plano) -> Void

    private static let visiveis = 3
    @State private var mostrandoTodas = false
    @State private var comentando = false
    @FocusState private var escrevendo: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch viewModel.estado {
            case .fechado: convite
            case .aplicado(let ajustes, let novo, let anterior):
                aplicado(ajustes, soPausas: soPausas(novo.mudancas(desde: anterior)))
            default: cartao
            }
        }
        .transition(.opacity)
        .onChange(of: viewModel.estado) { _, estado in
            mostrandoTodas = false
            comentando = false
            if case .ajustando = estado { return }
            if let titulo { AccessibilityNotification.Announcement(titulo).post() }
        }
        .sensoryFeedback(.success, trigger: viewModel.estado) { _, novo in
            if case .aplicado = novo { true } else { false }
        }
    }

    private func ajustar() {
        escrevendo = false
        Task { await viewModel.ajustar(plano) }
    }

    // MARK: Linhas

    private var convite: some View {
        Button(action: ajustar) {
            linha(
                icone: "sparkles", cor: Theme.Colors.ai, fundo: Theme.Colors.aiSoft,
                titulo: String(localized: "Ajustar plano com IA"), texto: String(localized: "A partir do que você treinou")
            ) {
                Image(systemName: entitlementService.isPremium ? "chevron.right" : "lock.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .background(Theme.Colors.aiSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .requiresPremium(feature: .ajustarPlano, entitlement: entitlementService)
    }

    private func soPausas(_ mudancas: [MudancaExercicio]) -> Bool {
        mudancas.allSatisfy { $0.tipo == .pausa }
    }

    private func aplicado(_ ajustes: Int, soPausas: Bool) -> some View {
        linha(
            icone: "checkmark", cor: Theme.Colors.success, fundo: Theme.Colors.successSoft,
            titulo: String(localized: "Plano atualizado"),
            texto: soPausas ? AdjustmentVoice.emPausa(exercicios: ajustes) : AdjustmentVoice.aplicado(ajustes: ajustes)
        ) {
            Button("Desfazer") {
                Task { if let anterior = await viewModel.desfazer() { onPlano(anterior) } }
            }
            .font(Theme.Typography.body)
            .foregroundStyle(Theme.Colors.primaryText)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private func linha(
        icone: String, cor: Color, fundo: Color, titulo: String, texto: String, @ViewBuilder fim: () -> some View
    ) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: icone)
                .font(.system(size: 20, weight: .semibold))
                .frame(width: 48, height: 48)
                .foregroundStyle(cor)
                .background(fundo, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.text)
                Text(texto)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            fim()
        }
        .padding(Theme.Spacing.md)
    }

    // MARK: Cartão

    private var cartao: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text(rotulo)
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                Text(titulo ?? "")
                    .font(Theme.Typography.title2)
                    .accessibilityAddTraits(.isHeader)
                if let texto {
                    Text(texto)
                        .font(Theme.Typography.body)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            switch viewModel.estado {
            case .ajustando: batimento
            case .proposta(_, let mudancas): lista(mudancas)
            default: EmptyView()
            }

            if comentando { comentario } else { acoes }
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.primary, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private var rotulo: LocalizedStringKey {
        switch viewModel.estado {
        case .ajustando: "AJUSTANDO"
        case .proposta: "PROPOSTA DA IA"
        default: "AJUSTE DO PLANO"
        }
    }

    private var titulo: String? {
        switch viewModel.estado {
        case .ajustando(let treinos): AdjustmentVoice.espera(treinos: treinos)
        case .proposta(_, let mudancas):
            soPausas(mudancas)
                ? AdjustmentVoice.pausar(exercicios: mudancas.count) : AdjustmentVoice.proposta(ajustes: mudancas.count)
        case .semMudancas: viewModel.dorRelatada ? String(localized: "Cuidado com a dor") : String(localized: "Nada para mudar")
        case .semTreinos: String(localized: "Treine primeiro")
        case .erro: String(localized: "Não foi dessa vez")
        case .aplicado: String(localized: "Plano atualizado")
        case .fechado: nil
        }
    }

    private var texto: String? {
        switch viewModel.estado {
        case .proposta(_, let mudancas) where viewModel.dorRelatada:
            AdjustmentVoice.dor(pausou: mudancas.contains { $0.tipo == .pausa })
        case .semMudancas:
            viewModel.dorRelatada
                ? AdjustmentVoice.dor(pausou: !plano.pausados.isEmpty)
                : String(localized: "Seu plano está no ponto. É só continuar.")
        case .semTreinos: String(localized: "Feche um treino e a IA acerta as cargas a partir dele.")
        case .erro(let mensagem): mensagem
        default: nil
        }
    }

    private var batimento: some View {
        ZStack {
            PulseLine(beats: 2)
                .stroke(
                    Theme.Colors.onPrimary.opacity(0.15),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                )
            PulseTrace(color: Theme.Colors.onPrimary, lineWidth: 4, beats: 2)
        }
        .frame(height: 70)
        .accessibilityHidden(true)
    }

    private func lista(_ mudancas: [MudancaExercicio]) -> some View {
        // Esconder uma só não economiza espaço: o botão ocupa o mesmo.
        let cabem = mostrandoTodas || mudancas.count <= Self.visiveis + 1
        let mostradas = cabem ? mudancas : Array(mudancas.prefix(Self.visiveis))
        return VStack(spacing: 0) {
            ForEach(Array(mostradas.enumerated()), id: \.element.id) { indice, mudanca in
                if indice > 0 { divisor }
                AdjustmentRow(mudanca: mudanca)
            }
            if !cabem {
                divisor
                Button {
                    withAnimation(.snappy) { mostrandoTodas = true }
                } label: {
                    HStack(spacing: Theme.Spacing.sm) {
                        Text("Ver mais \(mudancas.count - mostradas.count)")
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .font(Theme.Typography.body)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
    }

    private var divisor: some View {
        Rectangle()
            .fill(Theme.Colors.onPrimary.opacity(0.15))
            .frame(height: 1)
    }

    // MARK: Ações

    @ViewBuilder
    private var acoes: some View {
        switch viewModel.estado {
        case .proposta(_, let mudancas):
            PrimaryButton(title: soPausas(mudancas) ? "Pausar" : "Usar no plano", variant: .onPrimary) {
                Task { if let novo = await viewModel.aceitar() { onPlano(novo) } }
            }
            discretos {
                discreto("Agora não", action: viewModel.fechar)
                discreto("Comentar", action: comentar)
            }
        case .erro:
            PrimaryButton(title: "Tentar de novo", variant: .onPrimary, action: ajustar)
            discreto("Fechar", action: viewModel.fechar)
        case .semMudancas, .semTreinos:
            PrimaryButton(title: "Entendi", variant: .onPrimary, action: viewModel.fechar)
            discreto("Comentar", action: comentar)
        case .ajustando, .fechado, .aplicado:
            EmptyView()
        }
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private var discretos: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.sm))
    }

    private func discreto(_ titulo: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(titulo)
                .font(Theme.Typography.label)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func comentar() {
        withAnimation(.snappy) { comentando = true }
        escrevendo = true
    }

    @ViewBuilder
    private var comentario: some View {
        @Bindable var viewModel = viewModel
        TextField(
            "Comentário para a IA",
            text: $viewModel.feedback,
            prompt: Text("Ex.: o supino está leve")
                .foregroundStyle(Theme.Colors.onPrimary.opacity(0.7)),
            axis: .vertical
        )
        .lineLimit(2...5)
        .font(Theme.Typography.subtitle)
        .tint(Theme.Colors.onPrimary)
        .focused($escrevendo)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.onPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: Theme.Radius.md))
        .onChange(of: viewModel.feedback) { _, texto in
            if texto.count > PlanAdjustmentViewModel.limiteFeedback {
                viewModel.feedback = String(texto.prefix(PlanAdjustmentViewModel.limiteFeedback))
            }
        }
        // Em branco, o botão leva ao campo em vez de ficar desativado.
        PrimaryButton(title: "Ajustar com isso", variant: .onPrimary) {
            if viewModel.feedback.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                escrevendo = true
            } else {
                ajustar()
            }
        }
        discreto("Cancelar") {
            viewModel.feedback = ""
            escrevendo = false
            withAnimation(.snappy) { comentando = false }
        }
    }
}

#Preview {
    @Previewable @State var plano = Plano.exemplo
    @Previewable @State var viewModel: PlanAdjustmentViewModel = {
        var novo = Plano.exemplo
        novo.treinos[0].exercicios[0].cargaAlvoKg = 42.5
        novo.treinos[1].exercicios[0].nome = "Remada baixa"
        novo.treinos[2].exercicios[0].cargaAlvoKg = 57
        let repository = MockPlanRepository(stored: .exemplo)
        repository.adjustResultado = AjustePlanoResultado(plano: novo, ajustado: true)
        return PlanAdjustmentViewModel(
            planRepository: repository,
            workoutRepository: MockWorkoutSessionRepository(concluidas: SessaoTreino.exemploHistorico())
        )
    }()
    ScrollView {
        PlanAdjustmentCard(
            viewModel: viewModel, plano: plano, entitlementService: MockEntitlementService.premium
        ) { plano = $0 }
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
