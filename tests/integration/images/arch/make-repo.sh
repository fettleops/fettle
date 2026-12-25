#!/bin/sh
# Makes the packages of the pacman target under the directory $1, while its image is built, for the
# root $2, by Alpine's pacman. A pacman repository holds one version of a package, so the older ones are
# files beside it:
#
#   base/                  the repository of the target, unsigned: packages of the distribution, and
#     fettle-demo            2.0, which provides `fettle-virtual`
#     fettle-upkeep          1.1
#     fettle-after           1.0, which replaces fettle-before
#     fettle-slow            1.0, whose install makes /run/fettle-slow and then takes five seconds
#     fettle-one, -two       1.0, the group `fettle-group`
#   old/                   for `pacman -U`: fettle-demo 1.0, fettle-upkeep 1.0 and fettle-before 1.0
set -eu

out=$1
target=$2
mkdir -p "$out/base" "$out/old"

# The distribution's packages, with the dependencies the target lacks.
pacman --config /tmp/pacman.conf -r "$target" --cachedir "$out/base" -Sw --noconfirm nginx tree cronie git
rm -f "$out"/base/*.sig

# package <directory> <name> <version> [<line of .PKGINFO> [<line run before the install>]]
package() {
  work=$(mktemp -d)
  mkdir -p "$work/usr/share/$2"
  echo "$3" >"$work/usr/share/$2/version"
  cat >"$work/.PKGINFO" <<EOF
pkgname = $2
pkgbase = $2
pkgver = $3-1
pkgdesc = A package of fettle's integration tests
url = https://example.com
builddate = 1
packager = fettle tests
size = 4
arch = any
license = ISC
${4:-}
EOF
  set -- "$@" "" ""
  files=.PKGINFO
  if [ -n "$5" ]; then
    printf 'pre_install() {\n  %s\n}\n' "$5" >"$work/.INSTALL"
    files='.PKGINFO .INSTALL'
  fi
  (cd "$work" && bsdtar --uid 0 --gid 0 -czf "$out/$1/$2-$3-1-any.pkg.tar.gz" $files usr)
  rm -rf "$work"
}

package old fettle-demo 1.0 'provides = fettle-virtual'
package base fettle-demo 2.0 'provides = fettle-virtual'
package old fettle-upkeep 1.0
package base fettle-upkeep 1.1
package old fettle-before 1.0
package base fettle-after 1.0 'replaces = fettle-before
conflict = fettle-before'
package base fettle-slow 1.0 '' 'touch /run/fettle-slow; sleep 5'
for n in one two; do package base "fettle-$n" 1.0 'group = fettle-group'; done

repo-add "$out/base/fettle-base.db.tar.gz" "$out"/base/*.pkg.tar.*
