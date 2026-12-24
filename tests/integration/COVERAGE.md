# What the integration tests cover

Written from the tests by `tests/coverage_tests.avin`, which fails where this file is out of date;
`FETTLE_WRITE=1 avin test . "the coverage table"` writes it. A number is how many tests of the line run
on the system, `n/a` that the system has no such thing, **gap** that nothing tests it there. A number
says that a test exists, not that it passes: `tests/integration/run.zsh` says that.

Gaps: 605.

## Kinds

| Kind | debian12 | ubuntu2404 | ubuntu2604 | alpine3 | fedora44 | rocky9 | leap16 | arch | debian13 | ubuntu2204 | fedora43 | rocky10 | rocky8 | alma10 | alma9 | alma8 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| package | 6 | **gap** | 1 | 4 | 6 | 7 | 5 | 4 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| upgrade | **gap** | **gap** | **gap** | **gap** | 2 | 2 | 1 | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| reboot | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| service | 3 | **gap** | 2 | 1 | 3 | 3 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| user | 3 | **gap** | 2 | 4 | 2 | 3 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| group | 2 | **gap** | 2 | 2 | 2 | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| groupMember | 1 | **gap** | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| authorizedKey | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| knownHost | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| file | 3 | **gap** | 1 | 2 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| directory | 3 | **gap** | 1 | 3 | 2 | 2 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| symlink | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| lineInFile | 3 | **gap** | 1 | 3 | 3 | 3 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| blockInFile | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| replaceInFile | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| iniSetting | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| command | 2 | **gap** | 1 | 2 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| download | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| archive | 2 | **gap** | 2 | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| aptRepository | 1 | **gap** | **gap** | n/a | n/a | n/a | n/a | n/a | **gap** | **gap** | n/a | n/a | n/a | n/a | n/a | n/a |
| rpmRepository | n/a | n/a | n/a | n/a | 1 | 1 | n/a | n/a | n/a | n/a | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| cron | 2 | **gap** | 1 | 2 | 1 | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| gitCheckout | 2 | **gap** | **gap** | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| waitFor | 2 | **gap** | **gap** | 2 | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| sysctl | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| hostname | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| timezone | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| mount | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| locale | 1 | 1 | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| kernelModule | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| selinux | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| seboolean | 1 | **gap** | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |

## Engine and transport

| Behaviour | debian12 | ubuntu2404 | ubuntu2604 | alpine3 | fedora44 | rocky9 | leap16 | arch | debian13 | ubuntu2204 | fedora43 | rocky10 | rocky8 | alma10 | alma9 | alma8 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| facts | 1 | 1 | 1 | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| codename | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| scripts: exit codes, output, input | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| sudo without a password | 1 | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| sudo with a password | 4 | **gap** | 2 | 4 | 2 | 2 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a wrong or missing sudo password | 2 | 1 | 3 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| host.file, unless, onlyIf | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a declared kind | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a declared kind's action | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| triggers | 1 | **gap** | 1 | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| the package manager's own lock | 1 | **gap** | **gap** | 1 | 1 | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| the apply lock | 1 | 1 | **gap** | 1 | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a killed apply finished | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a killed account finished | 1 | **gap** | **gap** | 2 | **gap** | 1 | 1 | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| try, rescue, always | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| timeout of a change | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| retries | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| secrets left nowhere | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |
| a command's user, dir, environment | 1 | **gap** | **gap** | 1 | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** | **gap** |

## Real host only

- **reboot**: a container that restarts keeps its kernel, so a new boot id, a kernel changed by an
  upgrade and a boot loader are not seen. The `reboot` line counts restarts of a container.
- **SELinux** enforcing, `selinux` and `seboolean`: the kernel has none; what is tested is the refusal.
- **kernelModule**: that a module is kept for the boot is tested, that the kernel loads it is not.
- **Cloud images**: their users, cloud-init, network, firewall and mirrors. The images here are the
  distributions' container images with systemd or OpenRC, OpenSSH and sudo installed.
- **CPU**: the targets run on arm64 alone.
