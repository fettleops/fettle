#!/bin/sh
# Runs, on one host, every command form fettle's scripts rely on and the shell versions of the hard
# jobs, and records for each the command, its exit status, its output and its errors, so that two
# hosts can be compared with diff and the outputs can become test fixtures.
#
#   sh host-tools-probe.sh            reading forms and a scratch directory only
#   sh host-tools-probe.sh --change   also makes and removes an account, a group, a crontab, a drop-in
#                                     and a tmpfs mount: for a throwaway host only
#   sh host-tools-probe.sh --forms    only the commands of fettle's own scripts, word for word and with
#                                     nothing cut, on packages held, a reboot asked for, units in each
#                                     state and sudo's refusals, a module loaded, a mount, two locales,
#                                     a time zone and an SELinux boolean: for a throwaway host only
#   sh host-tools-probe.sh --units    only the units in each state, which --forms records too
#
# Any POSIX sh, as root. Everything goes to standard output:  … --change >host-outputs/debian12.txt
# Host names, addresses, MACs and UUIDs are replaced by neutral ones. It works under /var/tmp and
# starts only `sleep`s of its own; it ends and removes all it made.

LC_ALL=C; export LC_ALL
PATH=$PATH:/usr/sbin:/sbin:/usr/local/sbin; export PATH
change=; forms=; MAX=40; CUT=400
case ${1-} in --change) change=1 ;; --forms) change=1; forms=1; MAX=100000; CUT=100000 ;; --units) change=1; forms=units ;; esac
W=$(mktemp -d /var/tmp/fettle-probe.XXXXXX) || exit 1
chmod 755 "$W"
N=$$
U=fettleprobe
uid=$(id -u)
os=$(uname -s)
have() { command -v "$1" >/dev/null 2>&1; }
# No check may last: 20 seconds each, 90 for one that may fetch package lists.
LIM=; if have timeout; then LIM='timeout -k 2 20'; fi

section() { printf '\n## %s\n' "$1"; }
result() { printf 'result: %s\n' "$1"; printf '%s: %s\n' "$2" "$1" >>"$W/summary"; }
block() { # <word> <file>
  n=$(wc -l <"$2" | tr -d ' ')
  if [ ! -s "$2" ]; then echo "$1: (empty)"; return; fi
  echo "$1:"; head -n "$MAX" "$2" | cut -c1-"$CUT" | awk '{ print "| " $0 }'
  if [ "$n" -gt "$MAX" ]; then echo "(… $n lines in all)"; fi
  if [ -n "$(tail -c 1 "$2")" ]; then echo '(no line end at the end)'; fi
}
run() { # <name> <text>
  printf '\n### %s\n' "$1"; printf '%s\n' "$2" | awk '{ print "$ " $0 }'
  (cd "$W" && $LIM /bin/sh -c "$2") >"$W/.o" 2>"$W/.e" </dev/null; c=$?
  echo "exit: $c"; block stdout "$W/.o"; block stderr "$W/.e"
}
# rec <name> <command it needs, or -> <text>: record only
rec() {
  if [ "$2" != - ] && ! have "$2"; then printf '\n### %s\n' "$1"; result "none ($2)" "$1"; return; fi
  run "$1" "$3"
}
# ck <name> <command it needs, or -> <expected output> <text>: record and compare
ck() {
  if [ "$2" != - ] && ! have "$2"; then printf '\n### %s\n' "$1"; result "none ($2)" "$1"; return; fi
  run "$1" "$4"
  if [ "$(cat "$W/.o")" = "$3" ]; then result ok "$1"; else result "FAIL, expected: $(printf '%s' "$3" | tr '\n' '|')" "$1"; fi
}
say() { printf '\n### %s\n' "$2"; if [ "$1" = info ]; then echo "$3"; else result "$1${3:+, $3}" "$2"; fi; }

