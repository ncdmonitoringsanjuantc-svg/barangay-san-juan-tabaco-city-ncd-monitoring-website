drop trigger if exists announcements_notify_on_publish on public.announcements;
drop trigger if exists ncd_records_notify_on_review on public.ncd_records;

drop function if exists public.notify_announcement_publication();
drop function if exists public.notify_ncd_record_review();
