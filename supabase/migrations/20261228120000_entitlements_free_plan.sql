-- Guarda o plano da geração grátis, para devolver o mesmo plano quando a
-- resposta de generate-plan não chega ao app e ele tenta de novo. Fica na
-- mesma linha de free_generation_used_at de propósito: os dois são gravados
-- num único upsert, então uma falha ao guardar nunca gasta a geração.
alter table public.entitlements add column if not exists free_plan jsonb;

comment on column public.entitlements.free_plan is
  'TrainingPlan (JSON) da geração grátis, gravado por generate-plan junto com free_generation_used_at. Nulo para quem nunca usou a geração grátis ou a usou antes desta coluna existir.';
