# Integration targets

Containers that fettle's integration tests connect to over SSH, run in their own colima profile
(`fettle`) so they never touch Docker Desktop or another colima profile. `systems.tsv` lists them, with
all that differs between them; `targets.zsh`, `run.zsh` and the tests read it. `COVERAGE.md` says which
kind and behaviour is tested on which of them.

The shared targets, kept running for every test run on the machine:

| Name | Image | Init | `sshd` service |
|---|---|---|---|
| `debian12` | `debian:12` | systemd | `ssh` |
| `ubuntu2404` | `ubuntu:24.04` | systemd | `ssh` |
| `ubuntu2604` | `ubuntu:26.04` | systemd | `ssh` |
| `alpine3` | `alpine:3.20` | OpenRC | `sshd` |
| `fedora44` | `fedora:44` (dnf5) | systemd | `sshd` |
| `rocky9` | `rockylinux/rockylinux:9` (dnf4) | systemd | `sshd` |
| `leap16` | `opensuse/leap:16.0` (zypper) | systemd | `sshd` |
| `arch` | Arch Linux ARM, made here (pacman) | systemd | `sshd` |

The others, which `run.zsh --on` starts for their tests, two at a time, and removes after them:
`debian13`, `ubuntu2204`, `fedora43`, `rocky10`, `rocky8`, `alma10`, `alma9` and `alma8`. AlmaLinux and
Rocky Linux rebuild the same sources of RHEL, so AlmaLinux gets the smaller set of tests marked `smoke`
in `tests/matrix_support.avin`: its facts, packages, services, accounts, cron, locale, downloads, git
checkouts, waits, reboots and what follows a killed apply. CloudLinux, a paid rebuild of the same sources, publishes no container image.

`ubuntu2604` is what a 26.04 server is: its `sudo` is sudo-rs (the others have classic sudo, and
alpine3 doas as well), systemd 259 and OpenSSH 10. sudo-rs ignores `Defaults requiretty`, so the
requiretty tests run on ubuntu2404 only.

The Fedora, Rocky and AlmaLinux targets are built from one directory, `images/dnf`, with the base image
as a build argument. They install from a repository inside the image and from nowhere else (the distribution's
own are disabled), so their tests need no network; only building the image does. `make-repo.sh` there
lists what it holds: the distribution's packages the tests install, and small packages of its own in
several versions, with a provided name, an obsoleted package and a signed one. A test that needs
another package adds it there, and `reset` rebuilds. A container keeps the image it was started from, so
after a change to an image each shared target it is for is `reset`, and a run before that takes a set of its own
(below). Neither has Python beyond the one Rocky's dnf is
written in (on release 8 not as `python3`), so a test that needs it belongs on another target. Out of reach in a container: an
upgraded kernel and the reboot it asks for, SELinux, and firewalld, which is not installed.

`leap16` and `arch` install from a repository inside the image too; `images/zypper/make-repo.sh` and
`images/arch/make-repo.sh` list what each holds. A pacman repository holds one version of a package, so
`arch` keeps the older ones as files, which a test installs with `pacman -U`.

`arch` is Arch Linux ARM. Arch Linux's own container image is for amd64 only, which the targets' arm64
machine could only run under emulation, systemd with it, and Arch Linux ARM publishes no container
image. The image's root is therefore made by Alpine's `pacman` from the project's packages, each checked
against its signing key, whose fingerprint `images/arch/Dockerfile` pins. pacman, its configuration and
systemd are those of Arch Linux; its mirrors, its kernel and its `ID` (`archarm`) are not. Out of reach
on both: an upgraded kernel and the reboot it asks for.

FreeBSD has no target, as a container has the kernel of its host. What fettle runs there is tested
against stubs that print what pkg's own source and manual say it prints, and has not been run on a
FreeBSD host.

Each has two users, both with key-only SSH login (password login is off):

- `fettle`: passwordless `sudo`.
- `fettlepw`: `sudo` needs the password `fettlepw`.

## Bringing them up

Needs `colima` and the `docker` CLI. From this directory:

    ./targets.zsh up                  the shared targets
    ./targets.zsh up debian12 alpine3 some of them
    ./targets.zsh status
    ./targets.zsh ssh-config
    ./targets.zsh reset debian12      recreate one fresh
    ./targets.zsh stop debian13       remove one that is not shared
    ./smoke.zsh                       check every running target

`up` starts the colima profile if it is stopped (2 CPUs, 4 GiB, 30 GiB disk, docker runtime),
generates a test keypair, builds the images, starts the containers, and waits until SSH answers. It
is idempotent: a running target is left alone. Everything is addressed with
`docker --context colima-fettle`; set `FETTLE_COLIMA_PROFILE` or `FETTLE_DOCKER_CONTEXT` to change
that. The `default` docker context is never used.

The systemd targets run `--privileged` with the host cgroup namespace (cgroup v2), so they are
throw-away machines; never publish their ports beyond `127.0.0.1`. Each maps its port 22 to a
dynamic port on `127.0.0.1`, which `status` and `ssh-config` report.

## A set of one's own

    FETTLE_TARGET_SET=mine ./targets.zsh up fedora44
    FETTLE_TARGET_SET=mine ./run.zsh --on fedora44,rocky9

