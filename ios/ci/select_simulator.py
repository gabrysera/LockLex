"""Choose an installed iPhone simulator; avoid hard-coded OS/runtime UUIDs."""
import json
import os
import re
import subprocess

devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))
candidates = []
for runtime, rows in devices["devices"].items():
    if ".iOS-" not in runtime:
        continue
    version = tuple(map(int, re.findall(r"\d+", runtime.split(".iOS-")[-1])))
    for device in rows:
        if device.get("isAvailable", True) and device["name"].startswith("iPhone"):
            # Prefer iPhone 13 when available; otherwise use newest runtime and a standard phone.
            name = device["name"]
            preference = 2 if name == "iPhone 13" else int("Pro" not in name and "Plus" not in name and "Max" not in name)
            candidates.append((version, preference, name, device["udid"]))
if not candidates:
    raise SystemExit("No installed iPhone simulator runtime; check runner Xcode configuration")
version, _, name, udid = max(candidates)
print(f"Selected {name} iOS {'.'.join(map(str, version))}: {udid}")
with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
    print(f"udid={udid}", file=output)
    print(f"name={name}", file=output)
