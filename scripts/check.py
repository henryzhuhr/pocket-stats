"""Verify shipping boundaries and optionally inspect built Apple products."""
import json
import plistlib
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
ios = root / "apps/ios"
resources = ios / "Resources"
def verify_licenses(directory):
    for source, filename in [("LICENSE", "PocketStats-LICENSE.txt"), ("notices/Stats.txt", "Stats-LICENSE.txt")]:
        assert (directory / filename).read_bytes() == (root / source).read_bytes()


verify_licenses(resources)
verify_licenses(root / "apps/android/app/src/main/assets")
policy = (root / "docs/privacy.md").read_bytes()
assert (resources / "privacy.md").read_bytes() == policy
manifest = plistlib.loads((resources / "PrivacyInfo.xcprivacy").read_bytes())
assert not manifest["NSPrivacyTracking"]
assert {x["NSPrivacyAccessedAPIType"]: x["NSPrivacyAccessedAPITypeReasons"]
        for x in manifest["NSPrivacyAccessedAPITypes"]} == {
    "NSPrivacyAccessedAPICategoryDiskSpace": ["85F4.1"],
    "NSPrivacyAccessedAPICategoryUserDefaults": ["CA92.1"],
}
for f in (root / "apps/android/app/src").rglob("AndroidManifest.xml"):
    assert "uses-permission" not in f.read_text()
for directory in sys.argv[1:]:
    for suffix in ("", "Lab"):
        name = "PocketStats" + suffix
        app = Path(directory) / (name + ".app")
        verify_licenses(app)
        info = plistlib.loads((app / "Info.plist").read_bytes())
        assert info["CFBundleIdentifier"] == "com.henryzhuhr.PocketStats" + (".Lab" if suffix else "")
        assert info["CFBundleIcons"] and not info.get("UIBackgroundModes")
        assert len(info["UISupportedInterfaceOrientations~ipad"]) == 4
        assert (app / "privacy.md").read_bytes() == policy
        assert plistlib.loads((app / "PrivacyInfo.xcprivacy").read_bytes()) == manifest
        assert (b"vm.loadavg" in (app / name).read_bytes()) == bool(suffix)
schema = json.loads((root / "specs/schemas/config.schema.json").read_text())
assert set(schema["required"]) == set(schema["properties"])
print("Compliance checks passed")
