# The zypper target: openSUSE Leap 16, systemd as PID 1. The running target installs from a repository
# in the image and from nowhere else, the distribution's repositories being disabled, so a test needs
# no network and no mirror can fail it.
FROM opensuse/leap:16.0 AS base

ENV container=docker

RUN zypper -n refresh \
 && zypper -n dist-upgrade --no-recommends \
 && zypper -n install --no-recommends systemd dbus-1 openssh-server sudo iproute2 hostname procps gawk \
 && rm -f /usr/lib/systemd/system/multi-user.target.wants/* \
      /etc/systemd/system/*.wants/* \
      /usr/lib/systemd/system/local-fs.target.wants/* \
      /usr/lib/systemd/system/sockets.target.wants/*udev* \
      /usr/lib/systemd/system/sysinit.target.wants/systemd-tmpfiles-setup* \
      /usr/lib/systemd/system/systemd-update-utmp* \
 && systemctl mask systemd-modules-load.service \
 && systemctl enable dbus.socket sshd

# The repository: the distribution's packages the tests install, each with what it needs beyond the
# base, and the small packages `make-repo.sh` builds.
FROM base AS repo
COPY make-repo.sh /root/
RUN sh /root/make-repo.sh /srv/fettle

FROM base
COPY --from=repo /srv/fettle /srv/fettle
RUN zypper -n modifyservice --disable openSUSE \
 && rm -f /etc/zypp/repos.d/*.repo \
 && zypper -n clean --all \
 && zypper -n addrepo --no-gpgcheck --refresh file:///srv/fettle/base fettle-base \
 && zypper -n refresh

ARG PUBKEY
RUN useradd -m -s /bin/bash fettle \
 && useradd -m -s /bin/bash fettlepw \
 && echo 'fettlepw:fettlepw' | chpasswd \
 && mkdir -p /etc/sudoers.d /etc/ssh/sshd_config.d \
 && echo 'fettle ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/fettle \
 && printf 'Defaults:fettlepw !targetpw\nfettlepw ALL=(ALL) ALL\n' > /etc/sudoers.d/fettlepw \
 && chmod 0440 /etc/sudoers.d/fettle /etc/sudoers.d/fettlepw \
 && for u in fettle fettlepw; do \
      install -d -m 700 -o $u /home/$u/.ssh \
      && echo "$PUBKEY" > /home/$u/.ssh/authorized_keys \
      && chown $u /home/$u/.ssh/authorized_keys \
      && chmod 600 /home/$u/.ssh/authorized_keys; \
    done \
 && printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' \
      > /etc/ssh/sshd_config.d/10-fettle.conf

STOPSIGNAL SIGRTMIN+3
EXPOSE 22
CMD ["/sbin/init"]
