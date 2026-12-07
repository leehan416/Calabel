<p align="center">
  <img src="Assets/CalabelIcon.png" width="128" alt="Calabel 아이콘">
</p>

# Calabel

**한국어** · [English](README.en.md)

**다음 일정까지 남은 시간을 macOS 메뉴 막대에 보여주는 작은 앱입니다.**

캘린더 앱을 열지 않아도 지금 진행 중인 일정이나 다음 일정과 남은 시간을 바로 볼 수 있습니다.

```
▍디자인 리뷰… · 1시간 20분 후
```

메뉴 막대 항목을 누르면 오늘부터 7일 동안의 일정이 펼쳐지고, 일정을 누르면 macOS 캘린더에서 그 일정이 열립니다.

## 주요 기능

- **메뉴 막대 카운트다운**
  - 진행 중인 일정은 `30분 남음`, 다가오는 일정은 `2시간 후`처럼 표시합니다.
  - 진행 중인 일정이 다음 일정보다 먼저 표시됩니다.
  - 종일 일정은 카운트다운에 쓰지 않습니다.
- **7일 일정 메뉴:** 오늘부터 6일 뒤까지 날짜별로 묶어 보여줍니다. 일정을 누르면 캘린더 앱에서 해당 일정이 열립니다.
- **알아서 숨기기:** 정한 시간(기본 12시간, 1~168시간) 안에 일정이 없으면 메뉴 막대에서 사라집니다. 숨겨진 상태에서 앱을 다시 열면 설정 창이 나타납니다.
- **캘린더 색상 막대:** 일정이 속한 캘린더 색을 제목 옆에 막대로 표시합니다. 끌 수 있습니다.
- **한국어 / English:** 시스템 언어를 따르며 설정에서 바꿀 수 있습니다.
- **로그인 시 실행:** 처음 실행할 때 로그인 항목으로 등록할지 묻습니다.

## 설정

| 항목 | 기본값 | 범위 |
|---|---|---|
| 표시할 캘린더 | — | macOS 캘린더에 있는 캘린더 중 선택 |
| 캘린더 색상 표시 | 켜짐 | 켜기 / 끄기 |
| 글자 크기 | 12 pt | 10–18 pt |
| 제목 최대 길이 | 22자 | 5–60자 (한글 한 글자 = 1자) |
| 잘린 제목 끝에 `…` 표시 | 켜짐 | 켜기 / 끄기 |
| 남은 시간이 길어지면 제목 줄이기 | 꺼짐 | 켜기 / 끄기 |
| 막대와 글자 간격 | 4 pt | 0–16 pt |
| 색상 막대 두께 | 3 pt | 1–8 pt |
| 일정 표시 범위 | 12시간 | 1–168시간 |

**"남은 시간이 길어지면 제목 줄이기"는 메뉴 막대 칸이 늘어나지 않게 하는 옵션입니다.** `2시간 후`가 `1시간 59분 후`로 바뀌면 칸이 넓어지는데, 켜 두면 늘어난 만큼 제목을 줄입니다. 제목은 최소 5자까지 남기므로 그보다 짧은 제목은 줄이지 않습니다.

## 개인정보

- 캘린더 데이터는 Mac 안에서만 읽습니다. 서버, 계정, 네트워크 통신이 없습니다.
- 일정을 읽기만 하며 만들거나 고치거나 지우지 않습니다. 알림도 보내지 않습니다.
- 캘린더 권한은 **캘린더 연결** 버튼을 눌렀을 때만 요청합니다. 앱을 실행하기만 해서는 권한 창이 뜨지 않습니다.
- 설정은 이 Mac의 사용자 설정(UserDefaults)에만 저장됩니다.

macOS 캘린더에 iCloud나 Google 계정을 연결해 두었다면 그 동기화는 macOS가 처리하고, Calabel은 그 결과만 읽습니다.

## 설치와 실행

필요한 것:
- macOS 14 이상
- Swift가 포함된 Xcode Command Line Tools (`xcode-select --install`)

```sh
git clone https://github.com/leehan416/Calabel.git
cd Calabel
scripts/build-app.sh
open build/Calabel.app
```

1. 설정 창에서 **캘린더 연결**을 누르고 캘린더 접근을 허용합니다.
2. 메뉴 막대에 표시할 캘린더를 고릅니다.

`build/Calabel.app`을 `/Applications`로 옮겨 써도 됩니다. 빌드는 로컬 전용(ad-hoc) 서명만 하므로 다른 Mac에 그대로 배포하기에는 맞지 않습니다.

### 개인 일정 없이 둘러보기

```sh
build/Calabel.app/Contents/MacOS/Calabel --demo       # 예시 일정으로 실행, 캘린더 권한 불필요
build/Calabel.app/Contents/MacOS/Calabel --settings   # 시작하자마자 설정 창 열기
```

## 개발

```sh
scripts/test.sh        # 일정 선택, 남은 시간 문구, 제목 자르기, 설정 저장 등 로직 테스트
scripts/check.sh       # 앱 전체 디버그 빌드
scripts/build-app.sh   # build/Calabel.app 생성
```

외부 패키지 없이 Swift, AppKit, SwiftUI, EventKit만 씁니다.

| 경로 | 내용 |
|---|---|
| `Sources/Calabel/AgendaLogic.swift` | 표시할 일정 고르기, 날짜별 묶기, 제목 자르기. UI와 EventKit 없이 테스트 가능한 순수 로직 |
| `Sources/Calabel/CalabelApp.swift` | 메뉴 막대 항목과 일정 메뉴 |
| `Sources/Calabel/CalendarStore.swift` | EventKit 읽기와 설정 상태 |
| `Sources/Calabel/SettingsWindowController.swift` | 설정 창 |
| `Sources/Calabel/AppLanguage.swift` | 한국어·영어 문구 |
| `Tests/CalabelTests` | 로직 테스트 |
| `docs/` | 제품 범위, 결정 사항, 규칙 |

GitHub Actions가 push와 pull request마다 테스트와 앱 빌드를 돌립니다.

## 라이선스

[PolyForm Noncommercial 1.0.0](LICENSE)에 업무용 사용 허용 조항을 더했습니다.

- **됩니다:** 개인 사용, 회사에서 업무용으로 사용, 회사 내부 배포, 수정, 무료 공유
- **안 됩니다:** Calabel이나 수정본을 판매, 복사본·사용 권한에 요금 부과, 유료 제품·서비스에 포함

판매가 필요하면 별도로 허락을 받아 주세요. 정확한 조건은 [LICENSE](LICENSE)가 기준입니다.
