# Path to Finder

[English](README.md) · [한국어](README.ko.md)

경로를 붙여넣으면 macOS Finder에서 폴더를 열거나 파일을 선택할 수 있습니다.

## 빌드 및 실행

이 앱은 macOS 14 이상을 대상으로 합니다.

Command Line Tools가 설치되어 있지 않다면 `xcode-select --install`을 실행하세요. `xcode-select -p`와 `swift --version`으로 현재 선택된 도구 체인을 확인하세요. 저장소 루트에서 다음 명령을 실행하세요.

```sh
swift build
./scripts/test.sh
./scripts/build-app.sh
open '.build/Path to Finder.app'
```

테스트 스크립트는 필요한 경우 현재 선택된 Command Line Tools의 Swift Testing 경로를 설정합니다. `build-app.sh`는 릴리스 실행 파일을 빌드하고, 로컬에서 실행할 수 있도록 `.build`에 애드 혹 서명(ad hoc signing)을 적용한 앱 번들을 생성합니다.

## 검증

Apple Silicon(arm64) Mac의 macOS 26.3.1 환경에서 Apple Command Line Tools와 Swift 6.3을 사용해 위 절차대로 [커밋 `7e0ba05`](https://github.com/youdozi/path-to-finder/commit/7e0ba05c99bdd676f94f8a5bb705360934b0aa5b)의 공개 소스를 빌드하는 데 성공했습니다. 경로 해석 자동 테스트 7개가 모두 통과했습니다.

같은 Mac에서 실제 UI로 확인한 다음 5개 항목도 모두 통과했습니다.

- 절대 경로로 Finder에서 폴더를 열었습니다.
- 프로젝트 루트 기준 상대 경로로 Finder에서 폴더를 열었습니다.
- 현재 Finder 창 기준 상대 경로로 Finder에서 폴더를 열었습니다.
- 이름에 공백이 있는 파일을 Finder에서 선택했습니다.
- 다른 앱이 활성화된 상태에서 Control–Option–Command–P로 경로 입력 창을 열었습니다.

Intel Mac과 다른 macOS 버전에서는 테스트하지 않았습니다.

## 사용법

- Dock, 메뉴 막대의 폴더 아이콘, 또는 **Window → Show Path Window** (⌘L)에서 경로 입력 창을 여세요. 단축키가 정상적으로 등록되면 다른 앱에서도 ⌃⌥⌘P로 열 수 있습니다. 메뉴 막대의 폴더 메뉴에서 단축키 사용 가능 여부를 확인할 수 있습니다.
- ⌘V로 경로를 붙여넣으세요. `/Users/shared notes.txt` 같은 절대 경로, `~/Documents` 같은 홈 디렉터리 경로, `./src` 또는 `../notes.txt` 같은 상대 경로를 입력할 수 있습니다. 공백은 그대로 입력하세요.
- 상대 경로를 사용할 때는 **Project Root**에서 기준 폴더를 선택하거나 **Finder Window**를 선택하세요. 앱은 이 Mac에서 선택한 프로젝트 폴더를 기억합니다. 다른 Finder 창으로 전환한 뒤에는 **Refresh Finder Folder**로 미리보기를 갱신하세요. 앱은 상대 경로를 처리하기 전에 Finder 폴더를 다시 확인합니다.
- 기준 폴더와 해석된 경로를 확인한 뒤 Return을 누르거나 Finder 버튼을 클릭하세요.

**Finder Window**를 사용하면 macOS가 Automation 권한을 요청할 수 있습니다. 이 권한은 **System Settings → Privacy & Security → Automation**에서 관리할 수 있습니다. 절대 경로, 홈 디렉터리 경로, 프로젝트 루트 기준 상대 경로는 이 설정과 관계없이 작동합니다. 앱은 경로를 로컬에서 읽고 시스템의 기본 붙여넣기 기능을 사용합니다.

[MIT License](LICENSE) © 2026 youdozi.
