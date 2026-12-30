#!/bin/bash
# init.sh link 의 공개 동작을 임시 HOME 에서 검증한다. 실제 홈은 건드리지 않는다.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

run_link() { HOME="$1" "$ROOT/init.sh" link > "$1/.out" 2>&1; }
links_to() { [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]; }
backup_of() { find "$1/.dotfiles-backup" -path "*/$2" 2>/dev/null | head -1; }

# 빈 홈
home="$(new_home)"
check "빈 홈에서 성공한다" run_link "$home"
check ".zshrc 를 연결한다" links_to "$home/.zshrc" "$ROOT/preferences/zsh/.zshrc"
check ".zprofile 을 연결한다" links_to "$home/.zprofile" "$ROOT/preferences/zsh/.zprofile"
check ".zshenv 를 연결한다" links_to "$home/.zshenv" "$ROOT/preferences/zsh/.zshenv"
check ".gitconfig 를 연결한다" links_to "$home/.gitconfig" "$ROOT/preferences/git/.gitconfig"
check "git ignore 를 연결한다" links_to "$home/.config/git/ignore" "$ROOT/preferences/git/ignore"
check ".tmux.conf 를 연결한다" links_to "$home/.tmux.conf" "$ROOT/preferences/tmux/.tmux.conf"
check "Ghostty 설정을 연결한다" links_to "$home/.config/ghostty/config" "$ROOT/preferences/ghostty/config"
check "백업할 것이 없으면 백업 폴더를 만들지 않는다" test ! -e "$home/.dotfiles-backup"

# 두 번째 실행
check "다시 실행해도 성공한다" run_link "$home"
check "이미 연결된 파일은 백업하지 않는다" test ! -e "$home/.dotfiles-backup"

# 기존 파일이 있는 홈
home="$(new_home)"
mkdir -p "$home/.config/ghostty"
echo "내 기존 설정" > "$home/.zshrc"
echo "기존 ghostty" > "$home/.config/ghostty/config"
ln -s /nonexistent "$home/.tmux.conf"
check "기존 파일이 있어도 성공한다" run_link "$home"
check "기존 .zshrc 자리를 링크로 바꾼다" links_to "$home/.zshrc" "$ROOT/preferences/zsh/.zshrc"
check "기존 .zshrc 내용을 백업에 남긴다" same_text "$(cat "$(backup_of "$home" .zshrc)")" "내 기존 설정"
check "하위 폴더 경로를 유지해 백업한다" same_text "$(cat "$(backup_of "$home" .config/ghostty/config)")" "기존 ghostty"
check "깨진 링크도 백업한다" links_to "$(backup_of "$home" .tmux.conf)" /nonexistent

# 로컬 파일
home="$(new_home)"
echo "local" > "$home/.zshrc.local"
run_link "$home"
check "로컬 파일은 바꾸지 않는다" same_text "$(cat "$home/.zshrc.local")" "local"

# git 신원이 저장소가 아니라 로컬 파일에서 온다
home="$(new_home)"
run_link "$home"
check "저장소의 .gitconfig 에는 신원이 없다" is_empty "$(HOME="$home" git config --global --includes user.email)"
printf '[user]\n\temail = me@example.com\n' > "$home/.gitconfig.local"
check ".gitconfig.local 의 신원을 읽는다" same_text "$(HOME="$home" git config --global --includes user.email)" "me@example.com"

# git 이 gh 로 로그인한다. GUI 앱처럼 PATH 에 Homebrew 가 없어도 찾아야 한다
if [ -x /opt/homebrew/bin/gh ] || [ -x /usr/local/bin/gh ]; then
    password="$(printf 'protocol=https\nhost=github.com\n\n' | env -i HOME="$home" PATH=/usr/bin:/bin GH_TOKEN=fake-token GIT_TERMINAL_PROMPT=0 git credential fill 2>&1 | sed -n 's/^password=//p')"
    check "PATH 에 gh 가 없어도 git 이 gh 로 로그인한다" same_text "$password" "fake-token"
fi

# 도구가 하나도 없는 홈에서도 셸이 오류 없이 뜬다
home="$(new_home)"
run_link "$home"
shell_err="$(HOME="$home" ZDOTDIR="$home" TERM=xterm-256color zsh -lic 'alias ccd > /dev/null' 2>&1 >/dev/null)"
check "빈 홈에서 zsh 가 오류 출력 없이 뜬다" is_empty "$shell_err"
[ -z "$shell_err" ] || echo "$shell_err" | head -5

check "첫 프롬프트에 실패 상태를 남기지 않는다" env HOME="$home" ZDOTDIR="$home" zsh -c 'source ~/.zshenv && source ~/.zprofile && source ~/.zshrc'

# 잘못된 명령
check "모르는 명령은 실패한다" bash -c "! HOME='$home' '$ROOT/init.sh' nope > /dev/null 2>&1"

exit "$FAILED"
