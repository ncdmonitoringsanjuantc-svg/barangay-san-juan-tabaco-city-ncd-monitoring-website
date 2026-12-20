create policy health_articles_public_read
  on public.health_articles for select to anon
  using (is_published and archived_at is null);

create policy health_information_categories_public_read
  on public.health_information_categories for select to anon
  using (is_active);

grant select on public.health_articles, public.health_information_categories to anon;
grant select on storage.objects to anon;

create policy ncd_information_images_public_read
  on storage.objects for select to anon
  using (
    bucket_id = 'ncd-information'
    and exists (
      select 1
      from public.health_articles as article
      where article.image_path = name
        and article.is_published
        and article.archived_at is null
    )
  );
