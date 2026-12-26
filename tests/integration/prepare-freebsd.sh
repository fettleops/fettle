#!/bin/sh
# Makes a fresh FreeBSD host a target of fettle's integration tests (tests/integration/README.md):
#
#   sh prepare-freebsd.sh <public key file>        as root, on the host
#
# It installs sudo, doas and git, and makes the two accounts every target has, both logging in with the
# key alone: `fettle`, whose sudo and doas ask nothing, and `fettlepw`, whose sudo and doas need the
# password `fettlepw`. That password is public, so sshd is told to take a key and nothing else from
# both. Running it again changes nothing. The host must be one that may be thrown away.
set -eu

die() {
  echo "prepare-freebsd: $*" >&2
  exit 1
}

[ $# -eq 1 ] || die "usage: prepare-freebsd.sh <public key file>"
[ "$(uname -s)" = FreeBSD ] || die "this host runs $(uname -s), not FreeBSD"
[ "$(id -u)" = 0 ] || die "it must be run as root"
[ "$(grep -c . "$1")" = 1 ] || die "$1 must hold one public key"
ssh-keygen -l -f "$1" >/dev/null || die "$1 holds no public key"

# sshd first, so that the known password never opens a login.
conf=/etc/ssh/sshd_config
mark='# fettle integration tests: a key, never a password'
if ! grep -qxF "$mark" "$conf"; then
  new=$(mktemp "$conf.XXXXXX")
  {
    cat "$conf"
    printf '\n%s\nMatch User fettle,fettlepw\n  AuthenticationMethods publickey\n' "$mark"
  } >"$new"
  chmod 644 "$new"
  /usr/sbin/sshd -t -f "$new" || {
    rm -f "$new"
    die "sshd refuses the configuration with the two accounts in it"
  }
  mv "$new" "$conf"
  service sshd reload
fi

ASSUME_ALWAYS_YES=yes pkg install -y sudo doas git

pw usershow fettle >/dev/null 2>&1 || pw useradd fettle -m -s /bin/sh -w no
pw usershow fettlepw >/dev/null 2>&1 || echo fettlepw | pw useradd fettlepw -m -s /bin/sh -h 0
for u in fettle fettlepw; do
  home=$(pw usershow "$u" | cut -d : -f 9)
  install -d -o "$u" -g "$u" -m 700 "$home/.ssh"
  install -o "$u" -g "$u" -m 600 "$1" "$home/.ssh/authorized_keys"
done

rules=/usr/local/etc/sudoers.d/fettle-tests
printf '%s\n' 'fettle ALL=(ALL) NOPASSWD: ALL' 'fettlepw ALL=(ALL) ALL' >"$rules.new"
chmod 440 "$rules.new"
visudo -cf "$rules.new" >/dev/null || die "sudo refuses its rules"
mv "$rules.new" "$rules"

touch /usr/local/etc/doas.conf
for rule in 'permit nopass fettle' 'permit fettlepw'; do
  grep -qxF "$rule" /usr/local/etc/doas.conf || echo "$rule" >>/usr/local/etc/doas.conf
done
doas -C /usr/local/etc/doas.conf || die "doas refuses its rules"

echo "prepare-freebsd: ready"