With `FETTLE_TARGET_SET`, lower-case letters and digits, `targets.zsh` and `run.zsh` work with targets
of that set alone: containers and images of their own, built from this checkout, beside the shared
ones, which are left as they are. It is how a changed image is tested while other runs use the shared
targets. None of a set is shared, so `run.zsh --on` removes what it started, `stop` removes any of them,
and `down` with the variable set removes that set only. `down` without it removes every target.

## Containers that restart

A test that restarts its host, or changes what its package manager reads or what it fetches with, takes a
container of its own, as the targets are shared:

    ./targets.zsh restartable debian12 <name>   start one from a target's image, print its ssh config
    ./targets.zsh remove <name>                 remove it

Docker starts it again whenever its init ends (`--restart always`), on one port chosen when it is
made, so `reboot` inside it cuts the connection and brings it back with its files as they were, and
`/run` empty on the systemd ones. The restart ends the container's processes only. Its kernel, the
virtual machine's, goes on running: a machine's new boot id, and a kernel changed by an upgrade, are
out of reach here.

## How tests use them

The keypair, the known_hosts file and the generated config live in the state directory, which
`./targets.zsh state-dir` prints. The containers are one set for the machine and accept only the
key they were built with, so the state is one directory for every worktree of the repository:
`fettle-integration` under its common git directory (`git rev-parse --git-common-dir`), or the
directory `FETTLE_INTEGRATION_STATE` names. Where the shared directory does not exist yet and the
main worktree has a keypair in `tests/integration/.state` (where the state was once kept), that
keypair is copied, so containers built with it still answer; known_hosts starts empty. A checkout that is not a git repository
keeps its state in `tests/integration/.state`.

`ssh-config` prints a `~/.ssh/config`-style block per running target, and `up` also writes it to
`ssh_config` in the state directory:

    Host fettle-debian12            user fettle, passwordless sudo
    Host fettle-debian12-pw         user fettlepw, sudo with a password

(and likewise `fettle-ubuntu2404`, `fettle-ubuntu2604`, `fettle-alpine3`, `fettle-fedora44`,
`fettle-rocky9`, `fettle-leap16`, `fettle-arch`). Each block names the mapped port, the test
private key, `StrictHostKeyChecking accept-new`, and a known_hosts file in the state directory. A test run
reads the file, or runs `ssh -F "$(./targets.zsh state-dir)/ssh_config" fettle-debian12 ...`, and
uses `reset <name>` to
get a pristine machine. A recreated container has a new host key; `up` and `reset` drop the old
known_hosts entry for the port.

The state directory is inside the git directory, and `.state/` is git-ignored; no private key is
committed.

fettle's own SSH tests (`tests/ssh_integration_tests.avin`, and `tests/dnf_integration_tests.avin` for
the dnf targets, `tests/more_packagers_integration_tests.avin` for leap16 and arch, `tests/apps_integration_tests.avin` for what pip and npm install,
`tests/download_support.avin`, `tests/repository_support.avin` and `tests/reboot_support.avin` for what the
tests of every system run in containers of their own, `tests/pkg_extras_integration_tests.avin` for debconf, held packages and `host.hasPackage`; every
test named `ssh target: …`) read
the state directory's `ssh_config`, finding it as `targets.zsh` does. Without it, or with a target that does not answer, each says it is skipped and
passes. To run them for real, from the repository root:

    tests/integration/run.zsh             up, then `avin test . "ssh target"`, a skip failing
    tests/integration/run.zsh "become"    only the tests whose names hold "become"
    tests/integration/run.zsh --on debian13,rocky10     the tests of every system, on those two
    tests/integration/run.zsh --on all                  and on every system, two at a time
    tests/integration/run.zsh --on rocky8 lineInFile    those whose names hold "lineInFile"

The tests of every system are one function each, listed in `tests/matrix_support.avin`;
`tests/every_system_integration_tests.avin` has one `@test` for each system and is written from that
list by `FETTLE_WRITE=1 avin test . coverage_tests`, as `COVERAGE.md` is. A new system is a line in
`systems.tsv`; a new behaviour is a line in the list. Write both files after either. A test of a system
the run does not have says `not in this run` and has not run, which `run.zsh` counts.

Some tests change their target: they add users (`fettletty…`, `fettlettypw…`, with `requiretty`),
groups, files, directories and cron jobs, and doas on alpine3. The targets are shared by every test
run on the machine, several at a time, so every name a test makes carries a token of its run
(process and time, from `named` and `account` in `ssh_integration_tests.avin`; a new test uses them
for each name it creates) and the test removes what it made. What a run cannot make its own stays
shared: the packages and services it installs (`nginx`, `cron`, the dnf targets' `fettle-…` packages), the doas rule for `fettle`, and the
crontabs and `/etc/cron.d`, in which a test looks only at its own jobs. fettle's own state (the
pending-trigger record and the apply lock) goes in `run.zsh`'s per-run directory under
`/var/lib/fettle` and `~/.local/state/fettle`, which the test-only `FETTLE_TEST_STATE` names and
`run.zsh` removes afterwards. A test that changes a dnf target's packages, hostname or timezone holds its `dnfLock`
(`dnf_integration_tests.avin`) meanwhile, since an `upgrade` there takes every package to its newest
version. `reset <name>` gives a fresh
target. A test reads a target through `outOf`, which runs its script in the C locale, as a locale
test may make another locale the target's default while other tests run.

## Tearing down

    ./targets.zsh down            remove the containers
    colima stop fettle            stop the VM, keeping images and disk
    colima delete fettle          remove the VM and all its images
