# What each system's programs print

One file per system, the same sections in each: the command, its exit status, its output and its
errors, as run by root with `LC_ALL=C`. `tests/real_output_tests.avin` feeds them to fettle's own
scripts. Host names, addresses and ids are neutral ones. A block of `--change` holds at most 40
lines of 400 characters, one of `--forms` all there is; `result: none (x)` means the system has no
program `x`. The `cloud-` files are of real x86_64 servers, the others of arm64 containers.
`arch.txt` used a small repository of the test image, so its `pacman -S` sections say nothing of
Arch's own.

To record a new system, on a throwaway host, as root:

    sh tests/integration/host-tools-probe.sh --change >new.txt
    sh tests/integration/host-tools-probe.sh --forms >>new.txt

(with neither it changes nothing but a scratch directory). `--forms` runs fettle's own commands word
for word and cuts nothing: with a package held, a unit in each state, a reboot asked for and each of
sudo's refusals, and on a server also with a kernel module loaded, a line added to /etc/fstab, two
locales made, another time zone and an SELinux boolean switched and saved. The servers' files have
its sections after those of `--change`. The containers' files were recorded before it took the whole
of /proc/modules and the kernel's, the locales' and SELinux's own files. dnf's and zypper's were
recorded in the distributions' own images, as the test images install from a small repository of
their own, `dnf.obsoletes` some days after the rest; the servers' files have no such section.

Keep the sections the other files have, look for names and addresses the script did not replace, save
it here as `<system>.txt`, and add the system's row to each table of
`tests/real_output_tests.avin`.
