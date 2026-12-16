create or replace function public.siminar_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.users
    where user_id = auth.uid() and lower(role) = 'admin'
  );
$$;

grant execute on function public.siminar_is_admin() to authenticated;

alter table public.support_tickets enable row level security;

drop policy if exists "admin can read all tickets" on public.support_tickets;
create policy "admin can read all tickets"
  on public.support_tickets for select
  to authenticated
  using (public.siminar_is_admin());

drop policy if exists "admin can update tickets" on public.support_tickets;
create policy "admin can update tickets"
  on public.support_tickets for update
  to authenticated
  using (public.siminar_is_admin())
  with check (public.siminar_is_admin());

drop policy if exists "user can read own tickets" on public.support_tickets;
create policy "user can read own tickets"
  on public.support_tickets for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "user can create own tickets" on public.support_tickets;
create policy "user can create own tickets"
  on public.support_tickets for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "admin can read users" on public.users;
create policy "admin can read users"
  on public.users for select
  to authenticated
  using (public.siminar_is_admin());

drop policy if exists "admin can update seminars" on public.seminars;
create policy "admin can update seminars"
  on public.seminars for update
  to authenticated
  using (public.siminar_is_admin())
  with check (public.siminar_is_admin());

create or replace function public.siminar_notify_ticket_reply()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status text;
begin
  if new.admin_reply is not distinct from old.admin_reply
     and new.status is not distinct from old.status then
    return new;
  end if;

  v_status := case new.status
    when 'open' then 'Menunggu'
    when 'in_progress' then 'Diproses'
    when 'resolved' then 'Selesai'
    when 'closed' then 'Ditutup'
    else new.status
  end;

  insert into public.notifications
    (user_id, title, message, notification_type, reference_id, is_read, created_at)
  values (
    new.user_id,
    'Pengaduan ditanggapi admin',
    coalesce(nullif(trim(new.admin_reply), ''), 'Status pengaduan "' || new.subject || '" kini ' || v_status || '.'),
    'support_ticket',
    case when new.ticket_id::text ~ '^\d+$' then new.ticket_id::text::bigint end,
    false,
    now()
  );
  return new;
end;
$$;

drop trigger if exists trg_siminar_notify_ticket_reply on public.support_tickets;
create trigger trg_siminar_notify_ticket_reply
  after update on public.support_tickets
  for each row execute function public.siminar_notify_ticket_reply();

create or replace function public.siminar_notify_admin_new_report()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_title text;
begin
  select title into v_title from public.seminars where seminar_id = new.seminar_id;

  insert into public.notifications
    (user_id, title, message, notification_type, reference_id, is_read, created_at)
  select
    u.user_id,
    'Laporan seminar baru',
    '"' || coalesce(v_title, 'Seminar') || '" dilaporkan: ' || coalesce(new.report_reason, '-'),
    'report',
    new.seminar_id,
    false,
    now()
  from public.users u
  where lower(u.role) = 'admin';
  return new;
end;
$$;

drop trigger if exists trg_siminar_notify_admin_new_report on public.reports;
create trigger trg_siminar_notify_admin_new_report
  after insert on public.reports
  for each row execute function public.siminar_notify_admin_new_report();

create or replace function public.siminar_notify_admin_new_ticket()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications
    (user_id, title, message, notification_type, reference_id, is_read, created_at)
  select
    u.user_id,
    'Pengaduan baru',
    coalesce(new.subject, 'Pengaduan pengguna'),
    'support_ticket',
    case when new.ticket_id::text ~ '^\d+$' then new.ticket_id::text::bigint end,
    false,
    now()
  from public.users u
  where lower(u.role) = 'admin';
  return new;
end;
$$;

drop trigger if exists trg_siminar_notify_admin_new_ticket on public.support_tickets;
create trigger trg_siminar_notify_admin_new_ticket
  after insert on public.support_tickets
  for each row execute function public.siminar_notify_admin_new_ticket();

create or replace function public.admin_reply_ticket(
  p_ticket_id uuid,
  p_reply text,
  p_status text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Hanya admin yang dapat menanggapi pengaduan.'
      using errcode = '42501';
  end if;
  if p_status not in ('open', 'in_progress', 'resolved', 'closed') then
    raise exception 'Status pengaduan tidak valid.';
  end if;

  update public.support_tickets
  set status = p_status,
      admin_reply = coalesce(nullif(trim(p_reply), ''), admin_reply),
      updated_at = now()
  where ticket_id = p_ticket_id;

  if not found then
    raise exception 'Pengaduan tidak ditemukan.';
  end if;
end;
$$;

grant execute on function public.admin_reply_ticket(uuid, text, text) to authenticated;
