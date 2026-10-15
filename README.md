# Pulso

App de treino com IA, em iOS nativo (SwiftUI, iOS 17+, Swift 6). O usuário responde um onboarding,
recebe um plano gerado por IA, executa os treinos registrando séries e cargas, e o plano se ajusta
conforme o progresso. Modelo freemium com assinatura.

O guia de arquitetura e as regras do projeto estão no [`CLAUDE.md`](CLAUDE.md). Leia antes de
qualquer tarefa.

## Estrutura

| Pasta | Conteúdo |
| --- | --- |
| `Pulso/` | Código do app, organizado por feature (`App`, `DesignSystem`, `Domain`, `Data`, `Services`, `Features`, `Resources`) |
| `PulsoTests/` | Testes com Swift Testing |
| `supabase/functions/` | Edge Functions em Deno (`generate-plan`, `adjust-plan`, `substitute-exercise`, e as de sync e webhook). A chave da IA vive só aqui |
| `project.yml` | Especificação do projeto Xcode, usada pelo XcodeGen |

## Como abrir

O `Pulso.xcodeproj` é gerado a partir do `project.yml`.

```bash
brew install xcodegen
xcodegen generate
open Pulso.xcodeproj
```

## Testes

```bash
xcodebuild test -project Pulso.xcodeproj -scheme Pulso \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

Os testes da Edge Function rodam com Deno. Veja o README de cada uma em `supabase/functions/`.

## Status

Esqueleto do app pronto: `AppContainer`, `Theme` e os componentes `PrimaryButton`,
`SelectableChip` e `StepProgress`. Ainda sem lógica de negócio.
