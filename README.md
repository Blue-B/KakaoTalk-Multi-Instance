# KakaoTalk Multi-Instance

PC에서 카카오톡 여러 개를 동시에 실행할 수 있는 도구입니다.

Sandboxie 방식은 최대 2개까지만 가능하지만, 이 도구는 개수 제한 없이 실행할 수 있습니다.

## Preview

![KakaoTalk Multi-Instance 실행 화면](docs/preview.png)

## 동작 원리

현재 Windows 세션에서 실행 중인 카카오톡을 찾아 프로세스별로 잠금 핸들을 확인합니다.

- `KakaoTalk.exe` (기존 버전): `{97C4DDD9-D36D-48b5-BB47-2C8299BA7D1E}` 세마포어를 찾습니다.
- `KakaoTalkUI.exe` (26.10.0.492): Qt 통신 파이프 이름에서 계산한 키와 공유 메모리, 세마포어의 키가 모두 일치할 때만 공유 메모리 핸들을 닫습니다. 잠금을 하나로 특정할 수 없으면 건너뜁니다.

`Found`는 실행 중인 카카오톡을 찾았다는 뜻입니다. `Closed`는 핸들을 닫았다는 뜻이며, 두 번째 카카오톡이 실행됐다는 뜻은 아닙니다. 26.10.0.492는 실행 감지와 잠금 식별까지 확인했고, Windows에서 두 번째 로그인 창이 열리는지는 아직 확인하지 못했습니다.

## 비교

| 방법 | 최대 개수 | 설치 | 리소스 |
| --- | --- | --- | --- |
| Sandboxie | 2개 | 필요 | 중간 |
| 가상머신 | 무제한 | 필요 | 높음 |
| **이 도구** | **무제한** | **불필요** | **낮음** |

## 사용법

### 준비

1. [Releases](../../releases)에서 스크립트 다운로드
2. [Sysinternals Handle](https://learn.microsoft.com/en-us/sysinternals/downloads/handle)에서 `handle64.exe` 다운로드
3. 같은 폴더에 배치

```
├── kakao_multi.bat
├── kakao_multi.ps1
└── handle64.exe
```

### 실행

1. 카카오톡 실행 (첫 번째 계정)
2. `kakao_multi.bat` 관리자 권한으로 실행
3. 카카오톡 실행 (두 번째 계정)
4. 추가 필요 시 2-3 반복

## 요구 사항

- Windows 10/11
- 관리자 권한

## 파일 구성

| 파일 | 설명 |
| --- | --- |
| kakao_multi.bat | 실행 파일 |
| kakao_multi.ps1 | 메인 스크립트 |
| handle64.exe | Sysinternals Handle (별도 다운로드) |

## License

[![License: CC BY-NC 4.0](https://img.shields.io/badge/License-CC%20BY--NC%204.0-lightgrey.svg)](https://creativecommons.org/licenses/by-nc/4.0/)

이 프로젝트는 CC BY-NC 4.0 라이선스를 따릅니다.
- 수정 및 재배포 가능
- 출처 표기 필수
- 상업적 사용 금지

`handle64.exe`는 Microsoft Sysinternals 소유이며 별도 라이선스가 적용됩니다.

## Acknowledgments

- [Sysinternals Handle](https://learn.microsoft.com/en-us/sysinternals/downloads/handle) by Mark Russinovich