general() {
section 'system'
rec system.uname uname 'uname -s -r -m'
rec system.os-release - 'cat /etc/os-release || cat /usr/lib/os-release'
rec system.sh - 'readlink -f /bin/sh; ls -l /bin/sh | cut -c1-10'
rec system.awk awk 'readlink -f "$(command -v awk)"; awk --version 2>&1 | head -n 1; awk -W version 2>&1 | head -n 1'
rec system.versions - 'stat --version | head -n 1; find --version | head -n 1; flock --version; systemctl --version | head -n 1; sudo --version | head -n 1; busybox | head -n 1'
rec system.noexec - '{ cat /proc/mounts || mount; } 2>/dev/null | grep noexec | grep -E " (/tmp|/run|/var|/var/tmp|/dev/shm|/home) "'
rec system.has - 'for c in stat find awk flock lockf setsid daemon nohup timeout ps ip ss ifconfig netstat nc bash sudo doas su runuser systemctl systemd-run loginctl rc-service service sysrc useradd adduser usermod groupmod chpasswd gpasswd pw crontab ssh-keygen sysctl modprobe getent getfacl setfacl getfattr getextattr restorecon chcon semanage getsebool gpg git curl wget fetch tar gzip bzip2 xz zstd unzip openssl sha256sum shasum hostnamectl timedatectl localedef locale-gen debconf-set-selections shutdown python3 perl; do if command -v $c >/dev/null 2>&1; then echo "yes $c"; else echo "no $c"; fi; done | sort | tr "\n" ";"'

section 'shell'
ck sh.printf-builtin - ok 'case $(type printf) in *builtin*) echo ok;; *) type printf;; esac'
ck sh.printf-b-octal - 'a\b|377' "printf '%b' 'a\\0134b'; printf '|'; printf '%b' '\\0377' | od -An -to1 | tr -d ' '"
ck sh.read-r - 'a\b  ' "printf 'a\\\\b  \\n' | { IFS= read -r l; printf '%s' \"\$l\"; }"
ck sh.trap-exit-status - 3 '/bin/sh -c "trap : EXIT; exit 3"; echo $?'
ck sh.trap-term - 143 '/bin/sh -c "trap \"exit 143\" TERM; kill \$\$; sleep 1"; echo $?'
ck sh.set-e-subst - 1 'sh -c "set -e; x=\$(false); echo went-on"; echo $?'
ck sh.set-e-function - 1 'sh -c "set -e; mktemp() { t=\$(command mktemp \"\$@\") || return; echo \$t; }; x=\$(mktemp /nowhere/x.XXXXXX 2>/dev/null); echo went-on"; echo $?'
ck sh.arith-octal - 755 'm=022; printf "%o\n" $((0777 & ~0$m))'
ck sh.expand - 'b.c a /a/b' 'p=/a/b.c; q=a.b; echo "${p##*/} ${q%.*} ${p%.*}"'
ck sh.heredoc-var - 'x y' 'v="x y"; while read -r l; do echo "$l"; done <<EOF
$v
EOF'
ck sh.set-C - refused 'umask 077; : >f1; (set -C; : >f1) 2>/dev/null || echo refused'
ck sh.killed-status - 137 'sh -c "kill -9 \$\$" 2>/dev/null; echo $?'
ck sh.test-ef - same ': >e1; ln e1 e2; if [ e1 -ef e2 ]; then echo same; fi'
ck sh.test-O - mine ': >e3; if [ -O e3 ]; then echo mine; fi'
ck sh.big-arg - 100000 'a=$(head -c 100000 /dev/zero | tr "\0" a); /bin/sh -c "printf %s \"\$1\"" sh "$a" | wc -c | tr -d " "'

section 'text tools'
ck awk.regex awk ok 'echo "a  b" | awk "/^a[[:space:]]+b\$/ { print \"ok\" }"'
ck awk.interval awk ok 'echo aaa | awk "/^a{3}\$/ { print \"ok\" }"'
ck awk.v-backslash awk 'a\b' 'awk -v x="a\\\\b" "BEGIN { print x }"'
ck awk.ENVIRON awk 'a\nb' "x='a\\nb' awk 'BEGIN { print ENVIRON[\"x\"] }'"
ck awk.bytes awk 3 "printf 'a\\377b\\n' | awk '{ print length(\$0) }'"
ck awk.no-final-newline awk 'a|b|' "printf 'a\\nb' | awk '{ printf \"%s|\", \$0 }'"
ck awk.long-line awk 300000 'head -c 300000 /dev/zero | tr "\0" a | awk "{ print length(\$0) }"'
ck awk.exit-in-END awk 3 "awk 'END { exit 3 }' </dev/null; echo \$?"
ck sed.n-p sed b "printf 'a\\nb\\n' | sed -n '2p'"
ck sed.bracket sed '\[x\*' "echo '[x*' | sed 's/[][*?\\\\]/\\\\&/g'"
ck grep.Fqx grep 'yes no' 'echo a.b >g; if grep -Fqx a.b g; then printf "yes "; fi; grep -Fqx aXb g || echo no'
ck grep.c-v-e grep 1 'printf "a\nb\n" | grep -c -v -e a'
ck head.c head abc 'printf abcdef | head -c 3'
ck tail.n+ tail b 'printf "a\nb\n" | tail -n +2'
ck cut.d cut b 'echo a:b:c | cut -d: -f2'
ck od.hex od 612dff0a "printf 'a-\\377\\n' | od -An -tx1 | tr -d ' \\n'"
ck cksum cksum '930766865 9' 'printf 123456789 | cksum'
ck wc.c wc 9 'printf 123456789 | wc -c | tr -d " "'
ck cmp.s cmp same 'echo a >c1; echo a >c2; if cmp -s c1 c2; then echo same; fi'
ck sort.nu sort '1 2 10 ' 'printf "10\n2\n1\n2\n" | sort -n -u | tr "\n" " "'
ck date.s date ok 'case $(date +%s) in ""|*[!0-9]*) echo bad;; *) echo ok;; esac'
ck sha256 - ba7816bf 'printf abc | { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi; } | cut -c1-8'

section 'files'
ck find.exec-plus find 2 'mkdir -p fp; : >fp/a; : >fp/b; find fp -type f -exec sh -c "echo \$#" sh {} +'
ck find.perm-links find 'fl/h1 fl/s ' 'mkdir -p fl; : >fl/s; chmod 4755 fl/s; : >fl/h1; ln fl/h1 h2; : >fl/n; find fl -xdev -type f \( -perm -4000 -o -links +1 \) -print | sort | tr "\n" " "'
rec find.exec-plus-in-parens find 'mkdir -p fr; : >fr/a; find fr \( -type f -exec echo ran {} + \)'
rec kill.dashdash-group - 'sleep 0 & kill -0 -- -99999999; echo $?; kill -0 -99999999; echo $?'
ck find.user-prune find . 'find . -prune -user "$(id -un)" -print'
ck find.path-prune find 'fq fq/a ' 'mkdir -p fq/a/c fq/b; : >fq/b/x; find fq -path fq/b -prune -o -path fq/a/c -prune -o -print | sort | tr "\n" " "'
ck stat.c stat '640 0' ': >s1; chmod 640 s1; stat -c "%a %s" s1'
ck stat.with-fallback stat 4755 ': >s3; chmod 4755 s3; stat -c %a s3 2>/dev/null || stat -f %Mp%Lp s3'
ck stat.unknown-owner stat '4321:4322 ' ': >s5; chown 4321:4322 s5; stat -c "%u:%g " s5 2>/dev/null || stat -f "%u:%g " s5'
rec stat.unknown-owner-name stat 'stat -c "%U:%G" s5 2>/dev/null || stat -f "%Su:%Sg" s5'
ck stat.L-Y stat ok 'ln -s s1 s4; m=$(stat -L -c "%Y" s4 2>/dev/null || stat -L -f %m s4); [ "$m" -gt 1000000000 ] && echo ok'
rec stat.missing-file stat 'stat -c "%a" nothing 2>/dev/null || stat -f "%Lp" nothing'
ck readlink.f readlink ok ': >r1; ln -s r1 r2; [ "$(readlink -f "$PWD/r2")" = "$(pwd -P)/r1" ] && echo ok'
ck mktemp.template mktemp '600 ok' 't=$(mktemp "$PWD/.fettle.XXXXXX"); printf "%s " "$(stat -c %a "$t" 2>/dev/null || stat -f %Lp "$t")"; case $t in */.fettle.??????) echo ok;; esac'
ck mktemp.d mktemp 700 't=$(mktemp -d); stat -c %a "$t" 2>/dev/null || stat -f %Lp "$t"; rmdir "$t"'
ck mv.f mv new 'echo old >m1; echo new >m2; mv -f m2 m1; cat m1'
ck cp.RpP cp '2 l' 'mkdir -p cs cd; : >cs/a; ln -s a cs/l; cp -RpP cs/. cd; echo "$(ls cd | wc -l | tr -d " ") $([ -L cd/l ] && echo l)"'
ck cp.a cp l 'mkdir -p ca; ln -s q ca/l; cp -a ca cb; [ -L cb/l ] && echo l'
ck ln.sfn ln lb 'mkdir -p la lb; ln -s la lk; ln -sfn lb lk; readlink lk'
ck chown.h chown done ': >o1; ln -s o1 o2; chown -h "$(id -u):$(id -g)" o2 && echo done'
ck chmod.dashdash chmod done ': >-x; chmod -- 600 -x && echo done'
rec chmod.octal-on-setgid-dir chmod 'mkdir sg; m() { stat -c %a sg 2>/dev/null || stat -f %Mp%Lp sg; }; chmod 2755 sg; m; chmod 755 sg; m; chmod 00755 sg; m; chmod g-s sg; m'
ck sync.file - done ': >y1; if [ "$(uname)" = FreeBSD ]; then fsync y1; else sync y1; fi && echo done'
ck tar.gz tar z 'mkdir -p tz tx; echo z >tz/z; tar -cf - tz | gzip >t.tgz; tar -xf t.tgz -C tx; cat tx/tz/z'
ck tar.bz2 bzip2 z 'mkdir -p tb tc; echo z >tb/z; tar -cf - tb | bzip2 >t.tbz; tar -xf t.tbz -C tc; cat tc/tb/z'
ck tar.xz xz z 'mkdir -p tq ty; echo z >tq/z; tar -cf - tq | xz >t.txz; tar -xf t.txz -C ty; cat ty/tq/z'
rec df.Pk df 'df -Pk / | head -n 1; df -Pk / | awk "NR > 1 { print NF }"'

section 'processes and locks'
ck flock.n flock 'held free' 'exec 9>>lk1; flock -n 9; (exec 8>>lk1; flock -n 8 || printf "held "); exec 9>&-; exec 8>>lk1; flock -n 8 && echo free'
rec flock.w flock 'exec 9>>lk2; flock -n 9; (exec 8>>lk2; flock -w 1 8)'
ck lockf.fd lockf 'held free' 'exec 9>>lk3; lockf -s -t 0 9; (exec 8>>lk3; lockf -s -t 0 8 || printf "held "); exec 9>&-; exec 8>>lk3; lockf -s -t 0 8 && echo free'
ck timeout timeout '124 0' 'timeout 1 sleep 5; a=$?; timeout 5 true; echo $a $?'
rec timeout.foreground timeout 'timeout --foreground 5 true'
ck setsid setsid ok 'setsid sh -c "echo ok" | cat'
ck nohup nohup ok 'nohup sh -c "echo ok" 2>/dev/null </dev/null | cat'
ck ps.stat ps ok 'if [ -n "$(ps -o stat= -p $$)" ]; then echo ok; fi'
ck ps.lstart ps ok 'if [ -n "$(ps -o lstart= -p $$)" ]; then echo ok; fi'
ck ps.A ps ok 'if [ "$(ps -A -o pid= -o ppid= | wc -l)" -gt 1 ]; then echo ok; fi'
ck proc.starttime - ok 'if [ "$(uname)" != Linux ]; then echo ok; exit; fi; IFS= read -r l </proc/self/stat; set -- ${l##*) }; shift 19; [ "$1" -gt 0 ] && echo ok'

section 'packages, reading'
if [ -n "$LIM" ]; then LIM='timeout -k 2 90'; fi
rec dpkg-query.status dpkg-query "dpkg-query -W -f '\${db:Status-Status} \${Package}\\n' coreutils nosuchpackage"
rec dpkg-query.want dpkg-query "dpkg-query -W -f 'installed:\${Package}=\${db:Status-Status} \${Version}\\nwant:\${Package}=\${db:Status-Want}\\n' coreutils"
rec dpkg-query.essential dpkg-query "dpkg-query -W -f '\${Priority} \${Essential} \${Package}\\n' util-linux coreutils findutils mawk dash procps acl attr sudo curl cron"
rec apt-get.update apt-get 'apt-get update'
rec apt-cache.policy apt-cache 'apt-cache policy acl nosuchpackage'
rec apt-get.s-install apt-get 'apt-get -s install acl'
rec apt-get.s-upgrade apt-get 'apt-get -s upgrade'
rec apt-get.missing apt-get 'apt-get -s install nosuchpackage'
rec apt-mark.showhold apt-mark 'apt-mark showhold'
rec rpm.qa-have rpm "rpm -qa --qf 'have %{NAME}.%{ARCH} %|EPOCH?{%{EPOCH}:}:{}|%{VERSION}-%{RELEASE}\\n' | sort | head -n 12"
rec rpm.whatprovides rpm "rpm -q --whatprovides --qf '%{NAME}\\n' /bin/sh; rpm -q --whatprovides --qf '%{NAME}\\n' nosuchpackage"
rec rpm.required-by rpm 'for p in util-linux util-linux-core procps-ng acl attr sudo curl cronie tar findutils; do rpm -q $p; done'
rec dnf.version dnf 'dnf --version | head -n 3'
rec dnf.check-update dnf 'dnf -q check-update'
rec dnf.repoquery dnf "dnf -q repoquery --whatprovides acl --qf 'package: %{name} %{version}-%{release}\\n%{provides}\\n'"
rec dnf.info-missing dnf 'dnf -q install --assumeno nosuchpackage'
rec dnf.versionlock dnf "dnf -q -C '--disablerepo=*' versionlock list"
rec dnf.needs-restarting dnf 'dnf -q needs-restarting -r'
rec dnf.repos dnf 'dnf -q repolist'
rec dnf.group-server dnf 'dnf -q group info core 2>/dev/null || dnf -q group info Core; dnf -q group info minimal-environment 2>/dev/null | head -n 12'
rec zypper.refresh zypper 'zypper --non-interactive refresh'
rec zypper.info zypper 'zypper --no-refresh --non-interactive info -t package acl nosuchpackage'
rec zypper.search zypper 'zypper --no-refresh --xmlout search -s --match-exact -t package acl'
rec zypper.list-updates zypper 'zypper --no-refresh --xmlout list-updates'
rec zypper.locks zypper 'zypper --non-interactive locks'
rec zypper.needs-rebooting zypper 'zypper needs-rebooting'
rec pacman.Q pacman 'pacman -Q acl nosuchpackage'
rec pacman.sync pacman 'pacman -Sy --noconfirm'
rec pacman.Sg pacman 'pacman -Sg nosuchgroup; pacman -Sg | head -n 3'
rec pacman.Si pacman 'pacman -Si acl'
rec pacman.Sddp pacman "pacman -Sddp --noconfirm --print-format 'target %v' acl"
rec pacman.Qu pacman 'pacman -Qu | head -n 5'
rec apk.update apk 'apk update'
rec apk.version apk "apk version -l '<' acl"
rec apk.policy apk 'apk policy acl busybox nosuchpackage'
rec apk.info-e apk 'apk info -e busybox nosuchpackage'
rec apk.upgrade-simulate apk 'apk upgrade --simulate'
rec pkg.query pkg "pkg -N; pkg query -a '%n %v %k' | head -n 5"
rec pkg.rquery pkg "pkg update -q; pkg rquery -U '%n %v' curl"
rec pkg.upgrade-n pkg 'pkg upgrade -n'
rec pkg.version-t pkg 'pkg version -t 1.0 1.0_1'

section 'accounts, reading'
if [ -n "$LIM" ]; then LIM='timeout -k 2 20'; fi
rec getent.root getent 'getent passwd root; getent group 0; getent passwd nosuchuser'
rec id.root id 'id root; id -Gn root; id nosuchuser'
rec useradd.D useradd 'useradd -D'
rec login.defs - 'cat /usr/etc/login.defs /etc/login.defs 2>/dev/null | awk "/^(HOME_MODE|UMASK|MAIL_DIR|CREATE_HOME|UID_MIN|SYS_UID_MAX|USERGROUPS_ENAB)/"'
rec pw.show pw 'pw usershow root'

section 'services, reading'
rec systemctl.is-system-running systemctl 'systemctl is-system-running'
rec systemctl.show systemctl 'for u in cron crond ssh sshd nosuchunit; do echo "$u load=$(systemctl show -p LoadState --value $u) enabled=$(systemctl is-enabled $u) active=$(systemctl is-active $u) reload=$(systemctl show -p NeedDaemonReload --value $u) id=$(systemctl show -p Id --value $u)"; done'
rec rc-service rc-service 'rc-service --exists crond; echo $?; rc-service --exists nosuch; echo $?; rc-update show default; rc-service crond status; echo $?'
rec service.freebsd sysrc 'service -e; service cron status; echo $?; service nosuch status; echo $?; sysrc -n cron_enable; sysrc -c sshd_enable=YES; echo $?'

section 'cron, kernel, mounts, time, reading'
rec crontab.l crontab 'crontab -u root -l; echo $?'
rec cron.dirs - 'ls -ld /etc/cron.d /etc/cron.daily /etc/crontabs /var/spool/cron /var/spool/cron/crontabs /var/cron/tabs 2>&1 | cut -c1-10,40-200 | sed "s/.* \//\//"'
rec sysctl.n sysctl 'sysctl -n kernel.ostype vm.swappiness; sysctl -n nosuch.key; echo $?; sysctl -n kern.ostype hw.physmem'
rec sysctl.dirs - 'ls -d /etc/sysctl.conf /etc/sysctl.d /usr/lib/sysctl.d /proc/sys/net 2>&1'
rec modprobe.n modprobe 'modprobe -n -q nosuchmodule; echo $?; head -n 1 /proc/modules | awk "{ print NF }"'
rec mount.table - 'awk "{ print \$3, NF }" /proc/mounts 2>/dev/null | sort | uniq -c | head -n 8 || mount | head -n 5'
rec mount.freebsd - 'if [ "$(uname)" != Linux ]; then mount; mount -p; fi'
rec fstab - 'awk "!/^#/ { print \$3, \$4, \$5, \$6 }" /etc/fstab'
rec localtime - 'ls -l /etc/localtime | sed "s/.* \/etc/\/etc/"; cat /etc/timezone; ls /usr/share/zoneinfo/UTC'
rec locale locale 'locale -a | head -n 10; cat /etc/locale.conf /etc/default/locale'
rec hostname - 'hostname; cat /etc/hostname; cat /proc/sys/kernel/hostname'
rec boot-id - 'cat /proc/sys/kernel/random/boot_id || sysctl -n kern.boottime kern.bootid'
rec reboot-required - 'ls /run/reboot-required /var/run/reboot-required; cat /proc/1/comm'
rec selinux getenforce 'getenforce; selinuxenabled; echo $?; getsebool -a | head -n 2'

section 'facts'
rec facts.addresses ip 'ip -o -4 addr show; ip -o link show | head -n 3'
rec facts.ifconfig ifconfig 'ifconfig -a | head -n 20'
rec facts.route - 'cat /proc/net/route || { route -n get default; route -n get -inet6 default; }'
rec facts.cpu - 'awk "/^processor/ { n++ } END { print n }" /proc/cpuinfo; nproc; getconf _NPROCESSORS_ONLN'
rec facts.memory - 'awk "/^(MemTotal|SwapTotal)/ { print \$1, \$3 }" /proc/meminfo || sysctl -n hw.physmem'
rec facts.virt systemd-detect-virt 'systemd-detect-virt --container; systemd-detect-virt --vm'
rec facts.virt-dmi - 'cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name; sysctl -n kern.vm_guest'

if [ -n "$change" ] && [ "$uid" = 0 ]; then
section 'changing forms'
if have useradd; then
  rec account.add useradd "useradd -m -s /bin/sh $U; echo \$?; getent passwd $U; stat -c '%a %U:%G' \$(getent passwd $U | cut -d: -f6); ls -A \$(getent passwd $U | cut -d: -f6)"
  rec account.shadow - "awk -F: '\$1 == \"$U\" { print \$2, NF }' /etc/shadow"
  rec account.add-again useradd "useradd -m $U"
  rec account.group usermod "groupadd ${U}g; usermod -a -G ${U}g $U; id -Gn $U; gpasswd -d $U ${U}g; id -Gn $U"
  rec account.chpasswd chpasswd "printf '%s\\n' '$U:\$6\$salt\$abc' | chpasswd -e; echo \$?; awk -F: '\$1 == \"$U\" { print \$2 }' /etc/shadow"
  rec account.del userdel "userdel -r $U; echo \$?; groupdel ${U}g; getent passwd $U"
elif have pw; then
  rec account.add pw "pw useradd $U -m -s /bin/sh; echo \$?; getent passwd $U; stat -f '%Lp %Su:%Sg' /home/$U; ls -A /home/$U"
  rec account.add-again pw "pw useradd $U -m"
  rec account.group pw "pw groupadd ${U}g; pw groupmod ${U}g -m $U; id -Gn $U; pw groupmod ${U}g -d $U; id -Gn $U"
  rec account.chpasswd pw "printf '%s\\n' '\$6\$salt\$abc' | pw usermod $U -H 0; echo \$?; awk -F: '\$1 == \"$U\" { print \$2 }' /etc/master.passwd"
  rec account.del pw "pw userdel $U -r; echo \$?; pw groupdel ${U}g; getent passwd $U"
elif have adduser; then
  rec account.add adduser "adduser -D -s /bin/sh $U; echo \$?; getent passwd $U; stat -c '%a %U:%G' /home/$U; ls -A /home/$U"
  rec account.shadow - "awk -F: '\$1 == \"$U\" { print \$2, NF }' /etc/shadow"
  rec account.add-again adduser "adduser -D $U"
  rec account.group addgroup "addgroup ${U}g; addgroup $U ${U}g; id -Gn $U; delgroup $U ${U}g; id -Gn $U"
  rec account.chpasswd chpasswd "printf '%s\\n' '$U:\$6\$salt\$abc' | chpasswd -e; echo \$?; awk -F: '\$1 == \"$U\" { print \$2 }' /etc/shadow"
  rec account.del deluser "deluser --remove-home $U; echo \$?; delgroup ${U}g; getent passwd $U"
fi
rec crontab.change crontab "crontab -u root -l >keep 2>/dev/null; k=\$?; echo '7 3 1 1 * /bin/true' | crontab -u root -; echo \$?; crontab -u root -l; if [ \$k = 0 ]; then crontab -u root keep; else crontab -u root -r 2>/dev/null || crontab -r; fi; echo \$?"
rec sysctl.write sysctl 'if [ "$(uname)" = Linux ]; then k=vm.swappiness; v=$(sysctl -n $k); sysctl -w $k=$v; else k=kern.coredump; v=$(sysctl -n $k); sysctl $k=$v; fi; echo $?'
rec mount.tmpfs mount 'mkdir -p mt; mount -t tmpfs -o size=64k tmpfs mt; echo $?; mount -o remount,ro,size=64k mt 2>/dev/null || mount -u -o ro mt; echo $?; : >mt/x; umount mt; echo $?'
if [ -n "$LIM" ]; then LIM='timeout -k 2 90'; fi
rec package.install - "if command -v apt-get; then DEBIAN_FRONTEND=noninteractive apt-get install -y -q tree; dpkg-query -W -f '\${db:Status-Status}\\n' tree; apt-get remove -y -q tree; elif command -v dnf; then dnf -y -q install tree; echo \$?; dnf -y -q remove tree; elif command -v zypper; then zypper --non-interactive install tree; echo \$?; zypper --non-interactive remove tree; elif command -v pacman; then pacman -S --noconfirm --needed tree; echo \$?; pacman -R --noconfirm tree; elif command -v apk; then apk add tree; echo \$?; apk del tree; elif command -v pkg; then pkg install -y tree; echo \$?; pkg delete -y tree; fi 2>&1 | tail -n 25"
fi
}

