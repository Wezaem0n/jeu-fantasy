"""Modélise ce qui manque aux planches pour la carte du monde : remparts, château, montagnes
et repaires, habillés avec les matières peintes des planches d'Alexandre et cernés d'encre.
Écrit <art>/carte/<nom>.png (900 x 900, fond transparent), que preparer_images_carte.py lit.
Demande Python 3.13, Pillow et bpy (« pip install bpy », Blender sans fenêtre). Un modèle par
appel, environ 10 secondes :
    for m in ville_ar ville_av cap_ar cap_av tour chateau mont1 mont2 pic grotte mine tertre; do
        python3 jeu/outils/modeles_carte.py /mnt/project-files/art $m; done
"_ar" et "_av" : la moitié arrière et la moitié avant d'une enceinte, les maisons vont entre.
"""

import math, random, sys, tempfile
import bpy
from mathutils import noise, Vector
from PIL import Image

ART, quoi = sys.argv[1], sys.argv[2]
T = tempfile.mkdtemp() + "/"


def matieres():
    """Découpe les matières dans les planches ; l'ardoise du toit de la chapelle est redressée."""
    sols = Image.open(ART + "/planches/j1-terrains.png").convert("RGB")
    sols.crop((780, 30, 996, 244)).save(T + "t_roc.png")
    sols.crop((30, 30, 244, 244)).save(T + "t_herbe.png")
    sols.crop((330, 826, 446, 940)).save(T + "t_pierre.png")
    village = Image.open(ART + "/planches/village.png").convert("RGB")
    coins = (995, 410 / 3, 3095 / 3, 210, 1115, 174, 3215 / 3, 335 / 3)
    village.transform((256, 256), Image.QUAD, coins, Image.BICUBIC).save(T + "t_ardoise.png")


matieres()
S = bpy.context.scene
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
S.render.engine = "CYCLES"
S.cycles.samples = 24
S.cycles.use_denoising = False
S.cycles.device = "CPU"
S.render.threads_mode = "FIXED"
S.render.threads = 1
S.render.film_transparent = True
S.render.resolution_x = S.render.resolution_y = 900
S.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("w")
S.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.72, 0.8, 1, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.75


def mat(nom, img=None, teinte=(1, 1, 1), ech=1.0, neige=None, uv=False):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    n = m.node_tree.nodes
    l = m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value = 1
    b.inputs["Specular IOR Level"].default_value = 0
    if img:
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(T + img + ".png", check_existing=True)
        t.projection = "FLAT" if uv else "BOX"
        t.projection_blend = 0.15
        c = n.new("ShaderNodeTexCoord")
        p = n.new("ShaderNodeMapping")
        p.inputs["Scale"].default_value = (ech,) * 3
        l.new(c.outputs["UV" if uv else "Object"], p.inputs[0])
        l.new(p.outputs[0], t.inputs[0])
        x = n.new("ShaderNodeMix")
        x.data_type = "RGBA"
        x.blend_type = "MULTIPLY"
        x.inputs[0].default_value = 1
        x.clamp_result = False
        l.new(t.outputs[0], x.inputs[6])
        x.inputs[7].default_value = (*teinte, 1)
        s = x.outputs[2]
    else:
        r = n.new("ShaderNodeRGB")
        r.outputs[0].default_value = (*teinte, 1)
        s = r.outputs[0]
    if neige:
        g = n.new("ShaderNodeNewGeometry")
        q = n.new("ShaderNodeSeparateXYZ")
        l.new(g.outputs["Position"], q.inputs[0])
        no = n.new("ShaderNodeTexNoise")
        no.inputs["Scale"].default_value = 1.6
        a = n.new("ShaderNodeMath")
        a.operation = "MULTIPLY_ADD"
        a.inputs[1].default_value = 5.0
        l.new(no.outputs[0], a.inputs[0])
        l.new(q.outputs[2], a.inputs[2])
        k = n.new("ShaderNodeMath")
        k.operation = "GREATER_THAN"
        k.inputs[1].default_value = neige + 2.5
        l.new(a.outputs[0], k.inputs[0])
        x = n.new("ShaderNodeMix")
        x.data_type = "RGBA"
        l.new(k.outputs[0], x.inputs[0])
        l.new(s, x.inputs[6])
        x.inputs[7].default_value = (0.8, 0.86, 0.95, 1)
        s = x.outputs[2]
    l.new(s, b.inputs["Base Color"])
    return m


