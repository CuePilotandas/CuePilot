import sys,threading,webbrowser
from PySide6.QtWidgets import QApplication,QWidget,QVBoxLayout,QLabel,QPushButton,QHBoxLayout
from PySide6.QtCore import QTimer
import uvicorn,psutil
from .api import app
from .config import HOST,PORT
class Window(QWidget):
    def __init__(self):
        super().__init__();self.setWindowTitle("CuePilot");self.resize(520,300)
        layout=QVBoxLayout(self);title=QLabel("CuePilot");title.setStyleSheet("font-size:30px;font-weight:700;color:#c9a7ff")
        self.info=QLabel("Starting local agent…");layout.addWidget(title);layout.addWidget(self.info)
        row=QHBoxLayout();open_btn=QPushButton("Open web dashboard");open_btn.clicked.connect(lambda:webbrowser.open(f"http://127.0.0.1:{PORT}/"));row.addWidget(open_btn)
        docs_btn=QPushButton("API documentation");docs_btn.clicked.connect(lambda:webbrowser.open(f"http://127.0.0.1:{PORT}/docs"));row.addWidget(docs_btn);layout.addLayout(row)
        self.setStyleSheet("QWidget{background:#151020;color:#eee;font-size:14px} QPushButton{background:#7040a0;padding:10px;border-radius:8px}")
        self.timer=QTimer(self);self.timer.timeout.connect(self.refresh);self.timer.start(1500)
    def refresh(self):
        m=psutil.virtual_memory();self.info.setText(f"Agent: online\nAPI: http://{HOST}:{PORT}\nCPU: {psutil.cpu_percent()}%    RAM: {m.percent}% ({(m.total-m.available)/1024**3:.1f} GB used)\nRemote access: disabled")
def main():
    threading.Thread(target=lambda:uvicorn.run(app,host=HOST,port=PORT,log_level="warning"),daemon=True).start()
    qt=QApplication(sys.argv);w=Window();w.show();sys.exit(qt.exec())
if __name__=="__main__":main()
