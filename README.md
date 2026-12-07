# Calabel

현재 또는 다음 일정을 메뉴 막대에서 보여주는 macOS 14+ 캘린더 앱입니다. 빌드에는 Swift가 포함된 Xcode Command Line Tools가 필요합니다.

## 빌드

```sh
scripts/test.sh
scripts/check.sh
scripts/build-app.sh
open build/Calabel.app
```

설정에서 캘린더를 연결하고 표시할 캘린더·언어·범위를 고르세요. 기본 12시간 안에 일정이 없으면 메뉴 막대에서 숨겨지며, 앱을 다시 열면 설정이 나타납니다.
비상업적 이용만 허용합니다. [LICENSE](LICENSE)
