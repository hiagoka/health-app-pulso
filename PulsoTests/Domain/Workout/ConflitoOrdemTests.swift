import Testing
@testable import Pulso

struct ConflitoOrdemTests {
    private func treino(_ dia: Int, _ foco: String, _ exercicio: String) -> Treino {
        Treino(diaIndex: dia, foco: foco, exercicios: [
            Exercicio(
                id: "\(dia)", ordem: 1, nome: exercicio, series: 3, repsAlvo: "10", cargaAlvoKg: 10,
                descansoSegundos: nil, observacoes: nil
            ),
        ])
    }

    private var peito: Treino { treino(1, "Peito", "Supino reto com halteres") }
    private var costas: Treino { treino(2, "Costas", "Puxada alta pela frente") }
    private var pernas: Treino { treino(3, "Pernas", "Agachamento livre com barra") }
    private var ombros: Treino { treino(4, "Ombros", "Desenvolvimento com halteres") }

    @Test func aOrdemDoPlanoNaoAvisa() {
        #expect(ConflitoOrdem.em([peito, costas, pernas, ombros]).isEmpty)
        // Peito e ombros já são seguidos quando só faltam os dois.
        #expect(ConflitoOrdem.em([ombros, peito]).isEmpty)
    }

    @Test func avisaDoisSeguidosComOMesmoMusculo() {
        #expect(ConflitoOrdem.em([costas, peito, ombros, pernas]) == [.seguidos(peito, ombros, [.ombros, .triceps])])
        #expect(ConflitoOrdem.em([costas, peito, pernas, ombros]).isEmpty)
    }

    @Test func avisaOPrimeiroQueRepeteOQueFoiTreinado() {
        let repetidos = [4: MusculosRepetidos(musculos: [.ombros], hoje: false)]
        #expect(ConflitoOrdem.em([ombros, pernas], repetidos: repetidos) == [.recente(ombros, repetidos[4]!)])
        #expect(ConflitoOrdem.em([pernas, ombros], repetidos: repetidos).isEmpty)
    }

    @Test func oTreinoEmAndamentoContaComoOAnterior() {
        let conflitos = ConflitoOrdem.em([ombros, costas, pernas], emAndamento: peito)
        #expect(conflitos == [.seguidos(peito, ombros, [.ombros, .triceps])])
    }

    @Test func osAvisosSaoFrasesCompletas() {
        #expect(ConflitoOrdem.recente(ombros, MusculosRepetidos(musculos: [.ombros, .triceps], hoje: true)).avisoDisplay
            == "Ombros: usa ombros e tríceps, que você treinou hoje.")
        #expect(ConflitoOrdem.seguidos(peito, ombros, [.ombros, .triceps]).avisoDisplay
            == "Peito e Ombros ficaram seguidos, e os dois usam ombros e tríceps.")
    }
}