# What fettle's own scripts run, in their words. A name `x.<word>` is one call for each <word>.
forms_packages() {
section 'packages, as fettle asks'
LIM='timeout -k 2 600'
P='bash tree nosuchpackage'
if have dpkg-query; then
  apt-get update >/dev/null 2>&1
  q="dpkg-query -W -f 'installed:\${Package}=\${db:Status-Status} \${Version}\\nwant:\${Package}=\${db:Status-Want}\\n' $P"
  rec apt.query - "$q"
  rec apt.policy - "apt-cache policy $P"
  rec apt.upgrade - 'apt-get -s -o Debug::NoLocking=1 upgrade'
  rec apt.dist-upgrade - 'apt-get -s -o Debug::NoLocking=1 dist-upgrade'
  apt-mark hold bash >/dev/null 2>&1
  rec apt.query-held - "$q"
  apt-mark unhold bash >/dev/null 2>&1
  # The hook of the system's own packages that asks for a reboot.
  k=unattended-upgrades; case $(. /etc/os-release; echo "$ID") in ubuntu) k=update-notifier-common ;; esac
  DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends $k >/dev/null 2>&1
  h=/usr/share/update-notifier/notify-reboot-required; [ -x "$h" ] || h=/etc/kernel/postinst.d/unattended-upgrades
  rec apt.reboot-hook - "DPKG_MAINTSCRIPT_PACKAGE=linux-base $h 6.1.0-1; ls -l /var/run/reboot-required | cut -c1-10"
  rec apt.reboot-pkgs - 'cat /var/run/reboot-required.pkgs'
  rm -f /var/run/reboot-required /var/run/reboot-required.pkgs
