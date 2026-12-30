#!/bin/bash
# init.sh 의 설치 단계가 맥 종류에 맞게 동작하는지 가짜 brew 로 검증한다. 실제로 설치하지 않는다.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# 이 변수를 읽지 않는 init.sh 로 돌리면 이 맥의 진짜 brew 가 앱을 설치한다
if ! grep -q 'DOTFILES_BREW_PREFIX' "$ROOT/init.sh"; then
    echo "init.sh 가 가짜 brew 를 쓸 수 없어 테스트를 중단해요." >&2
    exit 1
fi

# 인자: 홈, arm64 여부(1|0), macOS 버전, brew 유무(brew|nobrew), init.sh 인자...
run_init() {
    local home="$1" arm="$2" macos="$3" brew="$4"
    shift 4
    local bin="$home/.stub-bin" prefix="$home/.stub-brew"
    mkdir -p "$bin" "$home/.oh-my-zsh"
    printf '#!/bin/bash\necho %s\n' "$arm" > "$bin/sysctl"
    printf '#!/bin/bash\necho %s\n' "$macos" > "$bin/sw_vers"
    printf '#!/bin/bash\necho called >> "%s/curl.log"\nexit 1\n' "$home" > "$bin/curl"
    chmod +x "$bin"/*
    if [ "$brew" = brew ]; then
        mkdir -p "$prefix/bin"
        cat > "$prefix/bin/brew" <<STUB
#!/bin/bash
echo "\$*" >> "$home/brew.log"
echo "\${HOMEBREW_BUNDLE_BREW_SKIP:-}" >> "$home/skip-brew.log"
echo "\${HOMEBREW_BUNDLE_CASK_SKIP:-}" >> "$home/skip-cask.log"
STUB
        chmod +x "$prefix/bin/brew"
    fi
    HOME="$home" PATH="$bin:$PATH" DOTFILES_BREW_PREFIX="$prefix" "$ROOT/init.sh" "$@" > "$home/out" 2>&1
}
fails() { ! "$@"; }
skips() { tr ' ' '\n' < "$1" | grep -qx "$2"; }
says() { grep -q -- "$2" "$1/out"; }

# Apple Silicon
home="$(new_home)"
check "arm64: 전체 설치가 성공한다" run_init "$home" 1 26.0 brew all
check "arm64: CLI 를 하나도 건너뛰지 않는다" is_empty "$(tr -d '\n' < "$home/skip-brew.log")"
check "arm64: 앱을 하나도 건너뛰지 않는다" is_empty "$(tr -d '\n' < "$home/skip-cask.log")"
check "arm64: 두 Brewfile 을 모두 설치한다" same_text "$(grep -c '^bundle' "$home/brew.log")" 2

# Intel + Homebrew
home="$(new_home)"
check "intel: 전체 설치가 성공한다" run_init "$home" 0 15.7 brew all
for tool in gh tmux nvm make tcping gitleaks zsh-autosuggestions zsh-syntax-highlighting; do
    check "intel: $tool 은 설치한다" fails skips "$home/skip-brew.log" "$tool"
done
for tool in git go opencv gradle jmeter kotlin-language-server; do
    check "intel: $tool 은 건너뛴다" skips "$home/skip-brew.log" "$tool"
done
check "intel: Ardia 는 건너뛴다" skips "$home/skip-cask.log" ardia
check "intel: Herdr 는 건너뛴다" skips "$home/skip-cask.log" herdr-app
check "intel macOS 15: Raycast 는 설치한다" fails skips "$home/skip-cask.log" raycast
check "intel: 설정도 연결한다" test -L "$home/.zshrc"

home="$(new_home)"
run_init "$home" 0 15.7 brew cli
check "intel: 필수 8개를 뺀 CLI 23개를 건너뛴다" same_text "$(wc -w < "$home/skip-brew.log" | tr -d ' ')" 23

home="$(new_home)"
run_init "$home" 0 26.1 brew apps
check "intel macOS 26: Raycast 는 건너뛴다" skips "$home/skip-cask.log" raycast

# Intel, Homebrew 없음
home="$(new_home)"
check "intel, brew 없음: 전체 실행은 설정 연결까지 하고 성공한다" run_init "$home" 0 15.7 nobrew all
check "intel, brew 없음: 설정을 연결한다" test -L "$home/.zshrc"
check "intel, brew 없음: 공식 설치 스크립트를 받지 않는다" test ! -e "$home/curl.log"
check "intel, brew 없음: 직접 설치할 CLI 를 알린다" says "$home" "tmux"
check "intel, brew 없음: 직접 설치할 앱을 알린다" says "$home" "ghostty"
check "intel, brew 없음: Intel 에서 못 쓰는 앱은 알리지 않는다" fails says "$home" "ardia"
check "intel, brew 없음: 설치를 마쳤다고 말하지 않는다" fails says "$home" "설치 완료"
check "intel, brew 없음: brew 명령은 실패한다" fails run_init "$(new_home)" 0 15.7 nobrew brew
check "intel, brew 없음: apps 명령은 실패한다" fails run_init "$(new_home)" 0 15.7 nobrew apps

exit "$FAILED"
