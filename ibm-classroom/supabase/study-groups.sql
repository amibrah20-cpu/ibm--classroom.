-- IBM CLASSROOM: Study Groups migration
-- Run after supabase/schema.sql in the Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.study_groups (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null unique references public.conversations(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 60),
  subject text not null default 'General study',
  description text not null default '',
  privacy text not null default 'invite' check (privacy in ('invite','public')),
  invite_code text not null unique,
  created_by uuid not null references public.profiles(id) on delete cascade,
  join_approval boolean not null default true,
  allow_member_invites boolean not null default false,
  allow_member_messages boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.study_group_members (
  group_id uuid not null references public.study_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  member_role text not null default 'member' check (member_role in ('owner','moderator','member')),
  joined_at timestamptz not null default now(),
  primary key(group_id,user_id)
);

create table if not exists public.study_group_join_requests (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check(status in ('pending','approved','declined')),
  created_at timestamptz not null default now(),
  unique(group_id,user_id)
);

create index if not exists study_group_members_user_idx on public.study_group_members(user_id);
create index if not exists study_groups_invite_code_idx on public.study_groups(invite_code);

alter table public.study_groups enable row level security;
alter table public.study_group_members enable row level security;
alter table public.study_group_join_requests enable row level security;

grant select, update on public.study_groups to authenticated;
grant select on public.study_group_members to authenticated;
grant select on public.study_group_join_requests to authenticated;

create policy "members and public groups can be viewed" on public.study_groups
for select to authenticated using (
  privacy='public' or exists(select 1 from public.study_group_members m where m.group_id=id and m.user_id=auth.uid())
);
create policy "group owners can update settings" on public.study_groups
for update to authenticated using (created_by=auth.uid()) with check (created_by=auth.uid());
create policy "members can view group membership" on public.study_group_members
for select to authenticated using (
  user_id=auth.uid() or exists(select 1 from public.study_group_members mine where mine.group_id=study_group_members.group_id and mine.user_id=auth.uid())
);
create policy "requester or group owner can view join requests" on public.study_group_join_requests
for select to authenticated using (
  user_id=auth.uid() or exists(select 1 from public.study_groups g where g.id=group_id and g.created_by=auth.uid())
);

create or replace function public.create_study_group(
  p_name text, p_subject text, p_description text default '', p_privacy text default 'invite',
  p_join_approval boolean default true, p_allow_member_invites boolean default false,
  p_allow_member_messages boolean default true
) returns uuid language plpgsql security definer set search_path=public as $$
declare v_group uuid; v_conversation uuid; v_code text;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if char_length(trim(p_name)) < 2 or char_length(trim(p_name)) > 60 then raise exception 'Group name must be 2–60 characters'; end if;
  if p_privacy not in ('invite','public') then raise exception 'Invalid group visibility'; end if;
  insert into public.conversations(kind,title) values('group',trim(p_name)) returning id into v_conversation;
  v_code := 'IBM-' || upper(substr(encode(gen_random_bytes(5),'hex'),1,8));
  insert into public.study_groups(conversation_id,name,subject,description,privacy,invite_code,created_by,join_approval,allow_member_invites,allow_member_messages)
  values(v_conversation,trim(p_name),coalesce(nullif(trim(p_subject),''),'General study'),coalesce(p_description,''),p_privacy,v_code,auth.uid(),p_join_approval,p_allow_member_invites,p_allow_member_messages)
  returning id into v_group;
  insert into public.study_group_members(group_id,user_id,member_role) values(v_group,auth.uid(),'owner');
  insert into public.conversation_members(conversation_id,user_id) values(v_conversation,auth.uid());
  return v_group;
end $$;
grant execute on function public.create_study_group(text,text,text,text,boolean,boolean,boolean) to authenticated;

create or replace function public.join_study_group(p_invite_code text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare g public.study_groups; v_existing boolean;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  select * into g from public.study_groups where invite_code=upper(trim(p_invite_code));
  if not found then raise exception 'Group invite code not found'; end if;
  select exists(select 1 from public.study_group_members where group_id=g.id and user_id=auth.uid()) into v_existing;
  if v_existing then return jsonb_build_object('status','member','group_id',g.id); end if;
  if g.privacy='invite' and g.invite_code<>upper(trim(p_invite_code)) then raise exception 'Invalid invite'; end if;
  if g.join_approval then
    insert into public.study_group_join_requests(group_id,user_id) values(g.id,auth.uid()) on conflict(group_id,user_id) do update set status='pending';
    return jsonb_build_object('status','pending','group_id',g.id);
  end if;
  insert into public.study_group_members(group_id,user_id) values(g.id,auth.uid());
  insert into public.conversation_members(conversation_id,user_id) values(g.conversation_id,auth.uid()) on conflict do nothing;
  return jsonb_build_object('status','joined','group_id',g.id);
end $$;
grant execute on function public.join_study_group(text) to authenticated;

create or replace function public.review_study_group_join_request(p_request_id uuid,p_approve boolean)
returns void language plpgsql security definer set search_path=public as $$
declare r public.study_group_join_requests; g public.study_groups;
begin
  select * into r from public.study_group_join_requests where id=p_request_id for update;
  if not found then raise exception 'Request not found'; end if;
  select * into g from public.study_groups where id=r.group_id;
  if g.created_by<>auth.uid() then raise exception 'Only the group owner can review requests'; end if;
  update public.study_group_join_requests set status=case when p_approve then 'approved' else 'declined' end where id=p_request_id;
  if p_approve then
    insert into public.study_group_members(group_id,user_id) values(g.id,r.user_id) on conflict do nothing;
    insert into public.conversation_members(conversation_id,user_id) values(g.conversation_id,r.user_id) on conflict do nothing;
  end if;
end $$;
grant execute on function public.review_study_group_join_request(uuid,boolean) to authenticated;

-- Realtime group chat uses the existing messages table and conversation_members membership.
-- Ensure messages is enabled in Supabase Realtime publication as described in the Stage 3 guide.

-- Replace the Stage 2 insert policy so group owners can lock group chat.
drop policy if exists "members can send own messages" on public.messages;
create policy "members can send permitted messages" on public.messages
for insert to authenticated with check (
  sender_id=auth.uid() and exists(
    select 1 from public.conversation_members cm
    where cm.conversation_id=messages.conversation_id and cm.user_id=auth.uid()
  ) and (
    not exists(select 1 from public.study_groups sg where sg.conversation_id=messages.conversation_id)
    or exists(select 1 from public.study_groups sg where sg.conversation_id=messages.conversation_id and (sg.allow_member_messages=true or sg.created_by=auth.uid()))
  )
);
