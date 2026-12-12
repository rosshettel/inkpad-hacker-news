"""Run from the project root. --capture drives the real QML with touch events."""
import os
import json
from pathlib import Path
import subprocess
import sys
import shutil

capture = "--capture" in sys.argv
live = "--live" in sys.argv
os.environ["QT_QUICK_BACKEND"] = "software"
if capture:
    os.environ["QT_QPA_PLATFORM"] = "offscreen"

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow
from PySide6.QtCore import QObject, QPoint, Qt, QTimer, QSettings
from PySide6.QtTest import QTest
from PySide6.QtWebEngineQuick import QtWebEngineQuick

dest = Path("build/live" if live else "build/capture" if capture else "build/preview").resolve()
dest.mkdir(parents=True, exist_ok=True)
if "--reset" in sys.argv or (capture and not live):
    for f in dest.glob("*.ini"):
        f.unlink()
for f in Path("qml").glob("*.*"):
    shutil.copyfile(f, dest/f.name)
device = Path("tests/Device.js").read_text()
(dest/"Device.js").write_text(device.replace("true","false") if live else device)
subprocess.run([sys.executable,"tools/package.py","--script",dest/"Script.js"],check=True)
QtWebEngineQuick.initialize()
app=QGuiApplication([])
engine=QQmlApplicationEngine()
engine.load(str(dest/"Main.qml"))
w=engine.rootObjects()[0]

def capture_screens():
    Path("screenshots").mkdir(exist_ok=True)
    def shot(name):
        print(name,w.property("mode"))
        w.grabWindow().save("screenshots/"+("live-" if live else "")+name+".png")
    def tap(x,y,wait=220):
        QTest.mouseClick(w,Qt.LeftButton,Qt.NoModifier,QPoint(x,y))
        QTest.qWait(wait)
    shot("front-page")
    if live:
        tap(1200,395,5200)
        shot("discussion")
        tap(125,55)
        tap(410,580,9000)
        shot("article")
    else:
        article=w.findChild(QObject,"articleSheet")
        def mark():
            settings=QSettings(str(dest/"positions.ini"),QSettings.IniFormat)
            settings.sync()
            return json.loads(settings.value("thread0"))
        tap(411,365)
        shot("article")
        assert article.property("typeSize")==40
        tap(380,50)
        tap(1010,800)
        assert article.property("page")==1
        tap(1270,160)
        assert article.property("typeSize")==45
        tap(1150,160)
        assert article.property("typeSize")==40
        tap(1010,800)
        page=article.property("page")
        tap(1200,55)
        shot("discussion")
        tap(1200,350)
        assert mark()["folded"]=={"100":True}
        shot("folded")
        tap(1200,350)
        assert mark()["folded"]=={}
        tap(1160,289)
        assert mark()["root"]==1
        tap(120,1750)
        assert mark()["root"]==0
        tap(1200,55)
        assert article.property("page")==page
        tap(125,55)
        tap(1250,220)
        shot("saved")
        tap(445,380)
        assert w.property("mode")=="reader" and article.property("page")==page
        tap(125,55)
        tap(135,220)
        tap(400,723)
        tap(1200,55)
        shot("ask")
        tap(125,55)
        tap(1230,1750)
        tap(450,1260)
        shot("error")
        tap(125,55)
        tap(1070,223)
        shot("offline")
        tap(1140,80)
        assert w.property("mode")=="settings"
        shot("settings")
        tap(700,1025)
        tap(700,1025)
        assert w.property("cleared")
        assert "Mira Ellis" in (dest/"slot-0.ini").read_text()
        assert "portolan" not in (dest/"slot-1.ini").read_text()
        tap(700,1030)
        tap(140,220)
        tap(400,1600)
        assert w.property("mode")=="reader" and w.property("post").toVariant()["id"]==8
    app.quit()

if capture:
    def check():
        try:
            capture_screens()
        except Exception:
            import traceback
            traceback.print_exc()
            app.exit(1)
    QTimer.singleShot(9000 if live else 600,check)
sys.exit(app.exec())
