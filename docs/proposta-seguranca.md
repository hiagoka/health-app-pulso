# Proposta de segurança do backend

Só proposta: nada aqui foi implementado. Os itens marcados como **Decisão** dependem do usuário.

## Resumo

| Problema | Risco hoje | Proposta |
| --- | --- | --- |
| `x-pulso-user-id` pode ser forjado | Inventar um id novo a cada chamada dá gerações de IA ilimitadas. Quem descobrir o id de um assinante usa o premium dele | Supabase Auth anônimo, com o id lido do JWT |
| `workout_sessions` sem RLS e sem dono | Se a tabela estiver exposta na API, a chave pública do app basta para ler, alterar ou apagar treinos de todos | Ligar RLS já, depois adicionar `user_id` |
| `expires_at` nunca é verificado | Se o evento `EXPIRATION` se perder, o premium dura para sempre | Checar a data no gateway, com folga |
| `TRANSFER` é rejeitado | Quem restaura a compra em outro id fica sem premium no servidor, e o id antigo continua premium | Tratar o evento à parte e consultar a RevenueCat |

## 1. Identidade

O header é aceito sem prova nenhuma por `generate-plan`, `adjust-plan` e `substitute-exercise`.
Adivinhar o id de outra pessoa é difícil, porque é um UUID aleatório. O abuso fácil é inventar ids.

Proposta:

1. Ligar o login anônimo do Supabase Auth. O app cria a sessão na primeira abertura, sem tela nova.
2. As functions passam a exigir o JWT, validam a assinatura e usam o `sub` como id do usuário. O
   header deixa de ser lido.
3. O app chama `Purchases.logIn` com o mesmo id, para os webhooks chegarem com ele.
4. Transição: aceitar header e JWT por um período curto e depois remover o header.

O login anônimo sozinho não impede criar várias contas. Para isso, somar limite de criação por IP e,
se necessário, App Attest, que prova que a chamada veio do app em um aparelho real.

**Decisão:** usar login anônimo ou exigir Sign in with Apple. O anônimo não atrapalha o onboarding,
mas perder a sessão significa perder o histórico do servidor. O módulo `Auth` faz parte do
`supabase-swift` que já usamos, mas seria um produto novo no `project.yml`.

## 2. workout_sessions

Passo imediato, sem depender do Auth: uma migration com
`alter table public.workout_sessions enable row level security`, sem nenhuma política. É o mesmo que
já existe em `entitlements`. A function usa a service role e continua funcionando.

Isso fecha o acesso direto à tabela, mas `sync-workout-logs` ainda aceita qualquer sessão de qualquer
um. Com o Auth pronto:

1. Adicionar `user_id`, preenchido pela function a partir do JWT, nunca do body.
2. Recusar o upsert quando o `id` já pertence a outro usuário.
3. Criar índice por `user_id` e, se o app for ler a tabela, política `user_id = auth.uid()`.

**Decisão:** o que fazer com as linhas antigas, que não têm dono: apagar ou deixar o app reenviar.

## 3. expires_at

Hoje o gateway lê só `is_premium`. A proposta é considerar premium quando `is_premium` for verdadeiro
e `expires_at` for nulo ou ainda não tiver passado, contando uma folga. A regra fica em
`entitlementGateway.ts`, que as três functions já usam.

Cuidados:

- `expires_at` nulo precisa continuar valendo, porque a RevenueCat usa nulo em compras vitalícias.
- `BILLING_ISSUE` traz `grace_period_expiration_at_ms`. Hoje gravamos só `expiration_at_ms`. No
  exemplo da documentação ele já passou quando o evento é enviado, então checar a data sem tratar a
  carência cortaria um assinante que ainda tem direito. Gravar a maior das duas datas.
- A folga cobre o atraso do webhook de renovação. A RevenueCat tenta de novo até 5 vezes, em uma
  janela de cerca de 80 minutos.

**Decisão:** o tamanho da folga. Sugestão: 24 horas.

## 4. TRANSFER

Confirmado na documentação da RevenueCat: o evento não traz `app_user_id`, `entitlement_ids` nem
`expiration_at_ms`. Os usuários vêm em `transferred_from` e `transferred_to`, que são listas de ids.

O schema atual exige `app_user_id`, então o evento recebe 400. A RevenueCat repete até 5 vezes e
desiste. Tornar o campo opcional não basta: sem `entitlement_ids`, o handler ignoraria o evento.

Proposta:

1. Validar `TRANSFER` com um schema próprio.
2. Para cada id das duas listas, consultar `GET /subscribers` da RevenueCat e gravar o estado real.
   A própria documentação recomenda essa consulta depois de qualquer webhook.
3. Se a consulta falhar, responder 502 para a RevenueCat tentar de novo.

Alternativa sem chamada externa: copiar `is_premium` e `expires_at` do id antigo para o novo e
revogar o antigo. É mais simples, mas erra se a linha de origem estiver ausente ou desatualizada.

A documentação também avisa que um evento pode chegar mais de uma vez e não garante a ordem. Consultar
o estado atual resolve os dois casos.

**Decisão:** a consulta exige uma chave secreta da RevenueCat nas functions.

## Ordem sugerida

1. RLS em `workout_sessions`. Uma linha, sem mudança no app.
2. `TRANSFER` e carência de `BILLING_ISSUE` no webhook.
3. Checagem de `expires_at`, só depois do item 2, para não cortar assinantes válidos.
4. Auth anônimo, depois `user_id` em `workout_sessions` e fim do header.

## Fontes

- [Event types and fields](https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields)
- [Sample events](https://www.revenuecat.com/docs/integrations/webhooks/sample-events)
- [Webhooks](https://www.revenuecat.com/docs/integrations/webhooks)
