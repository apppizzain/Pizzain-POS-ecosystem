alter table public.orders
  add column if not exists driver_search_retries integer not null default 0;

create or replace function public.limit_customer_driver_search_retry()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if TG_OP = 'INSERT' then
    new.driver_search_retries := 0;
    return new;
  end if;

  new.driver_search_retries := old.driver_search_retries;
  if old.customer_order_type = 'DELIVERY'
    and old.customer_order_status = 'NO_DRIVER_AVAILABLE'
    and new.customer_order_status = 'SEARCHING_DRIVER' then
    if old.driver_search_retries >= 1 then
      raise exception 'Pencarian ulang driver sudah digunakan' using errcode = '23514';
    end if;
    new.driver_search_retries := 1;
  end if;
  return new;
end;
$$;

drop trigger if exists limit_customer_driver_search_retry on public.orders;
create trigger limit_customer_driver_search_retry
before insert or update of customer_order_status, driver_search_retries on public.orders
for each row execute function public.limit_customer_driver_search_retry();
