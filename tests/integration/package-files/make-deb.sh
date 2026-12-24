#!/bin/sh
# Makes the .deb files the tests of a package installed from a file use, on an apt container of a test's
# own, under /srv/acme:
#
#   fettle-acme_<version>_all.deb       1.0-1, 1.1-1 (which depends on Debian's `bc`) and 1.2-1
#   fettle-acme_1.0-1_s390x.deb         for a machine no target is
#   fettle-acme_1.3-1_<foreign>.deb     for the architecture named in `foreign`: amd64 on an arm64 host,
#                                         and arm64 on any other
#   fettle-tarry_<version>_all.deb      1.0-1 and 1.1-1, whose install makes /run/fettle-tarry and then
#                                         takes six seconds
#   other.deb                           no package
#   SHA256SUMS                          the checksums of them all
set -eu

mkdir -p /srv/acme /root/deb
cd /srv/acme

# package <name> <version> <architecture> [<line of the control file> [<line before the install>]]
package() {
  t=/root/deb/$1_$2_$3
  mkdir -p "$t/DEBIAN" "$t/usr/share/$1"
  {
    echo "Package: $1"
    echo "Version: $2"
    echo "Architecture: $3"
    echo 'Maintainer: fettle tests <tests@example.com>'
    [ -z "${4:-}" ] || echo "$4"
    echo "Description: A package of fettle's integration tests"
  } >"$t/DEBIAN/control"
  if [ -n "${5:-}" ]; then
    printf '#!/bin/sh\n%s\n' "$5" >"$t/DEBIAN/preinst"
    chmod 755 "$t/DEBIAN/preinst"
  fi
  echo "$2" >"$t/usr/share/$1/version"
  dpkg-deb --root-owner-group -b "$t" "$1_$2_$3.deb" >/dev/null
}

case $(dpkg --print-architecture) in arm64) echo amd64 ;; *) echo arm64 ;; esac >foreign

package fettle-acme 1.0-1 all
package fettle-acme 1.1-1 all 'Depends: bc'
package fettle-acme 1.2-1 all
package fettle-acme 1.0-1 s390x
package fettle-acme 1.3-1 "$(cat foreign)"
for v in 1.0-1 1.1-1; do package fettle-tarry $v all '' 'touch /run/fettle-tarry; sleep 6'; done
echo 'not a package' >other.deb
sha256sum *.deb >SHA256SUMS
