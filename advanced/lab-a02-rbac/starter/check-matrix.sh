#!/usr/bin/env bash
# Check every row of a matrix file with "oc auth can-i --as".
# Usage: bash check-matrix.sh matrix.txt [namespace]
# Needs a user that may impersonate (cluster-admin).
set -u
matrix="${1:?usage: check-matrix.sh matrix.txt [namespace]}"
ns="${2:-a02-rbac}"
while read -r user group verb resource expected; do
  case "$user" in ''|'#'*) continue ;; esac
  args=(--as="$user" -n "$ns")
  [ "$group" != "-" ] && args+=(--as-group="$group")
  res="$resource"
  if [[ "$resource" == */* ]]; then
    res="${resource%%/*}"; args+=(--subresource="${resource#*/}")
  fi
  got=$(oc auth can-i "$verb" "$res" "${args[@]}" 2>&1 | head -1 | cut -d' ' -f1)
  if [ "$got" = "$expected" ]; then status=PASS; else status=FAIL; fi
  printf '%-4s %-8s %-9s %-7s %-15s expected=%-3s got=%s\n' \
    "$status" "$user" "$group" "$verb" "$resource" "$expected" "$got"
done < "$matrix"
