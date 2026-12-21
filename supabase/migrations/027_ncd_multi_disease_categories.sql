alter table public.ncd_records
  drop constraint if exists ncd_records_map_patient_fields_check;

alter table public.ncd_records
  add constraint ncd_records_map_patient_fields_check
  check (
    (
      first_name is null
      and last_name is null
      and purok is null
      and birth_date is null
      and maintenance is null
    )
    or (
      household_reference is not null
      and household_reference ~ '^H-(0[1-9]|[1-9][0-9]+)$'
      and nullif(btrim(first_name), '') is not null
      and char_length(first_name) <= 100
      and nullif(btrim(last_name), '') is not null
      and char_length(last_name) <= 100
      and nullif(btrim(disease_category), '') is not null
      and char_length(disease_category) <= 500
      and purok is not null
      and purok in ('Purok 1', 'Purok 2', 'Purok 3', 'Purok 4', 'Purok 5', 'Purok 6')
      and birth_date is not null
      and nullif(btrim(maintenance), '') is not null
      and char_length(maintenance) <= 500
    )
  );