elif have rpm; then
  rec rpm.have - "rpm -qa --qf 'have %{NAME}.%{ARCH} %|EPOCH?{%{EPOCH}:}:{}|%{VERSION}-%{RELEASE}\\n'"
  for p in $P tar webserver http_daemon; do
    rec rpm.provided.$p - "rpm -q --whatprovides --qf 'installed:$p=installed %{VERSION}-%{RELEASE}\\nprovider:$p=%{NAME}\\n' '$p'"
    rec rpm.own.$p - "rpm -q --whatprovides --qf '%{NAME}\\n' '$p'"
  done
fi
if have dnf; then
  dnf -q makecache >/dev/null 2>&1
  o="--qf 'package: %{name} %{version}-%{release}\\n%{provides}\\n'"
  rec dnf.candidates - "dnf -q repoquery --whatprovides bash,tree,webserver,nosuchpackage --latest-limit 1 $o"
  rec dnf.candidates-left - "dnf -q repoquery --whatprovides nosuchpackage --latest-limit 1 $o"
  rec dnf.versions - "dnf -q repoquery --whatprovides tar $o"
  rec dnf.upgrade-safe - 'dnf -q check-update --setopt=obsoletes=False'
  rec dnf.upgrade-full - 'dnf -q check-update --setopt=obsoletes=True'
  rec dnf.obsoletes - 'dnf -q list --obsoletes --setopt=obsoletes=True'
  if ! have needs-restarting; then dnf -y -q install dnf-utils >/dev/null 2>&1; fi
  rec needs-restarting.r needs-restarting 'needs-restarting -r'
  rec dnf.needs-restarting-help - 'dnf needs-restarting --help'
  l="dnf -q -C '--disablerepo=*' versionlock list"
  rec dnf.locks - "$l"
  g=; if ! dnf -q -C '--disablerepo=*' versionlock list >/dev/null 2>&1; then g=python3-dnf-plugin-versionlock; dnf -y -q install $g >/dev/null 2>&1; fi
  rec dnf.locks-none - "$l"
  dnf -q versionlock add bash >/dev/null 2>&1
  rec dnf.locks-held - "$l"
  dnf -q versionlock delete bash >/dev/null 2>&1
  if [ -n "$g" ]; then dnf -y -q remove $g >/dev/null 2>&1; fi
elif have zypper; then
  zypper --non-interactive refresh >/dev/null 2>&1
  ZYPP_READONLY_HACK=1; export ZYPP_READONLY_HACK
  rec zypper.info-asked - 'zypper --no-refresh --non-interactive info -t package bash tree http_daemon nosuchpackage'
  for p in http_daemon nosuchpackage; do
    rec zypper.providers.$p - "zypper --no-refresh --xmlout search -s --match-exact -t package --provides $p"
  done
  rec zypper.versions.tar - 'zypper --no-refresh --xmlout search -s --match-exact -t package tar'
  rec zypper.updates - 'zypper --no-refresh --xmlout list-updates'
  rec zypper.update-dry - 'zypper --no-refresh --non-interactive --xmlout update --no-allow-name-change --auto-agree-with-licenses --dry-run'
  rec zypper.dup-dry - 'zypper --no-refresh --non-interactive --xmlout dist-upgrade --auto-agree-with-licenses --dry-run'
  unset ZYPP_READONLY_HACK
  zypper --non-interactive addlock bash 'libz*' >/dev/null 2>&1
  zypper --non-interactive addlock 'tree > 1.0' >/dev/null 2>&1
  zypper --non-interactive addlock -t pattern base >/dev/null 2>&1
  rec zypper.locks-file - 'cat /etc/zypp/locks'
  zypper --non-interactive removelock bash 'libz*' >/dev/null 2>&1
  zypper --non-interactive removelock 'tree > 1.0' >/dev/null 2>&1
  zypper --non-interactive removelock -t pattern base >/dev/null 2>&1
elif have pacman; then
  pacman -Sy --noconfirm >/dev/null 2>&1
  rec pacman.repos - 'pacman-conf --repo-list'
  for p in $P sh; do rec pacman.q.$p - "pacman -Q $p"; rec pacman.qu.$p - "pacman -Qu $p"; done
  rec pacman.si - 'pacman -Si tree nosuchpackage'
  for p in tree nosuchpackage; do
    rec pacman.sg.$p - "pacman -Sg $p"
    rec pacman.target.$p - "pacman -Sddp --noconfirm --print-format 'target %v' $p"
  done
  rec pacman.su - "pacman -Sup --noconfirm --print-format 'target %n %v %R'"
  rec pacman.all - 'pacman -Q'
  rec pacman.ignored-none - 'pacman-conf IgnorePkg'
  cp -p /etc/pacman.conf "$W/pacman.conf"
  awk '{ print } /^\[options\]/ { print "IgnorePkg = bash linux*" }' "$W/pacman.conf" >/etc/pacman.conf
  rec pacman.ignored - 'pacman-conf IgnorePkg'
  cat "$W/pacman.conf" >/etc/pacman.conf
elif have apk; then
  apk update >/dev/null 2>&1
  rec apk.db - "awk 'BEGIN { RS = \"\"; ORS = \"\\n\\n\" } /(^|\\n)P:(bash|busybox|musl|sudo)\\n/' /lib/apk/db/installed"
  rec apk.version-asked - "apk version -l '<' busybox tree nosuchpackage"
  rec apk.policy-asked - 'apk policy busybox tree nosuchpackage'
  rec apk.upgrade-available - 'apk upgrade --available --simulate'
  rec apk.upgrade-asked - 'apk upgrade --simulate'
  cp -p /etc/apk/world "$W/world"
  apk add "busybox=$(awk '/^P:busybox$/ { p = 1 } p && /^V:/ { print substr($0, 3); exit }' /lib/apk/db/installed)" >/dev/null 2>&1
  rec apk.world-pinned - 'cat /etc/apk/world'
  cat "$W/world" >/etc/apk/world
