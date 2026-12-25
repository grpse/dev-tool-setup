# Extend a marked region using Zsh's built-in line editor.
_dev_setup_select() {
  if (( ! REGION_ACTIVE )); then
    MARK=$CURSOR
    REGION_ACTIVE=1
  fi
  zle "${WIDGET#dev-select-}"
}
() {
  local key motion
  while read -r key motion; do
    zle -N "dev-select-$motion" _dev_setup_select
    bindkey "^[[1;$key" "dev-select-$motion"
  done <<'KEYS'
2A up-line
2B down-line
2C forward-char
2D backward-char
2H beginning-of-line
2F end-of-line
4C forward-word
4D backward-word
6A up-line
6B down-line
6C forward-word
6D backward-word
6H beginning-of-buffer-or-history
6F end-of-buffer-or-history
KEYS
}
