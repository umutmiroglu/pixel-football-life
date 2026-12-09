import os
from PIL import Image

SRC_DIR = os.path.join("assets", "sprites", "ui", "cozy", "cottage")
DST_DIR = os.path.join("assets", "sprites", "ui", "modern")
os.makedirs(DST_DIR, exist_ok=True)


def remap(img: Image.Image, table: dict[tuple[int, int, int], tuple[int, int, int, int]]) -> Image.Image:
    out = img.convert("RGBA").copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            key = (r, g, b)
            if key in table:
                nr, ng, nb, na = table[key]
                px[x, y] = (nr, ng, nb, int(na * a / 255))
            else:
                # Fallback nearest palette key by Euclidean RGB distance
                best_k = min(table.keys(), key=lambda k: (k[0] - r) ** 2 + (k[1] - g) ** 2 + (k[2] - b) ** 2)
                nr, ng, nb, na = table[best_k]
                px[x, y] = (nr, ng, nb, int(na * a / 255))
    return out


# Modern Slate-Navy & Stadium Gold palettes
PAL_PANEL = {
    (74, 46, 34): (9, 13, 22, 255),       # Crisp midnight outline
    (127, 86, 63): (26, 39, 62, 255),     # Frame dark bevel groove
    (168, 112, 63): (42, 62, 94, 255),    # Frame slate-steel main
    (207, 176, 149): (84, 116, 158, 255), # Outer bright steel rim
    (155, 146, 148): (150, 108, 28, 255), # Gold corner stud shadow
    (214, 208, 200): (234, 184, 58, 255), # Stadium gold corner stud mid
    (232, 229, 225): (255, 228, 126, 255),# Stadium gold corner stud glint
    (231, 217, 196): (25, 37, 57, 255),   # Inner recessed slate edge
    (235, 228, 220): (25, 37, 57, 255),   # Inner recessed slate edge (dialogue)
    (255, 241, 214): (16, 24, 39, 246),   # Panel rich dark slate fill
    (255, 249, 237): (15, 22, 36, 248),   # Dialogue rich dark slate fill
}

PAL_PORTRAIT = dict(PAL_PANEL)
PAL_PORTRAIT[(168, 112, 63)] = (52, 74, 112, 255)
PAL_PORTRAIT[(207, 176, 149)] = (232, 184, 62, 255) # Gold inner-frame highlight for speaker portraits!

PAL_INSET = {
    (74, 46, 34): (8, 12, 20, 255),       # Crisp dark outline
    (127, 86, 63): (46, 66, 98, 255),     # Steel bevel edge
    (207, 176, 149): (54, 78, 114, 255),  # Top/side bevel
    (214, 189, 161): (19, 29, 46, 255),   # Inner shadow
    (231, 205, 172): (12, 19, 32, 248),   # Recessed deep navy well
}

PAL_SHOP_ROW = {
    (74, 46, 34): (9, 14, 24, 255),
    (127, 86, 63): (40, 58, 88, 255),
    (207, 176, 149): (62, 86, 124, 255),
    (226, 208, 183): (24, 35, 54, 255),
    (245, 226, 196): (21, 31, 49, 248),
}

# Primary Action Button: Pitch Emerald Green + Stadium Gold Stud
PAL_BTN_PRIMARY_NORMAL = {
    (74, 46, 34): (9, 18, 14, 255),
    (109, 135, 92): (20, 74, 44, 255),
    (140, 191, 110): (32, 118, 68, 255),
    (192, 220, 175): (72, 174, 112, 255),
    (214, 208, 200): (244, 198, 72, 255), # Gold stud
}
PAL_BTN_PRIMARY_HOVER = {
    (74, 46, 34): (10, 22, 16, 255),
    (127, 145, 114): (28, 96, 58, 255),
    (169, 207, 146): (44, 148, 86, 255),
    (208, 229, 195): (106, 208, 142, 255),
    (214, 208, 200): (255, 226, 116, 255),
}
PAL_BTN_PRIMARY_PRESSED = {
    (74, 46, 34): (8, 16, 12, 255),
    (103, 124, 88): (15, 56, 33, 255),
    (130, 173, 104): (24, 90, 52, 255),
    (186, 210, 172): (46, 132, 82, 255),
    (214, 208, 200): (216, 168, 52, 255),
}
PAL_BTN_DISABLED = {
    (146, 130, 122): (24, 31, 44, 255),
    (144, 133, 148): (32, 42, 58, 255),
    (196, 188, 200): (38, 49, 68, 255),
    (214, 208, 200): (62, 76, 98, 255),
    (223, 218, 225): (52, 65, 86, 255),
}

