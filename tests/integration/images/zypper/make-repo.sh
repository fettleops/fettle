#!/bin/sh
# Makes the repository of the zypper target under the directory $1, while its image is built:
#
#   base/                  enabled on the target, unsigned: packages of the distribution, those the
#                            target has among them (a `dist-upgrade` may drop what no repository holds),
#                            and
#     fettle-demo            1.0, 1.1 and 2.0, each providing `fettle-virtual`
#     fettle-upkeep          1.0 and 1.1
#     fettle-before          1.0
#     fettle-after           1.0, which obsoletes fettle-before
#     fettle-keeper          1.0
#     fettle-rival           1.0 and 2.0, the newer of which conflicts with fettle-keeper
#     fettle-slow            1.0, whose install makes /run/fettle-slow and then takes five seconds
#     fettle-broken          1.0, whose script after the install fails
#     fettle-kernel          1.0, whose hint tells zypper that the host needs a restart
set -eu

out=$1
mkdir -p "$out/base"

# The distribution's packages, with the dependencies the target lacks. This comes before the build
# tools are installed, as what is installed here is taken to be installed there.
zypper -n --pkg-cache-dir "$out/cache" install --no-recommends --download-only --force \
  $(rpm -qa --qf '%{NAME}\n' | grep -v '^gpg-pubkey$') nginx tree cronie git
for f in $(ls -R "$out/cache" | awk '/:$/ { d = substr($0, 1, length($0) - 1) } /\.rpm$/ { print d "/" $0 }'); do
  mv "$f" "$out/base/"
done
rm -rf "$out/cache"

zypper -n install --no-recommends rpm-build createrepo_c

# package <name> <version> [<line of the preamble> [<line before the install> [<line after it>]]]
package() {
  cat >/root/package.spec <<EOF
Name: $1
Version: $2
Release: 1
Summary: A package of fettle's integration tests
License: ISC
BuildArch: noarch
${3:-}
%description
A package of fettle's integration tests.
%install
mkdir -p %{buildroot}/usr/share/$1
echo $2 >%{buildroot}/usr/share/$1/version
%pre
${4:-true}
%post
${5:-true}
%files
/usr/share/$1
EOF
  rpmbuild -bb --define "_rpmdir $out/base" --define '_build_name_fmt %%{NAME}-%%{VERSION}-%%{RELEASE}.%%{ARCH}.rpm' \
    /root/package.spec
}

for v in 1.0 1.1 2.0; do package fettle-demo $v 'Provides: fettle-virtual'; done
for v in 1.0 1.1; do package fettle-upkeep $v; done
package fettle-before 1.0
package fettle-after 1.0 'Obsoletes: fettle-before'
package fettle-keeper 1.0
package fettle-rival 1.0
package fettle-rival 2.0 'Conflicts: fettle-keeper'
package fettle-slow 1.0 '' 'touch /run/fettle-slow; sleep 5'
package fettle-broken 1.0 '' '' 'exit 3'
package fettle-kernel 1.0 'Provides: installhint(reboot-needed)'

createrepo_c "$out/base"
