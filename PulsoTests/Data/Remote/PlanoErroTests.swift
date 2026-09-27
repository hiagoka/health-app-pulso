import Foundation
import Functions
import Testing
@testable import Pulso

struct PlanoErroTests {
    @Test func relayErrorViraServidorSemStatus() {
        #expect(PlanoErro(functionsError: .relayError) == .servidor(status: nil))
    }

    @Test func httpErrorViraServidorComOStatus() {
        #expect(PlanoErro(functionsError: .httpError(code: 500, data: Data())) == .servidor(status: 500))
    }

    @Test func timeoutViraTempoEsgotado() {
        #expect(PlanoErro(urlError: URLError(.timedOut)) == .tempoEsgotado)
    }

    @Test func outraFalhaDeTransporteViraSemConexao() {
        #expect(PlanoErro(urlError: URLError(.notConnectedToInternet)) == .semConexao)
    }

    @Test func todosOsErrosTemMensagemNaoVazia() {
        let erros: [PlanoErro] = [.semConexao, .tempoEsgotado, .respostaInvalida, .servidor(status: 500), .desconhecido]
        for erro in erros {
            #expect(erro.errorDescription?.isEmpty == false)
        }
    }
}
