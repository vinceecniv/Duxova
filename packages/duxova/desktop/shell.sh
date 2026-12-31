# Duxova: a prompt with the folder and the state of git, and what makes a terminal pleasant.
# The colors are the 16 of the terminal, which follow the theme. Your own ~/.bashrc runs after this,
# so anything here can be changed there.
if [ -n "${BASH_VERSION-}" ] && [[ $- == *i* && $TERM != dumb ]]; then
  if [ -r /usr/share/git-core/contrib/completion/git-prompt.sh ]; then
    . /usr/share/git-core/contrib/completion/git-prompt.sh
    GIT_PS1_SHOWDIRTYSTATE=1 GIT_PS1_SHOWUPSTREAM=auto GIT_PS1_STATESEPARATOR=' '
  else
    __git_ps1() { return $?; }
  fi
  __duxova_mark() {  # red after a command that failed; the plain console has no nicer sign
    local color=34 sign=❯
    [ "$1" = 0 ] || color=31
    [ "$TERM" != linux ] || sign='$'
    [ "$EUID" != 0 ] || sign='#'
    printf '\001\e[1;%sm\002%s\001\e[0m\002' "$color" "$sign"
  }
  # Who and where only when that is not obvious.
  PS1=
  if [ -n "${SSH_CONNECTION-}${CONTAINER_ID-}" ] || [ "$EUID" = 0 ]; then PS1='\[\e[32m\]\u@\h\[\e[0m\] '; fi
  PS1+='\[\e[1;34m\]\w\[\e[0m\]$(__git_ps1 " \001\e[95m\002%s\001\e[0m\002") $(__duxova_mark $?) '
  PROMPT_DIRTRIM=4
  HISTCONTROL=ignoreboth:erasedups HISTSIZE=20000 HISTFILESIZE=40000

  if command -v eza > /dev/null; then
    alias ll='eza -l --icons=auto --group-directories-first --git'
    alias la='ll -a'
    alias lt='eza --tree --level=2 --icons=auto --group-directories-first'
  fi
  # Ctrl+R searches earlier commands, Ctrl+T files, Alt+C folders.
  if [ -r /usr/share/fzf/shell/key-bindings.bash ]; then
    export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS-"--height=40% --layout=reverse --border=rounded --color=16,fg+:-1,bg+:0,hl:4,hl+:12,pointer:4,prompt:4,info:8,border:8"}"
    if command -v fd > /dev/null; then
      export FZF_CTRL_T_COMMAND="${FZF_CTRL_T_COMMAND-fd --hidden --exclude .git}" FZF_ALT_C_COMMAND="${FZF_ALT_C_COMMAND-fd --type d --hidden --exclude .git}"
    fi
    . /usr/share/fzf/shell/key-bindings.bash
  fi
  # In kitty fastfetch shows the logo as an image, in the color of the theme. Elsewhere, with options or with a config
  # of your own it does what it always does. It reads an SVG without transparency, so it gets a PNG.
  fastfetch() {
    local svg=~/.local/share/icons/hicolor/scalable/apps/duxova-logo.svg png=${XDG_CACHE_HOME:-$HOME/.cache}/duxova/fastfetch.png
    [ -r "$svg" ] || svg=/usr/share/icons/hicolor/scalable/apps/duxova-logo.svg
    if [ $# = 0 ] && [ "$TERM" = xterm-kitty ] && [ -t 1 ] && [ ! -e "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/config.jsonc" ] \
      && { [ "$png" -nt "$svg" ] || { mkdir -p "${png%/*}" && magick -background none -density 192 "$svg" -trim +repage -depth 8 "PNG32:$png"; } 2> /dev/null; }; then
      command fastfetch --logo-type kitty --logo "$png" --logo-width 26 --logo-recache true
    else
      command fastfetch "$@"
    fi
  }
  if command -v zoxide > /dev/null; then export _ZO_DOCTOR=0; eval "$(zoxide init bash)"; fi
fi
