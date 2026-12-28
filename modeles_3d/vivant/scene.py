"""Le studio photo : lumiere en haut a gauche comme sur les peintures, camera inclinee, passes pour le trait."""
import bpy, math, mathutils, numpy as np


class Scene:
    def __init__(s, taille, metres, echantillons=16):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.sc = sc = bpy.context.scene
        s.taille, s.metres, s.O, s.matieres = taille, metres, {}, {}
        r = sc.render
        r.engine = "CYCLES"
        sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.max_bounces = "CPU", echantillons, False, 2
        r.film_transparent = r.use_persistent_data = True
        r.resolution_x = r.resolution_y = taille
        sc.view_settings.view_transform = "Standard"
        s.cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        sc.collection.objects.link(s.cam)
        sc.camera = s.cam
        s.cam.data.type, s.cam.data.ortho_scale = "ORTHO", metres
        v = sc.view_layers[0]
        v.use_pass_normal = v.use_pass_object_index = v.use_pass_z = v.use_pass_diffuse_color = True
        s.soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
        s.soleil.data.color, s.soleil.data.energy, s.soleil.data.angle = (1, .955, .88), 2.9, .25
        sc.collection.objects.link(s.soleil)
        w = bpy.data.worlds.new("ciel")
        sc.world, w.use_nodes = w, True
        w.node_tree.nodes["Background"].inputs[0].default_value = (.80, .78, .76, 1)
        w.node_tree.nodes["Background"].inputs[1].default_value = .85

    def matiere(s, nom, image=None, rug=.8, brillant=.3, lueur=0.):
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        n, l = m.node_tree.nodes, m.node_tree.links
        b = n["Principled BSDF"]
        b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value = rug, brillant
        a = n.new("ShaderNodeVertexColor")
        a.layer_name = "col"
        sortie = a.outputs[0]
        if image:
            t = n.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(image, check_existing=True)
            x = n.new("ShaderNodeMix")
            x.data_type, x.blend_type = "RGBA", "MULTIPLY"
            x.inputs[0].default_value = 1
            l.new(t.outputs[0], x.inputs[6])
            l.new(sortie, x.inputs[7])
            sortie = x.outputs[2]
        l.new(sortie, b.inputs["Base Color"])
        if lueur:
            l.new(sortie, b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = lueur
        return m

    def objet(s, nom, v, f, col, mat, uv=None, matiere="", ferme=None):
        me = bpy.data.meshes.new(nom)
        me.from_pydata(np.asarray(v).tolist(), [], [list(map(int, x)) for x in f])
        c = np.ones((len(v), 4))
        c[:, :3] = col
        me.color_attributes.new("col", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.ravel())
        if uv is not None:
            L = np.zeros(len(me.loops), int)
            me.loops.foreach_get("vertex_index", L)
            w = uv[L].copy()
            if ferme:                    # le raccord d'une etoffe qui fait le tour
                q = w[:, 0].reshape(-1, 4)
                q[(q.max(1) - q.min(1) > .5)[:, None] & (q < .5)] += 1
            me.uv_layers.new(name="uv").data.foreach_set("uv", w.ravel())
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
        me.materials.append(mat)
        o = bpy.data.objects.new(nom, me)
        s.sc.collection.objects.link(o)
        o.pass_index = len(s.O) + 1
        s.O[nom], s.matieres[o.pass_index] = o, matiere
        return o

    def bouge(s, nom, v):
        me = s.O[nom].data
        me.vertices.foreach_set("co", np.asarray(v, np.float32).ravel())
        me.update()

    def vue(s, az, el=30, centre=(0, 0, .9)):
        a, e = math.radians(az), math.radians(el)
        d = mathutils.Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        q = (-d).to_track_quat("-Z", "Y")
        s.cam.location, s.cam.rotation_euler = d * 8 + mathutils.Vector(centre), q.to_euler()
        # le soleil suit la camera : toujours en haut a gauche de l'image, comme sur les peintures
        s.soleil.rotation_euler = (q @ mathutils.Euler((math.radians(-38), math.radians(-38), 0)).to_quaternion()).to_euler()
        s._axes, s._centre = np.array(q.to_matrix()), np.array(centre)

    def cadre(s, marge=14):
        """Ne calcule que le rectangle ou se trouve le personnage. Rend (x, y) de son coin, en pixels depuis le haut a gauche."""
        W = s.taille
        lo, hi = np.full(2, 1e9), np.full(2, -1e9)
        for o in s.O.values():
            if not o.hide_render:
                v = np.zeros(len(o.data.vertices) * 3, np.float32)
                o.data.vertices.foreach_get("co", v)
                q = (v.reshape(-1, 3) - s._centre) @ s._axes[:, :2]
                lo, hi = np.minimum(lo, q.min(0)), np.maximum(hi, q.max(0))
        lo = np.clip(np.floor(lo / s.metres * W + W / 2 - marge).astype(int) // 2 * 2, 0, W)
        hi = np.clip(np.ceil(hi / s.metres * W + W / 2 + marge).astype(int) // 2 * 2 + 2, 0, W)
        r = s.sc.render
        r.use_border = r.use_crop_to_border = True
        r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = (lo[0] + .1) / W, (hi[0] + .1) / W, (lo[1] + .1) / W, (hi[1] + .1) / W
        return int(lo[0]), int(W - hi[1]), int(hi[0] - lo[0]), int(hi[1] - lo[1])

    def passes(s, sortie):
        """Couleur (lineaire, premultipliee), normale, profondeur, numero de piece, couleur propre de la matiere."""
        import OpenEXR
        im = s.sc.render.image_settings
        if im.file_format != "OPEN_EXR_MULTILAYER":
            try:
                im.media_type = "MULTI_LAYER_IMAGE"
            except Exception:
                pass
            im.file_format, im.color_depth, im.exr_codec = "OPEN_EXR_MULTILAYER", "16", "ZIP"
        s.sc.render.filepath = sortie
        bpy.ops.render.render(write_still=True)
        c = {k: v.pixels.astype(np.float32) for q in OpenEXR.File(sortie, separate_channels=True).parts for k, v in q.channels.items()}
        g = lambda n, x: np.stack([c[f"ViewLayer.{n}.{y}"] for y in x], -1)
        propre = "Diffuse Color" if "ViewLayer.Diffuse Color.R" in c else "DiffCol"
        return g("Combined", "RGBA"), g("Normal", "XYZ"), g("Depth", "Z")[..., 0], g("Object Index", "X")[..., 0], g(propre, "RGB")
