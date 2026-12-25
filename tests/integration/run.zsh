#!/usr/bin/env zsh
# Runs fettle's SSH integration tests: brings the targets up (idempotent), then runs only the tests
# whose names hold "ssh target" (or the filter given), with FETTLE_INTEGRATION=required so that a
# target that does not answer fails the run rather than being skipped.
#
#   tests/integration/run.zsh [filter]
#
# The tests find the targets' ssh_config in the state directory `targets.zsh state-dir` prints (the
# repository's shared one, or FETTLE_INTEGRATION_STATE), as `targets.zsh up` writes it.
#
# FETTLE_SSH_TARGETS=<dir> runs them on real hosts in place of the containers, which are not brought
# up: <dir> holds an ssh_config of the caller's own, and a host is a target by the name a test knows it
# by (`Host fettle-freebsd15`). A test whose target it does not name is skipped. The hosts must be ones
# that may be thrown away: the tests change them, and restart them.
#
# FETTLE_TEST_STATE gives the run a state directory of its own on each target (decision 294), under
# root's and the login user's, so its pending records and apply locks are apart from other runs';
# those directories are removed from every target afterwards, however the tests ended. Nothing else is
# removed, and only on the hosts the configuration names `fettle-…`.
# The targets are left running; `targets.zsh down` and `colima stop fettle` tear them down.

setopt err_exit no_unset pipe_fail
zmodload zsh/datetime

here=${0:A:h}
repo=${here:h:h}

# The hosts the SSH configuration $1 names `fettle-…`, one a line. A pattern, or a host of another
# name, is no target.
targets_in() {
  awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) if ($i ~ /^fettle-[a-z0-9-]+$/) print $i }' $1
}

if [[ -n ${FETTLE_SSH_TARGETS:-} ]]; then
  export FETTLE_SSH_TARGETS=${FETTLE_SSH_TARGETS:A}
  export FETTLE_INTEGRATION_STATE=$FETTLE_SSH_TARGETS
  config=$FETTLE_SSH_TARGETS/ssh_config
  [[ -r $config ]] || { print -u2 -- "run: there is no $config"; exit 2 }
  [[ -n "$(targets_in $config)" ]] || { print -u2 -- "run: $config names no host fettle-…"; exit 2 }
else
  $here/targets.zsh up
  config=$($here/targets.zsh state-dir)/ssh_config
fi
run_state=run-$$-$EPOCHSECONDS

clean_state() {
  local host
  for host in $(targets_in $config); do
    ssh -F $config -o BatchMode=yes -o ConnectTimeout=5 $host \
      "sudo -n rm -rf /var/lib/fettle/$run_state; rm -rf ~/.local/state/fettle/$run_state" \
      </dev/null >/dev/null 2>&1 || true
  done
}

cd $repo
result=0
FETTLE_TEST_STATE=$run_state FETTLE_INTEGRATION=required avin test . "${1:-ssh target}" || result=$?
clean_state
exit $result
