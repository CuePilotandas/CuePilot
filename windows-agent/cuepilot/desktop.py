import sys
import threading
import webbrowser

import psutil
import uvicorn
from PySide6.QtCore import QTimer
from PySide6.QtWidgets import QApplication, QHBoxLayout, QLabel, QPushButton, QVBoxLayout, QWidget

from .api import app
from .config import HOST, PORT


class Window(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("CuePilot Studio")
        self.resize(620, 390)
        self.setMinimumSize(540, 340)

        layout = QVBoxLayout(self)
        layout.setContentsMargins(26, 24, 26, 24)
        layout.setSpacing(18)

        brand = QHBoxLayout()
        mark = QLabel("◢")
        mark.setStyleSheet("font-size:34px;font-weight:900;color:#FF9900")
        brand.addWidget(mark)
        title_box = QVBoxLayout()
        title = QLabel("CUEPILOT")
        title.setStyleSheet("font-size:22px;font-weight:900;letter-spacing:3px;color:#F4F5F7")
        subtitle = QLabel("DJ WORKSTATION  /  WINDOWS ENGINE")
        subtitle.setStyleSheet("font-size:9px;font-weight:700;letter-spacing:2px;color:#A0A6AF")
        title_box.addWidget(title)
        title_box.addWidget(subtitle)
        brand.addLayout(title_box)
        brand.addStretch()
        layout.addLayout(brand)

        self.status = QLabel("●  STARTING LOCAL ENGINE")
        self.status.setStyleSheet("color:#FF9900;font-size:11px;font-weight:800;letter-spacing:1px")
        layout.addWidget(self.status)

        self.info = QLabel("Starting local agent…")
        self.info.setMinimumHeight(130)
        self.info.setStyleSheet(
            "background:#191D23;border:1px solid #343A44;border-radius:14px;"
            "padding:20px;color:#D9DDE3;font-size:13px;line-height:1.6"
        )
        layout.addWidget(self.info)

        row = QHBoxLayout()
        open_btn = QPushButton("OPEN WEB DASHBOARD  ↗")
        open_btn.clicked.connect(lambda: webbrowser.open(f"http://127.0.0.1:{PORT}/"))
        docs_btn = QPushButton("API REFERENCE")
        docs_btn.clicked.connect(lambda: webbrowser.open(f"http://127.0.0.1:{PORT}/docs"))
        row.addWidget(open_btn)
        row.addWidget(docs_btn)
        layout.addLayout(row)

        self.setStyleSheet("""
            QWidget { background:#101216; color:#F4F5F7; font-family:'Segoe UI'; }
            QPushButton { background:#FF9900; color:#17130D; border:0; border-radius:9px;
                          padding:13px 15px; font-size:10px; font-weight:900; letter-spacing:1px; }
            QPushButton:hover { background:#FFB13B; }
            QPushButton:pressed { background:#B87614; }
        """)

        self.timer = QTimer(self)
        self.timer.timeout.connect(self.refresh)
        self.timer.start(1500)
        self.refresh()

    def refresh(self):
        memory = psutil.virtual_memory()
        cpu = psutil.cpu_percent()
        self.status.setText("●  LOCAL ENGINE ONLINE")
        self.info.setText(
            f"API ENDPOINT     http://{HOST}:{PORT}\n"
            f"CPU LOAD         {cpu:.0f}%\n"
            f"MEMORY           {memory.percent:.0f}%  "
            f"({(memory.total - memory.available) / 1024**3:.1f} GB used)\n"
            "REMOTE ACCESS    DISABLED"
        )


def main():
    threading.Thread(
        target=lambda: uvicorn.run(app, host=HOST, port=PORT, log_level="warning"),
        daemon=True,
    ).start()
    qt = QApplication(sys.argv)
    window = Window()
    window.show()
    sys.exit(qt.exec())


if __name__ == "__main__":
    main()
