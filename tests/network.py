"""Run the real QML queue and image delegate against a loopback HTTP server."""
from collections import Counter
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import os
import shutil
from threading import Thread
import time

os.environ["QT_QPA_PLATFORM"] = "offscreen"
from PySide6.QtCore import QObject, Property, QUrl, Signal, Slot
from PySide6.QtGui import QGuiApplication, QImage
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtTest import QTest

dest = Path("build/network-test").resolve()
shutil.copytree("qml", dest, dirs_exist_ok=True)
(dest/"Device.js").write_text("var demo=false\n")
app = QGuiApplication([])
image = QImage(2, 2, QImage.Format_RGB32)
image.fill(0)
assert image.save(str(dest/"test.png"))
requests = Counter()

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        requests[self.path] += 1
        if self.path == "/drop":
            self.close_connection = True
            return
        retry = self.path == "/retry" and requests[self.path] == 1
        self.send_response(503 if retry else 404 if self.path == "/missing" else 200)
        self.end_headers()
        self.wfile.write((dest/"test.png").read_bytes() if self.path == "/image" else b"[1]")

class Wifi(QObject):
    connecting = Property(bool, lambda self: False, constant=True)
    checked = Signal(int, bool)
    pending = {}
    resumes = 0

    @Slot(int, QUrl)
    def prepare(self, token, url):
        self.pending[token] = url.path()

    @Slot(int)
    def release(self, token):
        self.pending.pop(token, None)

    @Slot()
    def stop(self):
        self.pending.clear()

    @Slot()
    def resume(self):
        self.resumes += 1

def until(condition):
    deadline = time.monotonic() + 3
    while not condition():
        assert time.monotonic() < deadline, (wifi.pending, requests)
        QTest.qWait(10)

server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
Thread(target=server.serve_forever, daemon=True).start()
engine = QQmlApplicationEngine()
wifi = Wifi()
engine.rootContext().setContextProperty("nativeWifi", wifi)
engine.rootContext().setContextProperty("base", f"http://127.0.0.1:{server.server_port}")
engine.loadData(b"""
import QtQuick
Item {
    Network { id: api }
    property int done: 0
    function get(path) { api.fetch(base+path,function(value){done+=value ? 1 : 10}) }
    function startup() { api.ensureStartupConnection() }
    function pause() { api.pause() }
    function resume() { api.resume() }
    function cancel() { api.cancel() }
    function expire() { api.running[0].until=0 }
    function picture() {
        sheet.pages=[{lines:[{kind:"image",group:{},src:base+"/image",text:"",x:0,y:0,h:40}]}]
    }
    Sheet { id: sheet; net: api; width: 200; height: 200 }
}
""", QUrl.fromLocalFile(str(dest/"Test.qml")))
root = engine.rootObjects()[0]
root.get("/retry")
root.startup()
assert wifi.pending == {1: "/retry"}
root.pause()
wifi.checked.emit(1, True)
assert not requests and not wifi.pending
root.resume()
assert wifi.resumes == 1 and wifi.pending == {2: "/retry"}
wifi.checked.emit(2, True)
until(lambda: 3 in wifi.pending)
wifi.checked.emit(3, True)
until(lambda: not wifi.pending)
assert requests["/retry"] == 2 and root.property("done") == 1
root.get("/missing")
wifi.checked.emit(4, True)
until(lambda: not wifi.pending)
assert requests["/missing"] == 1 and root.property("done") == 11
root.get("/cancel")
root.cancel()
wifi.checked.emit(5, True)
root.picture()
until(lambda: 6 in wifi.pending)
assert not requests["/image"] and not requests["/cancel"]
wifi.checked.emit(6, True)
until(lambda: not wifi.pending)
assert requests["/image"] == 1
root.get("/drop")
wifi.checked.emit(7, True)
until(lambda: 8 in wifi.pending)
wifi.checked.emit(8, True)
until(lambda: not wifi.pending)
assert root.property("done") == 21
root.get("/stuck")
root.expire()
until(lambda: not wifi.pending)
wifi.checked.emit(9, True)
assert not requests["/stuck"] and root.property("done") == 31
root.startup()
assert wifi.pending == {10: "/v0/"}
wifi.checked.emit(10, True)
assert not wifi.pending
server.shutdown()
