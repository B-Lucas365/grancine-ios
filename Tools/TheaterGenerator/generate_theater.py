import bmesh
import bpy
import json
import math
import os
import sys
from mathutils import Matrix, Vector

OUTPUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.getcwd()
ROOM_TEXTURE = int(os.environ.get("ROOM_TEXTURE", "4096"))
SEAT_TEXTURE = int(os.environ.get("SEAT_TEXTURE", "2048"))
SAMPLES = int(os.environ.get("BAKE_SAMPLES", "64"))

ROWS = "ABCDEFGHIJ"
SEATS_PER_ROW = 12
SEAT_GAP = 0.95
ROW_DEPTH = 1.4
ROW_RISE = 0.38
FIRST_ROW_Z = 6.5
AISLE_HALF = 0.8
HALF_WIDTH = 8.0
FRONT = -1.0
BACK = FIRST_ROW_Z + len(ROWS) * ROW_DEPTH + 0.8
HEIGHT = 9.0
LAST_RISE = (len(ROWS) - 1) * ROW_RISE
DOWNLIGHT_X = (-4.5, 0.0, 4.5)
DOWNLIGHT_Z = (4.0, 9.0, 13.5, 18.0)
SCREEN = {"width": 13.0, "height": 5.4, "bottom": 1.8, "z": -0.15, "sag": 0.6}


def to_blender(v):
    x, y, z = v
    return Vector((x, -z, y))


def row_z(i):
    return FIRST_ROW_Z + i * ROW_DEPTH


def row_y(i):
    return i * ROW_RISE


def seat_x(n):
    half = SEATS_PER_ROW // 2
    side = -1 if n < half else 1
    k = half - 1 - n if n < half else n - half
    return side * (AISLE_HALF + SEAT_GAP / 2 + 0.05 + k * SEAT_GAP)


def floor_at(z):
    i = math.floor((z - (FIRST_ROW_Z - ROW_DEPTH / 2)) / ROW_DEPTH)
    return max(0, min(len(ROWS) - 1, i)) * ROW_RISE


def srgb(hex_value):
    def channel(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return tuple(channel((hex_value >> s) & 0xFF) for s in (16, 8, 0))


def material(name, color, roughness=0.8, emission=None, strength=0.0):
    m = bpy.data.materials.new(name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*srgb(color), 1)
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*srgb(emission), 1)
        bsdf.inputs["Emission Strength"].default_value = strength
    return m


class Parts:
    def __init__(self):
        self.meshes = {}

    def bm(self, key):
        return self.meshes.setdefault(key, bmesh.new())

    def box(self, key, size, center, rot_x=0.0):
        sx, sy, sz = size
        matrix = Matrix.Translation(to_blender(center)) @ Matrix.Rotation(rot_x, 4, "X") @ Matrix.Diagonal((sx, sz, sy, 1))
        bmesh.ops.create_cube(self.bm(key), size=1.0, matrix=matrix)

    def cylinder(self, key, radius, depth, center, segments=24):
        matrix = Matrix.Translation(to_blender(center))
        bmesh.ops.create_cone(self.bm(key), cap_ends=True, cap_tris=False, segments=segments, radius1=radius, radius2=radius, depth=depth, matrix=matrix)

    def grid(self, key, columns, rows, point):
        bm = self.bm(key)
        verts = [[bm.verts.new(to_blender(point(i / columns, j / rows))) for j in range(rows + 1)] for i in range(columns + 1)]
        for i in range(columns):
            for j in range(rows):
                bm.faces.new((verts[i][j], verts[i + 1][j], verts[i + 1][j + 1], verts[i][j + 1]))

    def build(self, materials, bevels):
        objects = []
        for key, bm in self.meshes.items():
            mesh = bpy.data.meshes.new(key)
            bm.normal_update()
            bm.to_mesh(mesh)
            bm.free()
            obj = bpy.data.objects.new(key, mesh)
            bpy.context.collection.objects.link(obj)
            mesh.materials.append(materials[key])
            spec = bevels.get(key)
            if spec:
                width, segments = spec if isinstance(spec, tuple) else (spec, 2)
                mod = obj.modifiers.new("bevel", "BEVEL")
                mod.width = width
                mod.segments = segments
                mod.limit_method = "ANGLE"
            objects.append(obj)
        self.meshes = {}
        return objects


