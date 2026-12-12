"""Register the HackerNews launcher icon on a mounted PocketBook."""
import json
import sys
from pathlib import Path


def install(volume):
    app = "applications/HackerNews.app"
    config = volume / "system/config/desktop/view.json"
    if not (volume / app).is_file():
        raise SystemExit("Install HackerNews.app first.")
    original = config.read_bytes()
    desktop = json.loads(original)
    apps = desktop["applications"]
    groups = desktop["view"]["groups"]
    key = "U_HackerNews"
    if key in apps and apps[key].get("path") not in (app, "/mnt/ext1/" + app):
        raise SystemExit("Launcher entry already points to a different app.")
    old_key = "U_InkPadHN"
    old_app = "applications/InkPadHN.app"
    if apps.get(old_key, {}).get("path") in (old_app, "/mnt/ext1/" + old_app):
        del apps[old_key]
        for group in groups:
            if old_key in group.get("apps", []):
                group["apps"] = list(dict.fromkeys(key if k == old_key else k for k in group["apps"]))
    if not any(key in group.get("apps", []) for group in groups):
        general = next((g for g in groups if g["title"] == "@General"), None)
        if general is None:
            raise SystemExit("No General group found. Check the launcher configuration.")
        general.setdefault("apps", []).append(key)

    modern = int(desktop.get("version", 0)) >= 6
    entry = apps.setdefault(key, {})
    # Use the device's absolute executable path even when icon objects use relative paths.
    entry.update(path="/mnt/ext1/" + app, title="HackerNews")
    files = {}
    for field, suffix in (("icon", ""), ("focused_icon", "_f")):
        name = "HackerNews" + suffix + ".bmp"
        path = "applications/icons/" + name
        files[volume / path] = (Path(__file__).resolve().parents[1] / "icons" / name).read_bytes()
        entry[field] = {"path": path} if modern else "/mnt/ext1/" + path

    updated = (json.dumps(desktop, indent=4, ensure_ascii=False) + "\n").encode()
    backup = config.with_name("view.json.before-HackerNews")
    if not backup.exists():
        files[backup] = original
    if desktop != json.loads(original):
        files[config] = updated
    for target, data in files.items():
        target.parent.mkdir(exist_ok=True)
        sidecar = target.with_name("._" + target.name)
        existed = sidecar.exists()
        temp = target.with_name(target.name + ".inkpad-tmp")
        with temp.open("xb") as stream:
            stream.write(data)
        if temp.read_bytes() != data:
            raise OSError(f"Failed verification: {temp}")
        temp.replace(target)
        temp.with_name("._" + temp.name).unlink(missing_ok=True)
        if not existed:
            sidecar.unlink(missing_ok=True)
    print("Installed HackerNews launcher icons. Backup:", backup)


if __name__ == "__main__":
    install(Path(sys.argv[1]))
