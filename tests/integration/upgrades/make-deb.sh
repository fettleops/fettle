#!/bin/sh
# Leaves an apt container of a test's own with older packages installed than the one repository it then
# has, `/srv/archive`, holds:
#
#   fettle-upkeep   1.0 installed, 1.1 held
#   fettle-grown    1.0 installed, 2.0 held, which depends on fettle-part, not installed
#   fettle-heir     1.0 installed, 2.0 held, which replaces fettle-before, installed at 1.0 as though
#                     for another package: apt 3.2 never removes one that was asked for by name
#
# The distribution's own repositories are taken away, so that nothing else has a newer version.
set -eu

# package <directory> <name> <version> [<lines of the control file>]
package() {
  t=/root/deb/$2_$3
  mkdir -p "$t/DEBIAN" "$t/usr/share/$2" "$1"
  {
    printf 'Package: %s\nVersion: %s\nArchitecture: all\n' "$2" "$3"
    echo 'Maintainer: fettle tests <tests@example.com>'
    [ -z "${4:-}" ] || printf '%s\n' "$4"
    echo "Description: A package of fettle's integration tests"
  } >"$t/DEBIAN/control"
  echo "$3" >"$t/usr/share/$2/version"
  dpkg-deb --root-owner-group -b "$t" "$1/$2_$3_all.deb" >/dev/null
}

package /srv/older fettle-upkeep 1.0
package /srv/older fettle-grown 1.0
package /srv/older fettle-heir 1.0
package /srv/older fettle-before 1.0
package /srv/archive fettle-upkeep 1.1
package /srv/archive fettle-grown 2.0 'Depends: fettle-part'
package /srv/archive fettle-part 1.0
package /srv/archive fettle-heir 2.0 'Conflicts: fettle-before
Replaces: fettle-before'

cd /srv/archive
for f in *.deb; do
  dpkg-deb -f "$f"
  printf 'Filename: ./%s\nSize: %s\nSHA256: %s\n\n' "$f" "$(stat -c %s "$f")" \
    "$(sha256sum "$f" | cut -d' ' -f1)"
done >Packages

dpkg -i /srv/older/*.deb
apt-mark auto fettle-before
rm -rf /etc/apt/sources.list /etc/apt/sources.list.d/* /var/lib/apt/lists/*
echo 'deb [trusted=yes] file:/srv/archive ./' >/etc/apt/sources.list.d/fettle.list
apt-get update
