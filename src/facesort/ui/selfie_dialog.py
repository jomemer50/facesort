from __future__ import annotations

import time
from pathlib import Path

import cv2
from PySide6.QtCore import Qt, QTimer
from PySide6.QtGui import QImage, QPixmap
from PySide6.QtWidgets import (
    QDialog,
    QHBoxLayout,
    QLabel,
    QMessageBox,
    QPushButton,
    QVBoxLayout,
)


class SelfieDialog(QDialog):
    """Capture a reference selfie from the local webcam.

    Shows a live preview (cv2.VideoCapture 0). User can capture, retake,
    and confirm. On accept, the captured frame is saved to a temp file and
    available via ``captured_path``.
    """

    def __init__(self, person_name: str, parent=None) -> None:
        super().__init__(parent)
        self.setWindowTitle(f"Take selfie - {person_name}")
        self.resize(640, 520)
        self._person_name = person_name
        self._cap: cv2.VideoCapture | None = None
        self._timer: QTimer | None = None
        self._latest_frame = None  # np.ndarray BGR
        self._captured_frame = None
        self.captured_path: Path | None = None
        self._save_dir = Path.home() / ".facesort" / "selfies"
        self._save_dir.mkdir(parents=True, exist_ok=True)

        root = QVBoxLayout(self)

        self.info = QLabel(f"Take a selfie for '{person_name}'. Center your face and click Capture.")
        self.info.setWordWrap(True)
        root.addWidget(self.info)

        self.preview = QLabel()
        self.preview.setFixedSize(640, 480)
        self.preview.setAlignment(Qt.AlignCenter)
        self.preview.setStyleSheet("background:#111; border:1px solid #444; color:#aaa;")
        self.preview.setText("Starting camera...")
        root.addWidget(self.preview, alignment=Qt.AlignCenter)

        btn_row = QHBoxLayout()
        self.capture_btn = QPushButton("Capture")
        self.retake_btn = QPushButton("Retake")
        self.retake_btn.setEnabled(False)
        self.ok_btn = QPushButton("Use this photo")
        self.ok_btn.setEnabled(False)
        cancel_btn = QPushButton("Cancel")
        btn_row.addWidget(self.capture_btn)
        btn_row.addWidget(self.retake_btn)
        btn_row.addStretch(1)
        btn_row.addWidget(cancel_btn)
        btn_row.addWidget(self.ok_btn)
        root.addLayout(btn_row)

        self.capture_btn.clicked.connect(self._capture)
        self.retake_btn.clicked.connect(self._retake)
        self.ok_btn.clicked.connect(self._confirm)
        cancel_btn.clicked.connect(self.reject)

        self._open_camera()

    # --- camera ----------------------------------------------------------
    def _open_camera(self) -> None:
        self._cap = cv2.VideoCapture(0, cv2.CAP_DSHOW if hasattr(cv2, "CAP_DSHOW") else 0)
        if not self._cap.isOpened():
            # try without backend flag
            self._cap = cv2.VideoCapture(0)
        if not self._cap or not self._cap.isOpened():
            self.preview.setText("No camera found.\nCheck that a webcam is connected and not in use.")
            self.capture_btn.setEnabled(False)
            return

        self._timer = QTimer(self)
        self._timer.timeout.connect(self._update_frame)
        self._timer.start(33)  # ~30 fps

    def _update_frame(self) -> None:
        if self._captured_frame is not None:
            return  # frozen on captured
        if self._cap is None:
            return
        ok, frame = self._cap.read()
        if not ok or frame is None:
            return
        self._latest_frame = frame
        self._show_frame(frame)

    def _show_frame(self, frame) -> None:
        rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        h, w, ch = rgb.shape
        qimg = QImage(rgb.data, w, h, w * ch, QImage.Format_RGB888)
        pix = QPixmap.fromImage(qimg).scaled(
            self.preview.width(), self.preview.height(), Qt.KeepAspectRatio, Qt.SmoothTransformation
        )
        self.preview.setPixmap(pix)

    def _capture(self) -> None:
        if self._latest_frame is None:
            QMessageBox.warning(self, "Capture", "No frame available yet.")
            return
        self._captured_frame = self._latest_frame.copy()
        self._show_frame(self._captured_frame)
        self.capture_btn.setEnabled(False)
        self.retake_btn.setEnabled(True)
        self.ok_btn.setEnabled(True)
        self.info.setText("Captured. Click 'Use this photo' to save or 'Retake' to try again.")

    def _retake(self) -> None:
        self._captured_frame = None
        self.capture_btn.setEnabled(True)
        self.retake_btn.setEnabled(False)
        self.ok_btn.setEnabled(False)
        self.info.setText(f"Take a selfie for '{self._person_name}'. Center your face and click Capture.")

    def _confirm(self) -> None:
        if self._captured_frame is None:
            return
        # validate face detectable? Let caller decide, we just save. Warn if no face?
        # Quick check: try to ensure at least one face via simple guard (if engine available, caller validates)
        ts = int(time.time())
        safe = "".join(c if c.isalnum() else "_" for c in self._person_name)[:32]
        path = self._save_dir / f"{safe}_{ts}.jpg"
        cv2.imwrite(str(path), self._captured_frame)
        self.captured_path = path
        self.accept()

    def closeEvent(self, event) -> None:
        self._release()
        super().closeEvent(event)

    def reject(self) -> None:
        self._release()
        super().reject()

    def accept(self) -> None:
        self._release()
        super().accept()

    def _release(self) -> None:
        if self._timer is not None:
            self._timer.stop()
            self._timer = None
        if self._cap is not None:
            try:
                self._cap.release()
            except Exception:
                pass
            self._cap = None