def select(objects, active=None):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = active or objects[0]


def apply_modifiers(objects):
    for obj in objects:
        select([obj])
        for mod in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)


def join(objects, name):
    apply_modifiers(objects)
    select(objects)
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    return obj


def smooth(obj, angle=0.6):
    select([obj])
    bpy.ops.object.shade_smooth_by_angle(angle=angle)


def unwrap(obj, margin):
    select([obj])
    if not obj.data.uv_layers:
        obj.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")


def light(kind, name, position, energy, color, target=None, spot=None, radius=0.1):
    data = bpy.data.lights.new(name, kind)
    data.energy = energy
    data.color = srgb(color)
    data.shadow_soft_size = radius
    if spot:
        data.spot_size = math.radians(spot)
        data.spot_blend = 0.7
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = to_blender(position)
    if target is not None:
        obj.rotation_euler = (to_blender(target) - to_blender(position)).to_track_quat("-Z", "Y").to_euler()
    return obj


def configure_cycles(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = True
    scene.cycles.device = "GPU"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = 4
    scene.cycles.sample_clamp_indirect = 3.0
    scene.render.bake.margin = 6


def world(strength, color=0x14161C):
    w = bpy.data.worlds.new("World")
    bpy.context.scene.world = w
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*srgb(color), 1)
    bg.inputs["Strength"].default_value = strength


def bake(objects, name, size):
    image = bpy.data.images.new(name, size, size, alpha=False)
    for obj in objects:
        for slot in obj.material_slots:
            nodes = slot.material.node_tree.nodes
            node = nodes.get("BakeTarget") or nodes.new("ShaderNodeTexImage")
            node.name = "BakeTarget"
            node.image = image
            nodes.active = node
    select(objects)
    bpy.ops.object.bake(type="COMBINED", use_clear=True)
    path = os.path.join(OUTPUT, f"{name}.png")
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    return path


def export(objects, filename):
    select(objects)
    bpy.ops.wm.usd_export(
        filepath=os.path.join(OUTPUT, filename),
        selected_objects_only=True,
        export_materials=False,
        export_uvmaps=True,
        convert_orientation=True,
        export_global_up_selection="Y",
        export_global_forward_selection="NEGATIVE_Z",
    )


def build_seat():
    mats = {
        "Fabric": material("Fabric", 0xD6D3D0, 0.95),
        "Shell": material("Shell", 0x5A5A60, 0.5),
        "Pad": material("Pad", 0x2E2E32, 0.45),
        "Rim": material("Rim", 0x8A8A90, 0.25),
        "Cup": material("Cup", 0x0C0C0D, 0.3),
    }
    tilt = 0.2

    def back_z(y, offset):
        return offset + (y - 0.86) * math.tan(tilt)

    p = Parts()
    p.box("Fabric", (0.52, 0.15, 0.5), (0, 0.47, -0.07), 0.05)
    p.box("Fabric", (0.5, 0.3, 0.15), (0, 0.71, back_z(0.71, 0.19)), tilt)
    p.box("Fabric", (0.5, 0.34, 0.14), (0, 1.03, back_z(1.03, 0.2)), tilt)
    p.box("Fabric", (0.58, 0.09, 0.14), (0, 1.2, back_z(1.2, 0.28)), tilt)
    p.box("Shell", (0.58, 0.98, 0.07), (0, 0.7, back_z(0.7, 0.3)), tilt)
    p.box("Shell", (0.46, 0.32, 0.42), (0, 0.2, -0.02))
    for side in (-1, 1):
        x = side * 0.425
        p.box("Shell", (0.08, 0.62, 0.6), (x, 0.31, 0.03))
        p.box("Pad", (0.1, 0.06, 0.68), (x, 0.65, -0.03))
        p.cylinder("Rim", 0.05, 0.012, (x, 0.684, -0.27))
        p.cylinder("Cup", 0.04, 0.016, (x, 0.686, -0.27))
    objects = p.build(mats, {"Fabric": (0.045, 5), "Shell": (0.02, 3), "Pad": (0.025, 4)})
    seat = join(objects, "Seat")
    smooth(seat, 0.7)
    unwrap(seat, 0.008)
    return seat


