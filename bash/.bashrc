# Borra las ramas locales cuyo remoto ya no existe ("gone")
alias git-cleanup='git branch -vv | grep "gone]" | awk '\''{print $1}'\'' | xargs -r git branch -D'

[ -f "/c/ghcup/env" ] && . "/c/ghcup/env" # ghcup-env
