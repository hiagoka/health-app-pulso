import SwiftUI

/// Fim do treino: um pôster de tela cheia que se desenha ao abrir, pronto
/// para compartilhar. Os detalhes ficam a um toque.
struct WorkoutSummaryView: View {
    @State private var viewModel: WorkoutSummaryViewModel
    @State private var desenhou = false
    @State private var imagem: UIImage?
    @State private var mostrandoDetalhes = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let onFechar: () -> Void

    init(
        treino: Treino,
        sessao: SessaoTreino,
        repository: any WorkoutSessionRepository,
        onFechar: @escaping () -> Void
    ) {
        _viewModel = State(
            initialValue: WorkoutSummaryViewModel(treino: treino, sessao: sessao, repository: repository)
        )
        self.onFechar = onFechar
    }

    var body: some View {
        Group {
            if let resultado = viewModel.resultado {
                conteudo(resultado)
            } else {
                Theme.Colors.background.ignoresSafeArea()
            }
        }
        // O treino já foi concluído: não há para onde voltar além da semana.
        .toolbar(.hidden)
        .task { await viewModel.carregar() }
    }

    private func conteudo(_ resultado: ResultadoTreino) -> some View {
        let poster = poster(resultado)
        return GeometryReader { geometry in
            ScrollView {
                poster
                    .padding(.vertical, Theme.Spacing.md)
                    .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .top, spacing: 0) { fechar }
        .safeAreaInset(edge: .bottom, spacing: 0) { acoes(resultado) }
        .background(WorkoutPoster.cor(resultado))
        // É um pôster: cresce com a letra, mas sem perder o desenho.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .sensoryFeedback(.success, trigger: desenhou)
        .onAppear {
            imagem = poster.imagem()
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.4).delay(0.3)) { desenhou = true }
        }
        .sheet(isPresented: $mostrandoDetalhes) {
            WorkoutSummaryDetailsView(viewModel: viewModel, resultado: resultado)
        }
    }

    private func poster(_ resultado: ResultadoTreino) -> WorkoutPoster {
        WorkoutPoster(
            foco: viewModel.treino.foco,
            data: viewModel.sessao.concluidaEm ?? viewModel.sessao.iniciadaEm,
            resultado: resultado,
            semente: viewModel.sessao.id,
            recorde: viewModel.recordePrincipal,
            progresso: desenhou ? 1 : 0
        )
    }

    private var fechar: some View {
        Button(action: onFechar) {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .bold))
                .frame(width: 44, height: 44)
                .background(Theme.Colors.onPrimary.opacity(0.12), in: Circle())
                .foregroundStyle(Theme.Colors.onPrimary)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Voltar para a semana")
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    private func acoes(_ resultado: ResultadoTreino) -> some View {
        VStack(spacing: Theme.Spacing.xs) {
            if let imagem {
                let foto = Image(uiImage: imagem)
                ShareLink(item: foto, preview: SharePreview("Meu treino no Pulso", image: foto)) {
                    PrimaryButtonLabel(title: "Compartilhar", variant: .onPrimary, systemImage: "square.and.arrow.up")
                }
                .buttonStyle(PressableButtonStyle())
            }
            Button("Ver detalhes") { mostrandoDetalhes = true }
                .font(Theme.Typography.label)
                .foregroundStyle(Theme.Colors.onPrimary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, Theme.Spacing.sm)
        .background(WorkoutPoster.cor(resultado))
    }
}

#Preview("Recorde") {
    WorkoutSummaryView(
        treino: .exemplo,
        sessao: .exemploConcluida,
        repository: MockWorkoutSessionRepository(concluidas: [.exemploAnterior]),
        onFechar: {}
    )
}

#Preview("Peso do corpo, incompleto") {
    WorkoutSummaryView(
        treino: .exemploPesoDoCorpo,
        sessao: .exemploConcluidaPesoDoCorpo,
        repository: MockWorkoutSessionRepository(),
        onFechar: {}
    )
}
