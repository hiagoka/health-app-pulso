import Testing
@testable import Pulso

struct PesoAcademiaTests {
    // Os mesmos casos de `gymLoad.test.ts`, no servidor.
    @Test(arguments: [
        [0.5, 1, 1, 1, 1], [1, 1, 2, 1, 1], [10.5, 10, 11, 10, 10], [19.7, 19, 20, 19, 20],
        [20, 20, 22.5, 19, 20], [22.5, 22.5, 25, 20, 22.5], [42, 40, 42.5, 40, 42.5], [0.7 * 50, 35, 37.5, 32.5, 35],
    ] as [[Double]])
    func soPesosQueExistem(caso: [Double]) {
        #expect(PesoAcademia.abaixo(de: caso[0]) == caso[1])
        #expect(PesoAcademia.proximo(de: caso[0]) == caso[2])
        #expect(PesoAcademia.anterior(de: caso[0]) == caso[3])
        #expect(PesoAcademia.perto(de: caso[0]) == caso[4])
    }
}
