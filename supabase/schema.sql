-- Run this script in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  role text not null default 'student' check (role in ('student','admin')),
  created_at timestamptz not null default now()
);
create table if not exists public.colleges (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.professors (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  college_id uuid references public.colleges(id) on delete set null,
  created_at timestamptz not null default now()
);
create table if not exists public.courses (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  college_id uuid references public.colleges(id) on delete set null,
  created_at timestamptz not null default now(),
  unique(name, college_id)
);
create table if not exists public.professor_courses (
  professor_id uuid not null references public.professors(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  primary key(professor_id, course_id)
);
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  professor_id uuid not null references public.professors(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  teaching int not null check (teaching between 1 and 5),
  fairness int not null check (fairness between 1 and 5),
  interaction int not null check (interaction between 1 and 5),
  pros text check (char_length(pros) <= 700),
  cons text check (char_length(cons) <= 700),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  moderated_at timestamptz,
  created_at timestamptz not null default now(),
  unique(student_id, professor_id, course_id)
);
create table if not exists public.review_reports (
  id uuid primary key default gen_random_uuid(),
  review_id uuid not null references public.reviews(id) on delete cascade,
  reporter_id uuid not null references auth.users(id) on delete cascade,
  reason text not null check (char_length(reason) between 3 and 500),
  created_at timestamptz not null default now(),
  unique(review_id, reporter_id)
);

-- Automatically create a student profile on sign-up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id,email,role) values(new.id,new.email,'student')
  on conflict (id) do update set email = excluded.email;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- Keep student identity private: students can insert their own review, but cannot read student_id.
-- Admins can see all columns for moderation. Approved reviews are readable to authenticated students.
alter table public.profiles enable row level security;
alter table public.colleges enable row level security;
alter table public.professors enable row level security;
alter table public.courses enable row level security;
alter table public.professor_courses enable row level security;
alter table public.reviews enable row level security;
alter table public.review_reports enable row level security;

create policy "profile owner or admin reads profile" on public.profiles for select to authenticated using (id = auth.uid() or public.is_admin());
create policy "admin manages profiles" on public.profiles for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "authenticated read colleges" on public.colleges for select to authenticated using (true);
create policy "admin manages colleges" on public.colleges for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "authenticated read professors" on public.professors for select to authenticated using (true);
create policy "admin manages professors" on public.professors for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "authenticated read courses" on public.courses for select to authenticated using (true);
create policy "admin manages courses" on public.courses for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "authenticated read professor courses" on public.professor_courses for select to authenticated using (true);
create policy "admin manages professor courses" on public.professor_courses for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "students read approved reviews and admins all" on public.reviews for select to authenticated using (status = 'approved' or public.is_admin() or student_id = auth.uid());
create policy "students submit own pending reviews" on public.reviews for insert to authenticated with check (student_id = auth.uid() and status = 'pending');
create policy "admins moderate reviews" on public.reviews for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "students report reviews" on public.review_reports for insert to authenticated with check (reporter_id = auth.uid());
create policy "admins read reports" on public.review_reports for select to authenticated using (public.is_admin());
create policy "admins manage reports" on public.review_reports for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- The frontend needs the related college and course labels.
create or replace view public.professors_with_courses with (security_invoker = true) as
select p.id,p.name,p.college_id,
       jsonb_build_object('name',cl.name) as colleges,
       coalesce(jsonb_agg(jsonb_build_object('id',c.id,'name',c.name)) filter (where c.id is not null),'[]'::jsonb) as courses
from public.professors p
left join public.colleges cl on cl.id=p.college_id
left join public.professor_courses pc on pc.professor_id=p.id
left join public.courses c on c.id=pc.course_id
group by p.id,cl.name;


-- Optional demo records based on the supplied requirements. Run once after schema setup.
insert into public.colleges(name) values ('الحاسب'),('الهندسة'),('الطب'),('إدارة الأعمال') on conflict do nothing;
insert into public.professors(name,college_id)
select v.professor,c.id from (values
 ('د. أحمد (مثال)','الحاسب'),('د. سعد (مثال)','الحاسب'),('د. خالد (مثال)','الهندسة'),
 ('د. ناصر (مثال)','الطب'),('د. فهد (مثال)','إدارة الأعمال')
) as v(professor,college_name) join public.colleges c on c.name=v.college_name
where not exists(select 1 from public.professors p where p.name=v.professor);
insert into public.courses(name,college_id)
select v.course,c.id from (values
 ('البرمجة 1','الحاسب'),('هياكل البيانات','الحاسب'),('قواعد البيانات','الحاسب'),('هندسة البرمجيات','الحاسب'),
 ('الدوائر الكهربائية','الهندسة'),('الإلكترونيات','الهندسة'),('علم التشريح','الطب'),('علم وظائف الأعضاء','الطب'),
 ('مبادئ الإدارة','إدارة الأعمال'),('التسويق','إدارة الأعمال')
) as v(course,college_name) join public.colleges c on c.name=v.college_name on conflict do nothing;
insert into public.professor_courses(professor_id,course_id)
select p.id,c.id from (values
 ('د. أحمد (مثال)','البرمجة 1'),('د. أحمد (مثال)','هياكل البيانات'),('د. سعد (مثال)','قواعد البيانات'),
 ('د. سعد (مثال)','هندسة البرمجيات'),('د. خالد (مثال)','الدوائر الكهربائية'),('د. خالد (مثال)','الإلكترونيات'),
 ('د. ناصر (مثال)','علم التشريح'),('د. ناصر (مثال)','علم وظائف الأعضاء'),('د. فهد (مثال)','مبادئ الإدارة'),('د. فهد (مثال)','التسويق')
) as v(professor,course) join public.professors p on p.name=v.professor join public.courses c on c.name=v.course
on conflict do nothing;
