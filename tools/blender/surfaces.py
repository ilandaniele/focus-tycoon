"""Materials for shapes that need more than one flat colour: still water and sawn wood."""
import bpy

import colors

SKY_LOW, SKY_HIGH, CLOUD = "CFE8F2", "5FA9D8", "FFFFFF"
SKY_STRENGTH = 0.95
MIRROR = 0.62
RIPPLE_SCALE = 5.0
RIPPLE_STRENGTH = 0.5
GRAIN_STRETCH = (3.0, 34.0, 34.0)
GRAIN_DEPTH = 0.42
PALE_GRAIN_DEPTH = 0.8
PALE = 0.6


def water(tone: str) -> bpy.types.Material:
    """Part of the light comes from the coloured bottom and the rest mirrors the sky and whatever stands around."""
    material = bpy.data.materials.new("water")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    nodes.clear()
    bottom = nodes.new("ShaderNodeBsdfDiffuse")
    bottom.inputs["Color"].default_value = colors.linear(tone)
    mirror = nodes.new("ShaderNodeBsdfGlossy")
    mirror.inputs["Roughness"].default_value = 0.02
    place = nodes.new("ShaderNodeNewGeometry")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = RIPPLE_SCALE
    ripple = nodes.new("ShaderNodeBump")
    ripple.inputs["Strength"].default_value = RIPPLE_STRENGTH
    links.new(place.outputs["Position"], noise.inputs["Vector"])
    links.new(noise.outputs["Fac"], ripple.inputs["Height"])
    links.new(place.outputs["True Normal"], ripple.inputs["Normal"])
    links.new(ripple.outputs["Normal"], mirror.inputs["Normal"])
    mix = nodes.new("ShaderNodeMixShader")
    mix.inputs["Fac"].default_value = MIRROR
    links.new(bottom.outputs["BSDF"], mix.inputs[1])
    links.new(mirror.outputs["BSDF"], mix.inputs[2])
    links.new(mix.outputs["Shader"], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    _open_sky(bpy.context.scene.world)
    return material


def wood(material: bpy.types.Material, bsdf: bpy.types.Node, tone: str) -> None:
    nodes, links = material.node_tree.nodes, material.node_tree.links
    place = nodes.new("ShaderNodeTexCoord")
    along = nodes.new("ShaderNodeMapping")
    along.inputs["Scale"].default_value = GRAIN_STRETCH
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1.0
    noise.inputs["Detail"].default_value = 6.0
    ramp = nodes.new("ShaderNodeValToRGB")
    light = colors.linear(tone)
    depth = PALE_GRAIN_DEPTH if light[2] > PALE else GRAIN_DEPTH
    ramp.color_ramp.elements[0].position = 0.36
    ramp.color_ramp.elements[0].color = (*[value * depth for value in light[:3]], 1.0)
    ramp.color_ramp.elements[1].position = 0.6
    ramp.color_ramp.elements[1].color = light
    links.new(place.outputs["Object"], along.inputs["Vector"])
    links.new(along.outputs["Vector"], noise.inputs["Vector"])
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])


def _open_sky(world: bpy.types.World) -> None:
    """Only mirrored rays see the clouds; the light on everything else stays the same."""
    nodes, links = world.node_tree.nodes, world.node_tree.links
    if "clouds" in nodes:
        return
    base, output = nodes["Background"], nodes["World Output"]
    place = nodes.new("ShaderNodeTexCoord")
    clouds = nodes.new("ShaderNodeTexNoise")
    clouds.name = "clouds"
    clouds.inputs["Scale"].default_value = 7.0
    clouds.inputs["Detail"].default_value = 5.0
    ramp = nodes.new("ShaderNodeValToRGB")
    for index, (spot, tone) in enumerate(((0.38, SKY_HIGH), (0.56, SKY_LOW))):
        ramp.color_ramp.elements[index].position = spot
        ramp.color_ramp.elements[index].color = colors.linear(tone)
    ramp.color_ramp.elements.new(0.68).color = colors.linear(CLOUD)
    sky = nodes.new("ShaderNodeBackground")
    sky.inputs["Strength"].default_value = SKY_STRENGTH
    path = nodes.new("ShaderNodeLightPath")
    mix = nodes.new("ShaderNodeMixShader")
    links.new(place.outputs["Generated"], clouds.inputs["Vector"])
    links.new(clouds.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], sky.inputs["Color"])
    links.new(path.outputs["Is Glossy Ray"], mix.inputs["Fac"])
    links.new(base.outputs["Background"], mix.inputs[1])
    links.new(sky.outputs["Background"], mix.inputs[2])
    links.new(mix.outputs["Shader"], output.inputs["Surface"])
