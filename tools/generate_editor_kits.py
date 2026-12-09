import math
import os
import re
from dataclasses import dataclass, field
from PIL import Image

ROOT = os.getcwd()
KITS_DIR = os.path.join(ROOT, "scenes", "editor_kits")

UID_RE = re.compile(r'^uid="(uid://[^"]+)"', re.MULTILINE)

# Matches InteriorPropCatalog default scales so every pasted prop lands at 16x16 world scale
S3_SCALES = {
    "tea.png": 0.28,
    "coffee.png": 0.28,
    "beer.png": 0.28,
    "wine_bottle.png": 0.28,
    "wine_glass.png": 0.28,
    "soda_can.png": 0.26,
    "plate.png": 0.36,
    "pan_f1.png": 0.38,
    "pot_f1.png": 0.38,
    "steam_f1.png": 0.42,
}

STORY_SCALES = {
    "toothbrush_mug.png": 0.36,
    "trophy_bronze.png": 0.48,
    "trophy_gold.png": 0.48,
    "trophy_silver.png": 0.48,
    "trophy_golden_ball.png": 0.48,
    "trophy_star.png": 0.48,
    "tin_trophy_taped.png": 0.44,
    "contract_folder.png": 0.55,
    "bakery_tray_croissant.png": 0.56,
    "book_open.png": 0.54,
    "book_angled.png": 0.54,
    "book_tactics.png": 0.54,
    "flour_notebook.png": 0.54,
    "cash_envelope.png": 0.54,
    "medkit_bag.png": 0.66,
}

FOOD_EXTRA_SCALES = {
    "anim": 0.32,
    "bakery": 0.32,
    "drinks": 0.30,
    "meals": 0.34,
    "kitchen": 0.38,
}


@dataclass
class KitItem:
    node_name: str
    res_path: str
    caption: str
    kind: str = "solid"  # "solid" (StaticBody2D), "decor" (Sprite2D), "wall" (Sprite2D z=-2), "rug" (Sprite2D z=-3), "light" (Sprite2D ADD)
    scale: float = 1.0
    hframes: int = 1
    anim_prefix: str = ""
    anim_frames: int = 0
    anim_fps: float = 2.5
    anim_source: str = ""
    anim_tag: str = ""
    anim_strip_frames: int = 0
    no_shadow: bool = False
    z_override: int | None = None
    col_size: tuple[float, float] | None = None
    dark_cell: bool = False


@dataclass
class KitSection:
    group_name: str
    title: str
    subtitle: str
    items: list[KitItem] = field(default_factory=list)
    dark_cells: bool = False


def pascal_name(stem: str) -> str:
    parts = re.split(r"[^A-Za-z0-9]+", stem)
    out = "".join(p[:1].upper() + p[1:] for p in parts if p)
    if not out or out[0].isdigit():
        out = "Prop" + out
    return out


def read_import_uid(res_path: str) -> str:
    rel = res_path.replace("res://", "").replace("/", os.sep)
    imp = os.path.join(ROOT, rel + ".import")
    if os.path.exists(imp):
        with open(imp, "r", encoding="utf-8", errors="ignore") as f:
            m = UID_RE.search(f.read())
            if m:
                return m.group(1)
    return ""


def image_dims(res_path: str) -> tuple[int, int]:
    rel = res_path.replace("res://", "").replace("/", os.sep)
    full = os.path.join(ROOT, rel)
    with Image.open(full) as im:
        return im.size


def fmt_f(v: float) -> str:
    if abs(v - round(v)) < 1e-4:
        return str(int(round(v)))
    return f"{v:.3f}".rstrip("0").rstrip(".")


def compute_collision_size(w: float, h: float, explicit: tuple[float, float] | None) -> tuple[float, float]:
    if explicit is not None:
        return explicit
    cw = max(6.0, round(w * 0.78))
    ch = max(6.0, round(min(h * 0.52, max(8.0, h - 6.0))))
    return (cw, ch)


