#!/usr/bin/python3
"""Write when each guest snapshot on this Proxmox node was taken to
node_exporter's textfile collector.

pve-exporter reports no snapshots. A snapshot keeps every block its guest
changes afterwards, so one that is forgotten keeps growing on its storage.

This runs as root, because pvesh needs it, in a directory node_exporter can
write to. The file is therefore written through a new temporary file that
only this process opens, never through a path that could already be a
symlink, and then renamed into place.
"""

import json
import os
import socket
import subprocess
import tempfile

TEXTFILE_DIR = "/var/lib/node_exporter/textfile_collector"
OUTPUT = os.path.join(TEXTFILE_DIR, "pve_snapshots.prom")


def pvesh(path, *args):
    # pvesh's errors go to stderr, which systemd sends to the journal.
    result = subprocess.run(
        ["pvesh", "get", path, "--output-format", "json", *args],
        check=True,
        stdout=subprocess.PIPE,
        text=True,
    )
    return json.loads(result.stdout)


def label(value):
    return str(value).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def lines(node):
    yield "# HELP pve_snapshot_created_timestamp_seconds When a guest snapshot was taken."
    yield "# TYPE pve_snapshot_created_timestamp_seconds gauge"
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
            yield f"pve_snapshot_created_timestamp_seconds{{{labels}}} {snapshot['snaptime']}"


# Collect everything first, so a pvesh failure leaves the old file in place.
text = "".join(f"{line}\n" for line in lines(socket.gethostname()))
fd, tmp = tempfile.mkstemp(dir=TEXTFILE_DIR, prefix=".pve_snapshots.")
try:
    os.fchmod(fd, 0o644)
    with os.fdopen(fd, "w") as f:
        f.write(text)
    os.replace(tmp, OUTPUT)
except BaseException:
    os.unlink(tmp)
    raise
