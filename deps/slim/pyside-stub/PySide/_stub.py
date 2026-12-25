"""Stand-in for PySide in the slim headless wasm build, which has no Qt bindings.

Draft imports PySide.QtCore/QtGui/QtWidgets at module level even when no GUI runs. Translation calls return the
text unchanged; anything else is an inert placeholder, so code that only touches Qt in GUI paths still imports."""
import types


class _Inert:
    def __init__(self, *a, **k): pass
    def __call__(self, *a, **k): return _Inert()
    def __getattr__(self, name): return _Inert()
    def __bool__(self): return False
    def __iter__(self): return iter(())
    def __getitem__(self, key): return [] if isinstance(key, slice) else _Inert()
    def __len__(self): return 0
    def __str__(self): return ""
    def __or__(self, other): return self
    __ror__ = __and__ = __rand__ = __or__
    def __int__(self): return 0
    def __eq__(self, other): return isinstance(other, _Inert)
    def __hash__(self): return 0


class QCoreApplication(_Inert):
    UnicodeUTF8 = None

    @staticmethod
    def translate(context, text, *a, **k):
        return text

    @staticmethod
    def instance():
        return None


def QT_TRANSLATE_NOOP(context, text):
    return text


def make(name, extra):
    m = types.ModuleType(name)
    m.__dict__.update(extra)
    m.__getattr__ = lambda attr: _Inert()
    return m
