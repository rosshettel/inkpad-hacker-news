from pathlib import Path
import json, sys, zipfile

root = Path(__file__).resolve().parents[1]
qml = root / "qml"
def script():
    source = "(function(html,url){\n" + (root/"vendor/Readability.js").read_text()
    source += "\n" + (qml/"Extract.js").read_text() + "\nreturn extractArticle(html,url);})"
    return "var extract=" + json.dumps(source)

if __name__ != "__main__":
    raise SystemExit("Run this script directly")
if sys.argv[1] == "--script":
    Path(sys.argv[2]).write_text(script())
    sys.exit()
binary = Path(sys.argv[1])
header = binary.read_bytes()[:20]
if header[:6] != b"\x7fELF\x01\x01" or header[18:] != b"\x28\x00" or header[16:18] not in (b"\x02\x00", b"\x03\x00"):
    raise SystemExit("Expected a 32-bit ARM ELF executable")
with zipfile.ZipFile(binary.parent / "HackerNews.zip", "w", zipfile.ZIP_DEFLATED) as z:
    z.write(binary, "applications/HackerNews.app")
    z.write(root / "LICENSE", "system/inkpad-hn/LICENSE")
    z.write(root / "Apache-2.0.txt", "system/inkpad-hn/Apache-2.0.txt")
    z.write(root / "vendor/LICENSE.md", "system/inkpad-hn/Readability-LICENSE.md")
    for name in ("HackerNews.bmp", "HackerNews_f.bmp"):
        z.write(root / "icons" / name, "applications/icons/" + name)
    for f in sorted(qml.glob("*")):
        if f.suffix not in (".qml", ".js") or f.name == "Device.js":
            continue
        if f.name == "Extract.js":
            z.writestr("system/inkpad-hn/Script.js", script())
        else:
            z.write(f, "system/inkpad-hn/" + f.name)
