import Foundation
import Testing
@testable import Pulso

struct MusculosTrabalhadosTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()
    private let agora = Date(timeIntervalSince1970: 1_789_560_000)

    private func exercicio(_ id: String, _ nome: String) -> Exercicio {
        Exercicio(id: id, ordem: 1, nome: nome, series: 3, repsAlvo: "10", cargaAlvoKg: 10, descansoSegundos: nil, observacoes: nil)
    }

    private var plano: Plano {
        var plano = Plano.exemplo
        plano.treinos = [
            Treino(diaIndex: 1, foco: "Peito", exercicios: [exercicio("a", "Supino reto com halteres"), exercicio("b", "Peck Deck")]),
            Treino(diaIndex: 2, foco: "Costas", exercicios: [exercicio("c", "Puxada alta pela frente")]),
            Treino(diaIndex: 3, foco: "Ombros", exercicios: [
                exercicio("d", "Stiff com barra"), exercicio("e", "Desenvolvimento com halteres"),
            ]),
        ]
        return plano
    }

    private func sessao(_ exercicioId: String, dia: Int = 1, diasAtras: Double, nomes: [String: String]? = nil) -> SessaoTreino {
        let data = agora.addingTimeInterval(-diasAtras * 86_400)
        let serie = RegistroSerie(
            id: UUID().uuidString, exercicioId: exercicioId, numero: 1, cargaKg: 10, repeticoes: 10, rpe: nil, completedAt: data
        )
        return SessaoTreino(
            id: UUID().uuidString, diaIndex: dia, iniciadaEm: data, concluidaEm: data, registros: [serie], nomes: nomes
        )
    }

    private func repetidos(_ sessoes: [SessaoTreino]) -> [Int: MusculosRepetidos] {
        MusculosRepetidos.porDia(plano: plano, sessoes: sessoes, agora: agora, calendar: calendar)
    }

    private static let casos: [(nome: String, esperado: Set<Musculo>)] = [
        ("Flexão de braço solo", [.peito, .ombros, .triceps]), ("Mesa flexora", [.posterior]),
        ("Flexão de joelhos em pé", [.posterior]), ("Panturrilha no leg press", [.panturrilha]),
        ("Tríceps testa com barra", [.triceps]), ("Remada baixa com triângulo", [.costas, .biceps]),
        ("Pulldown com corda", [.costas]), ("Cadeira extensora", [.quadriceps]), ("Prancha abdominal", []),
    ]

    @Test func musculosPeloNome() {
        for caso in Self.casos {
            #expect(Musculo.trabalhados(em: caso.nome) == caso.esperado, "\(caso.nome)")
        }
    }

    @Test func avisaOQueFoiTreinadoOntem() {
        let avisos = repetidos([sessao("a", diasAtras: 1)])
        #expect(avisos[3] == MusculosRepetidos(musculos: [.ombros, .triceps], hoje: false))
        #expect(avisos[2] == nil)
    }

    @Test func hojeVemAntesDeOntem() {
        let avisos = repetidos([sessao("a", diasAtras: 1), sessao("e", dia: 3, diasAtras: 0)])
        #expect(avisos[1] == MusculosRepetidos(musculos: [.ombros, .triceps], hoje: true))
    }

    @Test func oAvisoSaiEmPortugues() {
        let aviso = MusculosRepetidos(musculos: [.peito, .ombros, .triceps], hoje: false).avisoDisplay
        #expect(aviso == "Usa peito, ombros e tríceps, que você treinou ontem")
    }

    @Test func doisDiasDepoisNaoAvisa() {
        #expect(repetidos([sessao("a", diasAtras: 2)]).isEmpty)
    }

    /// Só o Peck Deck foi feito: o ombro está descansado.
    @Test func contaSoOExercicioRegistrado() {
        #expect(repetidos([sessao("b", diasAtras: 1)])[3] == nil)
    }

    @Test func usaONomeGuardadoDoPlanoAnterior() {
        let avisos = repetidos([sessao("antigo", diasAtras: 1, nomes: ["antigo": "Remada curvada"])])
        #expect(avisos == [2: MusculosRepetidos(musculos: [.costas, .biceps], hoje: false)])
    }
}
