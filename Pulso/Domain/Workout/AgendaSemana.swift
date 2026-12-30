import Foundation

/// O dia de cada treino, como fica guardado de uma abertura do app para outra.
struct SemanaMontada: Codable, Equatable {
    /// O primeiro dia da semana.
    var inicio: Date
    /// De qual plano são os treinos: um plano novo monta a semana de novo.
    var plano: Date
    var dias: [Int: Date]
    /// Treinos que a pessoa deixou sem dia.
    var fora: Set<Int> = []
}

/// A semana com um treino em cada dia. O app monta sozinho, espalhando os
/// treinos, e a pessoa só muda o que quiser. Mudar não altera o plano.
struct AgendaSemana: Equatable {
    /// O que uma mudança guarda, e o que a pessoa precisa saber antes.
    struct Mudanca: Equatable {
        var montada: SemanaMontada
        var conflitos: [ConflitoOrdem] = []
        /// O treino que não cabe mais na semana.
        var semLugar: Treino?
    }

    /// Os sete dias, na ordem do aparelho.
    let dias: [Date]
    let hoje: Date
    let feitos: [Int: Date]
    let emAndamento: Treino?
    private(set) var montada: SemanaMontada

    private let treinos: [Treino]
    private let repetidos: [Int: MusculosRepetidos]
    private let calendar: Calendar

