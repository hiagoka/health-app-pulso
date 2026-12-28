# Pulso — Guia de arquitetura (iOS nativo)

> Este arquivo é a fonte da verdade do projeto. Leia inteiro antes de qualquer tarefa.
> Se uma instrução de tarefa entrar em conflito com este guia, pare e pergunte.

## 1. Produto

Pulso é um app de treino com IA. O usuário responde um onboarding (objetivo, nível,
dias por semana, equipamento), recebe um plano de treino gerado por IA, executa os
treinos registrando séries/cargas, e o plano se ajusta conforme o progresso.

Modelo de negócio: **freemium com assinatura**.
- Grátis: onboarding, 1 plano gerado, executar treino, histórico recente.
- Premium: ajuste semanal do plano pela IA, gerar novo plano, progresso completo
  (gráficos, recordes), substituir exercício com IA, integração Apple Health/Watch.

## 2. Stack (não trocar sem pedir)

| Camada | Tecnologia |
|---|---|
| Linguagem | Swift 6 (strict concurrency ligada) |
| UI | SwiftUI, iOS 17+ |
| Estado | `@Observable` (Observation). **Não** usar `ObservableObject`/`@Published`/Combine |
| Navegação | `NavigationStack` + enum de rotas tipado |
| Persistência local | SwiftData (offline-first) |
| Backend | Supabase (`supabase-swift`): Auth, Postgres, Edge Functions |
| IA | Somente via Edge Functions `generate-plan` e `adjust-plan` — **nunca** chamar LLM direto do app |
| Assinaturas | RevenueCat + RevenueCatUI (paywall) |
| Saúde | HealthKit (fase posterior) |
| Testes | Swift Testing (`import Testing`, `@Test`, `#expect`) |
| Dependências | Swift Package Manager apenas |

## 3. Arquitetura

Organização **por feature**, com MVVM leve e camadas bem separadas:

```
Pulso/
├── App/                    # PulsoApp.swift, AppContainer (injeção de dependências), RootView
├── DesignSystem/           # Cores, tipografia, espaçamentos, componentes reutilizáveis
│   ├── Theme.swift
│   └── Components/         # PrimaryButton, SelectableChip, StepProgress...
├── Domain/                 # Modelos puros e regras de negócio. SEM import SwiftUI/SwiftData
│   ├── Onboarding/         # Objetivo, Nivel, Equipamento, OnboardingData, validação
│   ├── Workout/            # Plano, Treino, Exercicio, Serie
│   └── Entitlement.swift   # free | premium
├── Data/                   # Implementações de acesso a dados
│   ├── Repositories/       # Protocolos + implementações (ex: PlanRepository)
│   ├── Local/              # @Model do SwiftData + mapeamento para Domain
│   ├── Remote/             # SupabaseClient, DTOs Codable, chamadas às edge functions
│   └── Sync/               # Fila outbox para sincronizar quando voltar a internet
├── Services/               # EntitlementService (RevenueCat), HealthService, etc.
├── Features/
│   ├── Onboarding/         # Views + OnboardingViewModel
│   ├── Plan/               # Geração e exibição do plano
│   ├── Workout/            # Execução do treino e log de séries
│   ├── Progress/           # Métricas e gráficos (Swift Charts)
│   └── Paywall/            # Tela de paywall e gating de recursos
└── Resources/              # Assets, Localizable, Info.plist
PulsoTests/                 # Espelha a estrutura acima
```

### Regras de dependência (obrigatórias)

- `Features` → `Domain`, `Services`, protocolos de `Data`. Nunca o contrário.
- `Domain` não depende de nada (nem SwiftUI, nem SwiftData, nem Supabase).
- Views **não** fazem chamadas de rede nem acessam SwiftData diretamente — sempre via ViewModel → Repository.
- Todo Repository e Service tem um **protocolo** + implementação real + implementação mock (para Previews e testes).
- Dependências são criadas no `AppContainer` e injetadas via `Environment` ou init. **Sem singletons** (`static let shared`) fora do `AppContainer`.

### ViewModels

- `@MainActor @Observable final class XxxViewModel`.
- Recebem dependências pelo `init` (protocolos, não tipos concretos).
- Expõem estado simples para a View (`isLoading`, `errorMessage`, dados prontos para exibir).
- Operações assíncronas com `async/await`; nada de callbacks ou Combine.

### Domínio (portado do projeto Expo)

Os valores `rawValue` devem bater **exatamente** com o backend (snake_case):

