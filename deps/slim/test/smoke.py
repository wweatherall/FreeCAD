import sys, time
t=time.time()
import FreeCAD as App, Part, Sketcher, PartDesign
print("FreeCAD", App.Version()[:3], "python", sys.version.split()[0])
doc = App.newDocument("t")
b = doc.addObject("Part::Box", "Box"); b.Length = 600; b.Width = 300; b.Height = 18
c = doc.addObject("Part::Cylinder", "Hole"); c.Radius = 4; c.Height = 40; c.Placement.Base = App.Vector(50, 50, -10)
cut = doc.addObject("Part::Cut", "Cut"); cut.Base = b; cut.Tool = c
body = doc.addObject("PartDesign::Body", "Body")
sk = body.newObject("Sketcher::SketchObject", "Sk")
sk.addGeometry(Part.LineSegment(App.Vector(0,0,0), App.Vector(100,0,0)))
sk.addGeometry(Part.LineSegment(App.Vector(100,0,0), App.Vector(100,50,0)))
sk.addGeometry(Part.LineSegment(App.Vector(100,50,0), App.Vector(0,50,0)))
sk.addGeometry(Part.LineSegment(App.Vector(0,50,0), App.Vector(0,0,0)))
pad = body.newObject("PartDesign::Pad", "Pad"); pad.Profile = sk; pad.Length = 20
f = body.newObject("PartDesign::Fillet", "Fillet"); f.Base = (pad, ["Edge1"]); f.Radius = 3
doc.recompute()
print("cut volume", round(cut.Shape.Volume, 1), "pad+fillet volume", round(f.Shape.Volume, 1), "valid", f.Shape.isValid())
verts, tris = cut.Shape.tessellate(0.1)
print("tessellate", len(verts), "verts", len(tris), "tris")
import Draft
arr = Draft.make_ortho_array(b, v_x=App.Vector(700,0,0), v_y=App.Vector(0,400,0), v_z=App.Vector(0,0,30), n_x=3, n_y=2, n_z=1, use_link=True)
pol = Draft.make_polar_array(c, number=6, angle=360)
doc.recompute()
print("draft arrays", arr.Count, pol.NumberPolar, "array bbox", arr.Shape.BoundBox.XLength)
import Materials
print("materials ok", type(Materials.MaterialManager()).__name__)
doc.saveAs("/tmp/t.FCStd"); App.closeDocument("t"); d2 = App.openDocument("/tmp/t.FCStd"); d2.recompute()
print("reopened objects", len(d2.Objects), "in", round(time.time()-t, 2), "s")
