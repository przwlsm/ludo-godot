-- Cap a cloud save by its real size. pg_column_size measured the stored
-- (compressed) value, so a very repetitive save of many megabytes could pass.
-- A save is a few KB; 256 KB of JSON text is far above any real one.

alter table public.saves drop constraint if exists saves_data_size;
alter table public.saves add constraint saves_data_size
  check (octet_length(data::text) <= 262144);
