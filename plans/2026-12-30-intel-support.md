# Intel 맥 지원

> **Plan — 이 시점의 결정 기록.** 현재 정책의 신뢰 소스가 아니다.
> 날짜: 2026-12-30 · 브랜치: feat/intel-support · 이슈: 없음 · 승인 출처: grill 합의

## 요구사항

- `init.sh` 를 Intel 맥에서도 쓴다. Apple Silicon 의 설치 결과는 바꾸지 않는다.

## 조사 결과

- Homebrew 는 Intel 용 새 바이너리를 만들지 않고, 2027년 9월 이후 Intel 실행을 막을 예정이다 ([Support Tiers](https://docs.brew.sh/Support-Tiers)).
- 공식 설치 스크립트는 Intel 맥에서 중단된다. 이미 설치된 Homebrew 는 아직 동작한다.
- CLI 31개 중 의존성까지 Intel 바이너리가 있는 것은 gitleaks, make, nvm, tcping, zsh 플러그인 2개뿐이다. gradle, jmeter, kotlin-language-server 는 openjdk 를 빌드해야 한다.
- Ardia 와 Herdr 은 Apple Silicon 전용이다. Raycast 의 Intel 용은 macOS 15 까지만 나온다.

## 합의한 결정

- Intel 에는 필수 CLI 만 설치한다. 바이너리가 있는 6개에, 이 저장소의 설정이 쓰는 gh 와 tmux 를 빌드해서 더한다.
- Homebrew 가 없는 Intel 맥에서는 설정만 연결하고 직접 설치할 목록을 보여 준다.

## 정한 것과 이유

- **Brewfile 은 하나로 유지**: Intel 에서 뺄 항목은 `brew bundle` 의 건너뛰기 환경 변수로 넘긴다. 목록이 둘로 갈라져 어긋나는 일을 막는다.
- **Intel CLI 는 허용 목록**: Brewfile 에 도구를 더해도 Intel 에서 뜻하지 않은 빌드가 시작되지 않는다.
- **하드웨어 값으로 판별**: Rosetta 터미널에서는 `uname -m` 이 `x86_64` 로 나온다.

## 버린 선택지

- 31개 전부 빌드: 오래 걸리고 opencv 처럼 큰 도구는 실패할 수 있다.
- Homebrew 를 `/usr/local` 에 수동 설치: 공식 문서에 없는 방법이라 언제든 깨질 수 있다.
