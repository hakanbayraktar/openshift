#!/usr/bin/env bash
# Request the web app from three places and print the HTTP status codes.
# 000 = no answer before the timeout (traffic dropped).
host=$(oc get route web -n a04-netpol -o jsonpath='{.spec.host}')
same=$(oc exec client -n a04-netpol -- curl -s -m 5 -o /dev/null -w '%{http_code}' http://web:8080/ 2>/dev/null)
other=$(oc exec client -n a04-other -- curl -s -m 5 -o /dev/null -w '%{http_code}' http://web.a04-netpol.svc:8080/ 2>/dev/null)
route=$(curl -sk -m 10 -o /dev/null -w '%{http_code}' "https://$host/")
printf 'same-namespace:  %s\nother-namespace: %s\nroute:           %s\n' "$same" "$other" "$route"
