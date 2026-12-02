"""Validate the unsigned device IPA's ZIP layout, platform and bundled resources."""
import json
import plistlib
import sys
from pathlib import PurePosixPath
from zipfile import ZipFile

def validate(path):
    prefix = "Payload/LockLex.app/"
    with ZipFile(path) as archive:
        bad_member = archive.testzip()
        if bad_member is not None:
            raise ValueError(f"Invalid CRC: {bad_member}")
        names = set(archive.namelist())
        for name in names:
            member = PurePosixPath(name)
            if member.is_absolute() or ".." in member.parts:
                raise ValueError(f"Unsafe ZIP member: {name}")
        plist = plistlib.loads(archive.read(prefix + "Info.plist"))
        if plist.get("CFBundleIdentifier") != "org.locklex.app.photos":
            raise ValueError("Unexpected bundle identifier")
        if plist.get("CFBundlePackageType") != "APPL":
            raise ValueError("Expected an application bundle")
        if "iPhoneOS" not in plist.get("CFBundleSupportedPlatforms", []):
            raise ValueError("Expected a physical-device build, not a simulator build")
        if not plist.get("NSPhotoLibraryUsageDescription"):
            raise ValueError("Missing Photos permission description")
        primary_icon = plist.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {})
        if not primary_icon.get("CFBundleIconFiles") and not primary_icon.get("CFBundleIconName"):
            raise ValueError("Missing compiled app icon metadata")
        if prefix + "Assets.car" not in names:
            raise ValueError("Missing compiled asset catalog")
        executable = prefix + plist["CFBundleExecutable"]
        if executable not in names or archive.getinfo(executable).file_size == 0:
            raise ValueError("Missing application executable")
        deck = json.loads(archive.read(prefix + "decks/georgian-1.json"))
        if deck.get("id") != "ka-1" or len(deck.get("cards", [])) != 30:
            raise ValueError("Missing or unexpected Georgian starter deck")
        print(f"PASS: {path} — {plist['CFBundleIdentifier']}, iPhoneOS, {len(deck['cards'])} cards")
        print("Unsigned IPA validated structurally; device signing and installation remain untested.")

if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: verify_ipa.py PATH.ipa")
    validate(sys.argv[1])