def bake_seat(seat):
    world(0.35, 0x8A8C94)
    key = light("AREA", "SeatKey", (0.6, 2.6, -1.8), 60, 0xFFF2E6, target=(0, 0.6, 0))
    key.data.size = 1.6
    rim = light("AREA", "SeatRim", (-0.8, 2.0, 1.6), 35, 0xFFE2C4, target=(0, 0.8, 0))
    rim.data.size = 1.2
    path = bake([seat], "seat_bake", SEAT_TEXTURE)
    for obj in (key, rim):
        bpy.data.objects.remove(obj, do_unlink=True)
    return path


def build_room():
    mats = {
        "Carpet": material("Carpet", 0x26252C, 0.98),
        "Aisle": material("Aisle", 0x3C2D26, 0.98),
        "Wall": material("Wall", 0x1D2129, 0.9),
        "Panel": material("Panel", 0x2E3540, 0.92),
        "PanelCut": material("PanelCut", 0x2E3540, 0.92),
        "Speaker": material("Speaker", 0x0C0D0F, 0.5),
        "SpeakerCut": material("SpeakerCut", 0x0C0D0F, 0.5),
        "Sconce": material("Sconce", 0x202020, 0.4, 0xFFD2A0, 4.0),
        "SconceCut": material("SconceCut", 0x202020, 0.4, 0xFFD2A0, 4.0),
        "Trim": material("Trim", 0x0E0F12, 0.4),
        "Stage": material("Stage", 0x18181C, 0.7),
        "Curtain": material("Curtain", 0x1A1D25, 0.95),
        "Masking": material("Masking", 0x040404, 1.0),
        "Led": material("Led", 0xFFB36B, 0.5, 0xFFB36B, 9.0),
        "Exit": material("Exit", 0x0A3A1A, 0.5, 0x2BE06A, 6.0),
        "Letter": material("Letter", 0x9A9A9A, 0.5, 0xFFF4E8, 0.35),
        "Screen": material("Screen", 0xF4ECE0, 0.6, 0xFFF1DE, 2.6),
        "Ceiling": material("Ceiling", 0x17191D, 0.95),
        "CeilingGrid": material("CeilingGrid", 0x0D0E11, 0.6),
        "Vent": material("Vent", 0x2A2D33, 0.6),
        "Downlight": material("Downlight", 0x303030, 0.4, 0xFFE8CC, 8.0),
        "CutawayWall": material("CutawayWall", 0x1D2129, 0.9),
        "Booth": material("Booth", 0x303030, 0.4, 0xFFF2DC, 5.0),
    }
    W, A = HALF_WIDTH, AISLE_HALF
    parts = Parts()

    floor_depth = FIRST_ROW_Z - ROW_DEPTH / 2 - FRONT
    parts.box("Carpet", (W * 2, 0.1, floor_depth), (0, -0.05, FRONT + floor_depth / 2))
    for i in range(1, len(ROWS)):
        h, z = row_y(i), row_z(i)
        for side in (-1, 1):
            width = W - A
            x = side * (A + width / 2)
            parts.box("Carpet", (width, h + 0.1, ROW_DEPTH), (x, h / 2 - 0.05, z))
            parts.box("Trim", (width, 0.03, 0.05), (x, h + 0.01, z - ROW_DEPTH / 2 + 0.025))
            parts.box("Led", (width - 0.4, 0.015, 0.012), (x, h - 0.06, z - ROW_DEPTH / 2 - 0.006))
        low = h - ROW_RISE / 2
        parts.box("Aisle", (A * 2, low + 0.1, ROW_DEPTH / 2), (0, low / 2 - 0.05, z - ROW_DEPTH / 4))
        parts.box("Aisle", (A * 2, h + 0.1, ROW_DEPTH / 2), (0, h / 2 - 0.05, z + ROW_DEPTH / 4))
        parts.box("Led", (A * 2 - 0.2, 0.015, 0.012), (0, low - 0.05, z - ROW_DEPTH / 2 - 0.006))
        parts.box("Led", (A * 2 - 0.2, 0.015, 0.012), (0, h - 0.05, z - 0.006))
    back_depth = BACK - (row_z(len(ROWS) - 1) + ROW_DEPTH / 2)
    parts.box("Carpet", (W * 2, LAST_RISE + 0.1, back_depth), (0, LAST_RISE / 2 - 0.05, BACK - back_depth / 2))

    stage_depth = 1.9
    parts.box("Stage", (W * 2 - 2.4, 0.5, stage_depth), (0, 0.25, FRONT + stage_depth / 2))
    parts.box("Led", (W * 2 - 2.6, 0.015, 0.012), (0, 0.44, FRONT + stage_depth + 0.006))
    for side in (-1, 1):
        for step in range(3):
            height = 0.5 - step * 0.166
            depth = 0.32
            parts.box("Stage", (1.1, height, depth), (side * (W - 0.6), height / 2, FRONT + stage_depth - 0.6 + step * depth))
            parts.box("Led", (1.0, 0.012, 0.012), (side * (W - 0.6), height - 0.04, FRONT + stage_depth - 0.6 + step * depth + depth / 2 + 0.006))

    length = BACK - FRONT
    mid_z = (BACK + FRONT) / 2
    parts.box("Wall", (0.2, HEIGHT, length), (-(W + 0.1), HEIGHT / 2, mid_z))
    segments = [(FRONT, FIRST_ROW_Z - ROW_DEPTH / 2)] + [(row_z(i) - ROW_DEPTH / 2, row_z(i) + ROW_DEPTH / 2) for i in range(len(ROWS))] + [(row_z(len(ROWS) - 1) + ROW_DEPTH / 2, BACK)]
    for z0, z1 in segments:
        top = floor_at((z0 + z1) / 2) + 1.1
        parts.box("Wall", (0.2, top, z1 - z0), (W + 0.1, top / 2, (z0 + z1) / 2))
        parts.box("Trim", (0.26, 0.06, z1 - z0), (W + 0.1, top, (z0 + z1) / 2))
        parts.box("CutawayWall", (0.2, HEIGHT - top, z1 - z0), (W + 0.1, top + (HEIGHT - top) / 2, (z0 + z1) / 2))
    parts.box("Wall", (W * 2 + 0.4, HEIGHT, 0.2), (0, HEIGHT / 2, FRONT - 0.1))
    parapet = LAST_RISE + 1.1
    parts.box("Wall", (W * 2 + 0.4, parapet, 0.2), (0, parapet / 2, BACK + 0.1))
    parts.box("Trim", (W * 2 + 0.4, 0.06, 0.26), (0, parapet, BACK + 0.1))
    parts.box("CutawayWall", (W * 2 + 0.4, HEIGHT - parapet, 0.2), (0, parapet + (HEIGHT - parapet) / 2, BACK + 0.1))
    parts.box("Booth", (1.2, 0.5, 0.02), (0, HEIGHT - 1.8, BACK - 0.01))
    parts.box("Ceiling", (W * 2 + 0.4, 0.2, length + 0.4), (0, HEIGHT + 0.1, mid_z))

    for x in [-W + 0.6 + i * 1.2 for i in range(int(W * 2 / 1.2))]:
        parts.box("CeilingGrid", (0.04, 0.03, length), (x, HEIGHT - 0.015, mid_z))
    zc = FRONT + 0.6
    while zc < BACK:
        parts.box("CeilingGrid", (W * 2, 0.03, 0.04), (0, HEIGHT - 0.015, zc))
        zc += 1.2
    for x in (-2.4, 2.4):
        for zv in (6.6, 15.0):
            parts.box("Vent", (1.1, 0.02, 0.5), (x, HEIGHT - 0.02, zv))
    for x in DOWNLIGHT_X:
        for zd in DOWNLIGHT_Z:
            parts.cylinder("Downlight", 0.14, 0.02, (x, HEIGHT - 0.02, zd), 20)

    z = FRONT + 3.0
    sconces = []
    while z + 2.0 < BACK - 0.5:
        base = floor_at(z + 1.0) + 1.25
        top = HEIGHT - 0.9
        mid = base + (top - base) * 0.5
        for side in (-1, 1):
            cut = "" if side < 0 else "Cut"
            x = side * (W - 0.05)
            parts.box("Panel" + cut, (0.1, mid - base - 0.04, 1.84), (x, (base + mid) / 2 - 0.02, z + 1.0))
            parts.box("Panel" + cut, (0.1, top - mid - 0.04, 1.84), (x, (mid + top) / 2 + 0.02, z + 1.0))
            edge_z = z + 2.07
            parts.box("Speaker" + cut, (0.26, 0.46, 0.34), (side * (W - 0.13), mid + 0.6, edge_z))
            sconce_y = floor_at(edge_z) + 2.5
            parts.box("Sconce" + cut, (0.1, 0.3, 0.14), (side * (W - 0.05), sconce_y, edge_z))
            sconces.append((side, sconce_y, edge_z))
        z += 2.3

    for side in (-1, 1):
        parts.box("Exit", (0.04, 0.22, 0.5), (side * (W - 0.02), 2.6, FRONT + 2.4))
        if side < 0:
            parts.box("Exit", (0.04, 0.22, 0.5), (side * (W - 0.02), LAST_RISE + 2.6, BACK - 1.2))

    s = SCREEN
    def screen_point(u, v):
        x = (u - 0.5) * s["width"]
        z = s["z"] + s["sag"] * (1 - (2 * u - 1) ** 2) * -1 + s["sag"]
        return (x, s["bottom"] + v * s["height"], z)
    parts.grid("Masking", 1, 1, lambda u, v: ((u - 0.5) * (s["width"] + 1.2), s["bottom"] - 0.5 + v * (s["height"] + 1.0), FRONT + 0.02))

    for side in (-1, 1):
        x0 = side * (s["width"] / 2 + 0.2)
        x1 = side * (W - 0.05)
        parts.grid("Curtain", 40, 1, lambda u, v, x0=x0, x1=x1: (
            x0 + (x1 - x0) * u,
            0.5 + v * (HEIGHT - 1.0),
            FRONT + 0.35 + 0.1 * math.sin(u * math.pi * 14),
        ))

    for i, row in enumerate(ROWS):
        for side in (-1, 1):
            curve = bpy.data.curves.new(f"Letter{row}{side}", "FONT")
            curve.body = row
            curve.size = 0.2
            curve.align_x = "CENTER"
            curve.align_y = "CENTER"
            curve.extrude = 0.004
            obj = bpy.data.objects.new(f"Letter{row}{side}", curve)
            bpy.context.collection.objects.link(obj)
            obj.location = to_blender((side * (A + 0.22), row_y(i) + 0.006, row_z(i) - 0.5))
            obj.data.materials.append(mats["Letter"])
            select([obj])
            bpy.ops.object.convert(target="MESH")

    bevels = {"Carpet": 0.01, "Aisle": 0.01, "Stage": 0.01, "Panel": (0.03, 3), "PanelCut": (0.03, 3), "Speaker": 0.02, "SpeakerCut": 0.02, "Trim": 0.008}
    objects = parts.build(mats, bevels)
    letters = [o for o in bpy.context.scene.objects if o.name.startswith("Letter")]
    room = join(objects + letters, "Room")
    smooth(room, 0.6)

    screen_parts = Parts()
    screen_parts.grid("Screen", 48, 1, lambda u, v: (
        (u - 0.5) * s["width"],
        s["bottom"] + v * s["height"],
        s["z"] - s["sag"] * (1 - (2 * u - 1) ** 2),
    ))
    screen = screen_parts.build(mats, {})[0]
    screen.name = "Screen"
    screen.data.uv_layers.new(name="UVMap")
    uv = screen.data.uv_layers[0].data
    for poly in screen.data.polygons:
        for li in poly.loop_indices:
            co = screen.data.vertices[screen.data.loops[li].vertex_index].co
            uv[li].uv = ((co.x / s["width"]) + 0.5, (co.z - s["bottom"]) / s["height"])

    return room, screen, sconces


