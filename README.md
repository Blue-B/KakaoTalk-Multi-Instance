# KakaoTalk Multi-Instance

Windows에서 카카오톡 창을 하나 더 열 수 있도록 중복 실행 잠금 해제를 시도하는 도구입니다. 카카오톡을 자동으로 실행하거나 로그인하지는 않습니다.

## 시작 전

이 안내는 x64 Windows 10/11과 관리자 권한을 기준으로 합니다. 일반 실행은 카카오톡의 잠금 핸들을 강제로 닫으므로 앱이 멈추거나 종료될 수 있습니다. 전송 중인 파일이나 작성 중인 메시지를 먼저 정리하고, 카카오톡 업데이트가 끝난 뒤 실행합니다.

`26.10.0.492`와 `26.11.0.552`는 격리된 Wine 환경에서 실제 앱의 잠금 목록을 수집해, 수정된 스크립트가 잠금을 식별하는 것까지 확인했습니다. 두 버전 모두 관리자 권한의 실제 Windows에서 두 번째 로그인 창이 열리는지는 확인하지 못했습니다.

## 다운로드와 압축 풀기

1. GitHub [최신 릴리스](https://github.com/Blue-B/KakaoTalk-Multi-Instance/releases/latest)의 `Assets`에서 `KakaoTalk-Multi-Instance.zip`을 받습니다. `Source code (zip)`은 배포 파일이 아닙니다. `v0.0.2`에는 이번 잠금 식별 수정과 조회 전용 모드가 없습니다.
2. 파일 탐색기에서 ZIP을 우클릭해 `모두 압축 풀기`를 선택합니다. ZIP 미리보기 안에서 배치 파일을 바로 실행하지 않습니다.
3. Microsoft [Sysinternals Handle](https://learn.microsoft.com/en-us/sysinternals/downloads/handle)에서 `Download Handle`을 눌러 `Handle.zip`을 받습니다. 압축을 풀고 `handle64.exe`를 `kakao_multi.bat`가 있는 폴더로 복사합니다. `handle.exe`나 `handle64a.exe`로 바꾸지 않습니다. 이 파일은 프로젝트 ZIP에 들어 있지 않습니다.

```text
├── kakao_multi.bat
├── kakao_multi.ps1
└── handle64.exe
```

버전을 바꿀 때는 이전 파일을 섞어 쓰지 말고 같은 ZIP에서 나온 `.bat`와 `.ps1`을 같이 사용합니다.

## 카카오톡 창 하나 더 열기

1. 카카오톡을 실행하고 첫 번째 창은 열린 상태로 둡니다.
2. 압축을 푼 폴더에서 `kakao_multi.bat`를 더블클릭합니다. Windows가 관리자 권한을 요청하면 이 파일을 실행한 직후 뜬 요청인지 확인하고 허용합니다.
3. 결과에 `Closed`와 `Now run another KakaoTalk instance.`가 나오면 Enter를 눌러 결과 창을 닫고, 시작 메뉴에서 카카오톡을 다시 실행합니다.
4. 기존 창이 유지된 채 별도의 로그인 창이 열렸는지 확인합니다. 기존 창만 앞으로 오면 다중 실행에 성공한 것이 아닙니다.

## 실행 결과와 대처

| 화면에 나온 문구 | 확인할 내용 |
| --- | --- |
| `handle64.exe not found!` | 두 ZIP의 압축을 모두 풀었는지, `handle64.exe`가 `.bat` 바로 옆에 있는지 확인합니다. |
| `KakaoTalk not running` | 같은 Windows 로그인 세션에서 카카오톡 창을 먼저 엽니다. |
| `Handle scan failed` | 관리자 권한 요청을 허용했는지 확인합니다. 이미 허용했다면 오류의 종료 코드도 남깁니다. |
| `No unique Qt instance pipe` | `v0.0.2`의 메시지입니다. 해당 버전에서는 아래 조회 전용 명령을 실행하지 않습니다. |
| `No verified Qt lock` 또는 `Ambiguous lock handles` | 잠금을 한 개로 특정하지 못해 건너뛴 상태입니다. 아래 조회 전용 결과를 확인합니다. |
| `Could not close lock handle` 또는 `Closed` 뒤 기존 창만 표시됨 | 잠금 해제와 두 번째 창 실행은 별개입니다. 반복 실행하지 말고 카카오톡 버전과 결과를 남깁니다. |

카카오톡이 이상하게 동작하면 더 실행하지 말고, 작업 표시줄 알림 영역의 카카오톡 아이콘에서 종료한 뒤 평소처럼 다시 켭니다.

## 잠금을 해제하지 않고 확인하기

조회 전용 모드는 `v0.0.3`에서 추가했습니다. `v0.0.2`의 배치 파일은 `--scan-only`를 무시하고 일반 잠금 해제를 실행할 수 있으니, 이 명령을 쓰기 전에 최신 ZIP을 새 폴더에 풉니다.

카카오톡을 열어 둔 상태에서 파일 탐색기로 스크립트 폴더를 엽니다. 주소 표시줄에 `powershell`을 입력하고 Enter를 누른 다음, 열린 창에서 아래 명령을 실행합니다. 조회 전용 모드도 관리자 권한을 요청하지만 잠금은 닫지 않습니다. 마지막에 `none closed (scan only)`가 나오면 조회 전용으로 실행된 것입니다.

```powershell
.\kakao_multi.bat --scan-only
```

제보할 때는 카카오톡 버전, Windows 버전, 오류 문구를 알려 주세요. 조회 결과에 `compatible pipe names`, `named-pipe handles`가 포함된 두 줄이 나오면 함께 보내 주세요. 채팅 화면이나 로그인 정보는 필요하지 않습니다.

## 동작 원리

현재 Windows 세션의 카카오톡 프로세스별로 잠금 핸들을 확인합니다. `KakaoTalk.exe`는 이름이 지정된 세마포어를, `KakaoTalkUI.exe`는 같은 키로 연결되는 Qt 파이프, 공유 메모리, 세마포어를 찾습니다. 조건을 만족하는 핸들을 하나로 특정할 수 없으면 해당 프로세스를 건너뜁니다.

![이전 버전의 잠금 해제 화면](docs/preview.png)

## License

[![License: CC BY-NC 4.0](https://img.shields.io/badge/License-CC%20BY--NC%204.0-lightgrey.svg)](https://creativecommons.org/licenses/by-nc/4.0/)

이 프로젝트는 CC BY-NC 4.0 라이선스를 따릅니다.
- 수정 및 재배포 가능
- 출처 표기 필수
- 상업적 사용 금지

`handle64.exe`는 Microsoft Sysinternals 소유이며 별도 라이선스가 적용됩니다.

## Acknowledgments

- [Sysinternals Handle](https://learn.microsoft.com/en-us/sysinternals/downloads/handle) by Mark Russinovich
