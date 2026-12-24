#!/bin/sh
# Makes the .rpm files the tests of a package installed from a file use, on a dnf or zypper container of
# a test's own, under /srv/acme. The container's repository holds no `rpmbuild`, so it is installed from
# the distribution's, which are not left enabled.
#
#   signed/fettle-acme-<version>-1.noarch.rpm    1.0, 1.1 (which requires `tree`) and 1.2, signed with the
#                                                  key in `key.asc`
#   unsigned/fettle-acme-<version>-1.noarch.rpm  the same, not signed
#   unsigned/fettle-acme-1.0-1.s390x.rpm         for a machine no target is
#   signed/fettle-tarry-<version>-1.noarch.rpm   1.0 and 1.1, whose install makes /run/fettle-tarry and
#                                                  then takes six seconds
#   changed.rpm                                  the signed 1.0 with bytes of its files changed
#   other.rpm                                    no package
#   SHA256SUMS                                   the checksums of the signed ones, by file name
set -eu
export HOME=/root GNUPGHOME=/root/gpg

if command -v zypper >/dev/null; then
  zypper -n modifyservice --enable openSUSE
  zypper -n --gpg-auto-import-keys refresh
  zypper -n install --no-recommends rpm-build
  zypper -n modifyservice --disable openSUSE
  for r in /etc/zypp/repos.d/*.repo; do
    case $r in */fettle-base.repo) ;; *) rm -f "$r" ;; esac
  done
else
  case $(. /etc/os-release; echo "$ID") in fedora) r=fedora,updates ;; *) r=baseos,appstream ;; esac
  dnf -y install "--enablerepo=$r" rpm-build rpm-sign gnupg2
fi >/root/tools.log 2>&1 || { tail -n 5 /root/tools.log; exit 1; }

mkdir -p /srv/acme/unsigned /srv/acme/signed "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
cd /srv/acme

# package <name> <version> <architecture> [<line of the preamble> [<line before the install>]]
package() {
  cat >/root/package.spec <<SPEC
Name: $1
Version: $2
Release: 1
Summary: A package of fettle's integration tests
License: ISC
${4:-}
%description
A package of fettle's integration tests.
%install
mkdir -p %{buildroot}/usr/share/$1
echo $2 >%{buildroot}/usr/share/$1/version
%pre
${5:-true}
%files
/usr/share/$1
SPEC
  rpmbuild -bb --target "$3" --define "_topdir /root/rpm" --define '_build_id_links none' \
    /root/package.spec >/root/build.log 2>&1 || { tail -n 5 /root/build.log; exit 1; }
}

package fettle-acme 1.0 noarch
package fettle-acme 1.1 noarch 'Requires: tree'
package fettle-acme 1.2 noarch
package fettle-acme 1.0 s390x
for v in 1.0 1.1; do package fettle-tarry $v noarch '' 'touch /run/fettle-tarry; sleep 6'; done
find /root/rpm/RPMS -name '*.rpm' -exec cp {} unsigned/ \;

gpg --batch --passphrase '' --quick-generate-key 'fettle tests <tests@example.com>' rsa3072 sign never
gpg --armor --export >key.asc
id=$(gpg --list-keys --with-colons | awk -F: '$1 == "fpr" { print $10; exit }')
cp unsigned/*.noarch.rpm signed/
rpmsign --addsign --define "_gpg_name $id" --define "_openpgp_sign_id $id" signed/*.rpm >/dev/null

f=signed/fettle-acme-1.0-1.noarch.rpm
cp $f changed.rpm
printf XXXX | dd of=changed.rpm bs=1 seek=$(($(wc -c <$f) - 40)) conv=notrunc 2>/dev/null
echo 'not a package' >other.rpm
(cd signed && sha256sum *.rpm) >SHA256SUMS
