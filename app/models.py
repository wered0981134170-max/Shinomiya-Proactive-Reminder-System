"""一個會「比對差異」的 ListModel。

每次重新整理只對新增 / 刪除 / 移動 / 內容變更的列發出對應訊號，
所以 QML ListView 的 add / remove / displaced 動畫能正常播放，
而不是整份清單閃一下重畫。
"""
from __future__ import annotations

from PySide6.QtCore import (Property, QAbstractListModel, QByteArray, QModelIndex, Qt,
                            Signal)


class DiffListModel(QAbstractListModel):
    countChanged = Signal()

    def __init__(self, roles: list[str], parent=None):
        super().__init__(parent)
        self._names = roles
        self._roles = {Qt.UserRole + 1 + i: QByteArray(n.encode()) for i, n in enumerate(roles)}
        self._rows: list[dict] = []

    # ---- Qt 介面 ----
    def rowCount(self, parent=QModelIndex()):  # noqa: N802
        return 0 if parent.isValid() else len(self._rows)

    def data(self, index, role=Qt.DisplayRole):
        if not index.isValid() or role not in self._roles:
            return None
        return self._rows[index.row()].get(self._names[role - Qt.UserRole - 1])

    def roleNames(self):  # noqa: N802
        return self._roles

    def _count(self) -> int:
        return len(self._rows)

    count = Property(int, _count, notify=countChanged)

    def rows(self) -> list[dict]:
        return list(self._rows)

    # ---- 比對差異 ----
    def set_rows(self, rows: list[dict]) -> None:
        before = len(self._rows)
        new_ids = [r["id"] for r in rows]
        keep = set(new_ids)

        for i in range(len(self._rows) - 1, -1, -1):          # 1. 刪掉不見的
            if self._rows[i]["id"] not in keep:
                self.beginRemoveRows(QModelIndex(), i, i)
                del self._rows[i]
                self.endRemoveRows()

        for i, row in enumerate(rows):                         # 2. 依新順序插入 / 移動 / 更新
            cur_ids = [r["id"] for r in self._rows]
            if i < len(cur_ids) and cur_ids[i] == row["id"]:
                if self._rows[i] != row:
                    self._rows[i] = row
                    idx = self.index(i)
                    self.dataChanged.emit(idx, idx)
                continue
            if row["id"] in cur_ids:
                j = cur_ids.index(row["id"])                   # j > i
                self.beginMoveRows(QModelIndex(), j, j, QModelIndex(), i)
                self._rows.insert(i, self._rows.pop(j))
                self.endMoveRows()
                if self._rows[i] != row:
                    self._rows[i] = row
                    idx = self.index(i)
                    self.dataChanged.emit(idx, idx)
            else:
                self.beginInsertRows(QModelIndex(), i, i)
                self._rows.insert(i, row)
                self.endInsertRows()

        if len(self._rows) != before:
            self.countChanged.emit()