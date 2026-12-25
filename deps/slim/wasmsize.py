#!/usr/bin/env python3
"""Attribute a wasm module's code bytes to libraries by function name (needs a name section)."""
import sys, re, collections
data = open(sys.argv[1], 'rb').read()
def leb(i):
    r = s = 0
    while True:
        b = data[i]; i += 1; r |= (b & 0x7f) << s; s += 7
        if b < 0x80: return r, i
i = 8; nimports = 0; bodies = []; names = {}; secs = {}
while i < len(data):
    sid = data[i]; i += 1; size, i = leb(i); end = i + size
    if sid == 2:
        n, j = leb(i)
        for _ in range(n):
            l, j = leb(j); j += l; l, j = leb(j); j += l; kind = data[j]; j += 1
            if kind == 0: _, j = leb(j); nimports += 1
            elif kind == 1: j += 1; f, j = leb(j); _, j = leb(j); j = j if not f & 1 else leb(j)[1]
            elif kind == 2: f, j = leb(j); _, j = leb(j); j = j if not f & 1 else leb(j)[1]
            elif kind == 3: j += 2
            elif kind == 4: j += 1; _, j = leb(j)
    elif sid == 10:
        n, j = leb(i)
        for _ in range(n):
            l, j = leb(j); bodies.append(l); j += l
    elif sid == 0:
        l, j = leb(i); nm = data[j:j+l].decode(); j += l
        if nm == 'name':
            while j < end:
                sub = data[j]; j += 1; ss, j = leb(j); se = j + ss
                if sub == 1:
                    n, k = leb(j)
                    for _ in range(n):
                        idx, k = leb(k); l2, k = leb(k); names[idx] = data[k:k+l2].decode('utf-8', 'replace'); k += l2
                j = se
    secs[sid] = secs.get(sid, 0) + size
    i = end
