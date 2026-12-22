# The pacman target: Arch Linux ARM, systemd as PID 1. Arch Linux's own image is for amd64 only, which
# the targets' arm64 machine could only run under emulation, systemd with it, and Arch Linux ARM publishes
# no image. So its root is made here by Alpine's pacman from the project's own packages, each checked
# against the project's signing key, whose fingerprint is pinned.
#
# The running target installs from a repository in the image and from nowhere else, so a test needs no
# network and no mirror can fail it.
FROM alpine:3.22 AS root
RUN apk add --no-cache pacman bash gnupg curl
ENV KEY=68B3537F39A313B3E574D06777193F152BDBE6A6
RUN curl -fsSLo /tmp/alarm.gpg https://raw.githubusercontent.com/archlinuxarm/PKGBUILDs/master/core/archlinuxarm-keyring/archlinuxarm.gpg \
 && gpg --show-keys --with-colons /tmp/alarm.gpg | grep -q "^fpr:::::::::$KEY:" \
 && pacman-key --init \
 && pacman-key --add /tmp/alarm.gpg \
 && pacman-key --lsign-key $KEY
RUN { printf '[options]\nArchitecture = aarch64\nSigLevel = Required DatabaseOptional\nDisableSandbox\n'; \
      for r in core extra alarm; do printf '[%s]\nServer = http://mirror.archlinuxarm.org/$arch/$repo\n' $r; done; \
    } > /tmp/pacman.conf \
 && mkdir -p /target/var/lib/pacman /tmp/cache /tmp/none \
 && pacman --config /tmp/pacman.conf -r /target --cachedir /tmp/cache -Sy --noconfirm \
      base openssh sudo iproute2 inetutils

# The repository: `make-repo.sh` lists what it holds. The packages of the distribution are those the
# tests install, each with what it needs beyond the base.
FROM root AS repo
COPY make-repo.sh /root/
RUN sh /root/make-repo.sh /srv/fettle /target

FROM scratch
COPY --from=root /target /
COPY --from=repo /srv/fettle /srv/fettle
ENV container=docker
RUN printf '[options]\nArchitecture = auto\nSigLevel = Optional TrustAll\n\n[fettle-base]\nServer = file:///srv/fettle/base\n' \
      > /etc/pacman.conf \
 && rm -rf /var/lib/pacman/sync/* \
 && pacman -Sy \
 && systemd-sysusers \
 && ln -s ../usr/lib/os-release /etc/os-release \
 && rm -f /usr/lib/systemd/system/multi-user.target.wants/* \
      /etc/systemd/system/*.wants/* \
      /usr/lib/systemd/system/local-fs.target.wants/* \
      /usr/lib/systemd/system/sockets.target.wants/*udev* \
      /usr/lib/systemd/system/sysinit.target.wants/systemd-tmpfiles-setup* \
      /usr/lib/systemd/system/systemd-update-utmp* \
 && systemctl mask systemd-modules-load.service systemd-firstboot.service \
 && systemctl enable sshd

ARG PUBKEY
RUN useradd -m -s /bin/bash fettle \
 && useradd -m -s /bin/bash fettlepw \
 && echo 'fettlepw:fettlepw' | chpasswd \
 && echo 'fettle ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/fettle \
 && echo 'fettlepw ALL=(ALL) ALL' > /etc/sudoers.d/fettlepw \
 && chmod 0440 /etc/sudoers.d/fettle /etc/sudoers.d/fettlepw \
 && for u in fettle fettlepw; do \
      install -d -m 700 -o $u -g $u /home/$u/.ssh \
      && echo "$PUBKEY" > /home/$u/.ssh/authorized_keys \
      && chown $u:$u /home/$u/.ssh/authorized_keys \
      && chmod 600 /home/$u/.ssh/authorized_keys; \
    done \
 && printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' \
      > /etc/ssh/sshd_config.d/10-fettle.conf

STOPSIGNAL SIGRTMIN+3
EXPOSE 22
CMD ["/sbin/init"]
