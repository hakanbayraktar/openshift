#!/usr/bin/env bash
# Check every row of a matrix file with "oc auth can-i --as".
# Usage: bash check-matrix.sh matrix.txt namespace
# Needs a user that may impersonate (cluster-admin).
set -u
matrix="${1:?usage: check-matrix.sh matrix.txt namespace}"
ns="${2:?usage: check-matrix.sh matrix.txt namespace}"
pass=0; fail=0
while read -r user group verb resource expected; do
  case "$user" in ''|'#'*) continue ;; esac
  args=(--as="$user" -n "$ns")
  [ "$group" != "-" ] && args+=(--as-group="$group")
  got=$(oc auth can-i "$verb" "$resource" "${args[@]}" 2>/dev/null | head -1 | cut -d' ' -f1)
  if [ "$got" = "$expected" ]; then status=PASS; pass=$((pass+1)); else status=FAIL; fail=$((fail+1)); fi
  printf '%-4s %-9s %-14s %-6s %-14s expected=%-3s got=%s\n' \
    "$status" "$user" "$group" "$verb" "$resource" "$expected" "$got"
done < "$matrix"
echo "PASS=$pass FAIL=$fail"
