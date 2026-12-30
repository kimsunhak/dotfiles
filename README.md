# dotfiles

새 맥에 개발 환경을 한 번에 설치하는 스크립트와 설정 파일이에요. Apple Silicon 맥 전용이에요.

## 설치

```bash
git clone https://github.com/kimsunhak/dotfiles.git ~/dotfiles
~/dotfiles/init.sh
```

설정 파일은 이 폴더를 가리키는 심볼릭 링크로 연결돼요. 설치한 뒤에 폴더를 옮기거나 지우면 설정이 끊어져요.

기존 설정 파일이 있으면 `~/.dotfiles-backup/<날짜-시각>/`으로 옮긴 뒤 연결해요. 되돌리려면 링크를 지우고 백업 파일을 원래 자리로 옮기세요.

## 일부만 실행

| 명령 | 하는 일 |
|---|---|
| `./init.sh` | 전체 설치 |
| `./init.sh brew` | Homebrew 설치 |
| `./init.sh cli` | CLI 도구와 Oh My Zsh 설치 |
| `./init.sh apps` | GUI 앱 설치 |
| `./init.sh link` | 설정 파일 연결 |

여러 번 실행해도 괜찮아요. 이미 설치하거나 연결한 항목은 건너뛰어요.

## 담긴 것

- `Brewfile.apps`: GUI 앱 목록
- `Brewfile.cli`: CLI 도구 목록
- `preferences/zsh/`: zsh 설정 (Oh My Zsh, agnoster 테마)
- `preferences/git/`: git 설정
- `preferences/tmux/`: tmux 한국어 설정
- `preferences/ghostty/`: Ghostty 색상과 투명도

## 설치 후 할 일

1. GitHub에 로그인해요.

   ```bash
   gh auth login
   ```

2. git 이름과 이메일을 정해요. 이 값은 저장소에 올라가지 않는 `~/.gitconfig.local`에 저장돼요. `git config --global`은 이 저장소의 파일을 고치므로 쓰지 마세요.

   ```bash
   git config --file ~/.gitconfig.local user.name "이름"
   git config --file ~/.gitconfig.local user.email "me@example.com"
   ```

3. Node.js를 설치해요.

   ```bash
   nvm install --lts
   ```

4. Java가 필요하면 설치해요. 버전 21을 기본 `JAVA_HOME`으로 써요.

   ```bash
   brew install --cask corretto@21 corretto@25
   ```

5. 회사용 alias나 API 키는 `~/.zshrc.local`에 적어요. 형식은 `preferences/zsh/.zshrc.local.example`을 참고하세요.

`~/Library/Application Support/com.mitchellh.ghostty/config`에 설정이 있으면 Ghostty가 그 파일을 우선해요. 색상이 적용되지 않으면 그 파일을 비우세요.

## 테스트

임시 홈 폴더에서 연결과 백업 동작을 확인해요. 실제 홈은 바꾸지 않아요.

```bash
./tests/link.test.sh
```