def write_kit_scene(filename: str, root_name: str, banner_title: str, banner_note: str, sections: list[KitSection]) -> dict:
    # Deduplicate external texture resources and rectangle collision shapes
    ext_map: dict[str, str] = {}
    ext_lines: list[str] = []
    ext_counter = 1

    def get_ext(res_path: str) -> str:
        nonlocal ext_counter
        if res_path not in ext_map:
            eid = f"{ext_counter}_tex"
            ext_counter += 1
            uid = read_import_uid(res_path)
            if uid:
                ext_lines.append(f'[ext_resource type="Texture2D" uid="{uid}" path="{res_path}" id="{eid}"]')
            else:
                ext_lines.append(f'[ext_resource type="Texture2D" path="{res_path}" id="{eid}"]')
            ext_map[res_path] = eid
        return ext_map[res_path]

    sub_lines: list[str] = []
    shape_map: dict[tuple[int, int], str] = {}
    uses_add_mat = any(it.kind == "light" for sec in sections for it in sec.items)
    if uses_add_mat:
        sub_lines.append('[sub_resource type="CanvasItemMaterial" id="Mat_LightAdd"]')
        sub_lines.append("blend_mode = 1")
        sub_lines.append("light_mode = 1")
        sub_lines.append("")

    def get_shape(cw: float, ch: float) -> str:
        key = (int(round(cw)), int(round(ch)))
        if key not in shape_map:
            sid = f"Shape_{key[0]}x{key[1]}"
            sub_lines.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]')
            sub_lines.append(f"size = Vector2({key[0]}, {key[1]})")
            sub_lines.append("")
            shape_map[key] = sid
        return shape_map[key]

    # Measure layout for every section
    pad_x = 24
    cursor_y = 66
    max_board_w = 720

    placed_sections = []
    used_names_global: dict[str, int] = {}

    for sec in sections:
        if not sec.items:
            continue
        item_metrics = []
        max_dw = 16.0
        max_dh = 16.0
        for it in sec.items:
            iw, ih = image_dims(it.res_path)
            fw = iw / max(it.hframes, 1)
            dw = fw * it.scale
            dh = ih * it.scale
            max_dw = max(max_dw, dw)
            max_dh = max(max_dh, dh)
            item_metrics.append((it, dw, dh))

        cell_w = max(int(math.ceil(max_dw)) + 24, 72)
        cell_h = max(int(math.ceil(max_dh)) + 30, 52)
        cols = max(3, min(10, int(740 // cell_w)))
        rows = int(math.ceil(len(item_metrics) / float(cols)))
        sec_w = cols * cell_w + pad_x * 2
        max_board_w = max(max_board_w, sec_w)

        sec_header_y = cursor_y
        grid_y0 = sec_header_y + 26
        placements = []
        used_in_group: dict[str, int] = {}
        for idx, (it, dw, dh) in enumerate(item_metrics):
            r = idx // cols
            c = idx % cols
            cell_x = pad_x + c * cell_w
            cell_y = grid_y0 + r * cell_h
            cx = cell_x + cell_w * 0.5
            cy = cell_y + (cell_h - 16) * 0.5
            # Ensure unique node name inside section group
            base_n = it.node_name
            cnt = used_in_group.get(base_n, 0) + 1
            used_in_group[base_n] = cnt
            final_n = base_n if cnt == 1 else f"{base_n}{cnt}"
            used_names_global[final_n] = used_names_global.get(final_n, 0) + 1
            placements.append((it, final_n, dw, dh, cell_x, cell_y, cx, cy))

        placed_sections.append((sec, sec_header_y, grid_y0, cell_w, cell_h, cols, rows, placements))
        cursor_y = grid_y0 + rows * cell_h + 22

    board_w = max_board_w
    board_h = cursor_y + 16

    # Pre-register all ExtResources & SubResources
    for sec, _, _, _, _, _, _, placements in placed_sections:
        for it, _, dw, dh, _, _, _, _ in placements:
            get_ext(it.res_path)
            if it.kind == "solid":
                cw, ch = compute_collision_size(dw, dh, it.col_size)
                get_shape(cw, ch)

    node_lines: list[str] = []
    node_lines.append(f'[node name="{root_name}" type="Node2D"]')
    node_lines.append("y_sort_enabled = true")
    node_lines.append("")

    # Locked Backdrop (dark canvas + headers + cell cards + captions)
    node_lines.append('[node name="Backdrop" type="Node2D" parent="."]')
    node_lines.append("z_index = -10")
    node_lines.append("z_as_relative = false")
    node_lines.append("metadata/_edit_lock_ = true")
    node_lines.append("")

    node_lines.append('[node name="CanvasBg" type="ColorRect" parent="Backdrop"]')
    node_lines.append("offset_left = 0.0")
    node_lines.append("offset_top = 0.0")
    node_lines.append(f"offset_right = {fmt_f(board_w)}")
    node_lines.append(f"offset_bottom = {fmt_f(board_h)}")
    node_lines.append("color = Color(0.11, 0.13, 0.18, 1)")
    node_lines.append("metadata/_edit_lock_ = true")
    node_lines.append("")

    node_lines.append('[node name="BannerBar" type="ColorRect" parent="Backdrop"]')
    node_lines.append("offset_left = 12.0")
    node_lines.append("offset_top = 10.0")
    node_lines.append(f"offset_right = {fmt_f(board_w - 12)}")
    node_lines.append("offset_bottom = 52.0")
    node_lines.append("color = Color(0.16, 0.22, 0.32, 1)")
    node_lines.append("metadata/_edit_lock_ = true")
    node_lines.append("")

    node_lines.append('[node name="BannerTitle" type="Label" parent="Backdrop"]')
    node_lines.append("offset_left = 20.0")
    node_lines.append("offset_top = 13.0")
    node_lines.append(f"offset_right = {fmt_f(board_w - 20)}")
    node_lines.append("offset_bottom = 32.0")
    node_lines.append("theme_override_colors/font_color = Color(1, 0.89, 0.56, 1)")
    node_lines.append("theme_override_font_sizes/font_size = 10")
    node_lines.append(f'text = "{banner_title}"')
    node_lines.append("metadata/_edit_lock_ = true")
    node_lines.append("")

    node_lines.append('[node name="BannerNote" type="Label" parent="Backdrop"]')
    node_lines.append("offset_left = 20.0")
    node_lines.append("offset_top = 33.0")
    node_lines.append(f"offset_right = {fmt_f(board_w - 20)}")
    node_lines.append("offset_bottom = 49.0")
    node_lines.append("theme_override_colors/font_color = Color(0.76, 0.84, 0.94, 1)")
    node_lines.append("theme_override_font_sizes/font_size = 7")
    node_lines.append(f'text = "{banner_note}"')
    node_lines.append("metadata/_edit_lock_ = true")
    node_lines.append("")

    # Emit Backdrop section headers & cell cards/captions
    for s_idx, (sec, sec_header_y, _, cell_w, cell_h, _, _, placements) in enumerate(placed_sections):
        hdr_bar = f"SecBar_{s_idx}"
        node_lines.append(f'[node name="{hdr_bar}" type="ColorRect" parent="Backdrop"]')
        node_lines.append(f"offset_left = {fmt_f(pad_x - 4)}")
        node_lines.append(f"offset_top = {fmt_f(sec_header_y)}")
        node_lines.append(f"offset_right = {fmt_f(board_w - pad_x + 4)}")
        node_lines.append(f"offset_bottom = {fmt_f(sec_header_y + 20)}")
        node_lines.append("color = Color(0.18, 0.25, 0.36, 0.95)")
        node_lines.append("metadata/_edit_lock_ = true")
        node_lines.append("")

        hdr_lbl = f"SecLbl_{s_idx}"
        node_lines.append(f'[node name="{hdr_lbl}" type="Label" parent="Backdrop"]')
        node_lines.append(f"offset_left = {fmt_f(pad_x)}")
        node_lines.append(f"offset_top = {fmt_f(sec_header_y + 3)}")
        node_lines.append(f"offset_right = {fmt_f(board_w - pad_x)}")
        node_lines.append(f"offset_bottom = {fmt_f(sec_header_y + 19)}")
        node_lines.append("theme_override_colors/font_color = Color(0.95, 0.93, 0.72, 1)")
        node_lines.append("theme_override_font_sizes/font_size = 8")
        node_lines.append(f'text = "{sec.title}  —  {sec.subtitle}"')
        node_lines.append("metadata/_edit_lock_ = true")
        node_lines.append("")

        for p_idx, (it, final_n, dw, dh, cell_x, cell_y, cx, cy) in enumerate(placements):
            card_col = "Color(0.05, 0.06, 0.1, 1)" if (sec.dark_cells or it.dark_cell) else "Color(0.16, 0.19, 0.26, 0.92)"
            card_n = f"Cell_{s_idx}_{p_idx}"
            node_lines.append(f'[node name="{card_n}" type="ColorRect" parent="Backdrop"]')
            node_lines.append(f"offset_left = {fmt_f(cell_x + 2)}")
            node_lines.append(f"offset_top = {fmt_f(cell_y + 2)}")
            node_lines.append(f"offset_right = {fmt_f(cell_x + cell_w - 2)}")
            node_lines.append(f"offset_bottom = {fmt_f(cell_y + cell_h - 2)}")
            node_lines.append(f"color = {card_col}")
            node_lines.append("metadata/_edit_lock_ = true")
            node_lines.append("")

            cap_n = f"Cap_{s_idx}_{p_idx}"
            node_lines.append(f'[node name="{cap_n}" type="Label" parent="Backdrop"]')
            node_lines.append(f"offset_left = {fmt_f(cell_x + 3)}")
            node_lines.append(f"offset_top = {fmt_f(cell_y + cell_h - 17)}")
            node_lines.append(f"offset_right = {fmt_f(cell_x + cell_w - 3)}")
            node_lines.append(f"offset_bottom = {fmt_f(cell_y + cell_h - 2)}")
            node_lines.append("theme_override_colors/font_color = Color(0.8, 0.86, 0.94, 1)")
            node_lines.append("theme_override_font_sizes/font_size = 7")
            node_lines.append(f'text = "{it.caption}"')
            node_lines.append("horizontal_alignment = 1")
            node_lines.append("clip_text = true")
            node_lines.append("metadata/_edit_lock_ = true")
            node_lines.append("")

    # Emit selectable/copyable prop groups & nodes
    total_props = 0
    for sec, _, _, _, _, _, _, placements in placed_sections:
        node_lines.append(f'[node name="{sec.group_name}" type="Node2D" parent="."]')
        node_lines.append("y_sort_enabled = true")
        node_lines.append("")

        for it, final_n, dw, dh, cell_x, cell_y, cx, cy in placements:
            total_props += 1
            eid = get_ext(it.res_path)
            if it.kind == "solid":
                cw, ch = compute_collision_size(dw, dh, it.col_size)
                sid = get_shape(cw, ch)
                col_off_y = round(max(0.0, (dh - ch) * 0.35))
                node_lines.append(f'[node name="{final_n}" type="StaticBody2D" parent="{sec.group_name}"]')
                node_lines.append(f"position = Vector2({fmt_f(cx)}, {fmt_f(cy)})")
                if it.no_shadow:
                    node_lines.append("metadata/no_shadow = true")
                node_lines.append("metadata/_edit_group_ = true")
                node_lines.append("")

                spr_parent = f"{sec.group_name}/{final_n}"
                node_lines.append(f'[node name="Sprite2D" type="Sprite2D" parent="{spr_parent}"]')
                node_lines.append("texture_filter = 1")
                if abs(it.scale - 1.0) > 1e-4:
                    node_lines.append(f"scale = Vector2({fmt_f(it.scale)}, {fmt_f(it.scale)})")
                node_lines.append(f'texture = ExtResource("{eid}")')
                if it.hframes > 1:
                    node_lines.append(f"hframes = {it.hframes}")
                _append_anim_meta(node_lines, it)
                node_lines.append("")

                node_lines.append(f'[node name="CollisionShape2D" type="CollisionShape2D" parent="{spr_parent}"]')
                if abs(col_off_y) > 1e-4:
                    node_lines.append(f"position = Vector2(0, {fmt_f(col_off_y)})")
                node_lines.append(f'shape = SubResource("{sid}")')
                node_lines.append("")
            else:
                node_lines.append(f'[node name="{final_n}" type="Sprite2D" parent="{sec.group_name}"]')
                if it.kind == "light":
                    node_lines.append('material = SubResource("Mat_LightAdd")')
                    node_lines.append("z_index = 6")
                    node_lines.append("z_as_relative = false")
                elif it.kind == "wall":
                    node_lines.append("z_index = -2")
                    node_lines.append("z_as_relative = false")
                elif it.kind == "rug":
                    node_lines.append("z_index = -3")
                    node_lines.append("z_as_relative = false")
                elif it.z_override is not None:
                    node_lines.append(f"z_index = {it.z_override}")
                    node_lines.append("z_as_relative = false")
                node_lines.append("texture_filter = 1")
                node_lines.append(f"position = Vector2({fmt_f(cx)}, {fmt_f(cy)})")
                if abs(it.scale - 1.0) > 1e-4:
                    node_lines.append(f"scale = Vector2({fmt_f(it.scale)}, {fmt_f(it.scale)})")
                node_lines.append(f'texture = ExtResource("{eid}")')
                if it.hframes > 1:
                    node_lines.append(f"hframes = {it.hframes}")
                if it.no_shadow or it.kind in ("rug", "light", "wall"):
                    node_lines.append("metadata/no_shadow = true")
                _append_anim_meta(node_lines, it)
                node_lines.append("")

    os.makedirs(KITS_DIR, exist_ok=True)
    out_path = os.path.join(KITS_DIR, filename)
    header = "[gd_scene format=3]\n\n"
    content = header + "\n".join(ext_lines) + "\n\n"
    if sub_lines:
        content += "\n".join(sub_lines) + "\n"
    content += "\n".join(node_lines) + "\n"
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(content)

    return {"file": filename, "props": total_props, "sections": len(placed_sections), "size": (board_w, board_h)}


def _append_anim_meta(lines: list[str], it: KitItem) -> None:
    if it.anim_prefix:
        lines.append(f'metadata/anim_prefix = "{it.anim_prefix}"')
        lines.append(f"metadata/anim_frames = {it.anim_frames}")
        lines.append(f"metadata/anim_fps = {fmt_f(it.anim_fps)}")
        lines.append(f'metadata/anim_source = "{it.anim_source}"')
        tag = it.anim_tag if it.anim_tag else it.anim_prefix.split("/")[-1]
        lines.append(f'metadata/anim_tag = "{tag}"')
    elif it.anim_strip_frames > 1:
        lines.append(f"metadata/anim_strip_frames = {it.anim_strip_frames}")
        lines.append(f"metadata/anim_fps = {fmt_f(it.anim_fps)}")
        tag = it.anim_tag if it.anim_tag else it.node_name.lower()
        lines.append(f'metadata/anim_tag = "{tag}"')


def list_pngs(rel_dir: str) -> list[str]:
    full = os.path.join(ROOT, rel_dir.replace("/", os.sep))
    if not os.path.isdir(full):
        return []
    return sorted(f for f in os.listdir(full) if f.lower().endswith(".png"))


def build_all_kits() -> list[dict]:
    results = []

    # ==========================================================================
    # KIT 01: ALL ANIMATED PROPS & ANIMATED LIGHTS (1.1 + 1.2 + 1.3)
    # ==========================================================================
    k1_interiors = KitSection(
        "InteriorsAnim",
        "1. IC MEKAN ANIMASYONLU OBJELER (interiors/anim)",
        "Kopyala -> Oda sahnesinde Props veya Visuals altina yapistir (otomatik canlanir!)",
        [
            KitItem("CandleStand", "res://assets/sprites/interiors/anim/candle_stand_f1.png", "candle_stand 3f", "decor", anim_prefix="candle_stand", anim_frames=3, anim_fps=4.0, anim_source="interiors"),
            KitItem("DeskCRT", "res://assets/sprites/interiors/anim/desk_crt_f1.png", "desk_crt 2f", "solid", anim_prefix="desk_crt", anim_frames=2, anim_fps=2.2, anim_source="interiors"),
            KitItem("DeskMonitor", "res://assets/sprites/interiors/anim/desk_monitor_f1.png", "desk_monitor 3f", "decor", anim_prefix="desk_monitor", anim_frames=3, anim_fps=2.4, anim_source="interiors"),
            KitItem("Fireplace", "res://assets/sprites/interiors/anim/fireplace_f1.png", "fireplace 4f", "wall", anim_prefix="fireplace", anim_frames=4, anim_fps=6.0, anim_source="interiors"),
            KitItem("ServerRack", "res://assets/sprites/interiors/anim/server_rack_f1.png", "server_rack 3f", "solid", anim_prefix="server_rack", anim_frames=3, anim_fps=3.5, anim_source="interiors"),
            KitItem("Shower", "res://assets/sprites/interiors/anim/shower_f1.png", "shower 3f", "solid", anim_prefix="shower", anim_frames=3, anim_fps=3.0, anim_source="interiors", no_shadow=True),
            KitItem("TVStand", "res://assets/sprites/interiors/anim/tv_stand_f1.png", "tv_stand 4f", "solid", anim_prefix="tv_stand", anim_frames=4, anim_fps=3.0, anim_source="interiors"),
            KitItem("VendingMachine", "res://assets/sprites/interiors/anim/vending_machine_f1.png", "vending 2f", "solid", anim_prefix="vending_machine", anim_frames=2, anim_fps=1.8, anim_source="interiors"),
            KitItem("WallClock", "res://assets/sprites/interiors/anim/wall_clock_f1.png", "wall_clock 4f", "wall", anim_prefix="wall_clock", anim_frames=4, anim_fps=1.5, anim_source="interiors"),
            KitItem("Washer", "res://assets/sprites/interiors/anim/washer_f1.png", "washer 4f", "solid", anim_prefix="washer", anim_frames=4, anim_fps=2.8, anim_source="interiors", no_shadow=True),
            KitItem("WaterCooler", "res://assets/sprites/interiors/anim/water_cooler_f1.png", "water_cooler 3f", "solid", anim_prefix="water_cooler", anim_frames=3, anim_fps=2.2, anim_source="interiors"),
        ],
    )
    k1_extra_anim = KitSection(
        "OfficeFoodPixel16Anim",
        "2. YENI ANIMASYONLU PROPLAR (Office, Pixel16, Food, Match)",
        "InteriorSceneLoader artik pixel16 / office_home / food_extra / strip animasyonlarini otomatik oynatir",
        [
            KitItem("SlidingDoor", "res://assets/sprites/props/office_home/anim/sliding_door_f1.png", "sliding_door 4f", "wall", anim_prefix="sliding_door", anim_frames=4, anim_fps=3.0, anim_source="office_home"),
            KitItem("StoneFireplace", "res://assets/sprites/pixel16/interiors/stone_fireplace_f1.png", "stone_fire 5f", "solid", anim_prefix="interiors/stone_fireplace", anim_frames=5, anim_fps=5.5, anim_source="pixel16"),
            KitItem("CoffeeSteaming", "res://assets/sprites/props/food_extra/anim/coffee_steaming_f1.png", "coffee_steam 4f", "decor", scale=0.32, anim_prefix="coffee_steaming", anim_frames=4, anim_fps=3.2, anim_source="food_extra"),
            KitItem("PanFrying", "res://assets/sprites/sprint3/food/pan_f1.png", "pan_frying 4f", "decor", scale=0.38, anim_prefix="food/pan", anim_frames=4, anim_fps=4.0, anim_source="sprint3"),
            KitItem("PotBoiling", "res://assets/sprites/sprint3/food/pot_f1.png", "pot_boiling 4f", "decor", scale=0.38, anim_prefix="food/pot", anim_frames=4, anim_fps=4.0, anim_source="sprint3"),
            KitItem("FoodSteam", "res://assets/sprites/sprint3/food/steam_f1.png", "steam 4f", "decor", scale=0.42, anim_prefix="food/steam", anim_frames=4, anim_fps=3.5, anim_source="sprint3"),
            KitItem("CornerFlagAnim", "res://assets/sprites/match/corner_flag.png", "corner_flag 3f", "decor", hframes=3, anim_strip_frames=3, anim_fps=5.0, anim_tag="corner_flag"),
        ],
    )
    k1_town_anim = KitSection(
        "TownModernAnim",
        "3. DIS MEKAN CANLI OBJELER (town_modern/anim)",
        "Guvercinler, trafik isigi ve meydan cesmesi",
        [
            KitItem("PigeonLeft", "res://assets/sprites/props/town_modern/anim/pigeon_left_f1.png", "pigeon_left 2f", "decor", anim_prefix="pigeon_left", anim_frames=2, anim_fps=3.0, anim_source="town_modern"),
            KitItem("PigeonRight", "res://assets/sprites/props/town_modern/anim/pigeon_right_f1.png", "pigeon_right 2f", "decor", anim_prefix="pigeon_right", anim_frames=2, anim_fps=3.0, anim_source="town_modern"),
            KitItem("TrafficLight", "res://assets/sprites/props/town_modern/anim/traffic_light_f1.png", "traffic_light 3f", "solid", anim_prefix="traffic_light", anim_frames=3, anim_fps=0.8, anim_source="town_modern"),
            KitItem("TownFountain", "res://assets/sprites/props/town_modern/anim/fountain_f1.png", "fountain 3f", "solid", anim_prefix="fountain", anim_frames=3, anim_fps=4.0, anim_source="town_modern"),
        ],
    )
    k1_lights = KitSection(
        "LightsAnim",
        "4. ANIMASYONLU 2D ISIKLAR (lights/anim — ADD Blend Hazir!)",
        "Titreyen floresan (banyo/soyunma odasi!), alarm, polis isigi, mum, atesbocegi, somine pariltisi",
        [
            KitItem("FluorescentLight", "res://assets/sprites/lights/anim/fluorescent_f1.png", "fluorescent 12f", "light", scale=0.42, anim_prefix="fluorescent", anim_frames=12, anim_fps=8.0, anim_source="lights"),
            KitItem("AlarmLight", "res://assets/sprites/lights/anim/alarm_f1.png", "alarm 8f", "light", scale=0.38, anim_prefix="alarm", anim_frames=8, anim_fps=7.0, anim_source="lights"),
            KitItem("PoliceLight", "res://assets/sprites/lights/anim/police_f1.png", "police 8f", "light", scale=0.34, anim_prefix="police", anim_frames=8, anim_fps=8.0, anim_source="lights"),
            KitItem("CandleGlow", "res://assets/sprites/lights/anim/candle_f1.png", "candle 8f", "light", scale=0.65, anim_prefix="candle", anim_frames=8, anim_fps=6.0, anim_source="lights"),
            KitItem("FirefliesGlow", "res://assets/sprites/lights/anim/fireflies_f1.png", "fireflies 12f", "light", scale=0.45, anim_prefix="fireflies", anim_frames=12, anim_fps=6.0, anim_source="lights"),
            KitItem("FireplaceGlow", "res://assets/sprites/lights/anim/fireplace_glow_f1.png", "fireplace 8f", "light", scale=0.35, anim_prefix="fireplace_glow", anim_frames=8, anim_fps=6.0, anim_source="lights"),
        ],
        dark_cells=True,
    )
    results.append(write_kit_scene(
        "01_animated_props_and_lights.tscn",
        "KitAnimatedPropsAndLights",
        "KIT 01 — TUM ANIMASYONLU OBJELER & 2D ISIKLAR",
        "Bir dugumu sec -> Ctrl+C -> Oda sahnesinde Props/Visuals altina Ctrl+V yapistir. Backdrop kilitlidir, kopyalanmaz.",
        [k1_interiors, k1_extra_anim, k1_town_anim, k1_lights],
    ))

    # ==========================================================================
    # KIT 02: GRIDWRIGHT MODERN OFFICE & HOME (1.3)
    # ==========================================================================
    wall_items = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/office_home/wall/{fn}", os.path.splitext(fn)[0], "wall")
        for fn in list_pngs("assets/sprites/props/office_home/wall")
    ]
    furn_items = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/office_home/furniture/{fn}", os.path.splitext(fn)[0], "solid")
        for fn in list_pngs("assets/sprites/props/office_home/furniture")
    ]
    results.append(write_kit_scene(
        "02_office_and_home_modern.tscn",
        "KitOfficeAndHomeModern",
        "KIT 02 — MODERN OFIS, KLINIK, KULUP & EV DEKORU (1.3)",
        "Duvar objeleri (z=-2, golgesiz) Visuals altina, mobilyalar (StaticBody2D + carpisma) Props altina kopyalanmaya hazirdir.",
        [
            KitSection("WallDecor", "1. DUVAR OBJELERI (Klima, Ayna, Mantar Pano, Exit, Yangin Tupu, Menu, Beyaz Tahta)", "Sprite2D z=-2 — Visuals altina yapistir", wall_items),
            KitSection("OfficeHomeFurniture", "2. OFIS, KAFE & EV MOBILYALARI (Fotokopi, Resepsiyon, Dosya Dolabi, Masa, Koltuk)", "StaticBody2D + carpisma hazir — Props altina yapistir", furn_items),
        ],
    ))

    # ==========================================================================
    # KIT 03: PIXEL16 INTERIORS & RUGS (1.2 — 137 props!)
    # ==========================================================================
    p16_int_files = list_pngs("assets/sprites/pixel16/interiors")
    sofas_chairs, beds, lamps_clocks, plants, tables_shelves, wall_small = [], [], [], [], [], []
    for fn in p16_int_files:
        if fn.startswith("stone_fireplace_f") and fn != "stone_fireplace_f1.png":
            continue
        stem = os.path.splitext(fn)[0]
        res = f"res://assets/sprites/pixel16/interiors/{fn}"
        if stem.startswith(("sofa_", "armchair_")):
            sofas_chairs.append(KitItem(pascal_name(stem), res, stem, "solid"))
        elif stem.startswith("bed_"):
            beds.append(KitItem(pascal_name(stem), res, stem, "solid"))
        elif stem == "stone_fireplace_f1":
            lamps_clocks.append(KitItem("StoneFireplace", res, "stone_fire 5f", "solid", anim_prefix="interiors/stone_fireplace", anim_frames=5, anim_fps=5.5, anim_source="pixel16"))
        elif stem.startswith(("floor_lamp", "table_lamp", "grandfather_clock")):
            kind = "decor" if stem.startswith("table_lamp") else "solid"
            lamps_clocks.append(KitItem(pascal_name(stem), res, stem, kind))
        elif stem.startswith("plant_"):
            kind = "wall" if "hanging" in stem else "solid"
            plants.append(KitItem(pascal_name(stem), res, stem, kind))
        elif stem.startswith(("painting_", "shelf_wall")):
            wall_small.append(KitItem(pascal_name(stem), res, stem, "wall"))
        elif stem.startswith(("book_", "letter_", "papers_")):
            wall_small.append(KitItem(pascal_name(stem), res, stem, "decor"))
        else:
            tables_shelves.append(KitItem(pascal_name(stem), res, stem, "solid"))

    rugs_items, poufs_items = [], []
    for fn in list_pngs("assets/sprites/pixel16/rugs"):
        stem = os.path.splitext(fn)[0]
        res = f"res://assets/sprites/pixel16/rugs/{fn}"
        if stem.startswith(("pouf_", "cushion_")):
            poufs_items.append(KitItem(pascal_name(stem), res, stem, "solid" if stem.startswith("pouf_") else "decor"))
        else:
            rugs_items.append(KitItem(pascal_name(stem), res, stem, "rug"))

    results.append(write_kit_scene(
        "03_pixel16_furniture_and_rugs.tscn",
        "KitPixel16FurnitureAndRugs",
        "KIT 03 — PIXEL16 EV MOBILYALARI, BITKILER, LAMBALAR & HALILAR (1.2)",
        "137 hazir Pixel16 objesi: Halilar carpismasiz (z=-3), duvar tablolari (z=-2), mobilyalar StaticBody2D hazir.",
        [
            KitSection("SofasAndArmchairs", "1. KANEPELER & KOLTUKLAR (6 Renk x 3 Yon)", "Ev, kafe, kulup lobisi ve arkadas evleri icin", sofas_chairs),
            KitSection("Beds", "2. YATAKLAR (12 Tek/Cift Kisilik Varyant)", "1+0, 2+1, Bahceli, Villa ve Arkadas Evleri", beds),
            KitSection("LampsAndFireplace", "3. LAMBADERLER, ABAJURLAR, SAAT & SOMINE", "Sicak oda aydinlatmasi & 5 kare animasyonlu tas somine", lamps_clocks),
            KitSection("Plants", "4. SAKSI & SARMASIK BITKILERI (14 Adet)", "Odalara aninda canlilik katar", plants),
            KitSection("TablesShelvesChairs", "5. MASALAR, KITAPLIKLAR, SANDALYELER & TABURELER", "Oda ici temel mobilyalar", tables_shelves),
            KitSection("WallAndTableDecor", "6. TABLOLAR, DUVAR RAFLARI, KITAPLAR & EVRAKLAR", "Duvar/masa ustu ince detaylar", wall_small),
            KitSection("RugsAndDoormats", "7. HALILAR & PASPASLAR (Carpismasiz z=-3)", "Oyuncunun ustunden rahatca yuruyebilecegi zemin dokusu", rugs_items),
            KitSection("PoufsAndCushions", "8. PUFLAR & MINDERLER", "Oturma kosesi detaylari", poufs_items),
        ],
    ))

    # ==========================================================================
    # KIT 04: PIXEL16 KITCHEN (25) & PUB / BAR (24) (1.2)
    # ==========================================================================
    pub_solid, pub_tabletop = [], []
    for fn in list_pngs("assets/sprites/pixel16/pub"):
        stem = os.path.splitext(fn)[0]
        res = f"res://assets/sprites/pixel16/pub/{fn}"
        if stem.startswith(("bottle_", "mug_", "plate_")):
            pub_tabletop.append(KitItem(pascal_name(stem), res, stem, "decor"))
        else:
            pub_solid.append(KitItem(pascal_name(stem), res, stem, "solid"))

    kit_solid, kit_tabletop = [], []
    for fn in list_pngs("assets/sprites/pixel16/kitchen"):
        stem = os.path.splitext(fn)[0]
        res = f"res://assets/sprites/pixel16/kitchen/{fn}"
        if stem.startswith(("dining_table", "basket_empty_stack")):
            kit_solid.append(KitItem(pascal_name(stem), res, stem, "solid"))
        else:
            kit_tabletop.append(KitItem(pascal_name(stem), res, stem, "decor"))

    results.append(write_kit_scene(
        "04_pixel16_kitchen_and_pub.tscn",
        "KitPixel16KitchenAndPub",
        "KIT 04 — PIXEL16 BAR, PUB, KAFE & MUTFAK SETI (1.2)",
        "Gece Kulubu, Kose Kahve / Pub, Bistro ve ev mutfaklari icin 49 hazir obje.",
        [
            KitSection("PubBarFurniture", "1. BAR TEZGAHLARI, ARKA RAF, FICI & PUB MASALARI", "StaticBody2D + carpisma hazir", pub_solid),
            KitSection("PubTabletop", "2. BAR SISELERI, BIRA BARDAKLARI & SERVIS TABAKLARI", "Tezgah/masa ustu carpismasiz Sprite2D", pub_tabletop),
            KitSection("KitchenFurniture", "3. MUTFAK MASALARI (6 Kisilik Yatay/Dikey)", "StaticBody2D + carpisma hazir", kit_solid),
            KitSection("KitchenTabletop", "4. MUTFAK GERECLERI, SEPETLER, TAVA & TABAKLAR", "Tezgah/masa ustu carpismasiz Sprite2D", kit_tabletop),
        ],
    ))

    # ==========================================================================
    # KIT 05: FOOD & CAFE DECOR (1.2 sprint3/food + 1.3 Gridwright Food — ALL pre-scaled!)
    # ==========================================================================
    f_anim = [
        KitItem("CoffeeSteaming", "res://assets/sprites/props/food_extra/anim/coffee_steaming_f1.png", "coffee_steam 4f", "decor", scale=0.32, anim_prefix="coffee_steaming", anim_frames=4, anim_fps=3.2, anim_source="food_extra"),
        KitItem("PanFrying", "res://assets/sprites/sprint3/food/pan_f1.png", "pan 4f", "decor", scale=0.38, anim_prefix="food/pan", anim_frames=4, anim_fps=4.0, anim_source="sprint3"),
        KitItem("PotBoiling", "res://assets/sprites/sprint3/food/pot_f1.png", "pot 4f", "decor", scale=0.38, anim_prefix="food/pot", anim_frames=4, anim_fps=4.0, anim_source="sprint3"),
        KitItem("SteamLoop", "res://assets/sprites/sprint3/food/steam_f1.png", "steam 4f", "decor", scale=0.42, anim_prefix="food/steam", anim_frames=4, anim_fps=3.5, anim_source="sprint3"),
    ]
    f_bakery = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/food_extra/bakery/{fn}", os.path.splitext(fn)[0], "decor", scale=FOOD_EXTRA_SCALES["bakery"])
        for fn in list_pngs("assets/sprites/props/food_extra/bakery")
    ]
    f_drinks = []
    for fn in ("tea.png", "coffee.png", "beer.png", "wine_bottle.png", "wine_glass.png", "soda_can.png", "plate.png"):
        stem = os.path.splitext(fn)[0]
        f_drinks.append(KitItem(pascal_name(stem), f"res://assets/sprites/sprint3/food/{fn}", stem, "decor", scale=S3_SCALES.get(fn, 0.28)))
    for fn in list_pngs("assets/sprites/props/food_extra/drinks"):
        stem = os.path.splitext(fn)[0]
        f_drinks.append(KitItem(pascal_name(stem), f"res://assets/sprites/props/food_extra/drinks/{fn}", stem, "decor", scale=FOOD_EXTRA_SCALES["drinks"]))
    f_meals = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/food_extra/meals/{fn}", os.path.splitext(fn)[0], "decor", scale=FOOD_EXTRA_SCALES["meals"])
        for fn in list_pngs("assets/sprites/props/food_extra/meals")
    ]
    f_kitchen = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/food_extra/kitchen/{fn}", os.path.splitext(fn)[0], "decor", scale=FOOD_EXTRA_SCALES["kitchen"])
        for fn in list_pngs("assets/sprites/props/food_extra/kitchen")
    ]
    results.append(write_kit_scene(
        "05_food_and_cafe_decor.tscn",
        "KitFoodAndCafeDecor",
        "KIT 05 — KAFE, FIRIN, YEMEK & ICECEK DEKORLARI (1.2 + 1.3)",
        "Tumu 32x32 -> 16x16 masa olcegine (0.28..0.38) InteriorPropCatalog standardiyla hazir olceklenmistir!",
        [
            KitSection("AnimatedFood", "1. CANLI / BUHARLI KAFE & MUTFAK OBJELERI", "Tuten kahve, cizirdayan tava, kaynayan tencere, buhar", f_anim),
            KitSection("BakeryAndPastries", "2. EKMEK, KRUVASAN, KEK, DONUT & PASTA (25 Adet)", "Gol Kafe & Bistro vitrin/masa ustu", f_bakery),
            KitSection("Drinks", "3. SICAK & SOGUK ICECEKLER (15 Adet)", "Cay, kahve, limonata, milkshake, bira, sarap", f_drinks),
            KitSection("Meals", "4. SICAK YEMEKLER & ATISTIRMALIKLAR (17 Adet)", "Kahvalti, tost, burger, kebap, makarna, corba", f_meals),
            KitSection("KitchenAndStaples", "5. CAYDANLIK, PEYNIR, BAL, RECETELIK & KILER (13 Adet)", "Ev mutfagi & Kose Kahve tezgahi", f_kitchen),
        ],
    ))

    # ==========================================================================
    # KIT 06: TOWN OUTDOOR, AWNINGS, ROOF, PIXEL16 MARKET & NATURE (1.2 + 1.3)
    # ==========================================================================
    t_street = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/town_modern/{fn}", os.path.splitext(fn)[0], "decor" if fn in ("drain.png", "manhole.png") else "solid")
        for fn in list_pngs("assets/sprites/props/town_modern")
    ]
    t_awnings = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/town_modern/awnings/{fn}", os.path.splitext(fn)[0], "decor")
        for fn in list_pngs("assets/sprites/props/town_modern/awnings")
    ] + [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/town_modern/signs/{fn}", os.path.splitext(fn)[0], "decor")
        for fn in list_pngs("assets/sprites/props/town_modern/signs")
    ]
    t_roof = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/town_modern/roof/{fn}", os.path.splitext(fn)[0], "decor")
        for fn in list_pngs("assets/sprites/props/town_modern/roof")
    ]
    p16_market = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/pixel16/market/{fn}", os.path.splitext(fn)[0], "solid")
        for fn in list_pngs("assets/sprites/pixel16/market")
    ]
    p16_nature = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/pixel16/nature/{fn}", os.path.splitext(fn)[0], "decor" if fn.startswith(("flowers_", "flower_", "lilypad_", "grass_", "water_reeds", "bridge_")) else "solid")
        for fn in list_pngs("assets/sprites/pixel16/nature")
    ]
    results.append(write_kit_scene(
        "06_town_outdoor_and_nature.tscn",
        "KitTownOutdoorAndNature",
        "KIT 06 — KASABA SOKAK, TENTE, CATI, PAZAR & DOGA (1.2 + 1.3)",
        "Bisiklet, posta kutusu, parkmetre, yangin muslugu, tenteler, pazar tezgahlari ve Pixel16 agac/cicekler.",
        [
            KitSection("TownStreetProps", "1. MODERN SOKAK OBJELERI (26 Adet)", "Bisiklet, posta kutusu, parkmetre, geri donusum, yangin muslugu, bariyer, lamba", t_street),
            KitSection("ShopAwningsAndSigns", "2. DUKKAN TENTELERI (12) & MINI TABELALAR (6)", "Bina cepheleri ve kapilarin ustune", t_awnings),
            KitSection("RoofProps", "3. CATI DETAYLARI (8 Adet)", "Klima, anten, uydu, gunes paneli, su deposu", t_roof),
            KitSection("Pixel16Market", "4. PIXEL16 PAZAR, KASA, FICI & PARK BANKLARI (28 Adet)", "Meydan, sahil ve arka sokak dokusu", p16_market),
            KitSection("Pixel16Nature", "5. PIXEL16 AGACLAR, CALILAR, CICEKLER & KAYALAR (46 Adet)", "Park, bahceli ev ve sahil kordonu", p16_nature),
        ],
    ))

    # ==========================================================================
    # KIT 07: SECTION 1.1 SENIN CIZIMLERIN + MEINS EXPORTS
    # ==========================================================================
    match_items = [
        KitItem("MiniGoal", "res://assets/sprites/match/mini_goal.png", "mini_goal 32x48", "solid", col_size=(28, 12)),
        KitItem("Goal64", "res://assets/sprites/props/meins_export/goal_64.png", "goal_64 (Meins)", "solid", col_size=(54, 18)),
        KitItem("FreekickDummy", "res://assets/sprites/match/freekick_dummy.png", "freekick_dummy", "solid", col_size=(12, 10)),
        KitItem("TrainingCone", "res://assets/sprites/match/training_cone.png", "cone (0.56)", "solid", scale=0.56, col_size=(8, 8)),
        KitItem("CornerFlag", "res://assets/sprites/match/corner_flag.png", "corner_flag 3f", "decor", hframes=3, anim_strip_frames=3, anim_fps=5.0, anim_tag="corner_flag"),
        KitItem("PitchStretcher", "res://assets/sprites/props/story/pitch_stretcher.png", "stretcher 32x16", "solid", col_size=(26, 10)),
        KitItem("SoccerBallSpin", "res://assets/sprites/match/soccer_ball_spin.png", "ball_spin 4f", "decor", hframes=4, anim_strip_frames=4, anim_fps=6.0, anim_tag="ball_spin"),
        KitItem("BallSmall", "res://assets/sprites/props/meins_export/ball_small.png", "top (Meins)", "decor", scale=0.65),
        KitItem("NSSBallBig", "res://assets/sprites/match/nss_ball_big.png", "nss_ball_big", "decor", scale=0.55),
        KitItem("NSSReticle", "res://assets/sprites/match/nss_reticle.png", "nss_reticle", "decor"),
    ]
    story_items = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/props/story/{fn}", os.path.splitext(fn)[0], "decor", scale=STORY_SCALES.get(fn, 1.0))
        for fn in list_pngs("assets/sprites/props/story")
        if fn != "pitch_stretcher.png"
    ]
    meins_items = [
        KitItem("Whistle", "res://assets/sprites/props/meins_export/whistle.png", "whistle (duduk)", "decor"),
        KitItem("WallPainting", "res://assets/sprites/props/meins_export/wall_painting.png", "wall_painting", "wall"),
        KitItem("BusIcon", "res://assets/sprites/props/meins_export/bus_icon.png", "bus_icon", "decor"),
        KitItem("EmblesStrip", "res://assets/sprites/props/meins_export/embles_strip.png", "embles (6 arma)", "decor"),
        KitItem("DuckSprite0009", "res://assets/sprites/props/meins_export/sprite_0009.png", "0009 (ordek)", "decor", scale=0.65),
        KitItem("RedNotebook0010", "res://assets/sprites/props/meins_export/sprite_0010.png", "0010 (defter)", "decor", scale=0.65),
        KitItem("FishSprite0011", "res://assets/sprites/props/meins_export/sprite_0011.png", "0011 (balik)", "decor", scale=0.65),
    ]
    results.append(write_kit_scene(
        "07_story_match_and_meins.tscn",
        "KitStoryMatchAndMeins",
        "KIT 07 — SENIN CIZIMLERIN: MAC, HIKAYE PROPLARI & MEINS EXPORTLARI (1.1)",
        "mini_goal.png halisaha icin hazir! Meins .aseprite dosyalarin (duduk, duvar tablosu, otobus, ordek, defter) PNG'ye cikarildi.",
        [
            KitSection("MatchAndTraining", "1. MAC & ANTRENMAN CIZIMLERIN (10 Adet)", "mini_goal.png halisahadaki beyaz ColorRect kalelerin yerine hazir!", match_items),
            KitSection("StoryAndTrophies", "2. HIKAYE & KUPA PROPLARI (16 Adet — Olceklenmis)", "InteriorPropCatalog.STORY_DEFAULT_SCALES uygulanmis halde", story_items),
            KitSection("MeinsExports", "3. MEINS .ASEPRITE EXPORTLARI (7 Yeni PNG)", "assets/sprites/props/meins_export/ altinda", meins_items),
        ],
    ))

    # ==========================================================================
    # KIT 08: UI ICONS, WEATHER, PORTRAIT NEW LAYERS, CARDS & DECKBUILDER SHOWCASE
    # ==========================================================================
    cozy_items = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/icons/ui_cozy/{fn}", os.path.splitext(fn)[0], "decor")
        for fn in list_pngs("assets/sprites/icons/ui_cozy")
    ]
    wx_items = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/weather/icons_anim/{fn}", os.path.splitext(fn)[0].replace("icon_", ""), "decor", hframes=8, anim_strip_frames=8, anim_fps=6.0)
        for fn in list_pngs("assets/sprites/weather/icons_anim")
    ]
    p_acc_head = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/portraits/layers/accessory/{fn}", os.path.splitext(fn)[0].replace("acc_", ""), "decor", scale=0.6)
        for fn in ("acc_bandage_beige.png", "acc_scar_red.png", "acc_earrings_gold.png", "acc_earrings_silver.png", "acc_monocle_gold.png", "acc_eyepatch_black.png")
    ] + [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/portraits/layers/headwear/{fn}", os.path.splitext(fn)[0].replace("head_", ""), "decor", scale=0.6)
        for fn in list_pngs("assets/sprites/portraits/layers/headwear")
    ]
    p_outfits = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/portraits/layers/outfit/{fn}", os.path.splitext(fn)[0].replace("outfit_", ""), "decor", scale=0.6)
        for fn in (
            "outfit_labcoat_white.png", "outfit_chef_white.png", "outfit_chef_black.png",
            "outfit_suit_brown.png", "outfit_shirt_tie_blue_navy.png", "outfit_shirt_tie_white_black.png",
            "outfit_police_navy.png", "outfit_tshirt_black.png", "outfit_tshirt_green.png",
            "outfit_tshirt_yellow.png", "outfit_uniform_grey.png", "outfit_uniform_navy.png",
            "outfit_uniform_red.png", "outfit_uniform_teal.png",
        )
    ]
    cards_showcase = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/playing_cards/backs/{fn}", os.path.splitext(fn)[0].replace("back_", ""), "decor")
        for fn in list_pngs("assets/sprites/playing_cards/backs")[:12]
    ] + [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/playing_cards/chips/{fn}", os.path.splitext(fn)[0].replace("chip_", ""), "decor")
        for fn in (
            "chip_value_1_white.png", "chip_value_5_red.png", "chip_value_10_blue.png",
            "chip_value_25_green.png", "chip_value_50_orange.png", "chip_value_100_black.png",
            "chip_value_500_purple.png", "chip_value_1K_yellow.png",
            "chip_stack_red_8.png", "chip_stack_green_8.png", "chip_stack_yellow_8.png", "chip_stack_purple_8.png",
        )
    ] + [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/playing_cards/tables/{fn}", os.path.splitext(fn)[0], "decor", scale=0.6)
        for fn in ("button_dealer.png", "felt_green.png", "felt_red.png", "felt_blue.png", "felt_charcoal.png")
    ] + [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/playing_cards/dice/{fn}", os.path.splitext(fn)[0].replace("d6_small_", ""), "decor")
        for fn in ("d6_small_white_1.png", "d6_small_white_6.png", "d6_small_red_5.png", "d6_small_black_6.png")
    ]
    db_showcase = [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/card_ui/frames/{fn}", os.path.splitext(fn)[0].replace("card_", ""), "decor", scale=0.55)
        for fn in (
            "card_attack_common.png", "card_attack_rare.png", "card_attack_epic.png", "card_attack_legendary.png",
            "card_skill_common.png", "card_skill_rare.png", "card_skill_epic.png", "card_skill_legendary.png",
            "card_power_common.png", "card_power_rare.png", "card_power_epic.png", "card_power_legendary.png",
            "card_curse_common.png", "card_curse_rare.png", "card_back.png",
        )
    ] + [
        KitItem(pascal_name(os.path.splitext(fn)[0]), f"res://assets/sprites/card_ui/relics/{fn}", os.path.splitext(fn)[0].replace("relic_", ""), "decor")
        for fn in list_pngs("assets/sprites/card_ui/relics")
    ]
    results.append(write_kit_scene(
        "08_ui_portraits_and_cards_showcase.tscn",
        "KitUIPortraitsAndCardsShowcase",
        "KIT 08 — COZY UI, HAVA IKONLARI, PORTRE KATMANLARI & KART/ZAR VITRINI (1.3)",
        "Secim & inceleme vitrini: Dosyalar assets/sprites/ altina aktarildi (kod degisikligi yok, istedigin zaman baglayabilirsin).",
        [
            KitSection("CozyUIIcons", "1. COZY UI IKONLARI (24 Adet — assets/sprites/icons/ui_cozy/)", "map, journal, settings, sound, music, bag, gift, close, check vb.", cozy_items),
            KitSection("WeatherAnimatedIcons", "2. 8 KARE ANIMASYONLU HAVA IKONLARI (21 Serit — weather/icons_anim/)", "Her biri hframes=8 serit (ilk kare onizlemesi)", wx_items),
            KitSection("PortraitAccAndHeadwear", "3. YENI PORTRE AKSESUAR & SAPKALARI (22 Adet — portraits/layers/)", "Yara bandi, yuz izi, kupe, bere, sapka, kulaklik, ascilik, baret", p_acc_head),
            KitSection("PortraitNewOutfits", "4. YENI PORTRE KIYAFETLERI (14 Adet — portraits/layers/outfit/)", "Doktor onlugu, asci, polis, yeni takim/tisort/uniforma (+30 sac & 6 sakal klasorde)", p_outfits),
            KitSection("CardsChipsTablesDice", "5. KART ARKALARI (30), CIPLER (40), MASALAR (10) & ZARLAR (18)", "Ornek vitrin — tam set assets/sprites/playing_cards/ altinda", cards_showcase),
            KitSection("DeckbuilderFramesAndRelics", "6. DECKBUILDER KART CERCEVELERI (41) & RELIK IKONLARI (12)", "Antrenman destesi ve mini-oyunlar icin — assets/sprites/card_ui/", db_showcase),
        ],
    ))

    return results


if __name__ == "__main__":
    res = build_all_kits()
    print(f"EDITOR_KITS_GENERATED_OK count={len(res)}")
    for r in res:
        print(f"  {r['file']}: {r['props']} nodes, {r['sections']} sections, board={r['size'][0]}x{r['size'][1]}")
