"""Le studio photo : lumiere en haut a gauche comme sur les peintures, camera inclinee, passes pour le trait."""
import bpy,math,mathutils,numpy as np
from PIL import Image
class Scene:
    def __init__(s,taille=512,cadre=3.6,echant=12):
        bpy.ops.wm.read_factory_settings(use_empty=True); s.sc=sc=bpy.context.scene
        sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=echant; sc.cycles.use_denoising=False
        sc.cycles.max_bounces=2; sc.render.film_transparent=True; sc.render.use_persistent_data=True
        sc.render.resolution_x=sc.render.resolution_y=taille; sc.view_settings.view_transform='Standard'
        s.cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(s.cam); sc.camera=s.cam
        s.vl=vl=sc.view_layers[0]; vl.use_pass_normal=True; vl.use_pass_object_index=True; vl.use_pass_z=True; s.n=0
        s.cam.data.type='ORTHO'; s.cam.data.ortho_scale=cadre; s.O={}
        s.sol=bpy.data.objects.new('L',bpy.data.lights.new('L','SUN')); s.sol.data.color=(1,.955,.88); s.sol.data.energy=2.9; s.sol.data.angle=.25; sc.collection.objects.link(s.sol)
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.80,.78,.76,1); w.node_tree.nodes['Background'].inputs[1].default_value=.85
    def matiere(s,nom,image=None,rug=.8,metal=0,teinte=(1,1,1)):
        m=bpy.data.materials.new(nom); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']
        b.inputs['Roughness'].default_value=rug; b.inputs['Metallic'].default_value=metal; b.inputs['Specular IOR Level'].default_value=.3 if not metal else .5
        a=n.new('ShaderNodeVertexColor'); a.layer_name='col'
        if image:
            t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(image,check_existing=True); mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1
            l.new(t.outputs[0],mx.inputs[6]); l.new(a.outputs[0],mx.inputs[7]); l.new(mx.outputs[2],b.inputs['Base Color'])
        else: l.new(a.outputs[0],b.inputs['Base Color'])
        return m
    def objet(s,nom,v,f,col,mat,uv=None,lisse=True):
        me=bpy.data.meshes.new(nom); me.from_pydata(v.tolist(),[],[list(x) for x in f]); 
        at=me.color_attributes.new('col','FLOAT_COLOR','POINT'); c=np.ones((len(v),4)); c[:,:3]=col; at.data.foreach_set('color',c.ravel())
        if uv is not None:
            u=me.uv_layers.new(name='uv'); L=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',L); u.data.foreach_set('uv',uv[L].ravel())
        if lisse: me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
        s.n+=1; me.materials.append(mat); o=bpy.data.objects.new(nom,me); s.sc.collection.objects.link(o); o.pass_index=s.n; s.O[nom]=o; return o
    def bouge(s,nom,v):
        me=s.O[nom].data; me.vertices.foreach_set('co',v.ravel()); me.update()
    def vue(s,az,el=30,centre=(0,0,.9)):
        a,e=math.radians(az),math.radians(el); d=mathutils.Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
        s.cam.location=d*8+mathutils.Vector(centre); q=(-d).to_track_quat('-Z','Y'); s.cam.rotation_euler=q.to_euler()
        # le soleil suit la camera : en haut a gauche de l'image, comme sur les peintures
        s.sol.rotation_euler=(q@mathutils.Euler((math.radians(-38),math.radians(-38),0)).to_quaternion()).to_euler()
    def photo(s,out='_p.png'):
        s.sc.render.filepath=out; bpy.ops.render.render(write_still=True); return Image.open(out).convert('RGBA').copy()

    def passes(s,out='_p.exr'):
        """Couleur (lineaire, premultipliee), normale, profondeur, numero de piece."""
        import OpenEXR
        im=s.sc.render.image_settings
        if im.file_format!='OPEN_EXR_MULTILAYER':
            try: im.media_type='MULTI_LAYER_IMAGE'
            except Exception: pass
            im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='16'; im.exr_codec='ZIP'
        s.sc.render.filepath=out; bpy.ops.render.render(write_still=True); f=OpenEXR.File(out,separate_channels=True); c={k:v.pixels.astype(np.float32) for q in f.parts for k,v in q.channels.items()}; g=lambda n,x:np.stack([c[f'ViewLayer.{n}.{y}'] for y in x],-1)
        return g('Combined','RGBA'),g('Normal','XYZ'),g('Depth','Z')[...,0],g('Object Index','X')[...,0]