fi
}

unit() { # <label> <unit>
  printf '%s load=%s enabled=%s active=%s sub=%s reload=%s id=%s\n' "$1" "$(systemctl show -p LoadState --value "$2" 2>/dev/null)" "$(systemctl is-enabled "$2" 2>/dev/null)" "$(systemctl is-active "$2" 2>/dev/null)" "$(systemctl show -p SubState --value "$2" 2>/dev/null)" "$(systemctl show -p NeedDaemonReload --value "$2" 2>/dev/null)" "$(systemctl show -p Id --value "$2" 2>/dev/null)"
}
units() {
  # Where packages put their units, as one in /etc cannot be masked.
  f=/usr/lib/systemd/system/$U.service
  unit static systemd-journald
  printf '[Service]\nExecStart=/bin/sleep 4110\n[Install]\nWantedBy=multi-user.target\n' >"$f"
  systemctl daemon-reload; unit disabled $U
  systemctl enable $U 2>/dev/null; unit enabled $U
  systemctl start $U; unit running $U
  echo '# changed' >>"$f"; unit changed $U
  systemctl stop $U; systemctl daemon-reload; systemctl disable $U 2>/dev/null
  systemctl enable --runtime $U 2>/dev/null; unit enabled-runtime $U; systemctl disable --runtime $U 2>/dev/null
  systemctl mask --runtime $U 2>/dev/null; unit masked-runtime $U; systemctl unmask --runtime $U 2>/dev/null
  systemctl mask $U 2>/dev/null; unit masked $U
  systemctl unmask $U.service 2>/dev/null; rm -f "$f"; systemctl daemon-reload; unit gone $U
  # A slow start, a service that waits for its next try, and one systemd gave up on.
  printf '[Service]\nExecStartPre=/bin/sleep 5\nExecStart=/bin/sleep 4110\n' >"$f"
  systemctl daemon-reload; systemctl start --no-block $U; sleep 1; unit starting $U; systemctl stop $U
  printf '[Service]\nExecStart=/bin/false\nRestart=on-failure\nRestartSec=60\n' >"$f"
  systemctl daemon-reload; systemctl start $U; sleep 1; unit looping $U; systemctl stop $U
  printf '[Service]\nExecStart=/bin/false\nRestart=on-failure\n' >"$f"
  systemctl daemon-reload; systemctl start $U; sleep 4; unit given-up $U
  rm -f "$f"; systemctl daemon-reload; systemctl reset-failed $U 2>/dev/null
}

forms_units() {
if have systemctl; then printf '\n### systemctl.units\n$ unit <state> <unit>\n'; units >"$W/.o"; block stdout "$W/.o"; fi
}

forms_system() {
section 'services, accounts and files, as fettle asks'
LIM='timeout -k 2 20'
forms_units
if have rc-service; then
  for s in crond sshd local nosuchunit; do
    rec openrc.exists.$s - "rc-service --exists $s"
    rec openrc.status.$s - "rc-service $s status"
  done
  rec openrc.default - 'rc-update show default'
fi
if have useradd; then useradd -m -s /bin/sh $U; groupadd ${U}g; groupadd ${U}e; usermod -a -G ${U}g $U
else adduser -D -s /bin/sh $U; addgroup ${U}g; addgroup ${U}e; addgroup $U ${U}g; fi >/dev/null 2>&1
rec account.passwd getent "getent passwd $U"
rec account.group-joined getent "getent group ${U}g"
rec account.group-empty getent "getent group ${U}e"
rec account.primary - "id -gn $U"
rec account.groups - "id -Gn $U"
rec files.mounts - 'cat /proc/mounts'
rec files.fstab - 'cat /etc/fstab'
# One line more, of four words and tabs, that is mounted; one that is not; and one commented out.
if [ -f /etc/fstab ]; then cp -p /etc/fstab "$W/fstab"; fi
mkdir -p /srv/fettleprobe /srv/fettleprobe2
printf '\ntmpfs\t/srv/fettleprobe\ttmpfs\tsize=1m,noexec\n#tmpfs /srv/fettleprobe2 tmpfs ro 0 0\ntmpfs /srv/fettleprobe2 tmpfs noauto,size=2m 0 0\n' >>/etc/fstab
mount /srv/fettleprobe 2>/dev/null
rec files.mounts-added - 'cat /proc/mounts'
rec files.fstab-added - 'cat /etc/fstab'
umount /srv/fettleprobe 2>/dev/null; rmdir /srv/fettleprobe /srv/fettleprobe2
if [ -f "$W/fstab" ]; then cat "$W/fstab" >/etc/fstab; else rm -f /etc/fstab; fi
rec files.kernel - 'uname -r; ls -d "/lib/modules/$(uname -r)"; cat /proc/sys/kernel/modules_disabled'
rec files.modules - 'cat /proc/modules'
rec files.modules-builtin - 'cat "/lib/modules/$(uname -r)/modules.builtin"'
rec module.load modprobe 'modprobe dummy numdummies=0; echo $?; modprobe nf_conntrack; echo $?'
rec files.modules-loaded - 'cat /proc/modules'
rec module.param.numdummies - 'cat /sys/module/dummy/parameters/numdummies'
rec module.param.acct - 'cat /sys/module/nf_conntrack/parameters/acct'
rec module.unload modprobe 'modprobe -r dummy; echo $?'
rec module.missing modprobe 'modprobe nosuchmodule'
rec files.port-range - 'cat /proc/sys/net/ipv4/ip_local_port_range'
rec files.tcp-rmem - 'cat /proc/sys/net/ipv4/tcp_rmem'
rec files.printk - 'cat /proc/sys/kernel/printk'
rec files.swappiness - 'cat /proc/sys/vm/swappiness'
rec files.core-pattern - 'cat /proc/sys/kernel/core_pattern'
rec files.sysctl-conf - 'for f in /etc/sysctl.conf /etc/sysctl.d/*.conf /run/sysctl.d/*.conf /usr/lib/sysctl.d/*.conf; do if [ -f "$f" ]; then ls -l "$f" | sed "s/.* \/\(etc\|run\|usr\)\//\/\1\//"; grep -v "^ *[#;]" "$f" | grep .; fi; done'
# What a drop-in named as fettle names it does at boot.
if have systemctl; then
  v=$(cat /proc/sys/vm/swappiness); printf 'vm.swappiness = 61\n' >/etc/sysctl.d/99-fettle-vm.swappiness.conf
  systemctl restart systemd-sysctl
  rec sysctl.at-boot - 'cat /proc/sys/vm/swappiness'
  rm -f /etc/sysctl.d/99-fettle-vm.swappiness.conf; echo "$v" >/proc/sys/vm/swappiness
fi
rec files.selinux-config - 'cat /etc/selinux/config'
rec files.locale - 'cat /etc/default/locale 2>/dev/null || cat /etc/locale.conf'
rec files.supported - 'cat /usr/share/i18n/SUPPORTED'
rec files.locale-gen - 'cat /etc/locale.gen'
rec locale.a locale 'locale -a'
# Two locales more, one of them with a character set its name does not say.
if have locale-gen; then
  if [ -f /etc/locale.gen ]; then cp -p /etc/locale.gen "$W/locale.gen"; fi
  printf 'de_DE ISO-8859-1\nen_CA.UTF-8 UTF-8\n' >>/etc/locale.gen
  locale-gen >/dev/null 2>&1
  rec files.locale-gen-made - 'cat /etc/locale.gen'
  rec locale.a-made locale 'locale -a'
  if [ -f "$W/locale.gen" ]; then cat "$W/locale.gen" >/etc/locale.gen; else rm -f /etc/locale.gen; fi
  locale-gen >/dev/null 2>&1
elif have dnf; then
  g=; if ! rpm -q glibc-langpack-de >/dev/null 2>&1; then g=glibc-langpack-de; dnf -y -q install $g >/dev/null 2>&1; fi
  rec locale.a-made locale 'locale -a'
  if [ -n "$g" ]; then dnf -y -q remove $g >/dev/null 2>&1; fi
fi
rec files.localtime - 'readlink /etc/localtime'
rec files.localtime-kind - 'ls -l /etc/localtime | cut -c1-10'
rec files.timezone - 'cat /etc/timezone'
if have timedatectl; then
  for f in localtime timezone; do if [ -e /etc/$f ]; then cp -pP /etc/$f "$W/$f"; fi; done
  timedatectl set-timezone America/Toronto 2>/dev/null
  rec files.localtime-set - 'readlink /etc/localtime'
  rec files.timezone-set - 'cat /etc/timezone'
  for f in localtime timezone; do rm -f /etc/$f; if [ -e "$W/$f" ]; then cp -pP "$W/$f" /etc/$f; fi; done
fi
rec cron.daemon - 'readlink -f "$(command -v crond 2>/dev/null || command -v cron 2>/dev/null)"'
rec cron.dir - 'ls -l /etc/cron.d | awk "{ print \$1, \$3, \$4, \$NF }"'
for f in /etc/cron.d/*; do if [ -f "$f" ]; then rec "cron.job.${f##*/}" - "cat '$f'"; fi; done
rec facts.marks - 'ls -d /run/.containerenv /.dockerenv /run/systemd/container /run/systemd/system /run/openrc 2>/dev/null; cat /run/systemd/container; tr "\0" "\n" </proc/1/environ | sed -n "s/^container=//p"'
rec facts.meminfo - 'cat /proc/meminfo'
rec facts.cpus - 'getconf _NPROCESSORS_ONLN'
rec facts.links - 'for d in /sys/class/net/*; do echo "${d##*/} $(cat "$d/address")"; done'
rec facts.if-inet6 - 'cat /proc/net/if_inet6'
rec facts.route6 - 'cat /proc/net/ipv6_route'
rec facts.df - 'awk "\$1 ~ /^\// { print \$2 }" /proc/mounts | while read -r d; do df -Pk "$d" | tail -n 1; done'
# An SELinux boolean of the policy's own value, switched until the next boot, saved, and saved off.
b=httpd_can_network_connect; LIM='timeout -k 2 180'
if have getenforce; then
  rec selinux.mode - 'getenforce'
  rec selinux.booleans getsebool 'getsebool -a'
  rec selinux.boolean-missing getsebool 'getsebool nosuchboolean'
  saved() { rec "selinux.$1" getsebool "getsebool $b"; rec "selinux.saved-$1" - 'cat /var/lib/selinux/targeted/active/booleans.local'; }
  saved as-installed
  if [ "$(getenforce)" != Disabled ] && have setsebool; then
    setsebool $b on 2>/dev/null; saved switched
    setsebool -P $b on 2>/dev/null; saved kept
    setsebool -P $b off 2>/dev/null; saved kept-off
  fi