def place_seats(seat):
    seats = []
    for i, row in enumerate(ROWS):
        for n in range(SEATS_PER_ROW):
            position = (seat_x(n), row_y(i), row_z(i) + 0.12)
            seats.append({"id": f"{row}{n + 1}", "row": row, "number": n + 1, "position": [round(c, 4) for c in position]})
            instance = bpy.data.objects.new(f"SeatInstance{row}{n}", seat.data)
            bpy.context.collection.objects.link(instance)
            instance.location = to_blender(position)
    return seats


def room_lights(sconces):
    s = SCREEN
    for side, y, z in sconces:
        light("SPOT", "SconceUp", (side * (HALF_WIDTH - 0.15), y + 0.15, z), 160, 0xFFC890, target=(side * (HALF_WIDTH - 0.15), y + 3, z), spot=70, radius=0.05)
        light("SPOT", "SconceDown", (side * (HALF_WIDTH - 0.15), y - 0.15, z), 120, 0xFFC890, target=(side * (HALF_WIDTH - 0.15), y - 3, z), spot=60, radius=0.05)
    for x in DOWNLIGHT_X:
        for z in DOWNLIGHT_Z:
            light("SPOT", "Downlight", (x, HEIGHT - 0.05, z), 900, 0xFFDDB8, target=(x, 0, z), spot=55, radius=0.12)
    wash = light("AREA", "ScreenWash", (0, s["bottom"] + s["height"] / 2, s["z"] + 0.4), 1800, 0xFFF1DE, target=(0, 1.5, 12))
    wash.data.size = s["width"] * 0.8


