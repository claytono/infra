"""Turn off Private Wi-Fi Address for every known Wi-Fi network, and make
"off" the default for networks joined later. Takes effect after a restart.
Prints "changed" when it changed anything, otherwise "unchanged". Run as
root.

Python's plistlib rather than PlistBuddy or sed: network names can contain
spaces and bytes that break both.
"""

import os
import plistlib
import subprocess
import tempfile

KNOWN = "/Library/Preferences/com.apple.wifi.known-networks.plist"
AIRPORT = "/Library/Preferences/SystemConfiguration/com.apple.airport.preferences.plist"
SYSTEM_KEY = "PrivateMACAddressModeSystemSetting"

changed = False

# A Mac that has never joined a Wi-Fi network has no file yet.
try:
    with open(KNOWN, "rb") as f:
        raw = f.read()
except FileNotFoundError:
    raw = None
fmt = plistlib.FMT_BINARY if raw and raw.startswith(b"bplist") else plistlib.FMT_XML
networks = plistlib.loads(raw) if raw else {}
for key, entry in networks.items():
    if (
        key.startswith("wifi.network.ssid.")
        and isinstance(entry, dict)
        and entry.get("PrivateMACAddressModeUserSetting") != "off"
    ):
        entry["PrivateMACAddressModeUserSetting"] = "off"
        changed = True
# Written to a temporary file and renamed over the original, so a failed
# write (a full disk) can't leave the Mac with no known networks.
if changed:
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(KNOWN))
    try:
        with os.fdopen(fd, "wb") as f:
            plistlib.dump(networks, f, fmt=fmt)
        st = os.stat(KNOWN)
        os.chown(tmp, st.st_uid, st.st_gid)
        os.chmod(tmp, st.st_mode & 0o7777)
        os.replace(tmp, KNOWN)
    except BaseException:
        os.unlink(tmp)
        raise

# Not check=True: the key is missing until it is first set.
current = subprocess.run(
    ["defaults", "read", AIRPORT, SYSTEM_KEY],
    capture_output=True,
    text=True,
    check=False,
).stdout.strip()
if current != "1":
    subprocess.run(["defaults", "write", AIRPORT, SYSTEM_KEY, "-int", "1"], check=True)
    changed = True

print("changed" if changed else "unchanged")