fi
if have dnf; then dnf -y -q install policycoreutils-python-utils selinux-policy-targeted >/dev/null 2>&1; fi
rec files.selinux-installed - 'grep "^SELINUX" /etc/selinux/config'
rec semanage.local semanage "semanage fcontext -a -t httpd_sys_content_t '/srv/fettleprobe(/.*)?'; semanage fcontext -l -C; semanage fcontext -d '/srv/fettleprobe(/.*)?'"
section "sudo's and doas's refusals"
LIM='timeout -k 2 20'
if have su; then
  printf '%s:right-word\n' $U | chpasswd >/dev/null 2>&1
  as() { rec "$1" - "su -s /bin/sh $U -c \"$2\""; }
  r="-u root -- /bin/sh -c :"; s=/etc/sudoers.d/$U
  if have sudo; then
    as sudo.unlisted "sudo -n $r"
    as sudo.unlisted-with-password "echo right-word | sudo -k -S -p '' $r"
    printf '%s ALL=(ALL) ALL\n' $U >$s; chmod 440 $s
    as sudo.needs-password "sudo -n $r"
    as sudo.wrong-password "echo wrong-word | sudo -k -S -p '' $r"
    as sudo.no-password "sudo -k -S -p '' $r"
    as sudo.no-terminal "sudo -k $r"
    # Arch locks an account after three wrong passwords.
    if have faillock; then faillock --user $U --reset; fi
    as sudo.right-password "echo right-word | sudo -k -S -p '' $r"
    printf '%s ALL=(root) NOPASSWD: /bin/true\n' $U >$s
    as sudo.other-command "sudo -n $r"
    as sudo.other-command-with-password "echo right-word | sudo -k -S -p '' $r"
    printf 'Defaults:%s requiretty\n%s ALL=(ALL) NOPASSWD: ALL\n' $U $U >$s
    as sudo.requiretty "sudo -n $r"
    rm -f $s
  fi
  if have doas; then
    if [ -e /etc/doas.conf ]; then cp -p /etc/doas.conf "$W/doas.conf"; fi
    as doas.unlisted "doas -n $r"
    printf 'permit %s\n' $U >>/etc/doas.conf; chmod 600 /etc/doas.conf
    as doas.needs-password "doas -n $r"
    if [ -e "$W/doas.conf" ]; then cat "$W/doas.conf" >/etc/doas.conf; else rm -f /etc/doas.conf; fi
  fi
fi
if have groupdel; then groupdel ${U}g; groupdel ${U}e; else delgroup $U ${U}g; delgroup ${U}g; delgroup ${U}e; fi >/dev/null 2>&1
}

# Every one of this script's sleeps lasts 41<n> seconds, a number no other program uses.
mine() {
  if [ -r /proc/self/stat ]; then
    for q in /proc/[0-9]*; do
      a=$( { tr '\0' ' ' <"$q/cmdline"; } 2>/dev/null)
      case $a in "sleep 41"$1" ") echo "${q#/proc/}";; *"/sleep 41"$1" "|"/bin/busybox sleep 41"$1" "|"/usr/bin/coreutils "*" 41"$1" ") echo "${q#/proc/}";; esac
    done
  else ps -A -o pid= -o args= | awk -v n="$1" '$3 ~ ("^41" n "$") && $2 ~ /sleep$/ { print $1 }' ; fi
}
killall_mine() { for x in 01 02 03 04 05 06 11 12 13 14; do for q in $(mine $x); do kill -9 "$q" 2>/dev/null; done; done; }
left() { for x in 01:child 02:setsid 03:double-fork 04:setsid+double-fork 05:env-cleared+double-fork 06:ignores-TERM; do
  if [ -n "$(mine ${x%%:*})" ]; then printf '%s ' "${x#*:}"; fi; done; }
verdict() { sleep 1; s=$(left); if [ -z "$s" ]; then say ok "$1" 'nothing left'; else say FAIL "$1" "still running: $s"; fi; killall_mine; }
fettle_procs() {
  if [ -r /proc/self/stat ]; then
    for c in /proc/[0-9]*; do
      l=; { IFS= read -r l <"$c/stat"; } 2>/dev/null || continue
      set -- ${l##*) }
      echo "${c#/proc/} $2"
    done
  else ps -A -o pid= -o ppid=; fi
}
fettle_end() {
  w=" $1 "; l=$(fettle_procs); more=1
  while [ -n "$more" ]; do
    more=
    while read -r c q; do
      case $w in *" $c "*) continue ;; esac
      case $w in *" $q "*) w="$w$c "; more=1 ;; esac
    done <<EOF
$l
EOF
  done
  kill $w 2>/dev/null || :
  for k in 1 2 3 4 5; do
    r=
    for q in $w; do if kill -0 "$q" 2>/dev/null; then r="$r $q"; fi; done
    if [ -z "$r" ]; then return 0; fi
    sleep 1
  done
  kill -9 $r 2>/dev/null || :
  sleep 1
}

