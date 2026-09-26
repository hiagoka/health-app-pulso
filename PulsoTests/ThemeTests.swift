import Testing
@testable import Pulso

struct ThemeTests {
    @Test func espacamentoCresceEmOrdem() {
        let valores = [
            Theme.Spacing.xs, Theme.Spacing.sm, Theme.Spacing.md,
            Theme.Spacing.lg, Theme.Spacing.xl,
        ]
        #expect(valores == valores.sorted())
    }

    @Test func raiosCrescemEmOrdem() {
        let valores = [Theme.Radius.sm, Theme.Radius.md, Theme.Radius.lg, Theme.Radius.pill]
        #expect(valores == valores.sorted())
    }
}
