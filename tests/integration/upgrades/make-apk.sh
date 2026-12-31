#!/bin/sh
# Leaves an apk container of a test's own with other packages installed than the one repository it then
# has, `/srv/archive`, holds:
#
#   fettle-upkeep   1.0 installed, 1.1 held
#   fettle-ahead    3.0 installed, 2.0 held
#
# `make-apk.sh grown` adds a newer version of a third, which needs one package more and one fewer:
#
#   fettle-grown    1.0 installed, which depends on fettle-lib; 2.0 depends on fettle-part instead
#
# `abuild` makes the packages and signs them with a key made here. The archive also holds what the
# distribution's repositories have of all else that is installed, brought to its newest first, as
# `--available` purges some of what no repository has. That and `abuild` are fetched over the network;
# the distribution's own repositories are then taken away.
set -eu

arch=$(apk --print-arch)

# package <repository> <name> <version> [<the package it depends on>]: its .apk under /srv/<repository>,
# with the index made anew
package() {
  mkdir -p "/root/aports/$1/$2"
  cd "/root/aports/$1/$2"
  cat >APKBUILD <<EOF
# Maintainer: fettle tests <tests@example.com>
pkgname=$2
pkgver=$3
pkgrel=0
pkgdesc="A package of fettle's integration tests"
url="https://example.com"
arch="noarch"
license="ISC"
depends="${4:-}"
options="!check"
package() {
  mkdir -p "\$pkgdir/usr/share/$2"
  echo $3 >"\$pkgdir/usr/share/$2/version"
}
EOF
  abuild -F -d -P /srv
}

# The repository in the directory $1 as the only one.
only() {
  echo "$1" >/etc/apk/repositories
  rm -f /var/cache/apk/*
  apk update
}

if [ "${1:-}" = grown ]; then
  package archive fettle-grown 2.0 fettle-part
  package archive fettle-part 1.0
  apk update
  exit 0
fi

apk update
apk add abuild
apk upgrade --available
mkdir -p "/srv/archive/$arch"
apk fetch -o "/srv/archive/$arch" $(apk info -q)
abuild-keygen -an
cp /root/.abuild/*.pub /etc/apk/keys/

package older fettle-upkeep 1.0
package older fettle-ahead 3.0
package older fettle-grown 1.0 fettle-lib
package older fettle-lib 1.0
package archive fettle-upkeep 1.1
package archive fettle-ahead 2.0

only /srv/older
apk add fettle-upkeep fettle-ahead fettle-grown
only /srv/archive
