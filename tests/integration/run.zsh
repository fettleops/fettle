#!/usr/bin/env zsh
# Runs fettle's SSH integration tests, with FETTLE_INTEGRATION=required so that a target that does not
# answer fails the run rather than being skipped.
#
#   tests/integration/run.zsh [filter]                      on the shared targets (`ssh target`)
#   tests/integration/run.zsh --on <system,...|all> [filter...]
#                                                           the tests of every system, on those named
#
# With `--on` the systems are taken two at a time, as the virtual machine is small: those that are not
# up are built, started, and removed when their tests end; one that was up is left as it is. Without a
# filter each system's own tests run (`ssh target on <system>:`); a filter picks among them, and
# several are run one after another while the systems are up.
#
# FETTLE_SYSTEMS names the systems of the run: a test of another system passes without running,
# and is counted below, so that it is not taken for a pass.
# FETTLE_SSH_CONFIG gives the tests a configuration of the run's own, as another run rewrites the
# shared one. FETTLE_TEST_STATE gives the run a state directory of its own on each target (decision
# 294), under root's and the login user's, so its pending records and apply locks are apart from other
# runs'; those directories are removed from every target afterwards, however the tests ended.
# The shared targets are left running; `targets.zsh down` and `colima stop fettle` tear them down.

setopt err_exit no_unset pipe_fail
zmodload zsh/datetime

here=${0:A:h}
repo=${here:h:h}
state=$($here/targets.zsh state-dir)
run_state=run-$$-$EPOCHSECONDS
config=$state/ssh_config-$run_state
output=$state/output-$run_state
shared=(${(f)"$($here/targets.zsh names --shared)"})
result=0
started=()

clean_state() {
  local host
  [[ -f $config ]] || return 0
  for host in $(awk '$1 == "Host" { print $2 }' $config); do
    ssh -F $config -o ConnectTimeout=5 $host \
      "sudo -n rm -rf /var/lib/fettle/$run_state; rm -rf ~/.local/state/fettle/$run_state" \
      </dev/null >/dev/null 2>&1 || true
  done
}

finish() {
  clean_state
  (( $#started )) && $here/targets.zsh stop $started
  started=()
  rm -f $config $output
}
trap finish EXIT
trap 'exit 130' INT TERM

# The tests whose names hold $1, on the systems $2 (joined with commas).
tests() {
  $here/targets.zsh ssh-config >$config
  FETTLE_SYSTEMS=$2 FETTLE_SSH_CONFIG=$config FETTLE_TEST_STATE=$run_state FETTLE_INTEGRATION=required \
    avin test . "$1" 2>&1 | tee $output || result=1
  local left=$(grep -E '^ +ok +ssh target on ' $output | grep -cvE "ssh target on (${2//,/|}):" || true)
  (( left == 0 )) || print -- "$left of these did not run: their systems are not in this run ($2)"
}

cd $repo
if [[ ${1:-} != --on ]]; then
  $here/targets.zsh up
  tests "${1:-ssh target}" ${(j:,:)shared}
  exit $result
fi

[[ -n ${2:-} ]] || { print -u2 "usage: run.zsh --on <system,...|all> [filter...]"; exit 2 }
if [[ $2 == all ]]; then systems=(${(f)"$($here/targets.zsh names)"}); else systems=(${(s:,:)2}); fi
filters=("${@:3}")
while (( $#systems )); do
  group=(${systems[1,2]})
  systems=(${systems[3,-1]})
  for s in $group; do
    [[ $'\n'"$($here/targets.zsh status)" == *$'\n'"$s: running"* ]] || started+=($s)
    $here/targets.zsh up $s || { print "$s: did not start, so none of its tests ran"; result=1 }
  done
  if (( $#filters )); then
    for filter in $filters; do tests $filter ${(j:,:)group}; done
  else
    for s in $group; do tests "ssh target on $s:" $s; done
  fi
  finish
done
exit $result
