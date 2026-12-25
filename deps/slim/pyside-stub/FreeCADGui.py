"""Stand-in for FreeCADGui in the slim headless wasm build. Some FreeCAD Python files (Sketcher's ProfileLib)
import it at the top even when no GUI runs; FreeCAD.GuiUp stays False, so nothing here is ever really used."""
from PySide._stub import _Inert


def __getattr__(name):
    return _Inert()
