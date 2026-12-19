# KakaoTalk Multi-Instance

Windows에서 카카오톡 창을 하나 더 여는 도구입니다. 카카오톡을 자동으로 실행하거나 로그인하지는 않습니다.

x64 Windows 10/11과 관리자 권한이 필요합니다. 카카오톡의 중복 실행 잠금을 강제로 해제하는 방식이라 앱이 멈추거나 종료될 수 있습니다. 작성 중인 메시지나 전송 중인 파일을 먼저 정리하고, 카카오톡 업데이트가 끝난 뒤 실행하세요.

## 다운로드와 압축 풀기

1. [최신 릴리스](https://github.com/Blue-B/KakaoTalk-Multi-Instance/releases/latest)의 `Assets`에서 `KakaoTalk-Multi-Instance.zip`을 받습니다. `Source code (zip)`이 아닙니다.
2. 받은 ZIP을 우클릭하고 `모두 압축 풀기`를 선택합니다. 업데이트할 때도 새 폴더에 압축을 풀어 이전 파일과 섞이지 않게 합니다.
3. Microsoft [Sysinternals Handle](https://learn.microsoft.com/en-us/sysinternals/downloads/handle)을 따로 받습니다. `Handle.zip`의 압축을 풀고 `handle64.exe`를 `kakao_multi.bat` 옆에 넣습니다.

```text
├── kakao_multi.bat
├── kakao_multi.ps1
└── handle64.exe
```

## 카카오톡 창 하나 더 열기

1. 카카오톡을 실행하고 첫 번째 창은 열린 상태로 둡니다.
2. 압축을 푼 폴더에서 `kakao_multi.bat`를 더블클릭합니다. Windows가 관리자 권한을 요청하면 이 파일을 실행한 직후 뜬 요청인지 확인하고 허용합니다.
3. 결과에 `Closed`와 `Now run another KakaoTalk instance.`가 나오면 Enter를 눌러 결과 창을 닫고, 시작 메뉴에서 카카오톡을 다시 실행합니다.
4. 기존 창이 유지된 채 별도의 로그인 창이 열렸는지 확인합니다. 기존 창만 앞으로 오면 다중 실행에 성공한 것이 아닙니다.

## 문제가 생겼을 때

- `handle64.exe not found!`: `handle64.exe`가 `.bat` 바로 옆에 있는지 확인합니다.
- `KakaoTalk not running`: 같은 Windows 사용자 세션에서 카카오톡을 먼저 엽니다.
- 잠금을 찾거나 해제하지 못했거나 기존 창만 다시 뜨면, 반복 실행하지 말고 카카오톡 버전, Windows 버전, 오류 문구를 남겨 주세요.

카카오톡이 멈추거나 이상하게 동작하면 알림 영역의 카카오톡 아이콘에서 종료한 뒤 평소처럼 다시 켭니다.

### 오류 제보용 조회 전용 모드

최신 ZIP에서 나온 배치 파일을 사용하세요. `v0.0.2`는 조회 전용 옵션을 무시하고 잠금을 해제할 수 있습니다.

카카오톡을 연 상태로, 스크립트 폴더의 파일 탐색기 주소 표시줄에 `powershell`을 입력합니다. 열린 창에서 아래 명령을 실행하고 관리자 권한 요청을 허용합니다. `none closed (scan only)`가 나오면 잠금은 닫히지 않은 것입니다. 제보에는 이 실행 결과를 첨부하면 됩니다. 채팅이나 로그인 정보는 필요하지 않습니다.

```powershell
.\kakao_multi.bat --scan-only
```

## License

[![License: CC BY-NC 4.0](https://img.shields.io/badge/License-CC%20BY--NC%204.0-lightgrey.svg)](https://creativecommons.org/licenses/by-nc/4.0/)

이 프로젝트는 CC BY-NC 4.0 라이선스를 따릅니다.
- 수정 및 재배포 가능
- 출처 표기 필수
- 상업적 사용 금지

`handle64.exe`는 Microsoft Sysinternals 소유이며 별도 라이선스가 적용됩니다.

## Acknowledgments

- [Sysinternals Handle](https://learn.microsoft.com/en-us/sysinternals/downloads/handle) by Mark Russinovich
