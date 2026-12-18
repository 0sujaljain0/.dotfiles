#!/bin/sh
# ~/.dotfiles/scripts/git-segments.sh
# usage: git-segments.sh <path> <client_width> <branch> <modified> <staged> <muted> <conflict> <sep>
#
# Flat git segment for tmux's status-right (no pill glyphs, so widths stay exact).
# Prints nothing outside a repo. Ends with a " · " separator when it prints.
#   < 90 cols   : nothing
#   < 130 cols  : branch ●            (dot = anything dirty)
#   otherwise   : branch ↑1 ↓2 +3 !2 ?1 ✗1

path=$1
width=${2:-200}
c_branch=${3:-yellow} c_mod=${4:-magenta} c_staged=${5:-green}
c_muted=${6:-brightblack} c_conflict=${7:-red} c_sep=${8:-brightblack}

[ "$width" -lt 90 ] 2>/dev/null && exit 0
cd "$path" 2>/dev/null || exit 0

# One call gives branch, ahead/behind and every changed file.
# --no-optional-locks: never fight your editor for index.lock.
status=$(git --no-optional-locks status --porcelain=v2 --branch 2>/dev/null) || exit 0

eval "$(printf '%s\n' "$status" | awk '
  $1=="#" && $2=="branch.head" { print "head=\"" $3 "\"" }
  $1=="#" && $2=="branch.ab"   { print "ahead=" substr($3,2) " behind=" substr($4,2) }
  $1=="1" || $1=="2"           { if (substr($2,1,1)!=".") s++; if (substr($2,2,1)!=".") u++ }
  $1=="?"                      { n++ }
  $1=="u"                      { c++ }
  END { printf "staged=%d unstaged=%d untracked=%d conflicts=%d\n", s, u, n, c }
')"
ahead=${ahead:-0} behind=${behind:-0}

[ -z "$head" ] && exit 0
[ "$head" = "(detached)" ] && head="@$(git rev-parse --short HEAD 2>/dev/null)"

trunc() { # trunc <string> <max>
  if [ ${#1} -gt "$2" ]; then printf '%s…' "$(printf '%s' "$1" | cut -c1-$(($2 - 1)))"; else printf '%s' "$1"; fi
}

branch_color=$c_branch
[ "$conflicts" -gt 0 ] && branch_color=$c_conflict
sep="#[fg=$c_sep] · "

if [ "$width" -lt 130 ]; then
  dot=""
  [ $((staged + unstaged + untracked + conflicts)) -gt 0 ] && dot=" #[fg=$c_mod]●"
  printf '#[fg=%s]%s%s%s' "$branch_color" "$(trunc "$head" 20)" "$dot" "$sep"
  exit 0
fi

info=""
[ "$ahead"     -gt 0 ] && info="$info #[fg=$c_branch]↑$ahead"
[ "$behind"    -gt 0 ] && info="$info #[fg=$c_branch]↓$behind"
[ "$staged"    -gt 0 ] && info="$info #[fg=$c_staged]+$staged"
[ "$unstaged"  -gt 0 ] && info="$info #[fg=$c_mod]!$unstaged"
[ "$untracked" -gt 0 ] && info="$info #[fg=$c_muted]?$untracked"
[ "$conflicts" -gt 0 ] && info="$info #[fg=$c_conflict]✗$conflicts"

printf '#[fg=%s]%s%s%s' "$branch_color" "$(trunc "$head" 30)" "$info" "$sep"
