-- Status de assinatura por usuário, alimentada pelo webhook
-- revenuecat-webhook e consultada por generate-plan antes de liberar uma
-- geração de plano para quem não é premium. `user_id` é o app_user_id do
-- RevenueCat (texto, não um UUID do Supabase Auth — o app ainda não tem
-- Auth de verdade, ver AppUserID.swift no client).
create table if not exists public.entitlements (
  user_id text primary key,
  is_premium boolean not null default false,
  expires_at timestamptz,
  -- Preenchido por generate-plan na primeira geração bem-sucedida de um
  -- usuário free; usado para bloquear a segunda geração em diante com 403.
  free_generation_used_at timestamptz,
  updated_at timestamptz not null default now()
);

comment on table public.entitlements is
  'Status de assinatura por app_user_id do RevenueCat. Só as Edge Functions (service role) leem/escrevem — RLS fica ligado sem nenhuma política, trancando o acesso direto do client.';

alter table public.entitlements enable row level security;
