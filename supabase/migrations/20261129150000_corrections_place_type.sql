-- 위치 없는 사진을 이미 있는 내 지점에 넣는 보정(place)을 받는다.
-- { type: 'place', photoIds: [넣을 사진…, 기준 사진] } 은 "이 사진들은 기준 사진과 같은 지점"이라는 뜻이고, 마지막이 기준 사진이다.
-- add_correction 은 else 분기가 photoIds 를 배열 순서대로 correction_photos.seq 에 넣고, my_data 는 seq 순서로 돌려줘서 고치지 않는다
-- (transit·merge·home 과 같은 경로). 기준 사진이 지워지면 그 연결만 지워져(cascade) 넣을 사진만 남고, 프론트엔드가 지정을 푼다
alter table public.corrections
    drop constraint corrections_type_check,
    add constraint corrections_type_check
        check (type in ('rename', 'exclude', 'transit', 'mode', 'split', 'merge', 'home', 'place'));
