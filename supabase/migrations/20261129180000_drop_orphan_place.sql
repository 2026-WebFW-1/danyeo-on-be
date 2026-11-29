-- 기준 사진이 지워져 효력이 없어진 place 보정을 서버가 같이 지운다.
-- place 보정은 correction_photos 에 [넣을 사진…, 기준 사진] 순서(seq)로 저장되고 마지막(seq 가 가장 큰 것)이 기준 사진이다.
-- 사진을 지우면 cascade 로 그 사진의 correction_photos 줄만 지워져서, 보정은 넣을 사진만 남은 채 쌓였다.
-- 화면에도 안 보여서 사용자가 지울 방법이 없다.
--
-- 사진이 지워진 결과 아래 중 하나가 되는 place 보정은 보정째 지운다.
--   1. 지워진 줄이 기준 사진이었다(지워진 seq 가 남은 줄의 가장 큰 seq 보다 크다)
--   2. 남은 사진이 2장보다 적다(기준 사진만 남아 넣을 사진이 없다)
-- 넣을 사진 일부만 지워져 기준 사진과 넣을 사진이 하나 이상 남으면 보정을 남긴다.
--
-- BEFORE DELETE 로 photos 에 거는 방법은 쓰지 않는다. 한 문장으로 사진 여러 장을 지우면 행마다 트리거가 돌 때
-- 아직 아무 줄도 안 지워져 있어서, "남은 사진이 2장 이상"이라고 잘못 보고 보정을 남긴다.
-- 그래서 correction_photos 의 AFTER DELETE 문장 트리거로 지워진 뒤의 상태를 보고 판단한다.
-- 사용자가 보정을 직접 지울 때도 같은 트리거가 도는데, 그때는 보정 행이 이미 없어서 아무 것도 하지 않는다.
--
-- 보정 행을 지우는 일이라 RLS 와 상관없이 돌아야 해서 security definer 로 둔다.
-- 지우는 대상은 방금 지워진 줄이 속했던 place 보정뿐이라 접근이 넓어지지 않는다

create function public.drop_orphan_place_corrections()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    delete from public.corrections c
    using (
        select o.correction_id, max(o.seq) as deleted_max_seq
        from old_rows o
        group by o.correction_id
    ) d
    where c.id = d.correction_id
        and c.type = 'place'
        and (
            (select count(*) from public.correction_photos cp where cp.correction_id = c.id) < 2
            or d.deleted_max_seq > (select max(cp.seq) from public.correction_photos cp where cp.correction_id = c.id)
        );
    return null;
end;
$$;

revoke execute on function public.drop_orphan_place_corrections() from public, anon, authenticated;

create trigger trg_correction_photos_drop_orphan_place
    after delete on public.correction_photos
    referencing old table as old_rows
    for each statement
    execute function public.drop_orphan_place_corrections();

-- 이미 남아 있는 줄 치우기: 사진이 2장보다 적은 place 보정은 넣을 사진이 없어서 효력이 없다.
-- 한계: 기준 사진이 지워졌어도 넣을 사진이 2장 이상 남은 보정은 서버만으로는 정상 보정과 구별할 수 없다.
-- 기준 사진이 "마지막"이라는 건 약속일 뿐이라 마지막 사진이 기준인지 넣은 사진인지 알 수 없어서, 추측해 지우지 않고 둔다
delete from public.corrections c
where c.type = 'place'
    and (select count(*) from public.correction_photos cp where cp.correction_id = c.id) < 2;