PIERRE = mat("pierre", "t_pierre", (1.95, 1.85, 1.68), 0.42)
ARDOISE = mat("ardoise", "t_ardoise", (1.25, 1.3, 1.4), 0.5, uv=True)
ROUGE = mat("rouge", "t_ardoise", (3.9, 0.95, 0.5), 0.5, uv=True)
BOIS = mat("bois", None, (0.2, 0.105, 0.05))
NOIR = mat("noir", None, (0.004, 0.003, 0.004))
OR = mat("or", None, (0.8, 0.4, 0.08))
ROC = mat("roc", "t_roc", (1.5, 1.48, 1.42), 0.16)
HERBE = mat("herbe", "t_herbe", (1.1, 1.1, 1.1), 0.14)


def ob(m):
    o = bpy.context.object
    o.data.materials.append(m)
    return o


def boite(x, y, z, a, b, c, m, rz=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + c / 2), rotation=(0, 0, rz))
    o = bpy.context.object
    o.scale = (a, b, c)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return ob(m)


def tour(x, y, r, h, toit=ARDOISE, ht=None, cote=14, creneaux=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=cote, radius=r, depth=h, location=(x, y, h / 2))
    ob(PIERRE)
    bpy.ops.mesh.primitive_cylinder_add(vertices=cote, radius=r * 1.16, depth=0.45, location=(x, y, h))
    ob(PIERRE)
    if creneaux:
        for i in range(8):
            a = i * math.tau / 8
            boite(x + r * math.cos(a), y + r * math.sin(a), h + 0.2, 0.42, 0.42, 0.5, PIERRE, a)
    else:
        ht = ht or r * 2.6
        bpy.ops.mesh.primitive_cone_add(
            vertices=cote,
            radius1=r * 1.38,
            radius2=0,
            depth=ht,
            location=(x, y, h + 0.2 + ht / 2),
            calc_uvs=True,
        )
        o = ob(toit)
        u = o.data.uv_layers.active
        for f in o.data.polygons:
            if len(f.vertices) > 4:
                continue
            for i in f.loop_indices:
                v = o.data.vertices[o.data.loops[i].vertex_index].co
                a = math.atan2(f.center.y, f.center.x) + (
                    0
                    if abs(v.x) + abs(v.y) < 1e-4
                    else math.remainder(math.atan2(v.y, v.x) - math.atan2(f.center.y, f.center.x), math.tau)
                )
                u.data[i].uv = (a * r * 1.4, v.z)
    for a in (-0.35 - math.pi / 2 + 0.5, 0.0 + 0.35):  # fenetres cote camera
        fx, fy = x + r * math.cos(a), y + r * math.sin(a)
        boite(fx, fy, h * 0.66, 0.16, 0.26, 0.62, NOIR, a)


def mur(x0, y0, x1, y1, h=2.0, porte=False):
    d = math.hypot(x1 - x0, y1 - y0)
    a = math.atan2(y1 - y0, x1 - x0)
    boite((x0 + x1) / 2, (y0 + y1) / 2, 0, d, 0.7, h, PIERRE, a)
    n = int(d / 0.8)
    for i in range(n):
        k = (i + 0.5) / n
        boite(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, h, 0.42, 0.74, 0.45, PIERRE, a)
    if porte:
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        q = boite(mx, my - 0.12, 0, 2.3, 1.0, h + 0.7, PIERRE, a)
        for i in (-0.85, 0, 0.85):
            boite(mx + i, my - 0.12, h + 0.7, 0.42, 1.04, 0.42, PIERRE, a)
        boite(mx, my - 0.62, 0, 1.3, 0.12, 1.35, BOIS)
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=20, radius=0.65, depth=0.12, location=(mx, my - 0.62, 1.35), rotation=(math.pi / 2, 0, 0)
        )
        ob(BOIS)
        for i in (-0.32, 0, 0.32):
            boite(mx + i, my - 0.69, 0, 0.03, 0.02, 1.85, NOIR)


