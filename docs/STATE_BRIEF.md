# 현재 상태 요약 (세션 시작 시 이것만 먼저 읽는다)

갱신: 2026-11-27. WORK_STATE.json이 바뀌는 체크포인트마다 이 문서도 같이 고친다. 이 문서와 WORK_STATE가 다르면 WORK_STATE가 우선이다.

## 한눈에
- 2.35 작업(2026-12-26, 공개 전). 사용자 요청 05:51·06:17·06:27. **물고기 몸짓**: 규칙 `moves.gd`(전조→동작→빈틈, 전조 최소 0.68초, 기세 6칸, 솜씨 S·A·B·C 비늘 15/8/3%), 연출 `fish_motion.gd`, 도감 `move_book.gd`(무대 그림 `art/ui/moves/stage.png`는 실제 화면을 떠 온 것), 안내판 `fight_telegraph.gd`의 WORDS. 몸짓을 더할 때는 moves.gd의 UNLOCK·WARN·act·finish·want·PULL과 move_book.gd DATA, WORDS를 같이 고친다. **등급 오라** `fish_grade_aura.gd`+`fish_aura_flame.gdshader`(물고기 그림자를 작은 방에 찍어 불꽃을 만든다). **랜턴** `lantern.gd`: 낚시터 배경은 게임 화면이 아니라 폰 해상도 층(CanvasLayer -1)이라 그 위에 얹는다. **튜토리얼** `tutorial_tour.gd` 5장, 첫 낚시부터. **켤 때 화면** `root.gd`: 새 타이틀 사본 `boot/title_back.gd`(title_storm.gd와 같아야 함, updater_verify가 확인), 이어받기(part.pck+more.pck), 새 APK부터 적용.
- 함정: 낚시꾼을 그리는 CanvasGroup(angler_scene.actor)이 켜진 채 마을로 가면 마을 색 셰이더가 읽을 화면을 가로채 지도가 검게 된다. 낚시터에서만 켠다.
- 난이도 기준(강화 10, 장비=낚시터, 반응 0.25초 손): 옛 2.34 성공 74·88·80·95·94·88%, 새 2.35 90·93·96·94·88·90%. 한 판 몸짓 5번 낚시터 4.5→5.3번, 종류 14→20.
- 2.35 추가(2026-12-26 08:18 요청): 첫 낚시 안내 말풍선이 화면 위 대신 찌·챔질 막대·물고기 바로 아래에 붙는다(`tutorial_tour.gd` `_near_y`). 겨루는 동안 건너뛰기는 숨기고, 실전 안내는 3.5초 뒤 사라진다. 찌 안내 글자와 연습 칭찬도 물가로 내렸다. 가상 손님 12명 모의 결과는 `analysis/customers-20261226/REPORT.md`(어장 대기·돌진·솜씨 안내는 09:30 승인으로 2.35에 반영, 3→4번 구간과 방치 수입은 미적용 제안).
- 2.35 추가(2026-12-26 09:30 사용자 승인·지시, 이 내용까지 넣고 2.35 공개 승인): **낚시터별 몸짓** `moves.gd` UNLOCK(1번 5가지→2번 +3→3번 +3→4번 +2→5번 +2→6번 +2, 새 몸짓 가중치 4). **3단계** `tier_of`(처음 나온 곳에서 두 곳 뒤 2, 네 곳 뒤 3, 전설·신화·주인 +1), 이어지는 몸짓 `links`, 단계별 값은 모두 m.S에 적어 연출·도감·신호판이 같이 읽는다. 처음 만난 단계는 TUT.tiers에 남고 도감 숫자 칸으로 연다. 신호판 위 줄: 점=단계, 흰 칸→금색=직전 판정. 어장 회복 2배(facility_growth RECOVERY), 역돌진 느슨함 2.5→1.5(moves.SLACK), 놓고 버티는 몸짓은 느슨함 0.3~0.5.
- 2.35 최종 난이도(강화 10, 장비=낚시터): 반응 0.25초 성공 93·91·96·96·94·96%, 0.40초 85·90·83·88·86·88%, 한 판 18~30초. 위의 예전 수치를 대신한다. 조절 값: moves.REEL(낚시터별 감는 속도), moves.edge(틀린 손 벌점), main 점프 장력.
- 작업 브랜치: work/forge-138 (main에서 작업하지 않는다)
- 마지막 공개본: v1.65(2026-11-28, 튜토리얼 중 상점 창 아래 여백 44→70으로 고양이 띠 겹침 수정, 렌더 캡처 없이 공개). main b8b2a7c8(work 902a3133 입력 트리), 빠른 검증 46150513577, 전체 검증 자동 건너뜀(위험 파일 없음), 공개 release-patch 46150956682(첫 실행 46150859665는 초안 조회 지연으로 실패해 재실행), 공개 검증 46150996150 통과. 휴대폰 확인은 아직(새 저장으로 상점 탭 설명 중 띠 위치 확인). 다음 수정은 1.66으로.
- 이전: v1.64(2026-11-28, 튜토리얼 낚시 상점 탭 설명·파츠별 별 안내 + 필요한 몸짓 카드만 + 안내 문구·줄바꿈 정리). main ec0b45dde(work f3f6373cf 입력 트리), 후보 verify-work 46145962724, 전체 검증 수동 46146054760(자동은 위험 파일 없음으로 건너뜀), 공개 release-patch 46147515510(첫 실행 46147430212는 초안 조회 지연으로 실패해 workflow_dispatch 재실행), 공개 검증 verify-deployment 46147577952 통과. 휴대폰 확인은 아직(기존 저장은 튜토리얼을 다시 안 보므로 새 저장으로만 볼 수 있음). 알려진 문제: 상점이 열린 화면에서 고양이 띠가 상점 창 아래쪽(보관통 줄)을 일부 덮음. 다음 수정은 1.65로. 이전: v1.63(2026-11-28, 고양이 튜토리얼 5단계·앞발 포인터·완료 우편 "tour"·중간 안내 8종 + 몸짓 도감 먼저 + 수족관 새 단장). main bb84b9fa9(work bfe28b5a3 입력 트리), 전체 검증 46101871357, 후보 46101871362, 공개 release-patch 46103350476(첫 실행은 초안 조회 지연으로 실패해 workflow_dispatch 재실행), 공개 검증 verify-deployment 46103403189 통과. 휴대폰 확인은 아직. 다음 수정은 1.64로 올린다. 이전: v1.62 컷신(main a5b9e2b4)
- v1.67(2026-11-29, 미공개·APK 1.67 전달): 중간 안내(연성·탐험·병사 강화/합성·건물)를 tutorial_tour.gd의 walk 엔진으로 교체(실제 화면 상태를 보고 단계가 따라감, 누른 건 막지 않음), 낚시 상점 설명 순서(장비→파츠→주인→미끼→어혼→팔기), 안내 말풍선 민트색, 업데이트 창 멘트 속도(root.gd). apk_base.json은 APK 1.67(code 167) 기준.
- 업데이트 창 개편(2026-11-28, 미공개·APK 필요): game/root.gd(APK 안)의 업데이트 창을 PixelLab 틀(game/art/ui/updater/panel_frame.png, 9분할 240×130, 쨍한 색 보정) + 코드로 그린 헤더·진행바·멘트로 교체. 멘트 8종은 UPDATE_MESSAGES, 한 글자씩 찍히며 뒤로 갈수록 빨라짐(MESSAGE_REVEAL 1.5초, pow 1.8). PixelLab 2회(20회분), 원본·요청서는 docs/design/update-panel. 검증 통과(빠른 46156757943, 전체 46156757962). NAKSHIWORLD_1.65.apk 제작(code 165, full.pck 기준, 인증서 5939b259…b763 확인), apk_base.json을 code 165로 재생성. 남은 일: 사용자가 새 APK 설치·확인한 뒤에만 다음 패치(1.66) 공개. 4배 렌더 확인은 못 했음. 진행바 금붕어(참고 이미지)는 PixelLab 1장(10회분) 승인 필요
- 미공개 작업(2026-11-29): v1.66 — 설정 게임 초기화 때 intro_seen도 지워 컷신이 다시 나오게 함(main.gd RESET_FILES, audio_save_verify 검사 추가). 튜토리얼 상점 탭 설명 때 설명 중인 탭이 어두워지던 문제도 수정(tutorial_tour.gd point 추가, 현재 탭+다음 탭을 같이 밝히고 앞발은 다음 탭). 사용자 지시로 공개 안 함, 수정·저장만. 이전 공개본은 v1.65(패치), APK 1.65는 사용자 설치 완료
- 업데이트 방식(v1.50, 2026-11-24 개편): 켜기 화면(root.gd, APK 안)이 version.json을 한 번 읽고, 새 버전이면 patch.pck 하나를 받는다(5초 안에 끝나면 켜기 화면에서 바로 적용, 아니면 게임을 먼저 켜고 백그라운드로 받아 다음 실행 때 적용). sha256·크기·GDPC 머리가 맞을 때만 user://upd/ 에 저장. 예전 Range 조각 업데이터(incremental_update.gd)는 삭제됨.
- patch.pck은 "APK와 달라진 파일만" 담는다(automation/delta_pack.py). 기준은 automation/apk_base.json(APK에 든 파일 md5). APK를 새로 만들 때만 그 APK의 full.pck(후보 artifact에 들어 있음)로 apk_base.json을 다시 만든다(delta_pack.save_base). apk_base.json이 없으면 후보는 delta=false라 공개가 막힌다. 새 이미지·소리가 늘면 patch.pck이 커지므로, 커지면 APK를 새로 만든다.
- 서버(Cloudflare 문)는 건드리지 않았다: version.json(code,name,size,sha256)과 patch.pck?v=code 계약 유지. 구형 APK는 새 patch.pck을 받으면 안 되므로, 새 APK 설치 전에는 공개하지 않는다.
- 공개 절차 메모: main에 work와 같은 game·automation·verify-work.yml 등 입력 트리로 커밋을 올리면 공개되고, 초안 조회 지연으로 실패하면 release-patch를 workflow_dispatch로 다시 실행한다(v1.45에서도 그랬음)
- v1.44는 v1.45에 포함되어 공개됨. 같은 번호로 내용만 또 고치면 폰이 받지 못하니 다음 수정은 1.46으로 올린다
- 새 배포·PixelLab 유료 호출은 사용자 승인 전까지 하지 않는다. 공개 배포는 사용자가 폰에서 확인하고 승인한 뒤에 한다
- 이어서 할 일: (1) v1.62 공개 완료 — 컷신: 폰에서 새 플레이어 첫 실행 때만 자동 재생(기존 플레이어는 본 것으로 처리, user://intro_seen), 컷별 '건너뛰기 >>', 설정 '첫 실행 영상 다시 보기'. 게임 사본은 v2.34부터 docs/design/intro-cutscene-v2/install_into_game.py로 만든다(game/art/intro2 직접 수정 금지). 다음 수정은 1.63으로 올린다 (2) CI 고침: 부팅 검사 180→1500프레임, release075 마을 음악 길이 기준 60초 초과 (3) 컷신 이후 튜토리얼 구현 (4) PulseLite(CC-BY) 출처 표기 위치 미정
- 미공개 작업(2026-11-28): v1.63 몸짓 카드·수족관(work 61c4c253 후보 통과) + 기본 튜토리얼(addons/reservoir/tutorial_tour.gd). 튜토리얼 5단계(마을 둘러보기→낚시 상점 미끼 3→낚시터 입장→첫 낚시→어시장 판매·도감), 흰 고양이 말풍선·스포트라이트·건너뛰기 확인창, 완료·건너뛰기·기존 플레이어는 우편 "tour"(골드 100, 비늘조각 3, 어혼 각 1, 진주 10). 폰에서만 시작(PC·검사는 --tour 또는 tour.force). 끝난 뒤 중간 안내 8종(우편·몸짓·수족관·대장간·연성·탐험·펫·가이드)은 마을에서 조건 되면 한 번씩 6초, 입력을 막지 않음. 검사 tests/tutorial_tour_verify.gd(verify-work 빠른 검사). → v1.63으로 공개 완료
- 인수인계(2026-11-28, v1.64 공개 직후): (1) 폰 확인은 아직. 기존 저장은 튜토리얼을 다시 안 보므로 새 저장으로 상점 탭 설명 4화면을 확인한다 (2) 열린 문제: 상점 화면에서 고양이 띠가 상점 창 아래(보관통 줄)를 일부 덮는다. 띠 위치를 정하면 1.65로 고친다 (3) PixelLab: 키 값은 저장소·채팅·로그·문서에 쓰지 않는다(~/.pixellab_key 또는 클라우드 네트워크 시크릿으로만). 유료 호출은 사전 승인, 다시 뽑기 전에 묻고 자동 재시도 없음. 남은 양은 앞발 작업 뒤 약 2324회분 (4) 기존 문제 참고: guide093_verify "roomy home card"는 변경 전에도 실패(CI 관문 아님) (5) 출처 표기 위치 미정: PulseLite(CC-BY) (6) 작업 도구: Claude Code에서 /advisor opus 설정함(세션 간 유지 여부는 새 세션에서 /advisor로 확인)
- 진행 규칙: AGENTS.md "시간·전달 방식은 시작 전에 말한다". 첫 답에 무엇을/기다릴 시간/필요한 것을 한 줄로 말한다

## APK 만들기 (되묻지 않고 바로 한다)
- 언제 필요한가: 업데이터·아이콘·앱 구조를 바꿀 때만. 게임 내용만 바꾸면 패치(버전 올림)로 충분하다
- 재료(모두 여기서 구한다): 껍데기 APK = migration/shell/nakshiworld_v0.11.apk(키 없음, 저장소에 있음) / 서명키 = Claude 프로젝트(낚시게임) 문서 claude/debug_keystore_b64.txt(base64, 2026-11-29 저장). Projects 도구 project_read로 받아 base64 -d로 풀어 저장소 밖에 둔다(사용자에게 묻지 않는다. 별칭 androiddebugkey, 비밀번호 android, 지문 5939b259…b763 확인). 문서를 못 읽을 때만 사용자에게 요청 / 빌드 도구 = curl https://dl.google.com/android/repository/build-tools_r34-linux.zip 압축을 풀면 android-14 / 봉인 후보 patch.pck = 해당 검증 빌드 run의 release-candidate 아티팩트(gh api repos/znzkznzk96-rgb/nakshiworld-update/actions/artifacts/<id>/zip)
- 실행(--pck는 반드시 후보의 full.pck, patch.pck 금지): python3 migration/make_apk.py --pck full.pck --code 144 --name 1.44 --shell migration/shell/nakshiworld_v0.11.apk --ks debug.keystore --out NAKSHIWORLD_1.44.apk --bt <android-14 경로>
- 홈 화면 수족관 위젯이 든 APK(2.26, 2026-12-23): 껍데기를 먼저 만든다 → APKTOOL=apktool_2.9.3.jar PLATFORM=android-34/android.jar BT=<android-14> bash migration/widget/build_shell.sh 새껍데기.apk → 위 명령의 --shell 에 넣는다. 앞으로 새 APK는 반드시 이 껍데기로 만든다(옛 껍데기로 만들면 위젯이 사라진다). 위젯은 files/save.json의 aqua·gold·time·aqua_idle(분당 수입, 최대 초)을 읽고, 게임이 저장할 때(FishWidgetSync)와 30분마다 갱신한다. 15분마다(화면이 켜져 있을 때) 전체를 다시 그리고, 게임하는 동안 비늘만 바뀌면 팻말만 갈아 끼운다. 꼬리는 물고기를 8조각 내어 홈 화면이 조각마다 따로 움직인다(그림 넘기기는 끊겨 보여 2.28에서 버림). 위젯 모습은 Robolectric(android-all 16, usePreinstrumentedJars=false)으로 RemoteViews를 그대로 띄워 확인할 수 있다. (2.29부터 게임 수족관의 몸짓은 fish_body.gd: 종별 몸짓 8종과 딴짓. 돌아서기·쳐다보기는 fish_volume.gd 두께표로 입체를 돌린다 → 물고기 그림이 바뀌거나 늘면 tools/gen_fish_volume.gd를 다시 돌린다. 방향 전환은 대부분 수조 틀 뒤에서 한다. 위젯에는 아직 안 들어갔고, fish_swim의 길이 0~1 밖으로도 나가므로 위젯에 옮길 때 gen_res.py를 맞춰야 한다) 헤엄은 게임의 fish_swim.gd 하나가 원본이다: 고치면 export_swim.gd로 swim.json을 뽑고 gen_res.py로 위젯 XML을 다시 만들어 APK도 새로 낸다(2.27 APK 2026-12-23 전달). 그림은 migration/widget/res/raw(f000~f119, tank). 새 물고기가 생기면 그림과 fish_swim.gd의 BY_SPECIES를 늘려 APK를 다시 만든다. 사용자가 폰 전체 배경화면 방식은 원하지 않았다
- 새 첫 실행 컷신(v2.34, 2026-12-26): 다섯 컷을 코드로 새로 그리고 소리도 전부 새로 만들어 게임에 넣었다(사용자 "굳 다 넣어줘"). 원본·고치는 법은 `docs/design/intro-cutscene-v2/README.md`(고친 뒤 install_into_game.py, 게임 쪽 `game/art/intro2`는 직접 고치지 않는다). 예전 컷신 사본 `game/art/intro`는 지웠고 원본은 `docs/design/intro-cutscene`에 있다(새 컷신이 손·팔·다리 그림을 거기서 읽으므로 지우지 않는다). 손·팔·다리는 코드로 새로 그리지 않는다(두 번 다 "외계인 다리팔같아").
- 폭풍 타이틀(v2.34, 2026-12-26): 헤엄치는 물고기 판을 본 사용자가 04:30에 다시 정했다 — 거대한 물고기는 배 밑에 고정, 번개 칠 때만 드러남 / 배경은 구도만 비슷하게 전부 새로 / 번개·비·파도 디테일 / 심해 공포에 도트 게임 감성. 배·낚시꾼은 원래 그림을 줄이기만 했고 버튼·문구(4)는 고르지 않았다(하려면 다시 묻는다). 가로 360칸 화면을 따로 그려 글자 층 아래에 깐다. 원본·고치는 법은 `docs/design/title-storm/README.md`. **옛 `title_screen.gd`를 고쳐도 폰에서는 안 바뀐다**: 켜기 화면(APK의 root.gd)이 먼저 읽어 붙들고 있다. 그래서 게임은 `title_storm.gd`를 쓴다. 같은 까닭으로 켜기 화면이 읽는 그림(art/title55, update_cat_blue, updater)도 같은 이름으로 바꿔 봐야 그 실행 동안은 옛것이 보인다
- 2.34 APK 전달(2026-12-26 05:48): 사용자가 "2.34로 업뎃안됨 apk 보내줘야할듯". 2.28 앱 + 2.33 상태에서 실제 시간으로 재현해 보니 받기·적용은 정상이고, 44.6MB를 다 받기 전에 앱을 끄면 받던 것을 버리고 처음부터 다시 받는다(화면에 받는 중 표시가 없어 알 수 없다). 새로 깔 사람에게도 이 APK를 준다(그 전 APK는 첫 실행 때 예전 컷신·타이틀이 나온다)
- 최신 공개본: v2.34(2026-12-26 05:38, main c429b8a5, 작업 77dd54fb, 후보 verify-work 51843858981): 새로 그린 첫 실행 컷신 다섯 장면, 새 폭풍 타이틀(물고기 고정·번개 때만 드러남), 음악과 소리 전부 새로. 받는 용량 44.6MB. 운영에서 내려받은 patch.pck이 검증한 후보와 같은 것을 확인함(sha256 a7e85704…). 폰 실기는 아직
- 그 전 공개본: v2.33(2026-12-25, main 7fd5d039, 작업 3237ca4e): 겨루기 떨림 고침(물고기·낚시꾼), 물고기는 머리 쪽으로 헤엄, 저수지·계곡·타일 바다의 물속 기둥과 벼랑이 깊이에 따라 희미해짐. 받는 용량 36.2MB
- 그 전 공개본: v2.32(2026-12-25, main 78d4326b, 작업 7e820f2f): 낚시터 여섯 곳 새 배경(새벽·낮·저녁·밤)과 연출, 고래·괴물, 백룸 낚시 1차. 받는 용량 36.4MB
- 낚시터 배경(v2.32): 여섯 곳을 새 구도로 다시 그렸다. 도트 한 칸 = 플립6 화면 3픽셀(사용자가 고른 굵기, 환경변수 DOT=3. 낚시꾼·물고기 도트는 4픽셀). 새벽·낮·저녁·밤 네 장씩 `game/art/bg/spots`에 있고 `automation/spot_art/build.sh`(약 2분)가 모두 다시 만든다. 방식: gb.py가 물체마다 재질색·면 방향·깊이를 적어 두고, 시간대마다 빛을 한 번 비춰(그림자, 접힌 곳 그늘, 그늘진 쪽 바깥선, 등불) 칠한 뒤 도트로 줄인다. 붓: nature(나무·풀·바위) crag(절벽·돌기둥·하늘 섬) house(집) props(나무판·밧줄·등불·배) tilework(타일) scene(물비침·합성) common(달·구름·내보내기), 낚시터별 reservoir·valley·tile_sea·rift·office·space, 괴물 creatures, 고르기 카드 cards.gd→cards.py. `N_water.png`는 물결 셰이더(sea_surface)를 얹을 물 자리 마스크라 배·잔교 위로 번지지 않는다. 물풀·덩굴(`N_weed`, `2_vine`)은 같은 붓으로 따로 그려 셰이더의 sway로 도트 단위로 흔든다(예전 선·스프라이트 물풀은 잘라 붙인 느낌이라 버림). 거품·새·잎·해파리도 spot_time.gd의 dots()로 도트를 찍는다. 저수지도 다른 낚시터처럼 바깥 화면(ReservoirNativeBackground)에 그린다. 시간대 전환은 `spot_time.gd/.gdshader`(서서히 섞임), 구름 `spot_clouds.gd`, 늘 움직이는 연출과 몇십 초마다 짧게 지나가는 연출은 `spot_show.gd`(그림은 `moments.py`: 저수지 댐 물·여우비와 무지개, 계곡 떠오르는 물방울·바람에 날리는 잎·밤 풍등, 타일 바다 물빛 그물·돌고래·밤 불꽃놀이, 균열 해역 빛의 물길·번개, 사무실 창밖 물고기 떼·출렁이는 오리·물방울, 우주 바다 고리 알갱이·별똥별. 들어온 지 10초 안에 첫 연출이 나오고, 입질·힘겨루기·이스터에그 중에는 새로 시작하지 않는다. 낚시꾼 앞을 지나는 비와 잎은 main.gd가 부르는 near()에서 꽉 찬 색으로만 찍는다. 게임 화면이 투명 바탕이라 반투명은 검게 비친다), 가끔 나오는 고래와 괴물은 `spot_secrets.gd`(보기만 하는 연출, 난수 분리. 계곡 거인은 배경 돌기둥에 눈 감은 얼굴로 늘 숨어 있다), 검사 `spot_times_verify`. 연출 좌표는 옛 칸 수(Times.CELLS) 기준, 효과 좌표는 옛 그림 크기(SOURCE) 기준이다. 사용자 지시: 입체(원근) 느낌 금지, 평면 옆모습, 바깥선이 튀지 않게, 건물·바위 밑이 잘라 붙인 듯 보이지 않게, 물속 바닥 비중은 작게. 사용자 지시(2026-12-25): 다리·계단·말뚝처럼 떠받치는 것이 허공에서 끊겨 보이면 안 된다. 구조물은 물속까지 잇고 물 위아래 자리를 맞춘다. 그림을 고치면 `loose.py`로 떨어진 조각을 찾고, 막대·밧줄의 끝은 눈으로 확인한다. 지상 발판의 물속 받침(다리 기둥·돌기둥·벼랑)은 바닥까지 닿지 않고 깊어질수록 희미해지다 사라진다(v2.33 사용자 지시, scene.py의 sink()).
- 겨루기 움직임(v2.33): 물고기와 낚시꾼이 제자리에서 앞뒤로 떨지 않게 한다(사용자 지시). 물고기는 가는 쪽으로 머리를 두고, 질주 한 번은 속도가 붙을 만큼 길게, 예고(tell)는 떨림 대신 몸을 뒤로 당긴다. 낚시꾼 기울기는 천천히만 바뀐다. fight_motion_verify가 지킨다
- 백룸 낚시 1차(v2.32, 노란 문). 기획서는 Claude 문서 "백룸 낚시 기획서"(https://claude.ai/artifact/P3tD3ktXBF1Z24tXnZRWeb), 요약과 시뮬은 프로젝트 문서 claude/백룸낚시_기획.md. 규칙 backrooms.gd, 화면 backrooms_ui.gd, 배경 backrooms_environment.gd(5층마다 방 6종이 돈다. 그림은 automation/backrooms_art의 dot.py=주차장, themes.py=나머지 5종이 만든다), 검사 backrooms_verify. 백룸 안에서는 active_region=5를 쓰고 rooms.active로 갈라지며, 저장에는 원래 낚시터가 남는다. 다음은 2차(명예점수·계급·특성·층 규칙)와 3차(시즌), 사용자 허락 뒤에만
- 그 전 공개본: v2.31(2026-12-24, main 94b80498, 작업 dc0ef1fa, 2.30 내용 포함): 화면 결함 8곳, 낚시터 환경음·음악 6곡(sfx/places, automation/sound/build_places.py·build_place_music.sh), 등급 출현·결과 카드, 낚시꾼 기울기, 두 번 눌러 넘기기, 탐험 큰 전투 화면. 점검 목록과 후반 목표(백룸 낚시) 구상은 Claude 프로젝트 문서 claude/게임점검_20261224.md
- 그 전 공개본: v2.29(2026-12-24, main 4c021156): 수족관 몸짓 8종·깊이감·틀 뒤 방향 전환·입체 회전
- 그 전 공개본: v2.28(2026-12-24, main 3659750c): 재구매 무게 초과 표시, 물고기별 헤엄, 내려 둔 동안 수족관 수입. 같은 날 위젯 헤엄을 고친 2.28 APK도 전달
- apk_base.json은 APK 1.67·2.26·2.28·2.34에 똑같이 든 파일만 남긴 목록이다(2026-12-26). 그래서 patch.pck 하나가 네 앱 모두에 맞는다. 옛 APK를 쓰는 폰이 없는 것을 사용자에게 확인하면 2.34의 full.pck만으로 다시 만들어 업데이트를 몇 MB로 줄일 수 있다(확인 전에는 하지 않는다. 옛 앱은 못 켜질 수 있다). APK를 또 새로 만들면 같은 방법으로 겹치는 것만 남긴다
- 확인: 인증서 SHA-256이 5939b259…b763(기존 앱과 동일)이어야 한다. 아이콘은 스크립트가 승인 세트 24종을 적용한다. 새 키는 절대 만들지 않는다(세이브가 날아감)
- 키 보관 규칙: 저장소는 공개라 키를 넣지 않는다. PixelLab 키는 클라우드 환경의 네트워크 시크릿(api.pixellab.ai)으로 자동 적용되며 어디에도 저장하지 않는다
- 11/22 펫 외형 새 화풍 시험 승인(수달 A/B, PixelLab 2회). 개인 안내 문서(Drive) 접근 불가로 생성 대기. 상세는 GAME_BIBLE 최상단
- 수달 시험 진행 절차(사용자 지시 11/22): (1) 인증은 클라우드 환경의 네트워크 시크릿(api.pixellab.ai, Bearer)로 등록, 키는 채팅·GitHub·로그에 출력 금지 (2) 새 세션에서 GET /balance 읽기 확인 후 결과 먼저 보고 (3) edit-image-pixen, 96x96, no_background, 확정 수달 otter-A.png(base64) 입력, 설명·seed는 전송 전 확인 (4) 수달 A 1회만 생성 후 원본·정수 확대·SHA-256·실제 차감량을 사용자에게 먼저 제시 (5) 사용자 확인 전 B 금지, 자동 재시도 금지, 부적합하면 중단 (6) 기존 otter-A.png 덮어쓰기 금지, 후보는 별도 폴더 (7) 게임 적용·모션·배포 금지

## 확정된 것 (상세는 GAME_BIBLE 최신 항목)
- 펫 16종 정지 원본 확정, 모션 16종 완료(게임 미적용)
- C·D급 4종은 백룸 엔티티 A안으로 교체(PixelLab 원본 제작 전)
- SS·SSS는 완제품 직획득이 아니라 도면 획득(제작 조건·재료·경로 미설계)
- C~SSS 뽑기 시안은 독립 Godot 시안, 게임 미연결

## 필요할 때만 읽을 곳
- 최신 이력: docs/qa/record-photo/HANDOFF.md 위쪽 30줄만 읽는다(최신순 정렬). 전체를 읽지 않는다
- WORK_STATE.json: 전체를 읽지 않고 필요한 키만 찾는다(예: grep으로 해당 키)
- 기획 결정: docs/GAME_BIBLE.md에서 날짜 제목으로 해당 항목만 찾는다
- 규칙 원본: docs/PROJECT_INSTRUCTIONS.md. 물고기 제작 때만 docs/FISH_ART_RULES.md
- 게임 수정이 필요할 때만 최신 공개본(v1.43) 전체 소스 ZIP을 복원한다(릴리스 game-source.zip). 문서·기획 작업은 복원하지 않는다
- docs/CODEX_HANDOFF.md는 2026-11-06 시점 내용이라 현재 기준이 아니다
- 11/22 수달 A/B 시험 완료(PixelLab 2회 소진). 방향 확정: 백룸 컨셉, 22종 전부 교체, 등급 상승 시 그림자 침식(SSS=완전 그림자). 다음: 침식 단계 설계와 추가 생성 재승인. 키는 저장소 밖(~/.pixellab_key)
- 11/22 침식 시안(수달, 프로그램 제작) 확인 요청 중. 모션은 침식부가 불꽃처럼 일렁이게(후속). 22종 전부 재개선 결정, 추가 PixelLab 호출은 재승인 필요
- 11/22 펫 리메이크 기준 확정(수달·해룡, 절차는 GAME_BIBLE 최상단). 나머지 19종 3단계 절차로 진행 중, 3종씩 확인
- 11/22 펫 컨셉: 침식 폐기, 백룸+동물(A안)로 19종 재설계 중(수달·해룡 유지). 컨셉 확정 전 호출 금지. 키는 ~/.pixellab_key
- 11/23 최신 펫 방향: 사용자 레퍼런스 분위기 22종(보라·흰색·금색, 후광, 상자 소품). 위의 침식·백룸+동물 항목은 대체됨. 현재 시안 bk44(SSS 악마 재생성 1회 완료, 잔액 4407). 다음: 사용자가 bk44 시트 확인 후 나머지 보완 또는 확정. 추가 PixelLab 호출은 재승인 필요
- 11/23 최신(위 항목 대체): 펫 22종 최종 확정(숲 요정 교체), PixelLab 애니메이션·오라/발광/파티클 합성 완료, 성능 초안·장착 구조(대표 1+일꾼 2) 확정 방향. 상세는 GAME_BIBLE 최상단·docs/analysis/pet-balance-20261123. 게임 미적용, 키는 ~/.pixellab_key(저장소에 두지 말 것)
- 11/23 펫 획득=진주 슬롯 가챠(SSS 0.2%)·분해·도면·제작 구조 확정(GAME_BIBLE 최상단), 슬롯 릴 모듈 docs/qa/slot-module-20261123 시험 통과, 게임 미적용.
- 펫 작업 전 필독: HANDOFF 최상단 '펫 작업 실패 원인' 5개 규칙

## 검증 두 단계 + 되돌리기 (1.51부터)
- 빠른 검증(verify-work.yml, 매 수정): 가져오기·스크립트 오류·부팅·세이브/업데이터 시험·후보 봉인. 목표 5분 안팎. 도구(Godot, v1.45 소스)는 캐시.
- 전체 검증(verify-full.yml): 옛 무거운 화면/회귀 단계 전부. 직전 공개본 대비 위험 파일(automation/risk_check.py 목록: root.gd, save_store, commerce, 업데이터/배포 스크립트, 워크플로, main/village의 저장·구매 줄)이 바뀌면 자동, 아니면 건너뜀. 수동 실행(workflow_dispatch) 가능.
- 공개 관문: release_candidate.py full_gate — 위험 파일이 바뀌었으면 그 변경을 포함한 커밋의 전체 검증 통과 기록이 있어야 공개됨.
- 되돌리기: Actions의 rollback.yml(target=예전 버전 이름) → 그 버전 patch.pck를 바이트 그대로 더 높은 번호로 다시 공개. 1.51 이후(delta) 버전만 가능.
