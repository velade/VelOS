#!/usr/bin/env python3
import os
import sys
import signal
import json
import subprocess
from pathlib import Path
from PySide6.QtCore import QObject, Signal, Slot, QProcess, QTimer
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine


class OobeBackend(QObject):
    applyFinished = Signal(bool, str)

    def __init__(self):
        super().__init__()
        self._process = None

    @Slot(result="QVariantList")
    def get_timezones(self):
        try:
            out = subprocess.check_output(["timedatectl", "list-timezones"], text=True)
            tz_list = [line.strip() for line in out.splitlines() if line.strip()]
            if tz_list:
                return tz_list
        except Exception:
            pass
        return ["Asia/Taipei", "Asia/Shanghai", "Asia/Tokyo", "UTC"]

    @Slot(result="QVariantList")
    def get_locales(self):
        friendly = {
            "zh_TW.UTF-8": "繁體中文 (台灣) — zh_TW.UTF-8",
            "zh_HK.UTF-8": "繁體中文 (香港) — zh_HK.UTF-8",
            "zh_CN.UTF-8": "简体中文 (中国大陆) — zh_CN.UTF-8",
            "en_US.UTF-8": "English (United States) — en_US.UTF-8",
            "ja_JP.UTF-8": "日本語 (日本) — ja_JP.UTF-8",
            "ko_KR.UTF-8": "한국어 (대한민국) — ko_KR.UTF-8",
            "de_DE.UTF-8": "Deutsch (Deutschland) — de_DE.UTF-8",
            "fr_FR.UTF-8": "Français (France) — fr_FR.UTF-8",
            "es_ES.UTF-8": "Español (España) — es_ES.UTF-8",
            "ru_RU.UTF-8": "Русский (Россия) — ru_RU.UTF-8",
        }
        result = []
        seen = set()
        for code_str, label in friendly.items():
            result.append({"code": code_str, "label": label})
            seen.add(code_str)

        sup_file = Path("/usr/share/i18n/SUPPORTED")
        if sup_file.exists():
            for line in sup_file.read_text(encoding="utf-8", errors="ignore").splitlines():
                parts = line.strip().split()
                if len(parts) >= 2 and parts[1] == "UTF-8":
                    loc = parts[0]
                    if loc not in seen and not loc.startswith("C."):
                        seen.add(loc)
                        result.append({"code": loc, "label": loc})
        return result

    @Slot(str)
    def apply_oobe(self, config_json_str):
        cfg_path = Path("/tmp/velos-oobe.json")
        cfg_path.write_text(config_json_str, encoding="utf-8")
        apply_script = Path(__file__).resolve().parent / "oobe-apply.sh"

        self._process = QProcess(self)
        self._process.setProcessChannelMode(QProcess.MergedChannels)
        self._process.finished.connect(self._on_finished)
        self._process.start("bash", [str(apply_script), str(cfg_path)])

    def _on_finished(self, exit_code, _exit_status):
        if exit_code == 0:
            self.applyFinished.emit(True, "")
        else:
            out = bytes(self._process.readAllStandardOutput()).decode("utf-8", errors="replace") if self._process else ""
            self.applyFinished.emit(False, out[-400:] or f"Exit code: {exit_code}")

    @Slot()
    def enter_system(self):
        subprocess.Popen(["systemctl", "restart", "greetd.service"])


def main():
    os.environ.setdefault("XCURSOR_THEME", "Bibata-Material-Deep-Blue")
    os.environ.setdefault("XCURSOR_SIZE", "24")
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    app = QGuiApplication(sys.argv)
    engine = QQmlApplicationEngine()

    backend = OobeBackend()
    engine.rootContext().setContextProperty("oobeBackend", backend)

    qml_file = Path(__file__).resolve().parent / "qml" / "oobe.qml"
    engine.load(str(qml_file))

    if not engine.rootObjects():
        sys.exit(-1)

    timer = QTimer()
    timer.timeout.connect(lambda: None)
    timer.start(200)
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