def pignon(x, y, a, b, h, p, toit):
    boite(x, y, 0, a, b, h, PIERRE)
    v = [
        (-a / 2 - 0.2, -b / 2 - 0.2, 0),
        (a / 2 + 0.2, -b / 2 - 0.2, 0),
        (a / 2 + 0.2, b / 2 + 0.2, 0),
        (-a / 2 - 0.2, b / 2 + 0.2, 0),
        (-a / 2 - 0.2, 0, p),
        (a / 2 + 0.2, 0, p),
    ]
    me = bpy.data.meshes.new("t")
    me.from_pydata(v, [], [(0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4), (0, 3, 2, 1)])
    me.uv_layers.new()
    for f in me.polygons:
        for i in f.loop_indices:
            c = me.vertices[me.loops[i].vertex_index].co
            me.uv_layers[0].data[i].uv = (c.x + c.y * (abs(f.normal.x) > 0.5), c.z * 1.3)
    o = bpy.data.objects.new("t", me)
    o.location = (x, y, h)
    S.collection.objects.link(o)
    me.materials.append(toit)


def relief(f, n=90, r=6.0, faces=420, m=ROC, plat=True):
    v = []
    q = []
    for j in range(n):
        for i in range(n):
            x = (i / (n - 1) * 2 - 1) * r
            y = (j / (n - 1) * 2 - 1) * r
            v.append((x, y, f(x, y)))
    for j in range(n - 1):
        for i in range(n - 1):
            k = j * n + i
            if max(v[k][2], v[k + 1][2], v[k + n][2], v[k + n + 1][2]) > -0.25:
                q.append((k, k + 1, k + n + 1, k + n))
    me = bpy.data.meshes.new("r")
    me.from_pydata(v, [], q)
    o = bpy.data.objects.new("r", me)
    S.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    me.materials.append(m)
    import bmesh

    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.bisect_plane(
        b,
        geom=b.verts[:] + b.edges[:] + b.faces[:],
        plane_co=(0, 0, 0),
        plane_no=(0, 0, -1),
        clear_outer=True,
    )
    b.to_mesh(me)
    b.free()
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = min(1, faces / (2 * len(me.polygons)))
    if not plat:
        for p in me.polygons:
            p.use_smooth = True
    return o


def montagne(sommets, graine, rugueux=1.0):
    def f(x, y):
        a = 0
        for sx, sy, h, r in sommets:
            d = math.hypot(x - sx, y - sy)
            t = math.atan2(y - sy, x - sx)
            ar = 1 + 0.22 * math.sin(t * 5 + graine) + 0.13 * math.sin(t * 9 + graine * 2)
            a = max(a, h * max(0, 1 - d / (r * ar)) ** 1.12)
        if a <= 0:
            return -0.5
        p = Vector((x * 0.55 + graine, y * 0.55, a * 0.2))
        b = noise.noise(p) * 0.9 + (1 - abs(noise.noise(p * 1.9))) * 0.9 + noise.noise(p * 3.7) * 0.35 - 0.6
        return a + b * rugueux * min(1, a / 1.2)

    return f


cadre = 16.0
vise = 3.0
if quoi in ("ville_ar", "ville_av"):
    R = 5.0
    if quoi == "ville_ar":
        mur(-R, R, R, R)
        mur(-R, -R, -R, R)
        tour(-R, R, 1.05, 3.8)
    else:
        mur(-R, -R, R, -R, porte=True)
        mur(R, -R, R, R)
        tour(-R, -R, 1.05, 3.8)
        tour(R, -R, 1.05, 3.8)
        tour(R, R, 1.05, 3.8)
    cadre = 19
    vise = 1.6
