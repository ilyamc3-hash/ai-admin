-- Патч для кабинета владельца: привязка аккаунта Supabase Auth + RLS.
-- Бот работает через service_role и RLS не замечает. Кабинет ходит с anon key + auth.

alter table tenants add column if not exists owner_user_id uuid references auth.users(id);

alter table tenants  enable row level security;
alter table services enable row level security;
alter table faq      enable row level security;
alter table bookings enable row level security;
alter table dialogs  enable row level security;

-- Владелец видит и редактирует только свой салон
create policy "owner reads own tenant" on tenants
  for select using (owner_user_id = auth.uid());
create policy "owner updates own tenant" on tenants
  for update using (owner_user_id = auth.uid());

-- Хелпер-условие для дочерних таблиц
-- (tenant_id принадлежит салону текущего пользователя)

create policy "owner all services" on services for all
  using (tenant_id in (select id from tenants where owner_user_id = auth.uid()))
  with check (tenant_id in (select id from tenants where owner_user_id = auth.uid()));

create policy "owner all faq" on faq for all
  using (tenant_id in (select id from tenants where owner_user_id = auth.uid()))
  with check (tenant_id in (select id from tenants where owner_user_id = auth.uid()));

create policy "owner read bookings" on bookings for select
  using (tenant_id in (select id from tenants where owner_user_id = auth.uid()));
create policy "owner update bookings" on bookings for update
  using (tenant_id in (select id from tenants where owner_user_id = auth.uid()));

create policy "owner read dialogs" on dialogs for select
  using (tenant_id in (select id from tenants where owner_user_id = auth.uid()));

-- Онбординг клиента:
-- 1. В Supabase Auth создаёшь пользователя (email + пароль) для владельца
-- 2. Прописываешь его uuid в tenants.owner_user_id
-- 3. Отдаёшь владельцу ссылку на кабинет и логин/пароль
