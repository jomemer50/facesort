from __future__ import annotations

from pathlib import Path

from PySide6.QtWidgets import (
    QFileDialog,
    QGroupBox,
    QHBoxLayout,
    QLabel,
    QInputDialog,
    QPushButton,
    QListWidget,
    QVBoxLayout,
    QWidget,
)


class ReferenceManager(QWidget):
    """Manage named reference persons and their sample face images."""

    def __init__(self, parent=None) -> None:
        super().__init__(parent)
        self.session = None
        self.references: dict[str, list[str]] = {}  # name -> reference image paths
        layout = QVBoxLayout(self)

        box = QGroupBox("Reference people (optional)")
        v = QVBoxLayout(box)
        self.list = QListWidget()
        self.list.setToolTip("People with reference images")
        v.addWidget(self.list)

        row = QHBoxLayout()
        self.add_person_btn = QPushButton("Add person")
        self.remove_person_btn = QPushButton("Remove person")
        self.remove_person_btn.setEnabled(False)
        row.addWidget(self.add_person_btn)
        row.addWidget(self.remove_person_btn)
        v.addLayout(row)

        row2 = QHBoxLayout()
        self.add_ref_btn = QPushButton("Add reference images")
        self.add_ref_btn.setEnabled(False)
        self.selfie_btn = QPushButton("Take selfie")
        self.selfie_btn.setEnabled(False)
        self.selfie_btn.setToolTip("Capture a reference photo from your webcam")
        row2.addWidget(self.add_ref_btn)
        row2.addWidget(self.selfie_btn)
        v.addLayout(row2)

        # Reference files for selected person
        self.ref_label = QLabel("Select a person to view references")
        v.addWidget(self.ref_label)
        self.ref_list = QListWidget()
        self.ref_list.setToolTip("Reference images for selected person")
        v.addWidget(self.ref_list)

        row3 = QHBoxLayout()
        self.remove_ref_btn = QPushButton("Remove selected reference")
        self.remove_ref_btn.setEnabled(False)
        self.clear_refs_btn = QPushButton("Clear all references")
        self.clear_refs_btn.setEnabled(False)
        row3.addWidget(self.remove_ref_btn)
        row3.addWidget(self.clear_refs_btn)
        v.addLayout(row3)
        layout.addWidget(box)

        self.add_person_btn.clicked.connect(self._add_person)
        self.remove_person_btn.clicked.connect(self._remove_person)
        self.add_ref_btn.clicked.connect(self._add_reference)
        self.selfie_btn.clicked.connect(self._take_selfie)
        self.remove_ref_btn.clicked.connect(self._remove_reference)
        self.clear_refs_btn.clicked.connect(self._clear_references)
        self.list.currentItemChanged.connect(self._on_person_changed)
        self.ref_list.itemSelectionChanged.connect(self._update_ref_buttons)

    def set_session(self, session) -> None:
        self.session = session

    def _update_ref_btn(self) -> None:
        enabled = self.list.currentItem() is not None
        self.add_ref_btn.setEnabled(enabled)
        self.selfie_btn.setEnabled(enabled)
        self.remove_person_btn.setEnabled(enabled)
        has_refs = False
        if enabled:
            name = self.list.currentItem().text()
            has_refs = bool(self.references.get(name))
        self.clear_refs_btn.setEnabled(has_refs)

    def _update_ref_buttons(self) -> None:
        has_sel = len(self.ref_list.selectedItems()) > 0
        self.remove_ref_btn.setEnabled(has_sel)

    def _on_person_changed(self, cur, prev) -> None:
        self._update_ref_btn()
        self._refresh_ref_list()

    def _refresh_ref_list(self) -> None:
        self.ref_list.clear()
        item = self.list.currentItem()
        if item is None:
            self.ref_label.setText("Select a person to view references")
            self.clear_refs_btn.setEnabled(False)
            return
        name = item.text()
        paths = self.references.get(name, [])
        self.ref_label.setText(f"References for '{name}' ({len(paths)})")
        for p in paths:
            from PySide6.QtWidgets import QListWidgetItem as _QI
            from PySide6.QtCore import Qt as _Qt

            _item = _QI(Path(p).name)
            _item.setToolTip(p)
            _item.setData(_Qt.UserRole, p)
            self.ref_list.addItem(_item)
        self.clear_refs_btn.setEnabled(bool(paths))
        self.remove_ref_btn.setEnabled(False)

    def _add_person(self) -> None:
        name, ok = QInputDialog.getText(self, "New person", "Name:")
        if ok and name.strip():
            name = name.strip()
            self.references.setdefault(name, [])
            if self.session is not None:
                self.session.add_person(name)
            self.list.addItem(name)

    def _add_reference(self) -> None:
        item = self.list.currentItem()
        if item is None:
            return
        name = item.text()
        files, _ = QFileDialog.getOpenFileNames(
            self, f"Reference images for {name}", "",
            "Images (*.jpg *.jpeg *.png *.webp *.bmp)",
        )
        for f in files:
            self.references.setdefault(name, []).append(f)
            if self.session is not None:
                self.session.add_reference_image(name, f)
        self._refresh_ref_list()
        self._update_ref_btn()

    def _take_selfie(self) -> None:
        from .selfie_dialog import SelfieDialog
        from PySide6.QtWidgets import QMessageBox

        item = self.list.currentItem()
        if item is None:
            return
        name = item.text()
        dlg = SelfieDialog(name, self)
        if dlg.exec() and dlg.captured_path:
            f = str(dlg.captured_path)
            self.references.setdefault(name, []).append(f)
            if self.session is not None:
                n = self.session.add_reference_image(name, f)
                if n == 0:
                    QMessageBox.warning(
                        self, "No face detected",
                        "No face was detected in the selfie. Try again with better lighting and centered face."
                    )
            self._refresh_ref_list()
            self._update_ref_btn()

    def _remove_person(self) -> None:
        from PySide6.QtWidgets import QMessageBox

        item = self.list.currentItem()
        if item is None:
            return
        name = item.text()
        if QMessageBox.question(
            self, "Remove person", f"Remove '{name}' and all its references?",
            QMessageBox.Yes | QMessageBox.No, QMessageBox.No
        ) != QMessageBox.Yes:
            return
        self.references.pop(name, None)
        if self.session is not None:
            self.session.remove_person(name)
        row = self.list.row(item)
        self.list.takeItem(row)
        # _on_person_changed will refresh

    def _remove_reference(self) -> None:
        item = self.list.currentItem()
        if item is None:
            return
        name = item.text()
        sel = self.ref_list.selectedItems()
        if not sel:
            return
        from PySide6.QtCore import Qt as _Qt

        for li in sel:
            path = li.data(_Qt.UserRole)
            if path in self.references.get(name, []):
                self.references[name].remove(path)
        if self.session is not None:
            # rebuild embeddings for this person from remaining files
            self.session.clear_references(name)
            for p in self.references.get(name, []):
                self.session.add_reference_image(name, p)
        self._refresh_ref_list()
        self._update_ref_btn()

    def _clear_references(self) -> None:
        from PySide6.QtWidgets import QMessageBox

        item = self.list.currentItem()
        if item is None:
            return
        name = item.text()
        paths = self.references.get(name, [])
        if not paths:
            return
        if QMessageBox.question(
            self, "Clear references", f"Remove all {len(paths)} reference(s) for '{name}'?",
            QMessageBox.Yes | QMessageBox.No, QMessageBox.No
        ) != QMessageBox.Yes:
            return
        self.references[name] = []
        if self.session is not None:
            self.session.clear_references(name)
        self._refresh_ref_list()
        self._update_ref_btn()

    def apply_to_session(self, session) -> None:
        """Replay stored reference images into a (re)created session."""
        session.matcher.persons.clear()
        for name, paths in self.references.items():
            session.add_person(name)
            for f in paths:
                session.add_reference_image(name, f)
