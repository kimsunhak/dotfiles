# 도구를 아직 설치하지 않은 맥에서도 셸이 떠야 해서, 외부 파일은 있을 때만 읽는다.
# 함수로 묶으면 읽은 파일의 typeset 변수가 함수 안에 갇히므로 매번 풀어 쓴다.

# 로그인 셸이 아니면 HOMEBREW_PREFIX 가 없다
if [[ -n "$HOMEBREW_PREFIX" ]]; then
  BREW_PREFIX="$HOMEBREW_PREFIX"
elif [[ -d /opt/homebrew ]]; then
  BREW_PREFIX=/opt/homebrew
else
  BREW_PREFIX=/usr/local
fi

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="agnoster"
plugins=(git)
[[ ! -f "$ZSH/oh-my-zsh.sh" ]] || source "$ZSH/oh-my-zsh.sh"

# agnoster 테마의 사용자@호스트 자리를 이모지로 바꾼다
prompt_context() {
  prompt_segment black default "🚀"
}

[[ ! -f "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] || source "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"

# NVM
export NVM_DIR="$HOME/.nvm"
[[ ! -f "$BREW_PREFIX/opt/nvm/nvm.sh" ]] || source "$BREW_PREFIX/opt/nvm/nvm.sh"

# Java
if JAVA_HOME_21=$(/usr/libexec/java_home -v 21 2>/dev/null); then
  export JAVA_HOME_21
  export JAVA_HOME="$JAVA_HOME_21"
fi
if JAVA_HOME_25=$(/usr/libexec/java_home -v 25 2>/dev/null); then
  export JAVA_HOME_25
fi

# bun
export BUN_INSTALL="$HOME/.bun"
[[ ! -f "$BUN_INSTALL/_bun" ]] || source "$BUN_INSTALL/_bun"

export PATH="$BUN_INSTALL/bin:$HOME/.local/bin:$PATH"

# Claude
alias ccd='claude --dangerously-skip-permissions'

# gh 계정별 git 이메일. 실제 값은 ~/.zshrc.local 에 둔다
typeset -A GIT_EMAILS

# gh auth switch 후 활성 gh 계정에 맞는 git 신원으로 전환한다.
# ~/.gitconfig 는 공개 저장소로 이어지는 링크라서 신원은 ~/.gitconfig.local 에 쓴다.
gh() {
  command gh "$@" || return
  if [[ "$1" == "auth" && "$2" == "switch" ]]; then
    local login email
    login=$(command gh api user -q .login) || return
    email="${GIT_EMAILS[$login]}"
    if [[ -z "$email" ]]; then
      echo "git identity: '$login' 매핑 없음 (~/.zshrc.local 의 GIT_EMAILS 에 추가 필요)" >&2
      return 1
    fi
    git config --file "$HOME/.gitconfig.local" user.name "$login"
    git config --file "$HOME/.gitconfig.local" user.email "$email"
    echo "git identity -> $login <$email>"
  fi
}

# 저장소에 올리지 않는 설정 (회사용 alias, 이메일, API 키)
[[ ! -f "$HOME/.zshrc.local" ]] || source "$HOME/.zshrc.local"

# 다른 위젯이 모두 등록된 뒤에 읽어야 한다
[[ ! -f "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] || source "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
