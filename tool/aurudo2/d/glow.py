"""Compositor: brilho (glow) só a partir do passe de emissão, preservando o alfa transparente.

Rodar antes do aurudo_anim.py: blender -b aurudo_d.blend --python glow.py --python aurudo_anim.py -- ...
"""
import bpy

sc = bpy.context.scene
vl = sc.view_layers[0]
vl.use_pass_emit = True

ng = bpy.data.node_groups.new('glow', 'CompositorNodeTree')
ng.interface.new_socket('Image', in_out='OUTPUT', socket_type='NodeSocketColor')
n, L = ng.nodes, ng.links
rl = n.new('CompositorNodeRLayers')
out = n.new('NodeGroupOutput')


def blur(src, size):
    b = n.new('CompositorNodeBlur')
    if 'Size' in b.inputs:
        b.inputs['Size'].default_value = (size, size) if b.inputs['Size'].type == 'VECTOR' else size
    else:
        b.size_x = b.size_y = size
    if 'Type' in b.inputs:
        b.inputs['Type'].default_value = 'Gaussian'
    elif hasattr(b, 'filter_type'):
        b.filter_type = 'GAUSS'
    L.new(src, b.inputs['Image'])
    return b.outputs['Image']


def mix(a, b, op='ADD', fac=1.0):
    m = n.new('ShaderNodeMix')
    m.data_type = 'RGBA'
    m.blend_type = op
    m.clamp_result = False
    m.inputs['Factor'].default_value = fac
    L.new(a, m.inputs[6])
    L.new(b, m.inputs[7])
    return m.outputs[2]


emit = rl.outputs['Emission']
halo = mix(blur(emit, 7), blur(emit, 26), 'ADD', 0.6)
# intensidade do halo
scale = n.new('ShaderNodeMix')
scale.data_type = 'RGBA'
scale.blend_type = 'MULTIPLY'
scale.clamp_result = False
scale.inputs['Factor'].default_value = 1.0
L.new(halo, scale.inputs[6])
import os  # noqa: E402
_g = float(os.environ.get('AURUDO_GLOW', sc.get('aurudo_glow', 1)))  # intensidade do halo (a D4 grava a sua no .blend)
scale.inputs[7].default_value = (0.26 * _g, 0.22 * _g, 0.38 * _g, 1)
glow = scale.outputs[2]

sep_g = n.new('CompositorNodeSeparateColor')
L.new(glow, sep_g.inputs[0])
lum = n.new('ShaderNodeMath')
lum.operation = 'MAXIMUM'
L.new(sep_g.outputs[0], lum.inputs[0])
L.new(sep_g.outputs[2], lum.inputs[1])
alpha = n.new('ShaderNodeMath')
alpha.operation = 'ADD'
alpha.use_clamp = True
L.new(rl.outputs['Alpha'], alpha.inputs[0])
L.new(lum.outputs[0], alpha.inputs[1])

rgb = mix(rl.outputs['Image'], glow, 'ADD', 1.0)
sep = n.new('CompositorNodeSeparateColor')
L.new(rgb, sep.inputs[0])
comb = n.new('CompositorNodeCombineColor')
for i in range(3):
    L.new(sep.outputs[i], comb.inputs[i])
L.new(alpha.outputs[0], comb.inputs[3])
L.new(comb.outputs[0], out.inputs[0])
sc.compositing_node_group = ng
sc.render.use_compositing = True