hard_a() {
section 'hard job a: end all a step started'
SS=; if have setsid; then SS=setsid; elif have daemon; then SS='daemon -f'; fi
cat >"$W/tree" <<EOF
sleep 4101 &
$SS sleep 4102 &
( sleep 4103 & )
( $SS sh -c 'sleep 4104 & ' & )
( env -i /bin/sh -c 'sleep 4105 & ' & )
sh -c 'trap "" TERM; sleep 4106; :' &
wait
EOF
/bin/sh "$W/tree" </dev/null >/dev/null 2>&1 & P=$!; sleep 1; s=$(left)
if [ "$(echo $s | wc -w | tr -d ' ')" = 6 ]; then say ok a.fixture 'all six run'; else say FAIL a.fixture "only: $s"; fi
fettle_end $P 2>/dev/null; verdict a.today-parents
if have setsid; then
  setsid /bin/sh "$W/tree" </dev/null >/dev/null 2>&1 & sleep 1; g=$(mine 01 | head -n 1)
  IFS= read -r l <"/proc/$g/stat"; l=${l##*")"}; g=$(set -- $l; echo $3); kill -9 -"$g" 2>/dev/null; verdict a.process-group
fi
if have timeout; then timeout -k 1 1 /bin/sh "$W/tree" >/dev/null 2>&1; sleep 2; verdict a.timeout; fi
FETTLE_MARK=m$N /bin/sh "$W/tree" </dev/null >/dev/null 2>&1 & sleep 1
i=0; while [ $i -lt 20 ]; do
  if [ -r /proc/self/environ ]; then f=$(grep -l "FETTLE_MARK=m$N" /proc/[0-9]*/environ 2>/dev/null | cut -d/ -f3)
  else f=$(ps -A -e -ww -o pid= -o command= | awk -v m="FETTLE_MARK=m$N" 'index($0, m) && !/awk/ { print $1 }'); fi
  if [ -z "$f" ]; then break; fi
  kill -9 $f 2>/dev/null; i=$((i + 1))
done; verdict a.environment-mark
G=; if [ -f /sys/fs/cgroup/cgroup.procs ]; then G=/sys/fs/cgroup/fettle-probe-$N
elif [ -d /sys/fs/cgroup/systemd ]; then G=/sys/fs/cgroup/systemd/fettle-probe-$N; fi
if [ -n "$G" ] && mkdir "$G" 2>/dev/null; then
  /bin/sh -c "echo \$\$ >'$G/cgroup.procs' && exec /bin/sh '$W/tree'" </dev/null >/dev/null 2>&1 & sleep 1
  if [ -f "$G/cgroup.kill" ]; then how=cgroup.kill; echo 1 >"$G/cgroup.kill"
  else how='kill in a loop'; while q=$(cat "$G/cgroup.procs"); [ -n "$q" ]; do kill -9 $q 2>/dev/null; done; fi
  say info a.cgroup-how "$how"; verdict a.cgroup; rmdir "$G"
  # the loop alone, for kernels before 5.14
  mkdir "$G"; /bin/sh -c "echo \$\$ >'$G/cgroup.procs' && exec /bin/sh '$W/tree'" </dev/null >/dev/null 2>&1 & sleep 1
  while q=$(cat "$G/cgroup.procs"); [ -n "$q" ]; do kill -9 $q 2>/dev/null; done; verdict a.cgroup-by-loop; rmdir "$G"
else say skip a.cgroup 'no cgroup can be made here'; fi

}
hard_b() {
section 'hard job b: the lock'
if have flock; then LK='flock -n'; else LK='lockf -s -t 0'; fi
FG=; if timeout --foreground 1 true 2>/dev/null; then FG=--foreground; fi
# The holder ends when it hears no line for 3 seconds, or its input ends, but not under a step at work.
cat >"$W/holder" <<EOF
exec 9>>'$W/apply'; $LK 9 || exit 3
echo "\$1" >'$W/apply'
while timeout $FG 3 /bin/sh -c 'IFS= read -r x' 9>&-; do :; done
while p=\$(cat '$W/step' 2>/dev/null) && [ -n "\$p" ] && kill -0 "\$p" 2>/dev/null; do sleep 1 9>&-; done
EOF
isfree() { /bin/sh -c "exec 8>>'$W/apply'; $LK 8" 2>/dev/null; }
freed() { i=0; while [ $i -lt "$1" ]; do if isfree; then echo $i; return; fi; sleep 1; i=$((i + 1)); done; echo never; }
( sleep 4111 & echo $! >"$W/s"; wait ) | /bin/sh -c "exec 9>>'$W/apply'; $LK 9; cat >/dev/null 9>&-; :" >/dev/null 2>&1 & sleep 1
f=$(freed 6); if [ "$f" = never ]; then say FAIL b.today-silent-link 'held as long as the link is silent'; else say ok b.today-silent-link ''; fi
kill "$(cat "$W/s")"; sleep 1
( sleep 4112 & echo $! >"$W/s"; wait ) | /bin/sh "$W/holder" one >/dev/null 2>&1 & sleep 1
f=$(freed 8); if [ "$f" = never ]; then say FAIL b.lease-silent-link never; else say ok b.lease-silent-link 'freed'; fi
kill "$(cat "$W/s")" 2>/dev/null
( for i in 1 2 3 4 5 6; do echo beat; sleep 1; done ) | /bin/sh "$W/holder" two >/dev/null 2>&1 & sleep 5
if isfree; then say FAIL b.lease-kept-by-beats 'let go while beaten'; else say ok b.lease-kept-by-beats ''; fi
sleep 3; if isfree; then say ok b.lease-freed-at-end ''; else say FAIL b.lease-freed-at-end ''; fi
sleep 6 </dev/null >/dev/null 2>&1 & echo $! >"$W/step"; /bin/sh "$W/holder" three </dev/null >/dev/null 2>&1 & sleep 3
if isfree; then say FAIL b.held-while-step-runs 'let go under a step'; else say ok b.held-while-step-runs ''; fi
i=0; while [ -n "$(cat "$W/step")" ] && kill -0 "$(cat "$W/step")" 2>/dev/null && [ $i -lt 8 ]; do sleep 1; i=$((i + 1)); done; sleep 2; if isfree; then say ok b.freed-after-step ''; else say FAIL b.freed-after-step ''; fi
rm -f "$W/step"
( sleep 4113 & wait ) | /bin/sh -c "echo \$\$ >'$W/hp'; exec /bin/sh '$W/holder' four" >/dev/null 2>&1 & sleep 1
kill -9 "$(cat "$W/hp")" 2>/dev/null; if [ "$(freed 2)" = 0 ]; then say ok b.holder-killed-frees 'at once'; else say FAIL b.holder-killed-frees 'a child kept the lock'; fi
echo other >"$W/apply"
r=$(/bin/sh -c "exec 7>>'$W/run'; $LK 7; [ \"\$(head -n 1 '$W/apply')\" = one ] || { echo refused; exit; }; echo ran")
if [ "$r" = refused ]; then say ok b.stale-run-refused ''; else say FAIL b.stale-run-refused "$r"; fi
killall_mine

}
hard_c() {
section 'hard job c: replacing a file'
D=$W/etc; mkdir "$D"
mk() { rm -f "$D/c"; echo old >"$D/c"; chown 1234:1235 "$D/c"; chmod 640 "$D/c"
  A=; X=
  if have setfacl; then setfacl -m u:1236:r "$D/c" 2>/dev/null && A=1; fi
  if have setfattr; then setfattr -n user.fettle -v yes "$D/c" 2>/dev/null && X=1
  elif have setextattr; then setextattr user fettle yes "$D/c" 2>/dev/null && X=1; fi; }
seen() { s=$(stat -c '%u:%g %a' "$D/c" 2>/dev/null || stat -f '%u:%g %Lp' "$D/c")
  if [ -n "$A" ]; then if getfacl -n "$D/c" 2>/dev/null | grep -q '^user:1236:r'; then s="$s acl"; else s="$s ACL-LOST"; fi; else s="$s (no ACL tried)"; fi
  if [ -n "$X" ]; then if { getfattr -n user.fettle "$D/c" || getextattr user fettle "$D/c"; } >/dev/null 2>&1; then s="$s xattr"; else s="$s XATTR-LOST"; fi; else s="$s (no xattr tried)"; fi
  echo "$s $(cat "$D/c")"; }
res() { s=$(seen); case $s in *LOST*|*old) say FAIL "$1" "$s";; "1234:1235 640 "*new|"1234:1235 660 "*new) say ok "$1" "$s";; *) say FAIL "$1" "$s";; esac; }
peek() { case $os in FreeBSD) su -m nobody -c "cat '$1'" 2>/dev/null;; *) su -s /bin/sh nobody -c "cat '$1'" 2>/dev/null;; esac; }
mk; t=$(mktemp "$D/.fettle.XXXXXX"); echo new >"$t"; chown 1234:1235 "$t"; chmod 640 "$t"; mv -f "$t" "$D/c"; res c.today
mk; d=$(mktemp -d "$D/.fettle.XXXXXX"); t=$d/c
if cp --attributes-only --preserve=all "$D/c" "$t" 2>/dev/null; then how='cp --attributes-only --preserve=all'
else rm -f "$t"; cp -p "$D/c" "$t"; how='cp -p'
  if [ "$os" = Linux ]; then
    if have setfacl; then getfacl -p "$D/c" 2>/dev/null | setfacl --set-file=- "$t" && how="$how, setfacl"; fi
    if have setfattr; then (cd "$D" && getfattr -d -m - c 2>/dev/null) | (cd "$d" && setfattr --restore=-) && how="$how, setfattr"; fi
  fi