def separate_cutaway(room):
    select([room])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    for name in ("Ceiling", "CeilingGrid", "Vent", "Downlight", "CutawayWall", "Booth", "PanelCut", "SconceCut", "SpeakerCut"):
        room.active_material_index = room.material_slots.find(name)
        bpy.ops.object.material_slot_select()
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    cutaway = next(o for o in bpy.context.selected_objects if o != room)
    cutaway.name = "Cutaway"
    return cutaway


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    configure_cycles(SAMPLES)
    os.makedirs(OUTPUT, exist_ok=True)

    seat = build_seat()
    bake_seat(seat)

    world(0.2)
    room, screen, sconces = build_room()
    seats = place_seats(seat)
    room_lights(sconces)
    unwrap(room, 0.0015)
    bake([room], "room_bake", ROOM_TEXTURE)

    for obj in [o for o in bpy.context.scene.objects if o.name.startswith("SeatInstance")]:
        bpy.data.objects.remove(obj, do_unlink=True)
    cutaway = separate_cutaway(room)

    export([seat], "Seat.usdz")
    export([room, cutaway, screen], "Room.usdz")

    layout = {
        "rows": list(ROWS),
        "seatsPerRow": SEATS_PER_ROW,
        "screen": {"center": [0, SCREEN["bottom"] + SCREEN["height"] / 2, SCREEN["z"] - SCREEN["sag"]], "width": SCREEN["width"], "height": SCREEN["height"]},
        "room": {"halfWidth": HALF_WIDTH, "front": FRONT, "back": BACK, "height": HEIGHT},
        "seats": seats,
    }
    with open(os.path.join(OUTPUT, "layout.json"), "w") as f:
        json.dump(layout, f, separators=(",", ":"))


main()
