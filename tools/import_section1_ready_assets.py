import json
import os
import shutil
import struct
import zlib
from PIL import Image

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()


def copy_raw(abs_src: str, rel_dst: str) -> str:
    if not os.path.exists(abs_src):
        raise FileNotFoundError(f"Missing source asset: {abs_src}")
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copy2(abs_src, out)
    return rel_dst.replace("\\", "/")


def decode_aseprite_frames(path: str) -> list[Image.Image]:
    """Minimal spec-compliant Aseprite (.aseprite) 32-bit RGBA decoder."""
    with open(path, "rb") as f:
        data = f.read()
    fsize, magic, num_frames, width, height, bpp = struct.unpack_from("<IHHHHH", data, 0)
    if magic != 0xA5E0:
        raise ValueError(f"Invalid Aseprite magic in {path}: {hex(magic)}")
    if bpp != 32:
        raise ValueError(f"Unsupported bpp={bpp} in {path}")

    pos = 128
    layers = []  # list of dicts: visible, layer_type, opacity, child_level, name
    frame_cels: list[dict[int, tuple[int, int, int, Image.Image]]] = []

    for frame_idx in range(num_frames):
        frame_bytes, fmagic, old_chunks, _dur, _res, new_chunks = struct.unpack_from("<IHHHHI", data, pos)
        if fmagic != 0xF1FA:
            raise ValueError(f"Invalid frame magic in {path}: {hex(fmagic)}")
        n_chunks = new_chunks if new_chunks != 0 else old_chunks
        cpos = pos + 16
        end_frame = pos + frame_bytes
        cels_this_frame: dict[int, tuple[int, int, int, Image.Image]] = {}

        for _ in range(n_chunks):
            if cpos + 6 > end_frame:
                break
            chunk_size, chunk_type = struct.unpack_from("<IH", data, cpos)
            cdata = data[cpos + 6 : cpos + chunk_size]
            cpos += chunk_size

            if chunk_type == 0x2004:  # Layer chunk
                flags, ltype, child_lvl, _dw, _dh, _blend, opacity = struct.unpack_from("<HHHHHHB", cdata, 0)
                name_len = struct.unpack_from("<H", cdata, 16)[0]
                name = cdata[18 : 18 + name_len].decode("utf-8", errors="replace")
                layers.append({
                    "visible": bool(flags & 1),
                    "layer_type": ltype,
                    "child_level": child_lvl,
                    "opacity": opacity,
                    "name": name,
                })
            elif chunk_type == 0x2005:  # Cel chunk
                layer_idx, cx, cy, cel_opacity, cel_type = struct.unpack_from("<HhhBH", cdata, 0)
                # 7 bytes header + 2 bytes z_index + 5 bytes reserved = 16 bytes
                payload = cdata[16:]
                if cel_type == 0:  # Raw image
                    cw, ch = struct.unpack_from("<HH", payload, 0)
                    raw = payload[4 : 4 + cw * ch * 4]
                    img = Image.frombytes("RGBA", (cw, ch), raw)
                    cels_this_frame[layer_idx] = (cx, cy, cel_opacity, img)
                elif cel_type == 1:  # Linked cel
                    linked_idx = struct.unpack_from("<H", payload, 0)[0]
                    if linked_idx < len(frame_cels) and layer_idx in frame_cels[linked_idx]:
                        cels_this_frame[layer_idx] = frame_cels[linked_idx][layer_idx]
                elif cel_type == 2:  # Compressed image
                    cw, ch = struct.unpack_from("<HH", payload, 0)
                    raw = zlib.decompress(payload[4:])
                    img = Image.frombytes("RGBA", (cw, ch), raw)
                    cels_this_frame[layer_idx] = (cx, cy, cel_opacity, img)

        frame_cels.append(cels_this_frame)
        pos = end_frame

    # Determine effective visibility considering parent layer groups
    effective_visible = []
    group_stack: list[tuple[int, bool]] = []
    for lyr in layers:
        lvl = lyr["child_level"]
        while group_stack and group_stack[-1][0] >= lvl:
            group_stack.pop()
        parent_vis = all(v for _, v in group_stack)
        vis = parent_vis and lyr["visible"]
        effective_visible.append(vis)
        if lyr["layer_type"] == 1:
            group_stack.append((lvl, vis))

    rendered: list[Image.Image] = []
    for cels in frame_cels:
        canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        for idx, lyr in enumerate(layers):
            if lyr["layer_type"] != 0 or not effective_visible[idx]:
                continue
            if idx not in cels:
                continue
            cx, cy, cel_op, cel_img = cels[idx]
            alpha_scale = (lyr["opacity"] / 255.0) * (cel_op / 255.0)
            src_img = cel_img
            if alpha_scale < 0.999:
                r, g, b, a = src_img.split()
                a = a.point(lambda p: int(round(p * alpha_scale)))
                src_img = Image.merge("RGBA", (r, g, b, a))
            tmp = Image.new("RGBA", (width, height), (0, 0, 0, 0))
            tmp.paste(src_img, (cx, cy))
            canvas = Image.alpha_composite(canvas, tmp)
        rendered.append(canvas)
    return rendered


