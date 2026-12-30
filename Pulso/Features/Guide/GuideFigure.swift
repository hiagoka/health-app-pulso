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
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ScrollView {
        ForEach([GuiaExercicio.agachamento, .stiff, .supinoComHalteres, .puxadaPelaFrente], id: \.dicas[0].detalhe) { guia in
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