fi
echo new >"$t"; p1=
if have su; then chmod 755 "$W" "$D"; cp "$t" "$d/open"; chmod 644 "$d/open"; p1=$(peek "$d/open"); rm -f "$d/open"; echo x >"$D/seen"; chmod 644 "$D/seen"; p2=$(peek "$D/seen"); fi
mv -f "$t" "$D/c"; rmdir "$d"; say info c.how "$how"; res c.private-dir
if ! have su; then say skip c.nobody-can-open 'no su'
elif [ "$p2" != x ]; then say skip c.nobody-can-open 'nobody cannot read even an open file here'
elif [ -z "$p1" ]; then say ok c.nobody-can-open 'a 0644 file staged in the 0700 directory is not readable'; else say FAIL c.nobody-can-open "$p1"; fi

}
hard_d() {
section 'hard job d: a step that outlives its connection'
cat >"$W/run-step" <<EOF
trap '' HUP PIPE
( trap - HUP PIPE; echo out; sleep 2; echo more; exit 7 ) >'$W/d.out' 2>'$W/d.err' </dev/null
echo \$? >'$W/d.rc.new'; mv '$W/d.rc.new' '$W/d.rc'
EOF
if have setsid; then st='setsid /bin/sh'; else st='nohup /bin/sh'; fi
/bin/sh -c "$st '$W/run-step' >/dev/null 2>&1 </dev/null & sleep 4114" </dev/null >/dev/null 2>&1 & P=$!; sleep 1
kill -9 $P 2>/dev/null; i=0; while [ ! -f "$W/d.rc" ] && [ $i -lt 6 ]; do sleep 1; i=$((i + 1)); done
r="$(cat "$W/d.rc" 2>/dev/null) $(tr '\n' ' ' <"$W/d.out")"
if [ "$r" = '7 out more ' ]; then say ok d.code-and-output-kept "$st"; else say FAIL d.code-and-output-kept "$r"; fi

}
hard_e() {
section 'hard job e: secrets'
S="s3cr3t$N"
look() { if [ -d /proc/self ]; then cat /proc/[0-9]*/cmdline /proc/[0-9]*/environ 2>/dev/null | tr '\0' '\n' | grep -c "s3cr3[t]$N"
  else ps -A -e -ww -o command= | grep -c "s3cr3[t]$N"; fi; }
printf '%s\n' "$S" | /bin/sh -c 'IFS= read -r v; i=0; while [ $i -lt 3 ]; do printf "%b" "$v" | { sleep 1; cat >/dev/null; }; i=$((i + 1)); done' >/dev/null 2>&1 &
P=$!; n=0; i=0; while [ $i -lt 8 ]; do n=$((n + $(look))); i=$((i + 1)); done; wait $P 2>/dev/null
if [ "$n" = 0 ]; then say ok e.stdin-not-visible '8 looks at every process'; else say FAIL e.stdin-not-visible "seen $n times"; fi
/bin/sh -c 'v=$1; sleep 2; :' sh "$S" </dev/null >/dev/null 2>&1 & sleep 1; if [ "$(look)" -gt 0 ]; then say ok e.the-look-works 'an argument is seen'; else say FAIL e.the-look-works ''; fi; sleep 2
if [ -d /proc/self/fd ]; then
  x=$(/bin/sh -c 'v=secret; readlink /proc/self/fd/0 <<EOF
$v
EOF'); case $x in pipe*) say ok e.heredoc-in-memory pipe;; *) say FAIL e.heredoc-in-memory "the text is in a file: ${x%/*}";; esac
fi

}
hard_h() {
section 'hard job h: odd names'
H=$W/odd; mkdir "$H"; cd "$H" || exit 1
nl='
'
: >"a${nl}b"; : >-rf; : >"$(printf 'x\377y')"; : >"t${nl}"; : >'*'; : >'b\n'; : >' s '; : >"q'q"
want=$(ls -A | wc -l | tr -d ' '); say info h.fixture "ls prints $want lines for the 8 names"
n=$(find . -type f -exec sh -c 'for f; do printf "%s" "$f" | od -An -tx1 | tr -d " \n"; echo; done' sh {} + | sort | tr '\n' ' ')
w='2e2f207320 2e2f2a 2e2f2d7266 2e2f610a62 2e2f625c6e 2e2f712771 2e2f740a 2e2f78ff79 '
if [ "$n" = "$w" ]; then say ok h.find-exec-hex '8 names byte for byte'; else say FAIL h.find-exec-hex "$n"; fi
n=$(find . -type f | while IFS= read -r p; do if [ -f "$p" ]; then echo 1; fi; done | wc -l | tr -d ' ')
if [ "$n" = 8 ]; then say ok h.find-read ''; else say FAIL h.find-read "$n of 8 names"; fi
find . -type f -exec chmod 600 {} +; find . -type f -exec rm -f {} +
if [ -z "$(ls -A)" ]; then say ok h.find-exec-plus 'changed and removed all'; else say FAIL h.find-exec-plus ''; fi
ln -s "to${nl}" l; x=$(printf '%s' "$(readlink l)" | od -An -tx1 | tr -d ' \n')
if [ "$x" = 746f0a ]; then say ok h.link-target-newline ''; else say FAIL h.link-target-newline "the target 746f0a is read as $x"; fi
cd /
}
# Each hard job is a process of its own with a file for its output, given 60 seconds. What a job starts
# never holds this script's output, and whatever is left of it is ended before the next.
hard() {
  for job in a b c d e h; do
    rm -f "$W/.done"
    ( hard_$job; : >"$W/.done" ) >"$W/.hard" 2>/dev/null </dev/null & J=$!
    i=0; while [ ! -f "$W/.done" ] && [ $i -lt 60 ]; do sleep 1; i=$((i + 1)); done
    cat "$W/.hard"
    if [ ! -f "$W/.done" ]; then kill -9 $J 2>/dev/null; say FAIL "$job.time" 'cut off after 60 s'; fi
    killall_mine
  done
}

cleanup() {
  killall_mine; rmdir "/sys/fs/cgroup/fettle-probe-$N" 2>/dev/null
  umount "$W/mt" 2>/dev/null
  if [ -n "$change" ] && id "$U" >/dev/null 2>&1; then userdel -r "$U" 2>/dev/null || pw userdel "$U" -r 2>/dev/null || deluser --remove-home "$U"; fi
  cd /; rm -rf "$W"
}
trap 'exit 1' HUP INT TERM

# Neutral names for this host's own: its name, addresses, MACs, UUIDs, and the provider's name.
hn=$(hostname 2>/dev/null || cat /proc/sys/kernel/hostname 2>/dev/null || uname -n)
{ echo "s/00000000-0000-0000-0000-000000000000/&/"
  for h in "$hn" "${hn%%.*}"; do if [ ${#h} -gt 2 ] && [ "$h" != localhost ]; then echo "s/$h/web1/g"; fi; done
  { ip -o addr show 2>/dev/null; ifconfig -a 2>/dev/null; cat /etc/resolv.conf; ip route show 2>/dev/null; route -n get default 2>/dev/null; } 2>/dev/null |
    tr -s ' \t/%' '\n\n\n\n' | grep -E '^([0-9]+\.){3}[0-9]+$|^[0-9a-f]*:[0-9a-f:]*:[0-9a-f:]*$' | grep -vE '^(127\.|0\.0\.0\.0|255\.|::1$)' | sort -u |
    awk '{ g = $0; gsub(/\./, "\\.", g); print "s/" g "/" (index($0, ":") ? "2001:db8::10" : "203.0.113.10") "/g" }'
  # lo's own MAC is all zeros, and stays.
  echo 's/00:00:00:00:00:00/zero-mac/g'
  echo 's/[0-9a-f][0-9a-f]\(:[0-9a-f][0-9a-f]\)\{5\}/02:00:00:00:00:01/g'
  echo 's/zero-mac/00:00:00:00:00:00/g'
  echo 's/[0-9a-f]\{8\}-[0-9a-f]\{4\}-[0-9a-f]\{4\}-[0-9a-f]\{4\}-[0-9a-f]\{12\}/01234567-89ab-cdef-0123-456789abcdef/g'
  echo 's/[Oo][Vv][Hh][a-z]*/example/g'
  # /proc/net/route's destination and gateway are hexadecimal words. A zero one stays zero: it says
  # which route is the default one, and which has no gateway.
  printf '%s\n' '/^| [a-z][a-z0-9._-]*	[0-9A-F]\{8\}	/{' \
    's/^\([^	]*	\)00000000	/\1Z	/' \
    's/^\([^	]*	[^	]*	\)00000000	/\1Z	/' \
    's/^\([^	]*	\)[0-9A-F]\{8\}	/\10071CB00	/' \
    's/^\([^	]*	[^	]*	\)[0-9A-F]\{8\}	/\10171CB00	/' \
    's/	Z	/	00000000	/' \
    's/	Z	/	00000000	/' \
    '}'
  # The addresses of /proc/net/if_inet6 and ipv6_route have no colons: a global one, a link's own, which
  # holds its MAC, and the multicast one made of its last bytes. fe80:: alone stays, as a network's.
  printf '%s\n' 's/[23][0-9a-f]\{31\}/20010db8000000000000000000000010/g' \
    's/fe80\(0\{28\}\)/FE80\1/g' 's/fe80[0-9a-f]\{28\}/fe80000000000000000000fffe000001/g' 's/FE80/fe80/g' \
    's/\(ff02[0-9a-f]\{20\}ff\)[0-9a-f]\{6\}/\1000001/g' \
    's/enx[0-9a-f]\{12\}/enx020000000001/g' \
    's/\(UUID="\{0,1\}\)[0-9A-F]\{4\}-[0-9A-F]\{4\}/\1ABCD-1234/g' \
    's/\(by-uuid\/\)[0-9A-F]\{4\}-[0-9A-F]\{4\}/\1ABCD-1234/g' \
    '/machine-id/s/[0-9a-f]\{32\}/0123456789abcdef0123456789abcdef/g'
  # The neutral names end here.
  echo "s/fettle-probe\\.[A-Za-z0-9]*/fettle-probe.XXXXXX/g"; } >"$W/neutral"
(
  if [ -r /etc/os-release ]; then n=$(. /etc/os-release; echo "$PRETTY_NAME"); else n=$(uname -sr); fi
  echo "# $n, $(uname -m), kernel $(uname -r), uid $uid${change:+, changing forms too}"
  if [ "$forms" = units ]; then forms_units; exit; fi
  if [ -n "$forms" ]; then forms_packages; forms_system; exit; fi
  general
  if [ "$uid" = 0 ]; then hard 2>/dev/null; else say skip hard-jobs 'not root'; fi
  section summary; cat "$W/summary"
) >"$W/out" 2>/dev/null </dev/null
killall_mine
sed -f "$W/neutral" "$W/out"
cleanup