def main() -> None:
    manifest: dict[str, list[str]] = {}

    def record(cat: str, rel_path: str) -> None:
        manifest.setdefault(cat, []).append(rel_path)

    # ==========================================================================
    # 1. MEINS (.aseprite exports mentioned in Section 1.1)
    # ==========================================================================
    meins_dir = os.path.join(SRC, "Meins")
    meins_targets = [
        ("whistle.aseprite", "whistle"),
        ("Bus.aseprite", "bus_icon"),
        ("Embles.aseprite", "embles_strip"),
        ("Wall printing.aseprite", "wall_painting"),
        ("Sprite-0009.aseprite", "sprite_0009"),
        ("Sprite-0010.aseprite", "sprite_0010"),
        ("Sprite-0011.aseprite", "sprite_0011"),
        ("top.aseprite", "ball_small"),
        ("Goal.aseprite", "goal_64"),
    ]
    meins_out_dir = os.path.join(DST, "assets", "sprites", "props", "meins_export")
    os.makedirs(meins_out_dir, exist_ok=True)
    for src_fn, stem in meins_targets:
        src_p = os.path.join(meins_dir, src_fn)
        if not os.path.exists(src_p):
            continue
        frames = decode_aseprite_frames(src_p)
        if len(frames) == 1:
            rel = f"assets/sprites/props/meins_export/{stem}.png"
            frames[0].save(os.path.join(DST, rel), "PNG")
            record("meins_export", rel)
        else:
            for i, fr in enumerate(frames, start=1):
                rel = f"assets/sprites/props/meins_export/{stem}_f{i}.png"
                fr.save(os.path.join(DST, rel), "PNG")
                record("meins_export", rel)

    # ==========================================================================
    # 2. GRIDWRIGHT MODERN TOWN (props, anim, awnings, roof, signs)
    # ==========================================================================
    mt = os.path.join(SRC, r"Gridwright Modern Town\Tiles\1x")
    town_static = [
        "bicycle_left.png", "bicycle_right.png", "bike_rack.png", "bollard.png",
        "bus_stop.png", "drain.png", "fire_hydrant.png", "mailbox.png", "manhole.png",
        "newspaper_box.png", "parking_meter.png", "phone_booth.png", "planter_flowers.png",
        "planter_shrub.png", "recycling_bins.png", "road_barrier.png",
        "sign_road_crossing.png", "sign_road_no_entry.png", "sign_road_parking.png",
        "sign_road_yield.png", "street_lamp_day.png", "street_lamp_night.png",
        "traffic_cone.png", "tree_cypress.png", "tree_street_autumn.png", "tree_street_green.png",
    ]
    for fn in town_static:
        record("town_modern", copy_raw(os.path.join(mt, "props", fn), os.path.join("assets", "sprites", "props", "town_modern", fn)))

    town_anim = [
        "pigeon_left_f1.png", "pigeon_left_f2.png",
        "pigeon_right_f1.png", "pigeon_right_f2.png",
        "traffic_light_f1.png", "traffic_light_f2.png", "traffic_light_f3.png",
        "fountain_f1.png", "fountain_f2.png", "fountain_f3.png",
    ]
    for fn in town_anim:
        record("town_modern_anim", copy_raw(os.path.join(mt, "props", fn), os.path.join("assets", "sprites", "props", "town_modern", "anim", fn)))

    for color in ("blue", "green", "red", "yellow"):
        for part in ("left", "middle", "right"):
            fn = f"awning_{color}_{part}.png"
            record("town_modern_awnings", copy_raw(os.path.join(mt, "awnings", fn), os.path.join("assets", "sprites", "props", "town_modern", "awnings", fn)))

    for fn in sorted(os.listdir(os.path.join(mt, "roof_props"))):
        if fn.endswith(".png"):
            record("town_modern_roof", copy_raw(os.path.join(mt, "roof_props", fn), os.path.join("assets", "sprites", "props", "town_modern", "roof", fn)))

    for fn in sorted(os.listdir(os.path.join(mt, "signs"))):
        if fn.endswith(".png"):
            record("town_modern_signs", copy_raw(os.path.join(mt, "signs", fn), os.path.join("assets", "sprites", "props", "town_modern", "signs", fn)))

    # ==========================================================================
    # 3. GRIDWRIGHT MODERN OFFICE & HOME (wall decor, sliding door, missing furniture)
    # ==========================================================================
    mo = os.path.join(SRC, r"Gridwright Modern Office & Home\Tiles\1x")
    wall_decor_static = [
        "ac_unit.png", "bath_mirror.png", "cork_board.png", "door_glass.png",
        "door_wood_closed.png", "door_wood_open.png", "exit_sign.png",
        "fire_extinguisher.png", "menu_board.png", "poster_mountains.png",
        "poster_stripes.png", "poster_sun.png", "range_hood.png", "towel_rail.png",
        "wall_cabinet.png", "wall_shelf.png", "whiteboard.png",
        "window_blinds.png", "window_day.png", "window_night.png",
    ]
    for fn in wall_decor_static:
        record("office_home_wall", copy_raw(os.path.join(mo, "wall_decor", fn), os.path.join("assets", "sprites", "props", "office_home", "wall", fn)))

    for i in range(1, 5):
        fn = f"sliding_door_f{i}.png"
        record("office_home_anim", copy_raw(os.path.join(mo, "wall_decor", fn), os.path.join("assets", "sprites", "props", "office_home", "anim", fn)))

    office_furniture = [
        ("cafe", "shop_shelf.png"),
        ("kitchen", "counter_left.png"),
        ("kitchen", "counter_middle.png"),
        ("kitchen", "counter_oven.png"),
        ("kitchen", "counter_right.png"),
        ("living", "armchair_grey.png"),
        ("living", "armchair_grey_back.png"),
        ("living", "armchair_teal_back.png"),
        ("living", "side_table.png"),
        ("living", "sofa_grey_back.png"),
        ("living", "sofa_teal_back.png"),
        ("office", "copier.png"),
        ("office", "cubicle_left.png"),
        ("office", "cubicle_middle.png"),
        ("office", "cubicle_right.png"),
        ("office", "desk_oak.png"),
        ("office", "desk_white.png"),
        ("office", "filing_cabinet.png"),
        ("office", "meeting_table.png"),
        ("office", "office_chair_down.png"),
        ("office", "office_chair_left.png"),
        ("office", "office_chair_right.png"),
        ("office", "office_chair_up.png"),
        ("office", "plant_snake.png"),
        ("office", "printer.png"),
        ("office", "reception_desk.png"),
        ("office", "trash_bin.png"),
    ]
    for sub, fn in office_furniture:
        record("office_home_furniture", copy_raw(os.path.join(mo, "furniture", sub, fn), os.path.join("assets", "sprites", "props", "office_home", "furniture", fn)))

    # ==========================================================================
    # 4. GRIDWRIGHT FOOD & COOKING ICONS (animated steaming coffee + bakery/drinks/meals/kitchen)
    # ==========================================================================
    fd = os.path.join(SRC, r"Gridwright Food & Cooking Icons\PNG\1x")
    for i in range(1, 5):
        record(
            "food_extra_anim",
            copy_raw(
                os.path.join(fd, "animated", f"coffee_steaming_{i}.png"),
                os.path.join("assets", "sprites", "props", "food_extra", "anim", f"coffee_steaming_f{i}.png"),
            ),
        )

    bakery_files = [
        "bagel.png", "baguette.png", "bread_loaf.png", "bread_slice.png", "bun.png",
        "cake_chocolate.png", "cake_chocolate_slice.png", "cake_strawberry.png",
        "cake_strawberry_slice.png", "cinnamon_roll.png", "cookie.png", "cookie_chocolate.png",
        "croissant.png", "cupcake.png", "donut_chocolate.png", "donut_glazed.png",
        "donut_pink.png", "muffin.png", "pancakes.png", "pie_apple.png",
        "pie_apple_slice.png", "pretzel.png", "round_loaf.png", "toast.png", "waffle.png",
    ]
    for fn in bakery_files:
        record("food_extra_bakery", copy_raw(os.path.join(fd, "bakery", fn), os.path.join("assets", "sprites", "props", "food_extra", "bakery", fn)))

    drink_files = [
        "hot_chocolate.png", "juice_apple.png", "juice_orange.png", "lemonade.png",
        "milk.png", "milkshake.png", "smoothie.png", "water.png",
    ]
    for fn in drink_files:
        record("food_extra_drinks", copy_raw(os.path.join(fd, "drinks", fn), os.path.join("assets", "sprites", "props", "food_extra", "drinks", fn)))

    meal_files = [
        "breakfast.png", "burger.png", "fries.png", "hot_dog.png", "kebab.png",
        "omelette.png", "pizza.png", "pizza_slice.png", "ramen.png", "salad.png",
        "sandwich.png", "soup_mushroom.png", "soup_tomato.png", "spaghetti.png",
        "steak_dinner.png", "stew.png", "taco.png",
    ]
    for fn in meal_files:
        record("food_extra_meals", copy_raw(os.path.join(fd, "meals", fn), os.path.join("assets", "sprites", "props", "food_extra", "meals", fn)))

    kitchen_files = [
        ("cookware", "kettle.png"), ("cookware", "teapot.png"), ("cookware", "bowl_ceramic.png"),
        ("cookware", "cutting_board.png"), ("cookware", "frying_pan.png"), ("cookware", "pot.png"),
        ("staples", "cheese_wedge.png"), ("staples", "cheese_wheel.png"), ("staples", "honey_jar.png"),
        ("staples", "jam_jar.png"), ("staples", "olive_oil.png"), ("staples", "sugar_cubes.png"),
        ("staples", "flour_sack.png"),
    ]
    for sub, fn in kitchen_files:
        record("food_extra_kitchen", copy_raw(os.path.join(fd, sub, fn), os.path.join("assets", "sprites", "props", "food_extra", "kitchen", fn)))

    # ==========================================================================
    # 5. GRIDWRIGHT PIXEL PORTRAITS & MODERN PEOPLE (Curated .pck-friendly layers)
    # ==========================================================================
    pp = os.path.join(SRC, r"Gridwright Pixel Portraits\Layers\1x")
    pp_acc = [
        "acc_bandage_beige.png", "acc_scar_red.png", "acc_earrings_gold.png",
        "acc_earrings_silver.png", "acc_monocle_gold.png", "acc_eyepatch_black.png",
    ]
    for fn in pp_acc:
        record("portraits_accessory", copy_raw(os.path.join(pp, "accessory", fn), os.path.join("assets", "sprites", "portraits", "layers", "accessory", fn)))

    pp_headwear = [
        "head_beanie_green.png", "head_beanie_grey.png", "head_beanie_navy.png", "head_beanie_red.png",
        "head_cap_black.png", "head_cap_blue.png", "head_cap_red.png",
        "head_bandana_black.png", "head_bandana_blue.png", "head_bandana_red.png",
        "head_headset_black.png", "head_headset_white.png",
        "head_chef_hat_white.png", "head_hardhat_yellow.png", "head_hardhat_orange.png",
        "head_police_cap_navy.png",
    ]
    for fn in pp_headwear:
        record("portraits_headwear", copy_raw(os.path.join(pp, "headwear", fn), os.path.join("assets", "sprites", "portraits", "layers", "headwear", fn)))

    pp_outfits = [
        "outfit_labcoat_white.png", "outfit_chef_white.png", "outfit_chef_black.png",
        "outfit_suit_brown.png", "outfit_shirt_tie_blue_navy.png", "outfit_shirt_tie_white_black.png",
        "outfit_police_navy.png", "outfit_tshirt_black.png", "outfit_tshirt_green.png",
        "outfit_tshirt_yellow.png", "outfit_uniform_grey.png", "outfit_uniform_navy.png",
        "outfit_uniform_red.png", "outfit_uniform_teal.png",
    ]
    for fn in pp_outfits:
        record("portraits_outfit", copy_raw(os.path.join(pp, "outfit", fn), os.path.join("assets", "sprites", "portraits", "layers", "outfit", fn)))

    natural_colors = ("black", "brown", "chestnut", "blonde", "auburn", "silver")
    for style in ("braids", "mohawk", "pigtails", "sidepart", "slick"):
        for col in natural_colors:
            fn = f"hair_{style}_{col}.png"
            record("portraits_hair_extra", copy_raw(os.path.join(pp, "hair", fn), os.path.join("assets", "sprites", "portraits", "layers", "hair", fn)))

    for col in natural_colors:
        fn = f"beard_long_{col}.png"
        record("portraits_beard_extra", copy_raw(os.path.join(pp, "beard", fn), os.path.join("assets", "sprites", "portraits", "layers", "beard", fn)))

    mp = os.path.join(SRC, r"Gridwright Modern People\Layers\1x")
    mp_acc = [
        "beanie_tint.png", "beanie_black.png", "cap_tint.png", "cap_black.png",
        "headphones_tint.png", "headphones_black.png", "backpack_tint.png", "backpack_black.png",
        "hardhat_tint.png", "hardhat_yellow.png",
    ]
    for fn in mp_acc:
        record("modern_people_accessory", copy_raw(os.path.join(mp, "accessory", fn), os.path.join("assets", "sprites", "character", "modern", "accessory", fn)))

    # ==========================================================================
    # 6. GRIDWRIGHT 2D LIGHTS & GLOW (Animated lights + extra glow textures)
    # ==========================================================================
    lg = os.path.join(SRC, r"Gridwright 2D Lights & Glow")
    anim_lights = [
        ("fluorescent", "fluorescent", 12),
        ("alarm", "alarm", 8),
        ("police", "police", 8),
        ("candle", "candle", 8),
        ("fireflies", "fireflies", 12),
        ("fireplace", "fireplace_glow", 8),
    ]
    for src_name, dst_prefix, n_frames in anim_lights:
        for i in range(1, n_frames + 1):
            src_fn = f"{src_name}_f{i:02d}.png"
            dst_fn = f"{dst_prefix}_f{i}.png"
            record(
                "lights_anim",
                copy_raw(
                    os.path.join(lg, "Animated", "smooth", src_name, src_fn),
                    os.path.join("assets", "sprites", "lights", "anim", dst_fn),
                ),
            )

    extra_lights = [
        (r"Tinted\smooth\cold\glow_fluorescent_128.png", "glow_fluorescent_128.png"),
        (r"Tinted\smooth\cold\glow_moon_128.png", "glow_moon_128.png"),
        (r"Tinted\smooth\warm\glow_candle_128.png", "glow_candle_128.png"),
        (r"Tinted\smooth\warm\glow_sunset_128.png", "glow_sunset_128.png"),
        (r"Tinted\smooth\neon\glow_red_128.png", "glow_red_128.png"),
        (r"Textures\smooth\alpha\neon\neon_bar_256x64.png", "neon_bar_256x64.png"),
        (r"Textures\smooth\alpha\neon\neon_ring_256x256.png", "neon_ring_256x256.png"),
        (r"Textures\smooth\alpha\windows\window_blinds_256.png", "window_blinds_256.png"),
        (r"Textures\smooth\alpha\windows\window_panes_256.png", "window_panes_256.png"),
    ]
    for rel_s, dst_fn in extra_lights:
        record("lights_extra", copy_raw(os.path.join(lg, rel_s), os.path.join("assets", "sprites", "lights", dst_fn)))

    # ==========================================================================
    # 7. GRIDWRIGHT WEATHER FX (8-frame animated strips) & PIXEL VFX (curated sheets)
    # ==========================================================================
    wx = os.path.join(SRC, r"Gridwright Weather FX")
    weather_icon_names = [
        "icon_sunny", "icon_partly_cloudy", "icon_cloudy", "icon_overcast",
        "icon_rain", "icon_heavy_rain", "icon_drizzle", "icon_thunderstorm",
        "icon_windy", "icon_fog", "icon_snow", "icon_sunrise", "icon_sunset",
        "icon_clear_night", "icon_cloudy_night", "icon_rainy_night", "icon_rainbow",
        "icon_season_spring", "icon_season_summer", "icon_season_autumn", "icon_season_winter",
    ]
    for nm in weather_icon_names:
        fn = f"{nm}.png"
        record(
            "weather_icons_anim",
            copy_raw(
                os.path.join(wx, "Icons", "Sheets", "1x", fn),
                os.path.join("assets", "sprites", "weather", "icons_anim", fn),
            ),
        )

    vfx_src = os.path.join(SRC, r"Gridwright Pixel VFX\Sheets\1x")
    extra_vfx = [
        "explosion_fire.png", "fire_fire.png", "hit_holy.png", "hit_ice.png",
        "lightning_holy.png", "pickup_holy.png", "shockwave_fire.png",
        "shockwave_steel.png", "smoke_shadow.png", "sparkle_steel.png",
        "splash_nature.png", "splat_nature.png",
    ]
    for fn in extra_vfx:
        record("vfx_extra", copy_raw(os.path.join(vfx_src, fn), os.path.join("assets", "sprites", "vfx", fn)))

    # ==========================================================================
    # 8. GRIDWRIGHT COZY UI ICONS
    # ==========================================================================
    cozy_ic = os.path.join(SRC, r"Gridwright Cozy UI\Icons\1x")
    cozy_icons = [
        "map.png", "journal.png", "settings.png", "sound.png", "music.png",
        "bag.png", "gift.png", "close.png", "check.png", "arrow_left.png",
        "arrow_right.png", "plus.png", "minus.png", "heart_empty.png",
        "heart_half.png", "mug.png", "sun.png", "cloudy.png", "rainy.png",
        "stormy.png", "snowy.png", "spring.png", "autumn.png", "winter.png",
    ]
    for fn in cozy_icons:
        record("icons_ui_cozy", copy_raw(os.path.join(cozy_ic, fn), os.path.join("assets", "sprites", "icons", "ui_cozy", fn)))

    # ==========================================================================
    # 9. GRIDWRIGHT CARDS & DICE + DECKBUILDER CARD UI
    # ==========================================================================
    cd = os.path.join(SRC, r"Gridwright Cards & Dice\PNG\1x")
    for fn in sorted(os.listdir(os.path.join(cd, "card_backs"))):
        if fn.endswith(".png"):
            record("playing_cards_backs", copy_raw(os.path.join(cd, "card_backs", fn), os.path.join("assets", "sprites", "playing_cards", "backs", fn)))

    for fn in sorted(os.listdir(os.path.join(cd, "chips"))):
        if fn.endswith(".png"):
            record("playing_cards_chips", copy_raw(os.path.join(cd, "chips", fn), os.path.join("assets", "sprites", "playing_cards", "chips", fn)))

    for fn in sorted(os.listdir(os.path.join(cd, "table"))):
        if fn.endswith(".png"):
            record("playing_cards_tables", copy_raw(os.path.join(cd, "table", fn), os.path.join("assets", "sprites", "playing_cards", "tables", fn)))

    for col in ("white", "red", "black"):
        for face in range(1, 7):
            fn = f"d6_small_{col}_{face}.png"
            record("playing_cards_dice", copy_raw(os.path.join(cd, "dice_16", fn), os.path.join("assets", "sprites", "playing_cards", "dice", fn)))

    db = os.path.join(SRC, r"Gridwright Deckbuilder Card UI\PNG\1x")
    for fn in sorted(os.listdir(os.path.join(db, "cards"))):
        if fn.endswith(".png"):
            record("card_ui_frames", copy_raw(os.path.join(db, "cards", fn), os.path.join("assets", "sprites", "card_ui", "frames", fn)))

    for fn in sorted(os.listdir(os.path.join(db, "card_fx"))):
        if fn.endswith(".png"):
            record("card_ui_fx", copy_raw(os.path.join(db, "card_fx", fn), os.path.join("assets", "sprites", "card_ui", "fx", fn)))

    relic_highlights = [
        "relic_whistle.png", "relic_mirror.png", "relic_coin_purse.png",
        "relic_chalice.png", "relic_crown.png", "relic_die.png",
        "relic_compass.png", "relic_hourglass.png", "relic_mask.png",
        "relic_teacup.png", "relic_ring.png", "relic_bell.png",
    ]
    for fn in relic_highlights:
        record("card_ui_relics", copy_raw(os.path.join(db, "relics_16", fn), os.path.join("assets", "sprites", "card_ui", "relics", fn)))

    total = sum(len(v) for v in manifest.values())
    print(f"SECTION1_IMPORT_OK total={total}")
    for k, v in manifest.items():
        print(f"  {k}: {len(v)}")


if __name__ == "__main__":
    main()
