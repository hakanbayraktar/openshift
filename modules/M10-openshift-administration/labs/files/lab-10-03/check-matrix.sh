#!/usr/bin/env bash
# Check every row of rbac-matrix.tsv with "oc auth can-i --as --as-group".
# Read-only: it only asks the API server authorization questions.
# Usage: bash check-matrix.sh [path/to/rbac-matrix.tsv]
# Requires: a logged-in user that may impersonate (cluster-admin).
# Exit codes: 0 = all PASS, 1 = at least one FAIL, 2 = ERROR (no answer).
set -u
MATRIX="${1:-$(dirname "$0")/rbac-matrix.tsv}"

if [ ! -r "$MATRIX" ]; then
  echo "cannot read matrix file: $MATRIX" >&2
  exit 2
fi
if ! oc auth can-i impersonate users -q >/dev/null 2>&1; then
  echo "need impersonate permission (log in as a cluster-admin)" >&2
  exit 2
fi

pass=0; fail=0; err=0
while IFS=$'\t' read -r user group verb resource ns expected; do
  case "$user" in ''|'#'*) continue ;; esac
  sub=""
  res="$resource"
  if [[ "$resource" == */* ]]; then
    res="${resource%%/*}"; sub="--subresource=${resource#*/}"
  fi
  if [ "$ns" = "-A" ]; then nsflag="--all-namespaces"; else nsflag="-n $ns"; fi
  # Keep stderr: an error must not be mistaken for "no". "can-i" may print
  # "no - <reason>", so only the first word of the first line is used.
  # shellcheck disable=SC2086
  got=$(oc auth can-i "$verb" "$res" $sub $nsflag --as="$user" --as-group="$group" 2>&1 | awk 'NR==1{print $1}')
  case "$got" in
    yes|no)
      if [ "$got" = "$expected" ]; then status=PASS; pass=$((pass+1)); else status=FAIL; fail=$((fail+1)); fi ;;
    *)
      status=ERROR; err=$((err+1)); got="error(${got:-empty})" ;;
  esac
  printf '%-5s %-8s %-12s %-7s %-15s %-12s expected=%-3s got=%s\n' \
    "$status" "$user" "$group" "$verb" "$resource" "$ns" "$expected" "$got"
done < "$MATRIX"
echo "PASS=$pass FAIL=$fail ERROR=$err"
if [ "$err" -gt 0 ]; then exit 2; fi
[ "$fail" -eq 0 ]
