# Only a single foreground command has an unambiguous exit status.
autoload -Uz add-zsh-hook
_mochi_emit() {
  /usr/bin/notifyutil -z 0 -p "local.desktop.MochiCat.$1" >/dev/null 2>&1 || true
}
_mochi_before() {
  emulate -L zsh
  typeset -g _mochi_action=''
  local -a words=( ${(z)2} )
  local word
  for word in "${words[@]}"; do
    case "$word" in ('|'|'||'|'&'|'&&'|';'|$'\n') return 0 ;; esac
  done
  case "${words[1]:t} ${words[2]} ${words[3]}" in
    'git commit '*)
      [[ ${words[(Ie)--dry-run]} != 0 ]] && return 0
      typeset -g _mochi_head=$(command git rev-parse --verify HEAD 2>/dev/null)
      _mochi_action=commit ;;
    npm\ run\ build*|pnpm\ run\ build*|yarn\ run\ build*|bun\ run\ build*|pnpm\ build*|yarn\ build*|vite\ build\ *|cargo\ build\ *|swift\ build\ *|go\ build\ *|make\ *|xcodebuild\ *)
      _mochi_action=building
      _mochi_emit building ;;
  esac
  return 0
}
_mochi_after() {
  local result=$?
  emulate -L zsh
  local action=${_mochi_action:-}
  _mochi_action=''
  if [[ $action == building ]]; then
    if (( result == 0 )); then _mochi_emit success; else _mochi_emit failure; fi
  elif [[ $action == commit && $result == 0 ]]; then
    local head=$(command git rev-parse --verify HEAD 2>/dev/null)
    if [[ -n $head && $head != $_mochi_head ]]; then _mochi_emit commit; fi
  fi
  return 0
}
add-zsh-hook preexec _mochi_before
add-zsh-hook precmd _mochi_after