if quoi in ("cap_ar", "cap_av"):
    R = 5.4
    if quoi == "cap_ar":
        mur(-R, R, R, R, 2.4)
        mur(-R, -R, -R, R, 2.4)
        tour(-R, R, 1.15, 4.4, ROUGE)
    else:
        mur(-R, -R, R, -R, 2.4, porte=True)
        mur(R, -R, R, R, 2.4)
        tour(-R, -R, 1.15, 4.4, ROUGE)
        tour(R, -R, 1.15, 4.4, ROUGE)
        tour(R, R, 1.15, 4.4, ROUGE)
    cadre = 22
    vise = 3.2
if quoi == "tour":
    tour(0, 0, 1.25, 5.4)
    cadre = 12
    vise = 4
if quoi == "chateau":
    pignon(0, 0, 3.4, 3.4, 5.6, 2.4, ROUGE)
    pignon(2.5, -0.2, 3, 2.2, 3.4, 1.5, ROUGE)
    pignon(-0.2, -2.5, 2.2, 3, 3.0, 1.4, ROUGE)
    tour(-1.9, -1.9, 0.8, 6.4, ROUGE, 3)
    tour(1.9, 1.9, 0.8, 6.4, ROUGE, 3)
    tour(-1.9, 1.9, 0.9, 8.2, ROUGE, 3.4)
    tour(1.9, -1.9, 0.85, 5.2, ROUGE, 2.6)
    for z in (3.7,):
        boite(0.6, -1.72, z, 0.45, 0.1, 0.9, OR)
        boite(1.72, 0.6, z, 0.1, 0.45, 0.9, OR)
        boite(-0.6, -1.72, z, 0.45, 0.1, 0.9, OR)
    cadre = 17
    vise = 5
if quoi == "mont1":
    relief(montagne([(0, 0, 6.6, 4.6), (2.1, -1.6, 3.4, 3.0), (-2, -1.4, 2.8, 2.8)], 3.1))
    cadre = 13.5
if quoi == "mont2":
    relief(montagne([(-1.4, -1.0, 5.6, 3.9), (1.9, 1.4, 4.8, 3.7), (1.8, -2.2, 2.6, 2.6)], 8.4))
    cadre = 13.5
if quoi == "pic":
    ROC = mat("rn", "t_roc", (1.35, 1.42, 1.55), 0.16, neige=2.6)
    relief(montagne([(0, 0, 9.4, 4.3), (2.0, -1.5, 5.2, 2.9), (-1.9, -1.6, 4.6, 2.9)], 5.7), m=ROC)
    cadre = 15.5
    vise = 3.8
if quoi in ("grotte", "mine"):
    base = montagne(
        [(0, 1.2, 5.2, 4.6), (2.6, 0.4, 3.6, 3.0), (-2.6, 1.0, 3.4, 3.0)], 2.2 if quoi == "grotte" else 6.6
    )

    def f(x, y):
        h = base(x, y)
        if abs(x) < 1.5 and y < -0.6:
            h = min(h, -0.3)  # tranchee devant l'entree
        elif abs(x) < 1.9 and -0.6 <= y < 0.6:
            h = max(h, 3.4)
        return h

    relief(f, n=110, faces=520)
    y = -0.68
    if quoi == "grotte":
        me = [
            (1.25 * math.cos(a), y, 1.35 + 1.35 * math.sin(a)) for a in [i * math.pi / 9 for i in range(10)]
        ]
        v = [(1.35, y, -0.1)] + me + [(-1.3, y, -0.1)]
        M = bpy.data.meshes.new("e")
        M.from_pydata(v, [], [tuple(range(len(v)))])
        o = bpy.data.objects.new("e", M)
        S.collection.objects.link(o)
        M.materials.append(NOIR)
        random.seed(4)
        for i in range(9):
            a = math.pi * i / 8
            bpy.ops.mesh.primitive_ico_sphere_add(
                subdivisions=1,
                radius=0.42 + random.random() * 0.22,
                location=(1.55 * math.cos(a), y - 0.05, 1.25 + 1.6 * math.sin(a)),
                rotation=(i, i * 2, i * 3),
            )
            ob(ROC)
        for x, yy, r in ((-2.1, -2, 0.5), (2.2, -1.8, 0.6), (1.7, -2.7, 0.3)):
            bpy.ops.mesh.primitive_ico_sphere_add(
                subdivisions=1, radius=r, location=(x, yy, 0.2), rotation=(x, yy, 1)
            )
            ob(ROC)
    else:
        boite(0, y, 0, 2.5, 0.05, 2.6, NOIR)
        for s in (-1, 1):
            boite(s * 1.3, y - 0.3, 0, 0.42, 0.42, 2.8, BOIS)
        boite(0, y - 0.3, 2.75, 3.6, 0.5, 0.48, BOIS)
        for s in (-1, 1):
            boite(s * 0.42, y - 1.9, 0.1, 0.12, 3.6, 0.12, NOIR)
        for i in range(6):
            boite(0, y - 0.5 - i * 0.6, 0, 1.5, 0.26, 0.1, BOIS)
        boite(0, y - 2.4, 0.35, 1.15, 1.5, 0.8, BOIS)
        boite(0, y - 2.4, 1.15, 0.95, 1.3, 0.12, OR)
    cadre = 13
    vise = 2
