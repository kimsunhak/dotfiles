# Apple Silicon 은 /opt/homebrew, Intel 은 /usr/local
for brew_prefix in /opt/homebrew /usr/local; do
  if [[ -x "$brew_prefix/bin/brew" ]]; then
    eval "$("$brew_prefix/bin/brew" shellenv)"
    break
  fi
done
unset brew_prefix

# OrbStack 명령줄 도구
source ~/.orbstack/shell/init.zsh 2>/dev/null || :
