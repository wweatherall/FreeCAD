import sys
from ._stub import make, QCoreApplication, QT_TRANSLATE_NOOP

QtCore = make("PySide.QtCore", {"QCoreApplication": QCoreApplication, "QT_TRANSLATE_NOOP": QT_TRANSLATE_NOOP,
                                "qVersion": lambda: "6.11.1", "__version__": "6.11.1"})
QtGui = make("PySide.QtGui", {})
QtWidgets = make("PySide.QtWidgets", {"QApplication": QCoreApplication})
QtSvg = make("PySide.QtSvg", {})
for _m in (QtCore, QtGui, QtWidgets, QtSvg):
    sys.modules[_m.__name__] = _m
