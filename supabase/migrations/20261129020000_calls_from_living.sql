-- 居間の端末（Yoga 3）からも呼べるようにする（Ver.2.0：A-09b。11/29）
-- お母さんが居間から父の部屋のお父さんを呼ぶため。表の形は変えず、書ける人の決まりだけ変える。
-- 居間は今も予定の「追加」ができる。それに「呼ぶ」が加わる。父の部屋の端末（display）は今までどおり呼べない。
drop policy calls_family_insert on public.calls;
create policy calls_insert on public.calls for insert to authenticated
  with check (
    household_id = (select private.my_household()) and (select private.my_role()) in ('family', 'living')
    and (schedule_id is null or exists (select 1 from public.schedules s where s.id = schedule_id and s.household_id = (select private.my_household())))
    and (from_person_id is null or exists (select 1 from public.people p where p.id = from_person_id and p.household_id = (select private.my_household())))
  );
