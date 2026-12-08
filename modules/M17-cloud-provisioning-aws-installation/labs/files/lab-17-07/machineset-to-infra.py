#!/usr/bin/env python3
"""Turn an exported worker MachineSet into a zero-replica infra MachineSet.

LAB-17-07, Challenge 1 (reference helper; try the change by hand first).

Reads a MachineSet exported with
    oc get machinesets.machine.openshift.io <name> -n openshift-machine-api -o json
and writes a new MachineSet to stdout that
  - has the given name and spec.replicas 0 (no Machine, no EC2 instance),
  - drops status and the server-assigned metadata (uid, resourceVersion,
    creationTimestamp, generation, managedFields, annotations),
  - uses the new name in spec.selector and in the template labels
    (machine.openshift.io/cluster-api-machineset); keeping the old value
    would let the new MachineSet adopt the old set's Machines and, with
    replicas 0, try to delete them,
  - sets the machine role/type labels to "infra" and adds the node label
    node-role.kubernetes.io/infra: "".

It only transforms JSON; it never talks to a cluster. Check the result with
"oc apply --dry-run=server -f <file>" before creating anything.

Usage:
    machineset-to-infra.py NEW_NAME INPUT_JSON > OUTPUT_JSON
"""

import argparse
import json
import re
import sys

MACHINESET_LABEL = "machine.openshift.io/cluster-api-machineset"
ROLE_LABEL = "machine.openshift.io/cluster-api-machine-role"
TYPE_LABEL = "machine.openshift.io/cluster-api-machine-type"
NODE_ROLE_LABEL = "node-role.kubernetes.io/infra"
SERVER_FIELDS = (
    "uid",
    "resourceVersion",
    "creationTimestamp",
    "generation",
    "managedFields",
    "annotations",
)
# RFC 1123 subdomain, as Kubernetes requires for object names.
NAME_RE = re.compile(r"^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$")


def transform(ms, new_name):
    """Return the infra MachineSet built from the worker MachineSet ms."""
    if ms.get("kind") != "MachineSet":
        raise ValueError("input is not a MachineSet (kind=%r)" % ms.get("kind"))
    ms.pop("status", None)
    for field in SERVER_FIELDS:
        ms["metadata"].pop(field, None)
    ms["metadata"]["name"] = new_name
    spec = ms["spec"]
    spec["replicas"] = 0
    spec["selector"].setdefault("matchLabels", {})[MACHINESET_LABEL] = new_name
    tpl = spec["template"]
    labels = tpl.setdefault("metadata", {}).setdefault("labels", {})
    labels[MACHINESET_LABEL] = new_name
    labels[ROLE_LABEL] = "infra"
    labels[TYPE_LABEL] = "infra"
    node_labels = tpl.setdefault("spec", {}).setdefault("metadata", {}).setdefault("labels", {})
    node_labels[NODE_ROLE_LABEL] = ""
    return ms


def main():
    parser = argparse.ArgumentParser(
        description="Turn an exported worker MachineSet (JSON) into a zero-replica infra MachineSet."
    )
    parser.add_argument("new_name", help="name of the new MachineSet, e.g. <infraID>-infra-<AZ>")
    parser.add_argument("input_json", help="MachineSet exported with 'oc get ... -o json'")
    args = parser.parse_args()

    if len(args.new_name) > 253 or not NAME_RE.match(args.new_name):
        parser.error("new_name is not a valid Kubernetes object name: %r" % args.new_name)
    try:
        with open(args.input_json, encoding="utf-8") as handle:
            ms = json.load(handle)
        result = transform(ms, args.new_name)
    except (OSError, ValueError, KeyError) as err:
        print("ERROR: %s" % err, file=sys.stderr)
        return 1
    json.dump(result, sys.stdout, indent=2)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
