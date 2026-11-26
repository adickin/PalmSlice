"""Original models for App Store screenshots: a twisted vase (STL) and a
four-colour rocket (PrusaSlicer-style 3MF, one volume per colour)."""
import math, struct, sys, os, zipfile

out = sys.argv[1]


def write_stl(path, tris):
    with open(path, "wb") as f:
        f.write(b"\0" * 80 + struct.pack("<I", len(tris)))
        for a, b, c in tris:
            u = [b[i] - a[i] for i in range(3)]; v = [c[i] - a[i] for i in range(3)]
            n = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0])
            f.write(struct.pack("<12fH", *n, *a, *b, *c, 0))


def loft(rings, cap_bottom=True, cap_top=True):
    """Triangles of a closed solid through rings (lists of points, same count, CCW from above)."""
    tris = []
    n = len(rings[0])
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            tris += [(r0[i], r0[j], r1[j]), (r0[i], r1[j], r1[i])]
    def cap(ring, up):
        cz = sum(p[2] for p in ring) / n
        cx = sum(p[0] for p in ring) / n; cy = sum(p[1] for p in ring) / n
        c = (cx, cy, cz)
        for i in range(n):
            j = (i + 1) % n
            tris.append((c, ring[i], ring[j]) if up else (c, ring[j], ring[i]))
    if cap_bottom: cap(rings[0], False)
    if cap_top: cap(rings[-1], True)
    return tris


def vase():
    rings = []
    steps, seg = 90, 144
    for k in range(steps + 1):
        z = 90.0 * k / steps
        t = z / 90.0
        base = 26 + 12 * math.sin(math.pi * t * 1.1) - 6 * t
        twist = math.radians(110) * t
        ring = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            r = base * (1 + 0.13 * math.cos(6 * (a - twist)))
            ring.append((r * math.cos(a), r * math.sin(a), z))
        rings.append(ring)
    return loft(rings)


def cylinder(r_of_z, z0, z1, steps=24, seg=64, cx=0.0, cy=0.0):
    rings = []
    for k in range(steps + 1):
        z = z0 + (z1 - z0) * k / steps
        r = max(r_of_z(z), 0.05)
        rings.append([(cx + r * math.cos(2*math.pi*i/seg), cy + r * math.sin(2*math.pi*i/seg), z) for i in range(seg)])
    return loft(rings)


def prism(outline, z0, z1):
    """A vertical prism over a CCW outline."""
    return loft([[(x, y, z0) for x, y in outline], [(x, y, z1) for x, y in outline]])


def rocket():
    body = cylinder(lambda z: 13, 6, 62, steps=4)
    nose = cylinder(lambda z: 13 * math.sqrt(max(0.0, 1 - ((z - 62) / 28) ** 2)), 62, 90, steps=28)
    band = cylinder(lambda z: 13.6, 0, 6, steps=1)
    fins = []
    for k in range(3):
        a = 2 * math.pi * k / 3
        c, s = math.cos(a), math.sin(a)
        # In the fin's frame: x outward, y thickness; swept back toward the base.
        shape = [(10, -1.4), (27, -1.4), (27, 1.4), (10, 1.4)]
        base = [(x * c - y * s, x * s + y * c) for x, y in shape]
        rings = []
        for z, reach in ((0, 27), (8, 27), (30, 12)):
            sh = [(10, -1.4), (reach, -1.4), (reach, 1.4), (10, 1.4)]
            rings.append([(x * c - y * s, x * s + y * c, z) for x, y in sh])
        fins += loft(rings)
    window = []
    for z in (36,):
        # A porthole: a short cylinder sticking out of the body along +X.
        seg = 40
        r = 5
        front = [(13.8, r * math.cos(2*math.pi*i/seg), z + r * math.sin(2*math.pi*i/seg)) for i in range(seg)]
        back = [(9.0, p[1], p[2]) for p in front]
        window += loft_x(back, front)
    return [("body", body, 4), ("nose", nose, 2), ("fins", fins, 2), ("band", band, 2), ("window", window, 3)]


def loft_x(back, front):
    tris = []
    n = len(back)
    for i in range(n):
        j = (i + 1) % n
        tris += [(back[i], back[j], front[j]), (back[i], front[j], front[i])]
    cb = (back[0][0], 0, sum(p[2] for p in back) / n)
    cf = (front[0][0], 0, cb[2])
    for i in range(n):
        j = (i + 1) % n
        tris.append((cb, back[j], back[i]))
        tris.append((cf, front[i], front[j]))
    return tris


def write_3mf(path, volumes, tools):
    verts, idx, ranges = [], {}, []
    tri_xml = []
    for name, tris, _ in volumes:
        first = len(tri_xml)
        for t in tris:
            ids = []
            for p in t:
                key = tuple(round(v, 4) for v in p)
                if key not in idx:
                    idx[key] = len(verts); verts.append(key)
                ids.append(idx[key])
            tri_xml.append('<triangle v1="%d" v2="%d" v3="%d"/>' % tuple(ids))
        ranges.append((first, len(tri_xml) - 1))
    vx = "".join('<vertex x="%g" y="%g" z="%g"/>' % v for v in verts)
    model = f"""<?xml version="1.0" encoding="UTF-8"?>
<model unit="millimeter" xml:lang="en-US" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02" xmlns:slic3rpe="http://schemas.slic3r.org/3mf/2017/06">
 <metadata name="slic3rpe:Version3mf">1</metadata>
 <metadata name="Application">PrusaSlicer-2.9.6</metadata>
 <resources><object id="1" type="model"><mesh><vertices>{vx}</vertices><triangles>{"".join(tri_xml)}</triangles></mesh></object></resources>
 <build><item objectid="1" transform="1 0 0 0 1 0 0 0 1 0 0 0" printable="1"/></build>
</model>
"""
    cfg = [' <object id="1" instances_count="1">', '  <metadata type="object" key="name" value="Rocket"/>']
    for (name, _, tool), (a, b) in zip(volumes, ranges):
        cfg += [f'  <volume firstid="{a}" lastid="{b}">',
                f'   <metadata type="volume" key="name" value="{name}"/>',
                '   <metadata type="volume" key="volume_type" value="ModelPart"/>',
                '   <metadata type="volume" key="matrix" value="1 0 0 0 0 1 0 0 0 0 1 0 0 0 0 1"/>',
                f'   <metadata type="volume" key="extruder" value="{tool}"/>',
                '   <mesh edges_fixed="0" degenerate_facets="0" facets_removed="0" facets_reversed="0" backwards_edges="0"/>',
                '  </volume>']
    cfg.append(' </object>')
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("[Content_Types].xml", '<?xml version="1.0" encoding="UTF-8"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/></Types>\n')
        z.writestr("_rels/.rels", '<?xml version="1.0" encoding="UTF-8"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Target="/3D/3dmodel.model" Id="rel-1" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/></Relationships>\n')
        z.writestr("3D/3dmodel.model", model)
        z.writestr("Metadata/Slic3r_PE_model.config", '<?xml version="1.0" encoding="UTF-8"?>\n<config>\n' + "\n".join(cfg) + "\n</config>\n")


os.makedirs(out, exist_ok=True)
write_stl(os.path.join(out, "Twist Vase.stl"), vase())
write_3mf(os.path.join(out, "Rocket.3mf"), rocket(), 4)
r = rocket()
write_stl(os.path.join(out, "Rocket.stl"), [t for _, tris, _ in r for t in tris])
print("ok")