if quoi == "tertre":

    def f(x, y):
        d = math.hypot(x, y * 1.05)
        h = 3.0 * max(0, 1 - (d / 4.6) ** 2.2)
        if abs(x) < 0.95 and y < -2.3:
            h = min(h, -0.3)
        return h - 0.02 + noise.noise(Vector((x, y, 0))) * 0.18 if h > 0 else -0.5

    relief(f, n=100, faces=5000, m=HERBE, plat=False)
    boite(0, -2.45, 0, 1.9, 0.1, 2.0, NOIR)
    for s in (-1, 1):
        boite(s * 1.15, -2.7, 0, 0.6, 0.8, 2.1, PIERRE, s * 0.08)
    boite(0, -2.75, 2.05, 3.4, 1.0, 0.55, PIERRE, 0.03)
    for i in range(9):
        a = -2.75 + i * 0.62 + (0.0)
        if abs(a + math.pi / 2) < 0.35:
            continue
        o = boite(
            4.5 * math.cos(a), 4.3 * math.sin(a), -0.1, 0.8, 0.6, 1.9 + 0.6 * math.sin(i * 2.3), ROC, a + 0.3
        )
        o.rotation_euler = (0.1 * math.sin(i), 0.12 * math.cos(i * 3), a)
    cadre = 12.5
    vise = 1.2
bpy.ops.object.light_add(type="SUN")
s = bpy.context.object
s.data.energy = 3.6
s.data.angle = 0.03
s.data.color = (1, 0.94, 0.82)
s.rotation_euler = Vector((-0.75, -1.0, 1.25)).to_track_quat("Z", "Y").to_euler()
D = (
    Vector((1, -1, 1.02))
    if quoi in ("ville_ar", "ville_av", "cap_ar", "cap_av", "tour", "chateau")
    else Vector((0.42, -1.35, 0.85))
)
bpy.ops.object.camera_add()
c = bpy.context.object
c.data.type = "ORTHO"
c.data.ortho_scale = cadre
c.data.clip_end = 200
c.location = Vector((0, 0, vise)) + D.normalized() * 60
c.rotation_euler = D.to_track_quat("Z", "Y").to_euler()
S.camera = c
S.render.use_freestyle = True
S.render.line_thickness = 1.0
vl = S.view_layers[0]
vl.use_freestyle = True
fs = vl.freestyle_settings
fs.crease_angle = math.radians(112 if quoi in ("mont1", "mont2", "pic", "grotte", "mine") else 110)
ls = fs.linesets[0] if fs.linesets else fs.linesets.new("l")
if ls.linestyle is None:
    ls.linestyle = bpy.data.linestyles.new("l")
ls.linestyle.color = (0.022, 0.014, 0.012)
ls.linestyle.thickness = 3.6
S.render.filepath = ART + "/carte/" + quoi + ".png"
bpy.ops.render.render(write_still=True)
