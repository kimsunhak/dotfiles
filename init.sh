#!/bin/bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFS_DIR="$DOTFILES_DIR/preferences"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
BREW=/opt/homebrew/bin/brew

show_usage() {
    cat <<'USAGE'
사용법: ./init.sh [명령어]

  all    전체 설치 (기본값): brew → cli → apps → link
  brew   Homebrew 설치
  cli    CLI 도구와 Oh My Zsh 설치 (Brewfile.cli)
  apps   GUI 앱 설치 (Brewfile.apps)
  link   설정 파일 연결 (기존 파일은 ~/.dotfiles-backup 에 백업)
  help   도움말
USAGE
}

require_apple_silicon() {
    if [ "$(uname -s)-$(uname -m)" != "Darwin-arm64" ]; then
        echo "Apple Silicon 맥에서만 설치할 수 있어요." >&2
        exit 1
    fi
}

install_homebrew() {
    require_apple_silicon
    if [ -x "$BREW" ]; then
        echo "[brew] 이미 설치됨"
        return
    fi
    echo "[brew] 설치 중..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
}

install_bundle() {
    if [ ! -x "$BREW" ]; then
        echo "Homebrew 가 없어요. 먼저 ./init.sh brew 를 실행하세요." >&2
        return 1
    fi
    "$BREW" bundle --no-upgrade --file="$DOTFILES_DIR/$1"
}

install_cli() {
    echo "[cli] CLI 도구 설치 중..."
    # nvm 은 이 폴더를 직접 만들지 않는다
    mkdir -p "$HOME/.nvm"
    if [ ! -d "$HOME/.oh-my-zsh" ]; then
        git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh" || return 1
    fi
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
    local failed=()
    install_homebrew
    install_cli || failed+=(cli)
    install_apps || failed+=(apps)
    link_configs

    if [ "${#failed[@]}" -gt 0 ]; then
        echo ""
        echo "실패한 단계: ${failed[*]} — 위 오류를 해결한 뒤 ./init.sh <단계> 로 다시 실행하세요." >&2
        return 1
    fi
    echo ""
    echo "설치 완료. 터미널을 다시 열고, README 의 '설치 후 할 일'을 진행하세요."
}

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
