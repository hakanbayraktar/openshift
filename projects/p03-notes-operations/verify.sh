#!/usr/bin/env bash
# Acceptance test for project P03. Run it as kubeadmin in the p02-notes project:
#   bash verify.sh
# Every check prints PASS or FAIL; the exit code is the number of failures.

set -u
FAILED=0
NS=$(oc project -q)
THANOS=https://$(oc get route thanos-querier -n openshift-monitoring -o jsonpath='{.spec.host}')

pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n' "$1"; FAILED=$((FAILED + 1)); }
check() { # check "<description>" <command...>
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}
query() { # query '<PromQL>' -> number of result series
  curl -sk -G -H "Authorization: Bearer $(oc whoami -t)" "$THANOS/api/v1/query" \
    --data-urlencode "query=$1" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["data"]["result"]))'
}

HOST=$(oc get route notes-frontend -o jsonpath='{.spec.host}' 2>/dev/null)
if [ -z "$HOST" ]; then
  echo "Route notes-frontend not found. Are you in the p02-notes project?"
  exit 1
fi

# 1. Prometheus scrapes every API Pod.
check "every notes-api Pod is scraped (up == 1)" \
  test "$(query "up{namespace=\"$NS\",job=\"notes-api\"} == 1")" -ge 2
check "prometheusrule/notes-app exists" oc get prometheusrule notes-app
# Metrics of a deleted job disappear a few minutes later: wait up to 3 minutes.
firing=1
for _ in $(seq 1 18); do
  firing=$(query "ALERTS{namespace=\"$NS\",alertstate=\"firing\"}")
  [ "$firing" -eq 0 ] && break
  sleep 10
done
check "no alert is firing in $NS" test "$firing" -eq 0

# 2. Backups run and succeed.
check "cronjob/notes-db-backup is scheduled" \
  test -n "$(oc get cronjob notes-db-backup -o jsonpath='{.spec.schedule}')"
LAST=$(oc get jobs -l app.kubernetes.io/name=notes-db-backup,'!app.kubernetes.io/component' \
  --sort-by=.metadata.creationTimestamp -o name | tail -1)
check "the newest backup job ($LAST) succeeded" \
  test "$(oc get "$LAST" -o jsonpath='{.status.succeeded}')" = 1
check "no failed backup job is left" \
  test -z "$(oc get jobs -l app.kubernetes.io/name=notes-db-backup -o jsonpath='{.items[?(@.status.failed)].metadata.name}')"
check "networkpolicy/notes-db-from-backup lets backups reach the database" \
  oc get networkpolicy notes-db-from-backup

# 3. The restore drill brought the seed notes back.
check "job/notes-db-restore completed" \
  test "$(oc get job notes-db-restore -o jsonpath='{.status.succeeded}')" = 1
check "the restored data contains the three seed notes" \
  test "$(curl -sk "https://$HOST/api/notes" | grep -o 'p03-seed-[0-9]' | sort -u | wc -l)" -eq 3

# 4. The new policy did not open the database to everyone.
PROBE='import socket; socket.create_connection(("notes-db", 5432), 3)'
if oc exec deployment/notes-frontend -- python3 -c "$PROBE" >/dev/null 2>&1; then
  fail "notes-frontend still cannot reach notes-db:5432"
else
  pass "notes-frontend still cannot reach notes-db:5432"
fi

echo
if [ "$FAILED" -eq 0 ]; then
  echo "All checks passed."
else
  echo "$FAILED check(s) failed."
fi
exit "$FAILED"
