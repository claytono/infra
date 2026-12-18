#!/usr/bin/python3
"""Print when each guest snapshot on this Proxmox node was taken, in the
node_exporter textfile format.

pve-exporter reports no snapshots. A snapshot keeps every block its guest
changes afterwards, so one that is forgotten keeps growing on its storage.
"""

import json
import socket
import subprocess


def pvesh(path, *args):
    result = subprocess.run(
        ["pvesh", "get", path, "--output-format", "json", *args],
        check=True,
        capture_output=True,
        text=True,
    )
    return json.loads(result.stdout)


def label(value):
    return str(value).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


node = socket.gethostname()
print("# HELP pve_snapshot_created_timestamp_seconds When a guest snapshot was taken.")
print("# TYPE pve_snapshot_created_timestamp_seconds gauge")
for guest in pvesh("/cluster/resources", "--type", "vm"):
    if guest["node"] != node:
        continue
    for snapshot in pvesh(f"/nodes/{node}/{guest['id']}/snapshot"):
        # "current" is the guest's running state, listed beside its snapshots.
        if snapshot["name"] == "current":
            continue
        labels = ",".join(
            f'{key}="{label(value)}"'
            for key, value in (
                ("node", node),
                ("id", guest["id"]),
                ("guest", guest.get("name", "")),
                ("snapshot", snapshot["name"]),
            )
        )
        print(
            f"pve_snapshot_created_timestamp_seconds{{{labels}}} {snapshot['snaptime']}"
        )
