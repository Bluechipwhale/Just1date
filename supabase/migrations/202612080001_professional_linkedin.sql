-- Optional professional identity link. Registration never touches this field.
alter table public.profiles add column if not exists linkedin_url text not null default '';

create or replace function public.profile_projection(target uuid) returns jsonb language sql stable security definer set search_path=public,pg_temp as $$
 select jsonb_build_object('user_id',p.user_id,'display_name',p.display_name,'age',extract(year from age(u.date_of_birth))::int,'gender',p.gender,'city',p.city,'bio',p.bio,'profession',p.profession,'education',p.education,'linkedin_url',p.linkedin_url,'goal',p.goal,'values',p.values,'communication',p.communication,'personality',p.personality,'lifestyle',coalesce(l.preferences,'{}'::jsonb),'interests',coalesce((select jsonb_agg(i.code order by i.code) from public.profile_interests pi join public.interests i on i.id=pi.interest_id where pi.user_id=p.user_id),'[]'::jsonb),'prompts',coalesce((select jsonb_agg(jsonb_build_object('question',question,'answer',answer) order by position) from public.profile_prompts where user_id=p.user_id),'[]'::jsonb),'photo_keys',coalesce((select jsonb_agg(storage_key order by position) from public.profile_photos where user_id=p.user_id and moderation_status='approved'),'[]'::jsonb),'verified',exists(select 1 from public.profile_verifications v where v.user_id=p.user_id and v.method='selfie' and v.revoked_at is null)) from public.profiles p join public.users u on u.id=p.user_id left join public.lifestyle_preferences l on l.user_id=p.user_id where p.user_id=target
$$;

create or replace function public.rpc_save_profile(payload jsonb) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare actor uuid:=public.require_actor(); count_interests int; done int; has_photo boolean;
begin
 if length(payload->>'display_name') not between 2 and 50 or length(payload->>'bio') not between 20 and 1000 or length(payload->>'city') not between 2 and 100 or jsonb_array_length(payload->'interests') not between 3 and 20 or jsonb_array_length(payload->'prompts')>3 then raise exception 'INVALID_PROFILE'; end if;
 select count(distinct i.code) into count_interests from public.interests i where active and code in (select jsonb_array_elements_text(payload->'interests'));
 if count_interests<>jsonb_array_length(payload->'interests') then raise exception 'INVALID_INTERESTS'; end if;
 update public.profiles set display_name=payload->>'display_name',gender=payload->>'gender',city=payload->>'city',bio=payload->>'bio',profession=left(payload->>'profession',100),education=left(payload->>'education',100),linkedin_url=left(coalesce(payload->>'linkedin_url',''),300),goal=payload->>'goal',values=array(select jsonb_array_elements_text(payload->'values')),communication=left(payload->>'communication',50),personality=array(select jsonb_array_elements_text(payload->'personality')),updated_at=now() where user_id=actor;
 update public.lifestyle_preferences set preferences=payload->'lifestyle',updated_at=now() where user_id=actor;
 delete from public.profile_interests where user_id=actor;
 insert into public.profile_interests(user_id,interest_id) select actor,id from public.interests where code in(select jsonb_array_elements_text(payload->'interests'));
 delete from public.profile_prompts where user_id=actor;
 insert into public.profile_prompts(user_id,question,answer,position) select actor,item->>'question',item->>'answer',(ord-1)::int from jsonb_array_elements(payload->'prompts') with ordinality as t(item,ord);
 has_photo:=exists(select 1 from public.profile_photos where user_id=actor and moderation_status='approved'); done:=case when has_photo then 100 else 88 end;
 update public.profiles set completion=done where user_id=actor;
 update public.users set status=case when has_photo and exists(select 1 from auth.users where id=actor and email_confirmed_at is not null) then 'ACTIVE'::public.account_status else 'PROFILE_COMPLETED'::public.account_status end,updated_at=now() where id=actor;
 insert into public.analytics_events(user_id,event) values(actor,'profile_completed');
 return public.rpc_me();
end $$;