```swift
enum Objetivo: String, Codable, CaseIterable { case perdaPeso = "perda_peso", ganhoMassa = "ganho_massa", condicionamento, forca, saudeGeral = "saude_geral" }
enum Nivel: String, Codable, CaseIterable { case iniciante, intermediario, avancado }
enum Equipamento: String, Codable, CaseIterable { case nenhum, halteres, barraAnilhas = "barra_anilhas", maquinasAcademia = "maquinas_academia", elasticos, kettlebell }

struct OnboardingData: Codable, Equatable {
    var objetivo: Objetivo
    var nivel: Nivel
    var diasDisponiveis: Int      // 1...7
    var equipamento: [Equipamento] // mínimo 1
}
```

Validação fica no Domain (função pura por etapa, retornando erro com mensagem em português),
equivalente ao `validateOnboardingStep` do projeto antigo:
- "Selecione ao menos 1 dia por semana" / "No máximo 7 dias por semana"
- "Selecione ao menos um equipamento"

Labels de exibição ("Perda de peso", "Peso do corpo"...) ficam em uma extensão `displayName`
na camada de Feature/DesignSystem, não no enum de domínio.

## 4. Offline-first

- A fonte da verdade na tela é sempre o **SwiftData local**.
- Escritas vão primeiro para o local e entram na fila `Sync/Outbox`; um `SyncService` envia ao Supabase quando houver conexão.
- O treino **nunca** pode travar por falta de internet.
- Status premium fica em cache local (última resposta válida) para funcionar offline.

## 5. Monetização / Paywall

- `EntitlementService` (protocolo) expõe `var isPremium: Bool` observável e `func refresh() async`.
- Gating na UI: um único ponto (`PremiumGate` / modificador `.requiresPremium(feature:)`) que abre o paywall em sheet.
- Momentos do paywall: (1) após gerar o primeiro plano, (2) ao tentar ajustar/gerar novo plano, (3) progresso detalhado, (4) substituir exercício com IA.
- **Segurança:** o app nunca é a única verificação. As edge functions `generate-plan`/`adjust-plan`
  checam a tabela `entitlements` no Supabase (alimentada pelo webhook do RevenueCat) antes de chamar a IA.
- Paywall sempre com: benefícios, plano anual destacado, mensal, teste grátis, "Restaurar compras", Termos e Privacidade.

## 6. UI / Design

- Todo componente visual usa tokens do `Theme` (cores, espaçamento, raio, tipografia). Sem valores mágicos soltos.
- Suportar Dark Mode e Dynamic Type desde o início.
- Toda View tem `#Preview` usando mocks.
- Textos visíveis ao usuário em português (pt-BR), via String Catalog.
- Acessibilidade: `accessibilityLabel` em botões só com ícone.

## 7. Convenções de código

- Termos de domínio em português, iguais ao backend (`Objetivo`, `Nivel`, `diasDisponiveis`). Infra e código genérico em inglês (`Repository`, `ViewModel`, `isLoading`).
- Um tipo principal por arquivo; nome do arquivo = nome do tipo.
- `final class` por padrão; `struct` para modelos.
- Sem force unwrap (`!`) e sem `try!` fora de testes/previews.
- Erros tipados (`enum PlanError: LocalizedError`) com mensagens em português.
- Segredos (URL/chave do Supabase, chave RevenueCat) em `.xcconfig` fora do git — nunca hardcoded.

## 8. Definição de pronto

Uma tarefa só está pronta quando:
1. Compila sem warnings (incluindo concurrency).
2. Regras de negócio novas têm testes em Swift Testing.
3. Views novas têm `#Preview` funcionando com mocks.
4. Respeita as regras de dependência da seção 3.
5. Nada fora do escopo pedido foi alterado.

## 9. Como trabalhar comigo (IA)

- Antes de codar, apresente um **plano curto** (arquivos a criar/alterar) e espere aprovação em tarefas grandes.
- Trabalhe em passos pequenos: uma feature ou camada por vez.
- Não adicione bibliotecas novas sem perguntar.
- Não invente endpoints ou tabelas: se faltar contrato do backend, pergunte ou crie um protocolo + mock.
- Ao terminar, liste o que foi feito e o que ficou pendente.
- Mensagens de commit inteiras em inglês, no formato `tipo: descrição`, com o tipo e a descrição em minúsculas e o verbo no imperativo (`feat: show a shareable poster after the workout`, `fix: keep the plan when saving fails`). Tipos:
  - `feat`: algo novo que o usuário percebe.
  - `add`: peça nova de apoio, que ainda não muda o app sozinha (modelo, componente, migration, asset).
  - `fix`: correção de erro.
  - `style`: só aparência (cores, espaços, textos).
  - `refactor`: reorganiza o código sem mudar o comportamento.
  - `test`, `docs`, `chore`: testes, documentação e manutenção (configuração, dependências).
  - `merge`: junção de uma branch (`merge: carga-no-codigo`).
- Divida em commits pequenos, um por componente ou por tela, em vez de um commit grande cobrindo várias telas de uma vez. Ordene do que é base (tokens, modelos) pro que depende deles, pra cada commit compilar sozinho quando der.
