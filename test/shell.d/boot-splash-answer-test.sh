#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# An unlock's exit status always reaches the `plymouth ask-for-password` that
# waits for it. The initramfs's busybox drops what `read -t` has read when its
# time runs out, so a timed read of more than one byte can lose the start of an
# answer. The timed read here loses the first byte it is sent that way once.

test_tmp=$(mktemp -d)
run=$test_tmp/run
mkdir "$run"
sleep 60 >/dev/null &
session=$!
trap 'kill "$session" 2>/dev/null || true; rm -rf "$test_tmp"' EXIT
echo "$session" >"$run/session.pid"
touch "$run/ready"

for script in plymouth answer; do
  sed -e "s|/run/omarchy-splash|$run|g" -e 's|read -r -t 1|timed_read|' \
    "$ROOT/default/splash/$script" >"$test_tmp/$script"
done
grep -q timed_read "$test_tmp/plymouth" || fail "the wait for an answer reads with a time limit"

cat >"$test_tmp/timed-read.sh" <<'SH'
timed_read() {
  if [[ $1 == "-n" ]]; then
    read -r -t 1 "$@"
  elif [[ ! -e $CUT ]]; then
    IFS= read -r -t 1 -N 1 -u 3 _ && : >"$CUT"
    return 1
  else
    read -r -t 1 "$@"
  fi
}
SH

# Asks for a password whose unlock exits with status $1, and prints the status
# ask-for-password gives the hook.
ask() {
  local status=0 asking
  rm -f "$test_tmp/cut"
  CUT=$test_tmp/cut BASH_ENV=$test_tmp/timed-read.sh timeout 10 \
    bash "$test_tmp/plymouth" ask-for-password --command="exit-with $1" --number-of-tries=1 >/dev/null &
  asking=$!
  for _ in {1..250}; do
    [[ ! -s $run/request ]] || break
    sleep 0.02
  done
  timeout 10 bash "$test_tmp/answer" "$(sed -n 's/^id=//p' "$run/request")" bash -c "exit $1" </dev/null || true
  wait "$asking" || status=$?
  echo "$status"
}

for status in 0 2; do
  got=$(ask "$status")
  (( got == status )) || fail "an answer cut short by the read's time limit still arrives" "unlock exited $status, ask-for-password $got"
done
pass "an answer cut short by the read's time limit still arrives"

# An external unlock of the pool must also release a waiting clone boot.
# No one answers the splash in this case.
sed -i '1c#!/bin/bash' "$test_tmp/plymouth"
chmod +x "$test_tmp/plymouth"
sed "s|/usr/lib/omarchy-splash/plymouth|$test_tmp/plymouth|" "$ROOT/default/splash/zfs-load-key" >"$test_tmp/provider"
cat >"$test_tmp/zfs" <<'SH'
#!/bin/bash
case "$*" in
  "get -H -o value keyformat tank") echo passphrase ;;
  "get -H -o value keystatus tank")
    if [[ -e $RUN/request ]]; then echo available; else echo unavailable; fi ;;
  *) exit 1 ;;
esac
SH
chmod +x "$test_tmp/zfs"
PATH="$test_tmp:$PATH" RUN="$run" DATASET=tank/ROOT/clone ENCRYPTIONROOT=tank KEYLOCATION=prompt \
  BASH_ENV="$test_tmp/timed-read.sh" timeout 6 bash -c 'source "$1"' -- "$test_tmp/provider" ||
  fail "the splash waited after another agent unlocked the ZFS encryption root"
[[ $(<"$run/unlocked") == "$(<"$run/last-request")" ]] || fail "the ZFS prompt did not settle"
pass "an external ZFS unlock releases a clone's prompt"
