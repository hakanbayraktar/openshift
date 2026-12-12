#!/usr/bin/env bash
# Acceptance test for project P01. Run it in the p01-notes project:
#   bash verify.sh
# Every check prints PASS or FAIL; the exit code is the number of failures.

set -u
FAILED=0

pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n' "$1"; FAILED=$((FAILED + 1)); }
check() { # check "<description>" <command...>
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

HOST=$(oc get route notes-frontend -o jsonpath='{.spec.host}' 2>/dev/null)
if [ -z "$HOST" ]; then
  echo "Route notes-frontend not found. Are you in the p01-notes project?"
  exit 1
fi

# 1. Every Deployment is available.
for d in notes-db notes-api notes-frontend; do
  check "deployment/$d is available" \
    oc wait --for=condition=Available "deployment/$d" --timeout=60s
done

# 2. Images come from the project's own builds.
for b in notes-api notes-frontend; do
  check "buildconfig/$b uses the Docker strategy" \
    test "$(oc get bc "$b" -o jsonpath='{.spec.strategy.type}')" = Docker
done

# 3. HTTPS works and HTTP is redirected.
check "https://$HOST/ returns 200" \
  test "$(curl -sk -o /dev/null -w '%{http_code}' --retry 5 --retry-all-errors "https://$HOST/")" = 200
check "http://$HOST/ redirects to HTTPS" \
  test "$(curl -s -o /dev/null -w '%{http_code}' "http://$HOST/")" = 302

# 4. A note can be written and read back.
TEXT="acceptance-$(date +%s)"
curl -sk -X POST "https://$HOST/api/notes" -H 'Content-Type: application/json' \
  -d "{\"text\": \"$TEXT\"}" >/dev/null
check "a new note is stored" \
  sh -c "curl -sk https://$HOST/api/notes | grep -q $TEXT"

# 5. The note survives a database Pod restart (data is on the PVC).
oc delete pod -l app.kubernetes.io/name=notes-db --wait=true >/dev/null 2>&1
oc rollout status deployment/notes-db --timeout=180s >/dev/null 2>&1
oc wait --for=condition=Available deployment/notes-api --timeout=120s >/dev/null 2>&1
check "the note is still there after the database Pod is replaced" \
  sh -c "curl -sk --retry 10 --retry-delay 3 --retry-all-errors -f https://$HOST/api/notes | grep -q $TEXT"

# 6. The API keeps at least two Pods.
check "hpa/notes-api keeps at least 2 replicas" \
  test "$(oc get hpa notes-api -o jsonpath='{.spec.minReplicas}')" -ge 2
check "notes-api has at least 2 ready Pods" \
  test "$(oc get deployment notes-api -o jsonpath='{.status.readyReplicas}')" -ge 2

# 7. Only the API may reach the database.
PROBE='import socket; socket.create_connection(("notes-db", 5432), 3)'
check "notes-api can reach notes-db:5432" \
  oc exec deployment/notes-api -- python3 -c "$PROBE"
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
