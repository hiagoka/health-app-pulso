import SwiftUI

/// O boneco que mostra o movimento, desenhado a partir das juntas da pose.
struct GuideFigure: View {
    let pose: PoseGuia
    let cena: DicaGuia.Cena
    let destaque: DicaGuia.Destaque

    var body: some View {
        Canvas { contexto, tamanho in
            let desenho = GuideDrawing(contexto: contexto, tamanho: tamanho, cena: cena, destaque: destaque)
            switch cena {
            case .agachamentoDeLado: desenho.agachamentoDeLado(pose)
            case .agachamentoDeFrente: desenho.agachamentoDeFrente(pose)
            case .stiffDeLado: desenho.stiffDeLado(pose)
            case .supinoDeLado: desenho.supinoDeLado(pose)
            case .supinoDeCima: desenho.supinoDeCima(pose)
            case .puxadaDeLado: desenho.puxadaDeLado(pose)
            case .puxadaDeCostas: desenho.puxadaDeCostas(pose)
            case .flexaoDeLado: desenho.flexaoDeLado(pose)
            case .flexaoDeCima: desenho.flexaoDeCima(pose)
            case .pranchaDeLado: desenho.pranchaDeLado(pose)
            case .remadaBaixaDeLado: desenho.remadaBaixaDeLado(pose)
            case .roscaDiretaDeLado: desenho.roscaDeLado(pose, martelo: false)
            case .roscaMarteloDeLado: desenho.roscaDeLado(pose, martelo: true)
            case .desenvolvimentoDeLado: desenho.desenvolvimentoDeLado(pose)
            case .desenvolvimentoDeFrente: desenho.desenvolvimentoDeFrente(pose)
            case .elevacaoLateralDeFrente: desenho.elevacaoLateralDeFrente(pose)
            case .legPressDeLado: desenho.legPressDeLado(pose)
            case .extensoraDeLado: desenho.extensoraDeLado(pose)
            case .panturrilhaDeLado: desenho.panturrilhaDeLado(pose)
            case .tricepsBarraDeLado: desenho.tricepsDeLado(pose, corda: false)
            case .tricepsCordaDeLado: desenho.tricepsDeLado(pose, corda: true)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ScrollView {
        ForEach([GuiaExercicio.legPress, .cadeiraExtensora, .panturrilhaEmPe, .tricepsNaPolia, .tricepsNaCorda], id: \.dicas[1].detalhe) { guia in
            ForEach(guia.dicas, id: \.titulo) { dica in
                HStack {
                    GuideFigure(pose: dica.de, cena: dica.cena, destaque: dica.destaque)
                    GuideFigure(pose: dica.para, cena: dica.cena, destaque: dica.destaque)
                }
                .frame(height: 200)
            }
        }
    }
    .background(Theme.Colors.background)
}
