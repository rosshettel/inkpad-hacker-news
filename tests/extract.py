"""Run the shipped Session and generated Readability callback without a network."""
import os
from pathlib import Path
import subprocess
import sys
import shutil

os.environ.update(QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
from PySide6.QtCore import QTimer
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem
from PySide6.QtWebEngineQuick import QtWebEngineQuick

dest=Path("build/extract").resolve()
dest.mkdir(parents=True,exist_ok=True)
shutil.copy("qml/Session.qml",dest)
subprocess.run([sys.executable,"tools/package.py","--script",dest/"Script.js"],check=True)
QtWebEngineQuick.initialize()
app=QGuiApplication([])
engine=QQmlApplicationEngine()
engine.load(str(dest/"Session.qml"))
view=engine.rootObjects()[0]
results=[]

def done(data):
    results.append(data.toVariant() if hasattr(data,"toVariant") else data)
    app.quit()

view.finished.connect(done)
html="""<html><head><title>The paper index</title><meta name="author" content="A. Reader">
<meta property="article:published_time" content="2026-12-10T18:00:00Z"></head>
<body><nav>Navigation</nav><article>
<h1>The paper index</h1><p>The index occupied most of a wall, with each drawer
marked by a small brass label. A second index was available in the reading room.</p>
<h2>The second index</h2><p>When we moved the entire library across town,
we found the missing cards hidden between the bottom of the drawers and the cabinet.</p>
<pre><code>if (index) {
    archive(index)
}</code></pre>
<blockquote>Look beneath the drawer.</blockquote>
<img src="/photo.jpg" width="900" height="400" alt="Cabinet">
<img src="file:///etc/passwd"><img src="https://other.example/img.png">
<script>document.body.innerHTML="Injected"</script></article></body></html>"""
view.parse(html,"https://example.org/article")
QTimer.singleShot(19000,app.quit)
app.exec()
assert results and results[0], "WebEngine produced no article"
article=results[0]
assert article["author"]=="A. Reader" and article["date"]=="2026-12-10", article
blocks=article["blocks"]
assert any(b["kind"]=="code" and "\n    archive" in b["text"] for b in blocks),blocks
assert [b["src"] for b in blocks if b["kind"]=="image"]==["https://example.org/photo.jpg"]
assert all("Injected" not in b["text"] and "Navigation" not in b["text"] for b in blocks)
print("Generated Readability script passed in Qt WebEngine")
