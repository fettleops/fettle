#!/bin/sh
# One connection of the web server the tests of a package's `url` run on their container, on standard
# input and output: `systemd-socket-activate --accept --inetd` starts it for each. A path is a file under
# /srv/acme; `/moved/<path>` redirects to it, and `/busy/<path>` answers 503 the first time. Each request
# is a line of /srv/acme/requests: the path and the client's name.
cr=$(printf '\r')
IFS= read -r line
set -f
set -- $line
file=$2
agent=
while IFS= read -r h; do
  h=${h%"$cr"}
  [ -n "$h" ] || break
  case $h in [Uu]ser-[Aa]gent:*) agent=${h#*: } ;; esac
done
echo "$file ${agent%%/*}" >>/srv/acme/requests

# answer <status> [<header>]
answer() { printf 'HTTP/1.0 %s\r\n%sContent-Length: 0\r\nConnection: close\r\n\r\n' "$1" "${2:-}"; }

case $file in
  /moved/*) answer '302 Found' "Location: /${file#/moved/}$cr
" ;;
  /busy/*)
    if [ -e /run/fettle-busy ]; then file=/${file#/busy/}; else
      touch /run/fettle-busy
      answer '503 Service Unavailable'
      exit 0
    fi ;;
esac
case $file in /moved/*) exit 0 ;; esac
if [ -f "/srv/acme$file" ]; then
  printf 'HTTP/1.0 200 OK\r\nContent-Length: %s\r\nConnection: close\r\n\r\n' "$(wc -c <"/srv/acme$file")"
  cat "/srv/acme$file"
else answer '404 Not Found'; fi
