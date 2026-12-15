#!/usr/bin/env bash
set -euo pipefail
service=${1:-lingolive-server}
options=()
steps=(10)
delay=1200
case "$service" in
  lingolive-api)
    steps=(5 25 50)
    delay=300
    options=(--memory=2Gi --cpu=2 --timeout=900 --max-instances=50 --min-instances=5
      --update-env-vars=NODE_ENV=production,LOG_LEVEL=info)
    ;;
  lingolive-server) ;;
  *) exit 2 ;;
esac
flags=(--region us-central1 --project lingolive-ia-f5778 --quiet)

describe() {
  gcloud run services describe "$service" "${flags[@]}" --format=json
}

traffic() {
  gcloud run services update-traffic "$service" "${flags[@]}" --to-revisions "$1"
}

# Refuse to overwrite an existing split or guess a rollback target.
stable=$(describe | jq -er '[.status.traffic[] | select(.percent == 100)] |
  select(length == 1) | .[0].revisionName | strings | select(length > 0)') || {
  echo "::error::Não foi possível identificar uma revisão estável com 100% do tráfego."
  exit 1
}

gcloud run deploy "$service" "${flags[@]}" "${options[@]}" --image "${IMAGE:?}" --tag canary --no-traffic
state=$(describe)
candidate=$(jq -er '.status.latestReadyRevisionName | strings | select(length > 0)' <<< "$state")
[[ "$candidate" != "$stable" ]]
url=$(jq -er --arg rev "$candidate" '.status.traffic[] |
  select(.tag == "canary" and .revisionName == $rev) | .url | strings |
  select(startswith("https://"))' <<< "$state")

probe() (
  local body status
  body=$(mktemp)
  trap 'rm -f "$body"' EXIT
  status=$(curl -sS --max-time 10 --retry 2 --output "$body" --write-out '%{http_code}' \
    "$url/api/service-health/public")
  echo "Canary $candidate HTTP $status"
  [[ "$status" == 200 ]]
  jq -es --arg rev "$candidate" 'length == 1 and .[0].status == "healthy" and .[0].revision == $rev' "$body" >/dev/null
)

rollback() {
  echo "::warning::A restaurar tráfego para $stable"
  traffic "$stable=100" || echo "::error::Rollback falhou. Verifique o tráfego imediatamente."
}

probe
trap rollback EXIT
trap 'exit 1' INT TERM
for percent in "${steps[@]}"; do
  traffic "$stable=$((100-percent)),$candidate=$percent"
  sleep "$delay"
  probe
done
traffic "$candidate=100"
trap - EXIT INT TERM
