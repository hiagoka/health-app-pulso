import Foundation

/// A posição do boneco num instante. As duas pontas de uma dica são poses, e a
/// animação passa por tudo que há entre elas. O padrão é a postura certa.
struct PoseGuia: Equatable, Sendable {
    /// Quanto do movimento já foi feito: 1 é o fundo do agachamento, do stiff e do
    /// supino, e a barra no peito na puxada. Os outros dizem o seu na própria função.
    var descida = 0.0
    /// 0 com a coluna reta, 1 com as costas arredondadas.
    var curva = 0.0
    /// 0 com os ombros caídos, 1 com o peito aberto.
    var peito = 1.0
    /// 0 com os pés juntos (ou fora do chão, no banco), 1 no lugar certo.
    var pes = 1.0
    /// 0 com os joelhos no lugar errado para o exercício, 1 no certo.
    var joelhos = 1.0
    /// 0 com os braços no lugar errado para o exercício, 1 no certo.
    var bracos = 1.0
    /// 0 com o corpo firme, 1 com o tronco jogado para trás. No chão, 1 com o
    /// quadril caído e -1 com ele alto demais. Sentado, 1 com o quadril fora do banco.
    var balanco = 0.0
    /// 0 com a palma para a frente, 1 com uma virada para a outra.
    var pegada = 1.0

    func entre(_ outra: PoseGuia, _ fracao: Double) -> PoseGuia {
        func meio(_ campo: KeyPath<PoseGuia, Double>) -> Double {
            misturar(self[keyPath: campo], outra[keyPath: campo], fracao)
        }
        return PoseGuia(
            descida: meio(\.descida), curva: meio(\.curva), peito: meio(\.peito), pes: meio(\.pes),
            joelhos: meio(\.joelhos), bracos: meio(\.bracos), balanco: meio(\.balanco),
            pegada: meio(\.pegada)
        )
    }
}

func misturar(_ de: Double, _ para: Double, _ fracao: Double) -> Double { de + (para - de) * fracao }
