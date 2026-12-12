#!/usr/bin/env bash
# Acceptance test for project P02. Run it in the p02-notes project:
#   bash verify.sh
# Every check prints PASS or FAIL; the exit code is the number of failures.

set -u
FAILED=0
APP="oc get application p02-notes -n openshift-gitops"

pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n' "$1"; FAILED=$((FAILED + 1)); }
check() { # check "<description>" <command...>
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

HOST=$(oc get route notes-frontend -o jsonpath='{.spec.host}' 2>/dev/null)
if [ -z "$HOST" ]; then
  echo "Route notes-frontend not found. Are you in the p02-notes project?"
  exit 1
fi

# 1. Argo CD owns the deployment and sees no drift.
check "application/p02-notes is Synced" \
  test "$($APP -o jsonpath='{.status.sync.status}')" = Synced
# Health turns Healthy only after the HPA has its first CPU metrics.
for _ in $(seq 1 24); do
  [ "$($APP -o jsonpath='{.status.health.status}')" = Healthy ] && break
  sleep 5
done
check "application/p02-notes is Healthy" \
  test "$($APP -o jsonpath='{.status.health.status}')" = Healthy
check "application/p02-notes syncs automatically with self-heal" \
  test "$($APP -o jsonpath='{.spec.syncPolicy.automated.selfHeal}')" = true

# 2. The last pipeline run succeeded.
LAST=$(oc get pipelinerun -l tekton.dev/pipeline=notes-app \
  --sort-by=.metadata.creationTimestamp -o name 2>/dev/null | tail -1)
check "the last notes-app PipelineRun succeeded" \
  test "$(oc get "$LAST" -o jsonpath='{.status.conditions[0].status}')" = True

# 3. The running images are the ones that run built.
for pair in notes-api:build-api notes-frontend:build-frontend; do
  app=${pair%%:*}; task=${pair##*:}
  digest=$(oc get taskrun -l "tekton.dev/pipelineRun=${LAST#*/},tekton.dev/pipelineTask=$task" \
    -o jsonpath='{.items[0].status.results[?(@.name=="IMAGE_DIGEST")].value}')
  check "deployment/$app runs the image from $task" \
    sh -c "oc get deployment $app -o jsonpath='{.spec.template.spec.containers[0].image}' | grep -q '@$digest\$'"
done

# 4. The application works over HTTPS.
check "https://$HOST/ returns 200" \
  test "$(curl -sk -o /dev/null -w '%{http_code}' --retry 5 --retry-all-errors "https://$HOST/")" = 200
TEXT="acceptance-$(date +%s)"
curl -sk -X POST "https://$HOST/api/notes" -H 'Content-Type: application/json' \
  -d "{\"text\": \"$TEXT\"}" >/dev/null
check "a new note is stored" \
  sh -c "curl -sk https://$HOST/api/notes | grep -q $TEXT"

# 5. Only the API may reach the database.
PROBE='import socket; socket.create_connection(("notes-db", 5432), 3)'
if oc exec deployment/notes-frontend -- python3 -c "$PROBE" >/dev/null 2>&1; then
  fail "notes-frontend cannot reach notes-db:5432"
else
  pass "notes-frontend cannot reach notes-db:5432"
fi

echo
if [ "$FAILED" -eq 0 ]; then
  echo "All checks passed."
else
  echo "$FAILED check(s) failed."
fi
exit "$FAILED"
