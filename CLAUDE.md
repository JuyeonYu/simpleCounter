# count!! (simpleCounter)

## PostHog
- APP_KEY: count
- 핵심 행동: 앱 안에서 처음 +1 (위젯·제어 센터·워치에서 센 것은 제외)
- core_action kind 값: 없음 (core_action을 보내지 않음)
- 앱 고유 이벤트: 없음
- paywall_shown reason 값: badge, add_page, limit_counters, widget, control_center (`Analytics.PaywallReason`)
- 규격과 다른 점:
  - 이벤트는 앱 생명주기 자동 수집 + activated, paywall_shown, purchase만 보낸다. 그 밖의 이벤트는 beforeSend에서 버린다
  - Application Installed에 `existing_user`를 붙인다. 분석이 없던 버전에서 업데이트한 사람도 SDK가 설치로 보내서, 새 설치는 `existing_user = false`로 센다 (1.5부터)
  - env를 SDK 설정 전에 영수증 파일 이름으로 먼저 정한다 (첫 실행의 Application Installed가 unknown이 되지 않게)
  - 설정 화면이 없어 버전 7번 탭 스위치가 없다. is_internal은 env로만 정한다
- 구현: MultiCounter/MultiCounter/Analytics.swift
- 공통 규격: ~/.claude/skills/posthog-standard 스킬

## 테스트
- UI 테스트: MultiCounter/MultiCounterUITests. PR마다 Xcode Cloud "PR Check"가 iPhone 시뮬레이터에서 돌리고, 통과한 PR만 main에 합친다
- 화면 요소는 `counter.`으로 시작하는 accessibilityIdentifier로 찾는다 (사용자에게 안 보임). 지우거나 바꾸면 테스트도 같이 바꾼다
- 자동으로 안 보는 것: 구매·복원, 진동, 위젯, 제어 센터, 애플워치

## 스토어 스크린샷
- MultiCounter/MultiCounterUITests/Store: 앱을 한 번 돌며 문구와 배경을 얹은 앱스토어용 그림을 만든다. 출시 앱에는 안 들어간다
- `screenshots/`로 시작하는 브랜치를 푸시하면 Xcode Cloud "Store Screenshots"가 찍는다 (스킴도 같은 이름). PR Check에서는 건너뛴다. 찍은 그림은 바로 아래 업로드 단계가 꺼져 있으면 앱스토어로 가지 않는다
- 업로드: 찍기가 끝나면 MultiCounter/ci_scripts/ci_post_xcodebuild.sh가 store_upload.py를 불러, 새 버전에 걸린 스크린샷과 비교해 바뀐 것만 App Store Connect API로 올린다. 같으면 아무것도 보내지 않고, 심사 제출은 하지 않는다
- 켜고 끄기: MultiCounter/ci_scripts/store_upload.json의 mode (off, check는 비교만, on은 실제로 바꿈). 스토어 스크린샷이 진짜로 바뀌므로 사용자가 말했을 때만 on으로 바꾼다
- 키는 Xcode Cloud 환경 변수(Secret) ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY. 저장소나 로그에 남기지 않는다
- store_upload.py와 test_store_upload.py는 앱마다 같은 파일이다. 고치면 `python3 MultiCounter/ci_scripts/test_store_upload.py`를 돌린다(가짜 서버만 쓴다)
- 문구는 언어별 store-ko.json, store-en.json, 카운터 색과 배경은 StoreScreenshots.swift, 화면 틀은 StoreFrame.swift(앱마다 같은 파일이라 한 앱에서만 고치지 않는다)
