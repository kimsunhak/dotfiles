#!/bin/bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFS_DIR="$DOTFILES_DIR/preferences"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# Rosetta 터미널에서는 uname -m 이 x86_64 로 나와서 하드웨어 값을 직접 본다
is_apple_silicon() { [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ]; }

if is_apple_silicon; then
    DEFAULT_BREW_PREFIX=/opt/homebrew
else
    DEFAULT_BREW_PREFIX=/usr/local
fi
# 테스트가 실제 Homebrew 를 건드리지 않도록 위치를 바꿀 수 있게 한다
BREW="${DOTFILES_BREW_PREFIX:-$DEFAULT_BREW_PREFIX}/bin/brew"

# Homebrew 는 Intel 용 새 바이너리를 만들지 않는다. 바이너리가 남아 있는 도구와,
# 직접 빌드하더라도 이 저장소의 설정에 필요한 gh, tmux 만 Intel 에 설치한다.
INTEL_CLI="gh gitleaks make nvm tcping tmux zsh-autosuggestions zsh-syntax-highlighting"
APPLE_SILICON_ONLY_APPS="ardia herdr-app"

show_usage() {
    cat <<'USAGE'
사용법: ./init.sh [명령어]

  all    전체 설치 (기본값): brew → cli → apps → link
  brew   Homebrew 설치 (Intel 맥은 지원하지 않음)
  cli    CLI 도구와 Oh My Zsh 설치 (Brewfile.cli)
  apps   GUI 앱 설치 (Brewfile.apps)
  link   설정 파일 연결 (기존 파일은 ~/.dotfiles-backup 에 백업)
  help   도움말
USAGE
}

contains_word() {
    case " $1 " in
        *" $2 "*) return 0 ;;
        *) return 1 ;;
    esac
}

# 인자: Brewfile 이름. 담긴 항목 이름을 한 줄에 하나씩 출력한다
bundle_items() { sed -nE 's/^(brew|cask) "([^"]+)".*/\2/p' "$DOTFILES_DIR/$1"; }

intel_supports() {
    case "$1" in
        Brewfile.cli) contains_word "$INTEL_CLI" "$2" ;;
        Brewfile.apps)
            # Raycast 의 Intel 용은 macOS 15 까지만 나온다
            if [ "$2" = raycast ] && [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 26 ]; then
                return 1
            fi
            ! contains_word "$APPLE_SILICON_ONLY_APPS" "$2"
            ;;
    esac
}

# 인자: Brewfile 이름, installable|skipped. 이 맥 기준으로 골라 한 줄로 출력한다
select_items() {
    local item kind selected=()
    for item in $(bundle_items "$1"); do
        if is_apple_silicon || intel_supports "$1" "$item"; then
            kind=installable
        else
            kind=skipped
        fi
        [ "$kind" != "$2" ] || selected+=("$item")
    done
    echo "${selected[*]-}"
}

show_manual_install() {
    cat <<MANUAL

Homebrew 가 없고, 공식 설치 스크립트는 Intel 맥을 지원하지 않아요.
필요한 것은 각 공식 사이트에서 직접 설치하세요.
  CLI: $(select_items Brewfile.cli installable)
  앱:  $(select_items Brewfile.apps installable)
MANUAL
}

install_homebrew() {
    if [ -x "$BREW" ]; then
        echo "[brew] 이미 설치됨"
        return
    fi
    if ! is_apple_silicon; then
        show_manual_install >&2
        return 1
    fi
    echo "[brew] 설치 중..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
}

install_bundle() {
    local skipped
    if [ ! -x "$BREW" ]; then
        echo "Homebrew 가 없어요. 먼저 ./init.sh brew 를 실행하세요." >&2
        return 1
    fi
    skipped="$(select_items "$1" skipped)"
    if [ -n "$skipped" ]; then
        echo "  Intel 맥이라 건너뛰는 항목: $skipped"
    fi
    HOMEBREW_BUNDLE_BREW_SKIP="$skipped" HOMEBREW_BUNDLE_CASK_SKIP="$skipped" "$BREW" bundle --no-upgrade --file="$DOTFILES_DIR/$1"
}

install_oh_my_zsh() {
    if [ -d "$HOME/.oh-my-zsh" ]; then
        return
    fi
    git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
}

install_cli() {
    echo "[cli] CLI 도구 설치 중..."
    # nvm 은 이 폴더를 직접 만들지 않는다
    mkdir -p "$HOME/.nvm"
    install_oh_my_zsh || return 1
    install_bundle Brewfile.cli
}

install_apps() {
    echo "[apps] GUI 앱 설치 중..."
    install_bundle Brewfile.apps
}

# 인자: 저장소 안 경로(preferences 기준), 홈 안 경로
link_file() {
    local source="$PREFS_DIR/$1"
    local target="$HOME/$2"

    if [ "$(readlink "$target" || true)" = "$source" ]; then
        echo "  ✓ ~/$2 이미 연결됨"
        return
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        mkdir -p "$(dirname "$BACKUP_DIR/$2")"
        mv "$target" "$BACKUP_DIR/$2"
        echo "  ↪ 기존 ~/$2 백업: $BACKUP_DIR/$2"
    fi
    mkdir -p "$(dirname "$target")"
    ln -s "$source" "$target"
    echo "  ✓ ~/$2 연결됨"
}

link_configs() {
    echo "[link] 설정 파일 연결 중..."
    link_file zsh/.zshrc .zshrc
    link_file zsh/.zprofile .zprofile
    link_file zsh/.zshenv .zshenv
    link_file git/.gitconfig .gitconfig
    link_file git/ignore .config/git/ignore
    link_file tmux/.tmux.conf .tmux.conf
    link_file ghostty/config .config/ghostty/config
}

# 앱 하나의 설치 실패가 나머지 단계를 막지 않게 하고, 실패한 단계는 끝에 모아 알린다
run_all() {
    local failed=() done_message="설치 완료"
    if [ ! -x "$BREW" ] && ! is_apple_silicon; then
        install_oh_my_zsh || failed+=(cli)
        link_configs
        show_manual_install
        done_message="설정 연결 완료 (앱과 CLI 는 설치하지 않음)"
    else
        install_homebrew
        install_cli || failed+=(cli)
        install_apps || failed+=(apps)
        link_configs
    fi

    if [ "${#failed[@]}" -gt 0 ]; then
        echo ""
        echo "실패한 단계: ${failed[*]} — 위 오류를 해결한 뒤 ./init.sh <단계> 로 다시 실행하세요." >&2
        return 1
    fi
    echo ""
    echo "$done_message. 터미널을 다시 열고, README 의 '설치 후 할 일'을 진행하세요."
}

if [ "$(uname -s)" != Darwin ]; then
    echo "macOS 에서만 쓸 수 있어요." >&2
    exit 1
fi

case "${1:-all}" in
    all) run_all ;;
    brew) install_homebrew ;;
    cli) install_cli ;;
    apps) install_apps ;;
    link) link_configs ;;
    help | --help | -h) show_usage ;;
    *)
        echo "알 수 없는 명령어: $1" >&2
        show_usage >&2
        exit 1
        ;;
esac
