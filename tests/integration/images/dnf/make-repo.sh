#!/bin/sh
# Makes the repositories of a dnf target under the directory $1, while its image is built:
#
#   base/                  enabled on the target, unsigned: packages of the distribution (on dnf4
#                            python3-dnf-plugin-versionlock and dnf-utils among them), and
#     fettle-demo            1.0, 1.1 and 2.0, each providing `fettle-virtual`
#     fettle-upkeep          1.0 and 1.1
#     fettle-locked          1.0 and 1.1, for the test of a held package alone
#     fettle-before          1.0
#     fettle-after           1.0, which obsoletes fettle-before
#     fettle-slow            1.0, whose install makes /run/fettle-slow and then takes five seconds
#     linux-firmware         1.0, empty: `needs-restarting` asks for a restart after a package so named
#   signed/                for an `rpmRepository` to add: fettle-signed 1.0, signed with the key in
#   RPM-GPG-KEY-signed       this file, made here and ASCII-armored
set -eu

out=$1
mkdir -p "$out/base" "$out/signed"

# The distribution's packages, with the dependencies the target lacks. This comes before the build
# tools are installed, as what is installed here is taken to be installed there. dnf4 downloads with a
# plugin, dnf5 by itself. dnf4's `versionlock` is a plugin too (dnf5 has it itself), which needs what
# the download plugin brought, so that is downloaded with it. What a package only recommends is left out:
# git's would bring `unzip`, and a target is to lack it.
rpm -qa --qf '%{NAME}\n' | sort >/root/before
dnf download --help >/dev/null 2>&1 || dnf -y install 'dnf-command(download)'
rpm -qa --qf '%{NAME}\n' | sort >/root/after
dnf download --setopt=install_weak_deps=False --resolve --destdir "$out/base" nginx tree cronie glibc-langpack-fr git
if ! command -v dnf5 >/dev/null; then
  dnf download --resolve --destdir "$out/base" python3-dnf-plugin-versionlock dnf-utils \
    $(comm -13 /root/before /root/after)
fi

# A mirror may hold a newer rpm-build before the rpm it needs, so an older one will do.
dnf -y install rpm-build rpm-sign createrepo_c gnupg2 \
  || dnf -y install --nobest rpm-build rpm-sign createrepo_c gnupg2

# package <repository> <name> <version> [<line of the preamble> [<line run before the install>]]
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
%pre
${5:-true}
%files
/usr/share/$2
EOF
  rpmbuild -bb --define "_rpmdir $out/$1" --define '_build_name_fmt %%{NAME}-%%{VERSION}-%%{RELEASE}.%%{ARCH}.rpm' \
    /root/package.spec
}

for v in 1.0 1.1 2.0; do package base fettle-demo $v 'Provides: fettle-virtual'; done
for v in 1.0 1.1; do package base fettle-upkeep $v; done
for v in 1.0 1.1; do package base fettle-locked $v; done
package base fettle-before 1.0
package base fettle-after 1.0 'Obsoletes: fettle-before'
package base fettle-slow 1.0 '' 'touch /run/fettle-slow; sleep 5'
package base linux-firmware 1.0
package signed fettle-signed 1.0

gpg --batch --passphrase '' --quick-generate-key 'fettle tests <tests@example.com>' rsa3072 sign never
gpg --armor --export >"$out/RPM-GPG-KEY-signed"
id=$(gpg --list-keys --with-colons | awk -F: '$1 == "fpr" { print $10; exit }')
rpmsign --addsign --define "_gpg_name $id" --define "_openpgp_sign_id $id" "$out"/signed/*.rpm

createrepo_c "$out/base"
createrepo_c "$out/signed"
