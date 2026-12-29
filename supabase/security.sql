-- Run once, after schema.sql.

-- 1) Students can never read student_id.
revoke select on public.reviews from anon, authenticated;
grant select (id, professor_id, course_id, teaching, fairness, interaction,
  pros, cons, status, created_at, moderated_at) on public.reviews to authenticated;
drop policy if exists "students read approved reviews and admins all" on public.reviews;
create policy "read approved or admin" on public.reviews for select to authenticated
  using (status = 'approved' or public.is_admin());

-- 2) The professor must teach the reviewed course.
drop policy if exists "students submit own pending reviews" on public.reviews;
create policy "students submit own pending reviews" on public.reviews for insert to authenticated
  with check (
    student_id = auth.uid() and status = 'pending'
    and exists (select 1 from public.professor_courses pc
      where pc.professor_id = reviews.professor_id and pc.course_id = reviews.course_id)
  );

-- 3) University email only, enforced by the database.
create or replace function public.check_email_domain()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  -- CHANGE THIS to the official student email domain.
  if lower(split_part(new.email, '@', 2)) <> 'CHANGE-ME.edu.sa' then
    raise exception 'university email required';
  end if;
  return new;
end;
$$;
drop trigger if exists check_email_domain on auth.users;
create trigger check_email_domain before insert or update of email on auth.users
for each row execute procedure public.check_email_domain();
