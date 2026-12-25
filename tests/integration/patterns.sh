#!/bin/sh
# Whether this system's `awk` reads the patterns fettle sends as tests/fixtures/patterns.txt says.
#
#   docker exec -i <target> sh -s <file> <tests/integration/patterns.sh
#
# <file> is the table on that system. Prints one line per pattern read otherwise, then a count, and
# fails if there is any. It changes nothing.
LC_ALL=C; export LC_ALL
table=${1:?the table}
tab=$(printf '\t')
plain() { printf '%b_' "$1"; }
matches() { L="$2" R="$1" awk 'BEGIN { if (ENVIRON["L"] ~ ("^(" ENVIRON["R"] ")$")) print "yes"; else print "no" }' 2>&1; }
n=0; bad=0
# An empty column is kept: a tab is no blank to `read` once turned into another character.
while IFS= read -r row; do
  case $row in '#'*|'') continue ;; esac
  rest=${row#*"$tab"}; sent=${rest%%"$tab"*}
  rest=${rest#*"$tab"}; yes=${rest%%"$tab"*}; no=${rest#*"$tab"}
  sent=$(plain "$sent"); sent=${sent%_}
  line=$(plain "$yes"); got=$(matches "$sent" "${line%_}")
  if [ "$got" != yes ]; then echo "not matched: $row: $got"; bad=$((bad + 1)); fi
  if [ "$no" != '\-' ]; then
    line=$(plain "$no"); got=$(matches "$sent" "${line%_}")
    if [ "$got" != no ]; then echo "matched: $row: $got"; bad=$((bad + 1)); fi
  fi
  n=$((n + 1))
done <"$table"
echo "$n patterns, $bad read otherwise"
[ "$bad" = 0 ]
