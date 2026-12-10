-- Audio calling is available to every active member; video calling is a paid entitlement.
update public.subscription_plans
set entitlements = entitlements || '{"video_calls":true}'::jsonb
where code in ('plus','premium');
