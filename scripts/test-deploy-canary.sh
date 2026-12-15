#!/usr/bin/env bash
# Offline regression tests. Run from the repository root.
set -euo pipefail
export IMAGE=test
export log
log=$(mktemp)
trap 'rm -f "$log"' EXIT

gcloud() {
  case "$2 $3" in
    'services describe')
      if [[ "$scenario" == split ]]; then
        echo '{"status":{"traffic":[{"percent":90},{"percent":10}]}}'
      else
        echo '{"status":{"latestReadyRevisionName":"new","traffic":[{"revisionName":"old","percent":100},{"tag":"canary","revisionName":"new","url":"https://candidate.test"}]}}'
      fi ;;
    'deploy lingolive-server'|'deploy lingolive-api') [[ "$scenario" != deploy_failure ]] ;;
    'services update-traffic')
      echo "${!#}" >> "$log"
      [[ "$scenario" != promotion_failure || "${!#}" != new=100 ]] ;;
    *) return 1 ;;
  esac
}
sleep() { [[ "$1" == 1200 || "$1" == 300 ]]; }
curl() {
  [[ "${!#}" == https://candidate.test/api/service-health/public ]] || return 1
  while [[ "$1" != --output ]]; do shift; done
  echo '{"status":"healthy","revision":"new"}' > "$2"
  case "$scenario" in
    wrong_revision) echo '{"status":"healthy","revision":"old"}' > "$2" ;;
    html) echo '<html>' > "$2" ;;
    timeout) return 28 ;;
    late_failure) if [[ -s "$log" ]]; then echo 503; return; fi ;;
  esac
  echo 200
}
export -f gcloud sleep curl
check() {
  export scenario="$1"
  : > "$log"
  local result=success
  bash scripts/deploy-canary.sh "${4:-lingolive-server}" || result=failure
  if [[ "$result" != "$2" || "$(cat "$log")" != "$3" ]]; then
    echo "FAIL $scenario ($result)"
    cat "$log"
    exit 1
  fi
  echo "PASS $scenario"
}
for scenario in split deploy_failure wrong_revision html timeout; do
  check "$scenario" failure ''
done
check late_failure failure $'old=90,new=10\nold=100'
check promotion_failure failure $'old=90,new=10\nnew=100\nold=100'
check healthy success $'old=90,new=10\nnew=100'
check healthy success $'old=95,new=5\nold=75,new=25\nold=50,new=50\nnew=100' lingolive-api
check late_failure failure $'old=95,new=5\nold=100' lingolive-api
