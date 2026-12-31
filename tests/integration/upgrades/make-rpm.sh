#!/bin/sh
# Leaves a dnf container of a test's own with older packages installed than the one repository it then
# has, `/srv/archive`, holds:
#
#   fettle-upkeep     1.0 installed, 1.1 held
#   fettle-dropped    1.0 installed, 1.1 held, and fettle-successor 1.0, which obsoletes it
#   fettle-split      1.0 installed, 2.0 held, and fettle-split-part 2.0, both of which obsolete what is
#                     older than 2.0, as a package that was split does
#
# `make-rpm.sh heir` adds a newer version of a third, which replaces another package:
#
#   fettle-heir       1.0 installed, 2.0 held, which obsoletes fettle-before, installed at 1.0
#
# The distribution's repositories, which `rpmbuild` comes from, are taken away, so that nothing else has a
# newer version.
set -eu

# package <directory> <name> <version> [<line of the preamble>]
package() {
  cat >/root/package.spec <<EOF
Name: $2
Version: $3
Release: 1
Summary: A package of fettle's integration tests
License: ISC
BuildArch: noarch
${4:-}
%description
A package of fettle's integration tests.
%install
mkdir -p %{buildroot}/usr/share/$2
echo $3 >%{buildroot}/usr/share/$2/version
%files
/usr/share/$2
EOF
  rpmbuild -bb --define "_rpmdir $1" --define '_build_name_fmt %%{NAME}-%%{VERSION}-%%{RELEASE}.%%{ARCH}.rpm' \
    /root/package.spec
}

if [ "${1:-}" = heir ]; then
  package /srv/archive fettle-heir 2.0 'Obsoletes: fettle-before'
  createrepo_c /srv/archive
  dnf -y clean all
  exit 0
fi

if [ -e /etc/fedora-release ]; then ids=fedora,updates; else ids=baseos,appstream; fi
dnf -y --enablerepo="$ids" install rpm-build createrepo_c

package /srv/older fettle-upkeep 1.0
package /srv/older fettle-heir 1.0
package /srv/older fettle-before 1.0
package /srv/older fettle-dropped 1.0
package /srv/older fettle-split 1.0
package /srv/archive fettle-upkeep 1.1
package /srv/archive fettle-dropped 1.1
package /srv/archive fettle-successor 1.0 'Obsoletes: fettle-dropped'
package /srv/archive fettle-split 2.0 'Obsoletes: fettle-split < 2.0'
package /srv/archive fettle-split-part 2.0 'Obsoletes: fettle-split < 2.0'
createrepo_c /srv/archive

rpm -i /srv/older/*.rpm
rm -f /etc/yum.repos.d/*
printf '[archive]\nname=archive\nbaseurl=file:///srv/archive\ngpgcheck=0\n' >/etc/yum.repos.d/archive.repo
dnf -y clean all
