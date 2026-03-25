export VISUAL=vim
export EDITOR=vim

###############################################################################
# Sécurité & confort (Bash/Zsh)
###############################################################################

_TRASH_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/trash/files"
mkdir -p "$_TRASH_DIR"

# set -o noclobber

_now() { date "+%Y%m%d-%H%M%S"; }

safe_rm() {
  if [ $# -eq 0 ]; then
    echo "Usage: safe_rm <fichier|dossier> [...]" >&2
    return 2
  fi
  for target in "$@"; do
    if [ ! -e "$target" ]; then
      echo "safe_rm: introuvable: $target" >&2
      continue
    fi
    base="$(basename -- "$target")"
    ts="$(_now)"
    dest="$_TRASH_DIR/${base}.${ts}"
    [ -d "$target" ] && dest="${dest}.dir"
    mv -- "$target" "$dest" || {
      echo "safe_rm: échec déplacement $target" >&2
      continue
    }
    echo "→ Déplacé dans corbeille: $dest"
  done
}
alias rm='safe_rm'

restore() {
  if [ ! -d "$_TRASH_DIR" ]; then
    echo "Aucune corbeille." >&2
    return 1
  fi
  if [ $# -eq 0 ]; then
    echo "Contenu corbeille (trié par date):"
    ls -1t -- "$_TRASH_DIR"
    echo "Utilise: restore <nom_partiel> pour restaurer."
    return 0
  fi
  pattern="$1"
  cand="$(ls -1t -- "$_TRASH_DIR" | grep -m1 -- "$pattern")"
  [ -z "$cand" ] && { echo "Aucun élément correspondant à: $pattern" >&2; return 1; }
  src="$_TRASH_DIR/$cand"
  base="$(printf '%s\n' "$cand" | sed -E 's/\.[0-9]{8}-[0-9]{6}(\.dir)?$//')"
  dest="./$base"
  [ -e "$dest" ] && dest="./${base}-restored-$(_now)"
  mv -- "$src" "$dest" && echo "← Restauré: $dest"
}

_backup_if_exists() {
  [ -e "$1" ] || return 0
  ts="$(_now)"
  dir="$(dirname -- "$1")"
  file="$(basename -- "$1")"
  backup="$dir/.$file.bak.$ts"
  cp -a -- "$1" "$backup" && echo "✓ Sauvegarde cachée : $backup"
}

safe_vim() {
  [ $# -eq 0 ] && { command vim; return; }
  for f in "$@"; do case "$f" in -*) ;; * ) _backup_if_exists "$f";; esac; done
  command vim "$@"
}
alias vim='safe_vim'

safe_nano() {
  [ $# -eq 0 ] && { command nano; return; }
  for f in "$@"; do case "$f" in -*) ;; * ) _backup_if_exists "$f";; esac; done
  command nano "$@"
}
alias nano='safe_nano'

alias cp='cp -i'
alias mv='mv -i'
set -o pipefail 2>/dev/null

safe_sed() {
  args=(); files=(); inplace=0
  while [ $# -gt 0 ]; do
    case "$1" in -i*) inplace=1; args+=("$1");; -* ) args+=("$1");; * ) files+=("$1");; esac
    shift
  done
  if [ $inplace -eq 1 ]; then
    for f in "${files[@]}"; do [ -e "$f" ] && _backup_if_exists "$f"; done
  fi
  command sed "${args[@]}" "${files[@]}"
}

safe_awk() { command awk "$@"; }

alias chmod='chmod -c'
alias chown='chown -c'
alias chgrp='chgrp -c'

tarx() {
  [ $# -lt 1 ] && { echo "Usage: tarx <archive> [destination]" >&2; return 2; }
  arc="$1"; dest="${2:-.}"
  [ ! -f "$arc" ] && { echo "tarx: archive introuvable: $arc" >&2; return 1; }
  echo "Contenu de l’archive:"; tar -tf -- "$arc" | sed -n '1,50p'
  printf "Extraire vers '%s' ? [y/N] " "$dest"; read -r ans
  case "$ans" in y|Y) mkdir -p -- "$dest" && tar -xf -- "$arc" -C "$dest" ;; * ) echo "Annulé." ;; esac
}

alias unzip='unzip -l'
unzipx() {
  [ $# -lt 1 ] && { echo "Usage: unzipx <archive.zip> [destination]" >&2; return 2; }
  arc="$1"; dest="${2:-.}"
  unzip -l -- "$arc" || return
  printf "Extraire vers '%s' ? [y/N] " "$dest"; read -r ans
  case "$ans" in y|Y) mkdir -p -- "$dest" && unzip -o -- "$arc" -d "$dest" ;; * ) echo "Annulé." ;; esac
}

safe_vimdiff() {
  [ $# -eq 0 ] && { command vimdiff; return; }
  for f in "$@"; do case "$f" in -*) ;; * ) [ -e "$f" ] && _backup_if_exists "$f";; esac; done
  command vimdiff "$@"
}
alias vimdiff='safe_vimdiff'
alias ll='ls -l'

export HISTTIMEFORMAT="%F %T "
shopt -s histappend 2>/dev/null
PROMPT_COMMAND='history -a; '"$PROMPT_COMMAND"
