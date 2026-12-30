# What the integration tests cover

Written from the tests by `tests/coverage_tests.avin`, which fails where this file is out of date;
`FETTLE_WRITE=1 avin test . "the coverage table"` writes it. A number is how many tests of the line run
on the system, `n/a` that the system has no such thing, `no` that fettle refuses it there, **gap** that
nothing tests it there. A number says that a test exists, not that it passes:
`tests/integration/run.zsh` says that.

Gaps: 166.

## Kinds

| Kind | debian12 | ubuntu2404 | ubuntu2604 | alpine3 | fedora44 | rocky9 | leap16 | arch | debian13 | ubuntu2204 | fedora43 | rocky10 | rocky8 | alma10 | alma9 | alma8 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| package | 10 | 8 | 7 | 5 | 10 | 11 | 8 | 7 | 7 | 8 | 9 | 9 | 9 | 3 | 3 | 3 |
| upgrade | 1 | 1 | 1 | 1 | 3 | 3 | 1 | 2 | 1 | 1 | 3 | 3 | 3 | 1 | 1 | 1 |
| reboot | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| service | 3 | 2 | 2 | 1 | 3 | 3 | 2 | 2 | 2 | 2 | 3 | 3 | 3 | 2 | 2 | 2 |
| user | 3 | 3 | 3 | 4 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 2 | 2 | 2 |
| group | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| groupMember | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| authorizedKey | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| knownHost | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| file | 3 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| directory | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 1 | 1 | 1 |
| symlink | 2 | 2 | 2 | 3 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| lineInFile | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | **gap** | **gap** | **gap** |
| blockInFile | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| replaceInFile | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| iniSetting | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| command | 7 | 2 | 2 | 3 | 2 | 3 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| download | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| archive | 5 | 3 | 4 | 5 | 3 | 4 | 2 | 2 | 3 | 3 | 3 | 3 | 3 | **gap** | **gap** | **gap** |
| aptRepository | 1 | 1 | 1 | n/a | n/a | n/a | n/a | n/a | 1 | 1 | n/a | n/a | n/a | n/a | n/a | n/a |
| rpmRepository | n/a | n/a | n/a | n/a | 1 | 1 | n/a | n/a | n/a | n/a | 1 | 1 | 1 | 1 | 1 | 1 |
| cron | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| gitCheckout | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| waitFor | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| sysctl | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| hostname | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| timezone | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| mount | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| locale | 1 | 1 | 1 | 1 | 1 | 1 | no | no | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| kernelModule | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| selinux | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| seboolean | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| sefcontext | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| venv | 1 | 1 | 1 | 1 | **gap** | 1 | **gap** | **gap** | 1 | 1 | **gap** | 1 | **gap** | **gap** | **gap** | **gap** |
| nodeModules | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| npmPackage | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| debconf | 1 | 1 | 1 | n/a | n/a | n/a | n/a | n/a | 1 | 1 | n/a | n/a | n/a | n/a | n/a | n/a |

## Engine and transport

| Behaviour | debian12 | ubuntu2404 | ubuntu2604 | alpine3 | fedora44 | rocky9 | leap16 | arch | debian13 | ubuntu2204 | fedora43 | rocky10 | rocky8 | alma10 | alma9 | alma8 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| facts | 2 | 2 | 2 | 3 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| codename | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| scripts: exit codes, output, input | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | **gap** | **gap** | **gap** |
| sudo without a password | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| sudo with a password | 4 | 3 | 4 | 4 | 4 | 4 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 1 | 1 | 1 |
| a wrong or missing sudo password | 3 | 2 | 3 | 3 | 3 | 3 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | **gap** | **gap** | **gap** |
| host.file, unless, onlyIf | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| a declared kind | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| a declared kind's action | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| triggers | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| the package manager's own lock | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| the apply lock | 3 | 3 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| a killed apply finished | 2 | 2 | 2 | 1 | 2 | 2 | 1 | **gap** | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 |
| a killed account finished | 1 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| try, rescue, always | 1 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| timeout of a change | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| retries | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| secrets left nowhere | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| a command's user, dir, environment | 2 | 1 | 1 | 2 | 1 | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** |
| how a step ends | 1 | **gap** | **gap** | 1 | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a replaced file's list and attributes | 1 | **gap** | **gap** | 1 | **gap** | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a host that restarts in an apply | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a full disk | 2 | **gap** | **gap** | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| an old package index | 1 | **gap** | 1 | 1 | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| an `at` block | 8 | **gap** | **gap** | 8 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |

## Why not

- **aptRepository** on alpine3, fedora44, rocky9, leap16, arch, fedora43, rocky10, rocky8, alma10, alma9, alma8: apt's, which only Debian and Ubuntu have.
- **rpmRepository** on debian12, ubuntu2404, ubuntu2604, alpine3, leap16, arch, debian13, ubuntu2204: a repository of dnf's, which only Fedora and the RHEL family have.
- **locale** on leap16, arch: fettle does not make locales there yet: the plan says so, which is tested.
- **debconf** on alpine3, fedora44, rocky9, leap16, arch, fedora43, rocky10, rocky8, alma10, alma9, alma8: apt's, which only Debian and Ubuntu have.

## Real host only

- **reboot**: a container that restarts keeps its kernel, so a new boot id, a kernel changed by an
  upgrade and a boot loader are not seen. The `reboot` line counts restarts of a container.
- **SELinux** enforcing, `selinux` and `seboolean`: the kernel has none; what is tested is the refusal.
- **kernelModule**: that a module is kept for the boot is tested, that the kernel loads it is not.
- **Cloud images**: their users, cloud-init, network, firewall and mirrors. The images here are the
  distributions' container images with systemd or OpenRC, OpenSSH and sudo installed.
- **CPU**: the targets run on arm64 alone.
- **FreeBSD**: no container holds it. The tests whose titles name it run on a real host, and are skipped
  where the targets' configuration names none.
