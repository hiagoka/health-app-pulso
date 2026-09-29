/// Observa conectividade e drena a fila outbox quando há rede. Nunca bloqueia
/// a UI do treino — toda chamada é fire-and-forget do ponto de vista de quem
/// grava localmente.
@MainActor
protocol SyncService {
    /// Começa a observar conectividade. Chamado uma vez, na inicialização do app.
    func start()
    /// Tenta drenar a fila agora, mesmo sem uma mudança de conectividade
    /// (por exemplo, ao abrir o app). Sempre seguro de chamar mais de uma
    /// vez — uma sincronização em andamento não dispara outra em paralelo.
    func syncNow() async
}