# Secondary / Choice Button: Crisp Slate-Blue + Gold Highlight on Hover
PAL_CHOICE_NORMAL = {
    (74, 46, 34): (9, 13, 22, 255),
    (109, 135, 92): (24, 36, 56, 255),
    (140, 191, 110): (32, 48, 74, 255),
    (192, 220, 175): (68, 94, 134, 255),
    (214, 208, 200): (126, 164, 214, 255),
}
PAL_CHOICE_HOVER = {
    (74, 46, 34): (12, 16, 26, 255),
    (127, 145, 114): (44, 66, 102, 255),
    (169, 207, 146): (54, 82, 124, 255),
    (208, 229, 195): (240, 196, 74, 255), # Stadium gold top bevel on hover!
    (214, 208, 200): (255, 226, 120, 255),
}
PAL_CHOICE_PRESSED = {
    (74, 46, 34): (9, 13, 22, 255),
    (103, 124, 88): (22, 34, 54, 255),
    (130, 173, 104): (30, 46, 72, 255),
    (186, 210, 172): (198, 154, 48, 255),
    (214, 208, 200): (224, 178, 60, 255),
}

# Tabs: Active = Stadium Gold rim + bright slate; Inactive = muted slate
PAL_TAB_ACTIVE = {
    (74, 46, 34): (9, 13, 22, 255),
    (214, 208, 200): (246, 202, 76, 255),
    (255, 241, 214): (34, 52, 82, 255),
    (255, 249, 239): (242, 194, 68, 255),
}
PAL_TAB_INACTIVE = {
    (74, 46, 34): (9, 13, 22, 255),
    (212, 176, 138): (20, 30, 48, 255),
    (229, 208, 185): (48, 68, 102, 255),
}

JOBS = [
    ("panel.png", "panel.png", PAL_PANEL),
    ("dialogue.png", "dialogue.png", PAL_PANEL),
    ("portrait_frame.png", "portrait_frame.png", PAL_PORTRAIT),
    ("panel_inset.png", "panel_inset.png", PAL_INSET),
    ("shop_row.png", "shop_row.png", PAL_SHOP_ROW),
    ("tooltip.png", "tooltip.png", PAL_INSET),
    ("name_plate.png", "name_plate.png", PAL_TAB_ACTIVE),
    ("button_normal.png", "button_normal.png", PAL_BTN_PRIMARY_NORMAL),
    ("button_hover.png", "button_hover.png", PAL_BTN_PRIMARY_HOVER),
    ("button_pressed.png", "button_pressed.png", PAL_BTN_PRIMARY_PRESSED),
    ("button_disabled.png", "button_disabled.png", PAL_BTN_DISABLED),
    ("button_normal.png", "choice_normal.png", PAL_CHOICE_NORMAL),
    ("button_hover.png", "choice_hover.png", PAL_CHOICE_HOVER),
    ("button_pressed.png", "choice_pressed.png", PAL_CHOICE_PRESSED),
    ("tab_active.png", "tab_active.png", PAL_TAB_ACTIVE),
    ("tab_inactive.png", "tab_inactive.png", PAL_TAB_INACTIVE),
]

for src_fn, dst_fn, pal in JOBS:
    src_path = os.path.join(SRC_DIR, src_fn)
    if not os.path.exists(src_path):
        raise FileNotFoundError(src_path)
    out = remap(Image.open(src_path), pal)
    out.save(os.path.join(DST_DIR, dst_fn), "PNG")

print(f"MODERN_UI_GENERATED_OK count={len(JOBS)}")
