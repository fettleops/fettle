#!/bin/sh
# Puts a FreeBSD host back as fettle's integration tests found it. `tests/freebsd_integration_tests.avin`
# runs it as root before and after each test, so one that failed or was stopped leaves nothing to the
# next, above all no line of /etc/fstab that would stop the host in single-user mode at its next start.
#
# The first run saves the files it guards in /var/db/fettle-tests; the later ones compare them with
# those and put back what differs. It prints `reset` when it is through.
set -u
export LC_ALL=C

saved=/var/db/fettle-tests
files="/etc/fstab /etc/sysctl.conf /etc/sysctl.conf.local /etc/rc.conf /etc/rc.conf.local
/etc/rc.conf.d/hostname /etc/rc.conf.d/kld /boot/loader.conf"

if ! [ -d "$saved" ]; then
  rm -rf "$saved.new"
  mkdir -p "$saved.new" || exit 1
  chmod 700 "$saved.new"
  hostname >"$saved.new/hostname"
  sysctl -n kern.coredump >"$saved.new/coredump"
  grep '^root:' /etc/master.passwd >"$saved.new/root" || exit 1
  for f in $files; do
    if [ -e "$f" ]; then
      mkdir -p "$saved.new${f%/*}"
      cp -p "$f" "$saved.new$f" || exit 1
    fi
  done
  mv "$saved.new" "$saved"
fi

# Kept before the mounts, so that a restart from here on finds the host's own.
for f in $files; do
  if [ -e "$saved$f" ]; then
    cmp -s "$saved$f" "$f" || cp -p "$saved$f" "$f"
  else
    rm -f "$f"
  fi
done

# Programs a test hid from fettle.
for p in curl wget; do
  if [ -e "/usr/local/bin/$p.hidden" ]; then mv "/usr/local/bin/$p.hidden" "/usr/local/bin/$p"; fi
done
command -v sudo >/dev/null || ASSUME_ALWAYS_YES=yes pkg install -y sudo

# Accounts: the shells, root's password, and who is in `wheel`.
if [ "$(grep '^root:' /etc/master.passwd)" != "$(cat "$saved/root")" ]; then
  umask 077
  awk -F : 'NR == FNR { r = $0; next } $1 == "root" { print r; next } { print }' \
    "$saved/root" /etc/master.passwd >/etc/master.passwd.fettle
  pwd_mkdb -p /etc/master.passwd.fettle
  umask 022
fi
pw usermod fettlepw -s /bin/sh
for u in fettle fettlepw; do
  if id -Gn "$u" | tr ' ' '\n' | grep -qx wheel; then pw groupmod wheel -d "$u"; fi
done
ln -sf /usr/share/zoneinfo/UTC /etc/localtime

# A jail, what was mounted, and what it was mounted from.
if jls -j fettletest >/dev/null 2>&1; then jail -r fettletest; fi
mount -p | awk '$2 ~ /^\/(mnt|home)\/fettle-/ { print $2 }' | while read -r m; do umount -f "$m"; done
rmdir /mnt/fettle-* /home/fettle-* 2>/dev/null
if [ -e /dev/md97 ]; then mdconfig -d -u 97; fi
# Asked only where ZFS is loaded, as `zfs` loads it.
if kldstat -qm zfs; then
  for d in zroot/fettletest zroot/home@fettletest; do
    if zfs list "$d" >/dev/null 2>&1; then zfs destroy -r "$d"; fi
  done
fi

# The clock, by what a test moved it, and the time daemon.
if [ -e /var/db/fettletest.clock ]; then
  read -r by daemon </var/db/fettletest.clock
  date -f %s "$(($(date +%s) - by))" >/dev/null
  if [ "$daemon" = ntpd ]; then service ntpd onestart </dev/null >/dev/null 2>&1; fi
fi

# The services of the tests' own, stopped by their scripts while those are there.
for s in fettleup fettledies fettlebare; do
  if [ -e "/usr/local/etc/rc.d/$s" ]; then service "$s" onestop </dev/null >/dev/null 2>&1; fi
done
rm -f /usr/local/etc/rc.d/fettleup /usr/local/etc/rc.d/fettledies /usr/local/etc/rc.d/fettlebare
rm -f /etc/rc.conf.d/fettleup /var/run/fettleup.pid /var/run/fettledies.pid

# The running kernel, and what the tests noted.
for m in if_bridge bridgestp procfs; do
  if kldstat -qn "$m"; then kldunload "$m"; fi
done
sysctl net.inet.ip.forwarding=0 kern.coredump="$(cat "$saved/coredump")" >/dev/null
if [ "$(hostname)" != "$(cat "$saved/hostname")" ]; then hostname "$(cat "$saved/hostname")"; fi
rm -f /usr/local/etc/rc.d/fettletest /var/db/fettletest.*
echo reset