    init(
        plano: Plano, semana: SemanaTreinos, sessoes: [SessaoTreino], guardada: SemanaMontada? = nil,
        repetidos: [Int: MusculosRepetidos] = [:], agora: Date = .now, calendar: Calendar = .current
    ) {
        let hoje = calendar.startOfDay(for: agora)
        let inicio = calendar.dateInterval(of: .weekOfYear, for: agora)?.start ?? hoje
        let dias = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: inicio) }
        let treinos = plano.semPausados.treinos.sorted { $0.diaIndex < $1.diaIndex }
        self.hoje = hoje
        self.dias = dias
        self.treinos = treinos
        self.repetidos = repetidos
        self.calendar = calendar
        emAndamento = treinos.first { $0.diaIndex == semana.diaEmAndamento }

        var feitos: [Int: Date] = [:]
        for sessao in sessoes where semana.diasConcluidos.contains(sessao.diaIndex) {
            guard let fim = sessao.feitoEm, fim >= plano.comecouEm ?? .distantPast,
                  let dia = dias.first(where: { calendar.isDate($0, inSameDayAs: fim) }) else { continue }
            feitos[sessao.diaIndex] = max(feitos[sessao.diaIndex] ?? dia, dia)
        }
        self.feitos = feitos

        let origem = plano.comecouEm ?? plano.geradoEm
        let vale = guardada.map { calendar.isDate($0.inicio, inSameDayAs: inicio) && $0.plano == origem } ?? false
        montada = SemanaMontada(inicio: inicio, plano: origem, dias: [:])
        let faltam = treinos.map(\.diaIndex).filter { !semana.diasConcluidos.contains($0) || $0 == semana.diaEmAndamento }
        if vale, let guardada { retomar(guardada, faltam: faltam) } else { espalhar(faltam) }
        trazerParaHoje(semana.diaEmAndamento)
    }

    // MARK: Montar

    /// Hoje em diante. Quem já treinou hoje começa amanhã.
    private var disponiveis: [Date] { dias.filter { $0 > hoje || ($0 == hoje && !feitos.values.contains(hoje)) } }

    /// Com folga entre os treinos quando dá: três viram segunda, quarta e sexta.
    private mutating func espalhar(_ faltam: [Int]) {
        var livres = disponiveis
        // Domingo só entra se fizer falta.
        let semDomingo = livres.filter { diaSemana($0) != .domingo }
        if semDomingo.count >= faltam.count { livres = semDomingo }
        for (indice, dia) in faltam.enumerated() {
            let lugar = faltam.count >= livres.count ? indice : indice * livres.count / faltam.count
            if livres.indices.contains(lugar) { montada.dias[dia] = livres[lugar] }
        }
    }

    /// O que ainda vale fica onde estava. O que passou sem ser feito vai para o
    /// primeiro dia livre.
    private mutating func retomar(_ guardada: SemanaMontada, faltam: [Int]) {
        let disponiveis = disponiveis
        montada.fora = guardada.fora.intersection(faltam)
        for dia in faltam where !montada.fora.contains(dia) {
            guard let data = guardada.dias[dia],
                  let lugar = disponiveis.first(where: { calendar.isDate($0, inSameDayAs: data) }),
                  !montada.dias.values.contains(lugar) else { continue }
            montada.dias[dia] = lugar
        }
        for dia in faltam where montada.dias[dia] == nil && !montada.fora.contains(dia) {
            guard let livre = disponiveis.first(where: { !montada.dias.values.contains($0) }) else { break }
            montada.dias[dia] = livre
        }
    }

    /// O treino aberto é o de hoje; o que estava em hoje fica no lugar dele.
    private mutating func trazerParaHoje(_ dia: Int?) {
        guard let dia, montada.dias[dia] != hoje else { return }
        let antes = montada.dias[dia]
        if let outro = montada.dias.first(where: { $0.value == hoje })?.key { montada.dias[outro] = antes }
        montada.dias[dia] = hoje
        montada.fora.remove(dia)
    }

    // MARK: Ler

    /// Os que faltam, do mais próximo ao mais distante, e depois os sem dia.
    var faltam: [Treino] {
        treinos.filter { montada.dias[$0.diaIndex] != nil }
            .sorted { montada.dias[$0.diaIndex, default: hoje] < montada.dias[$1.diaIndex, default: hoje] } + semDia
    }

    var semDia: [Treino] {
        treinos.filter { montada.dias[$0.diaIndex] == nil && (feitos[$0.diaIndex] == nil || montada.fora.contains($0.diaIndex)) }
    }

    var proximo: Treino? { emAndamento ?? faltam.first }

    func data(de treino: Treino) -> Date? { montada.dias[treino.diaIndex] }

    func treino(em data: Date) -> Treino? { treinos.first { montada.dias[$0.diaIndex] == data } }

    func feitos(em data: Date) -> [Treino] { treinos.filter { feitos[$0.diaIndex] == data } }

    func diaSemana(_ data: Date) -> DiaSemana {
        DiaSemana(rawValue: calendar.component(.weekday, from: data)) ?? .domingo
    }

    func diasAte(_ data: Date) -> Int { distancia(hoje, data) }

    private func distancia(_ de: Date, _ ate: Date) -> Int {
        calendar.dateComponents([.day], from: de, to: ate).day ?? 0
    }

    // MARK: Mudar

    /// O treino vai para este dia. O que estava nele fica no lugar do outro.
    func colocar(_ treino: Treino, em data: Date) -> Mudanca {
        var nova = montada
        let antes = nova.dias[treino.diaIndex]
        var semLugar: Treino?
        if let outro = self.treino(em: data), outro != treino {
            nova.dias[outro.diaIndex] = antes
            if antes == nil {
                nova.fora.insert(outro.diaIndex)
                semLugar = outro
            }
        }
        nova.dias[treino.diaIndex] = data
        nova.fora.remove(treino.diaIndex)
        return mudanca(nova, semLugar: semLugar)
    }

    /// O dia vira descanso, e o treino dele vai para o próximo dia livre.
    func descansar(em data: Date) -> Mudanca {
        guard let treino = treino(em: data) else { return Mudanca(montada: montada) }
        var nova = montada
        let livres = disponiveis.filter { $0 != data && !montada.dias.values.contains($0) }
        let destino = livres.first { $0 > data } ?? livres.first
        nova.dias[treino.diaIndex] = destino
        if destino == nil { nova.fora.insert(treino.diaIndex) }
        return mudanca(nova, semLugar: destino == nil ? treino : nil)
    }

    private func mudanca(_ nova: SemanaMontada, semLugar: Treino?) -> Mudanca {
        // O que já estava assim a pessoa já aceitou.
        let antes = conflitos(montada)
        return Mudanca(montada: nova, conflitos: conflitos(nova).filter { !antes.contains($0) }, semLugar: semLugar)
    }

    private func conflitos(_ montada: SemanaMontada) -> [ConflitoOrdem] {
        let naOrdem = treinos.compactMap { treino in montada.dias[treino.diaIndex].map { (treino, $0) } }.sorted { $0.1 < $1.1 }
        var conflitos: [ConflitoOrdem] = []
        for (treino, data) in naOrdem where treino != emAndamento {
            guard let repete = repetidos[treino.diaIndex], diasAte(data) <= (repete.hoje ? 1 : 0) else { continue }
            conflitos.append(.recente(treino, repete))
        }
        for (um, outro) in zip(naOrdem, naOrdem.dropFirst()) where distancia(um.1, outro.1) <= 1 {
            // Os que já são vizinhos no plano não viram aviso.
            let lugares = [um.0, outro.0].compactMap(treinos.firstIndex(of:))
            let iguais = um.0.musculos.intersection(outro.0.musculos)
            guard !iguais.isEmpty, abs(lugares[0] - lugares[1]) > 1 else { continue }
            conflitos.append(.seguidos(um.0, outro.0, Musculo.allCases.filter(iguais.contains)))
        }
        return conflitos
    }
}