rules = [
 ('OCCT', r'^(Standard|NCollection|TCollection|TColStd|gp|Geom|Geom2d|BRep|TopoDS|TopExp|TopTools|TopLoc|BOP|IntTools|IntPatch|IntCurve|IntSurf|IntAna|IntRes2d|IntWalk|IntPolyh|Int|Approx|AppDef|AppParCurves|AppBlend|ChFi|ChFiDS|ChFi3d|ChFiKPart|Blend|BlendFunc|ShapeFix|ShapeUpgrade|ShapeAnalysis|ShapeBuild|ShapeExtend|ShapeCustom|ShapeConstruct|ShapeProcess|BSpl|PLib|math|Extrema|GeomAPI|GeomAdaptor|Geom2dAdaptor|Adaptor|GCPnts|GccAna|GccEnt|Geom2dGcc|GeomFill|GeomLib|GeomInt|GeomConvert|Geom2dConvert|Convert|Law|TopOpeBRep|TopOpeBRepBuild|TopOpeBRepDS|TopOpeBRepTool|LocOpe|BRepFeat|BRepOffset|BRepFill|BRepAlgo|BRepAlgoAPI|BRepPrim|BRepMesh|Poly|HLR|Contap|Hatch|Message|OSD|Resource|Units|UnitsAPI|Bnd|BVH|CPnts|CSLib|ElCLib|ElSLib|Precision|Quantity|TDF|TDocStd|TDataStd|TNaming|XCAF|XSControl|Interface|IFSelect|Transfer|Step|RWStep|StepTo|TopoDSToStep|GeomToStep|StepData|StepGeom|StepShape|StepRepr|StepBasic|StepVisual|StepAP|STEP|IGES|RWGltf|RWMesh|RWStl|StlAPI|Font|Graphic3d|Aspect|Prs3d|V3d|AIS|Select3D|SelectMgr|StdPrs|DE|BinMDF|BinObjMgt|PCDM|CDF|CDM|LDOM|XmlObjMgt|Sweep|NLPlate|Plate|GeomPlate|FairCurve|LProp|GProp|BRepGProp|BRepLProp|BRepTools|BRepLib|BRepBuilderAPI|BRepCheck|BRepClass|BRepClass3d|BRepTopAdaptor|BRepAdaptor|BRepExtrema|BRepIntCurveSurface|BRepApprox|BRepBlend|BRepSweep|BRepProj|BRepOffsetAPI|BRepPrimAPI|BRepFilletAPI|BiTgte|Draft_|MAT|MAT2d|Bisector|FilletSurf|TPrsStd|TFunction|TObj|NCollection|FSD|Storage|Image|Media|Wasm|VrmlData|Vrml|Hermit|IntImp|IntImpParGen|GeomEvaluator|Geom2dEvaluator|GeomProjLib|ProjLib|Proj|TColgp|TColGeom|GeomPlate|Expr|ExprIntrp|Cdf|TPrs|StdFail|Bnd|BndLib)'),
 ('Python', r'^(_?Py|_Py|PyInit|_PyEval|parser_|_PyPegen|_PyUnicode|_PyObject|_PyLong|_PyDict|_PyErr|bytes_|unicode_|list_|dict_|set_|long_|float_|tuple_|type_|object_|frame_|func_|code_|builtin_|os_|sys_|_io|_sre|sre_|mpd_|_mpd|Hacl|python_hashlib|XML_|_elementtree|elementtree|ctypes|ffi_|_ctypes|_codecs|hz_|_multibytecodec|cjk|pickle|_pickle|array_|deque_|_json|zoneinfo|_datetime|datetime|time_|math_|cmath_|bz2|zlib_|binascii_|_struct|_asyncio|unicodedata|_socket|sock_|select_|mmap|fcntl|termios|posix|faulthandler|_tracemalloc|_lsprof|_statistics|_random|_heapq|_bisect|_csv|_queue|_decimal|PyDec|dec_|_remote_debugging|xxsubtype|_typing|_symtable|_ast|ast_|_tokenize|_string|_contextvars|_collections|_functools|_operator|_weakref|_abc|_opcode|_stat|_imp|_types|itertools|gc_|_thread|_signal|_locale|errno|atexit|_suggestions|_sysconfig|_zoneinfo)'),
 ('Qt', r'^(Q[A-Z]|q[A-Z_]|qt_|qHash|qstrcmp|pcre2|_pcre2|QtPrivate|QtMetaContainer|QtGlobalStatic)'),
 ('ICU', r'^(icu_77|u_|ucol|ubrk|uloc|ucnv|unum|udat|ures|uprv|utext|uset|ustr|uenum|utrans|ucal|ucurr|ucase|uchar|unorm|uhash|ulist|uscript|ubidi|utf8_|utrie|uidna|usprep|ubiditransform|udata|umtx|ucln|ucptrie|umutablecptrie|uiter|ustrcase|uregex|uplrules)'),
 ('Xerces', r'^xercesc'),
 ('Boost', r'^boost'),
 ('fmt', r'^fmt'),
 ('yaml', r'^YAML'),
 ('FreeType/HarfBuzz', r'^(FT_|ft_|tt_|TT_|cff_|CFF_|t1_|T1_|ps_|PS_|af_|pfr_|psh_|sfnt|gray_|hb_|OT::|AAT::|CFF::|graph::|_hb|hb::)'),
 ('Sketcher/planegcs', r'^(Sketcher|GCS|SketcherGui)'),
 ('PartDesign', r'^PartDesign'),
 ('Part', r'^(Part|Attacher|ModelRefine|TopoShape|Data::|FCBRep)'),
 ('Materials', r'^Materials'),
 ('FreeCAD App/Base', r'^(App|Base|Data|Py::|Py\b|ExpressionParser|DraftUtils|PyCXX|Spreadsheet|fastsignals|is::|Clipper2)'),
 ('Eigen', r'^Eigen'),
 ('libc/libc++/runtime', r'^(std::|__|_ZN|operator|emscripten|em_|dlmalloc|malloc|free|mem|str|printf|vfprintf|fmt_|f[a-z]+$|_[a-z]|[a-z]{1,12}$|wcs|mbs|pthread|sbrk|getenv|abort|stack|legalstub|dynCall|invoke)'),
]
rx = [(k, re.compile(r)) for k, r in rules]
tot = collections.Counter(); unk = collections.Counter()
for k, size in enumerate(bodies):
    nm = names.get(nimports + k, '?')
    base = re.sub(r'^(void |bool |int |unsigned |char |double |float |long |short |auto |const )+', '', nm)
    base = re.sub(r'^\(anonymous namespace\)::', '', base)
    for key, r in rx:
        if r.search(base): tot[key] += size; break
    else:
        tot['other'] += size; unk[base.split('(')[0][:60]] += size
code = sum(bodies)
print(f"code {code/1e6:.1f} MB in {len(bodies)} functions; data section {secs.get(11,0)/1e6:.1f} MB; total file {len(data)/1e6:.1f} MB")
for k, v in tot.most_common(): print(f"  {k:22s} {v/1e6:6.1f} MB  {100*v/code:5.1f}%")
if '-v' in sys.argv:
    for k, v in unk.most_common(40): print('   ?', k, v)
