import os
import shutil

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

CUI_SRC = os.path.join(SRC, r"Gridwright Cozy UI\PNG\1x")
BLIP_SRC = os.path.join(SRC, r"Gridwright Retro Sound Effects\WAV\16-bit\blips")


def copy_file(src_path: str, rel_dst: str) -> None:
    if not os.path.exists(src_path):
        raise FileNotFoundError(f"Missing Adim 5 asset: {src_path}")
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copy2(src_path, out)


count = 0

# 1. Gridwright Cozy UI 9-slice pieces (cottage + paper)
pieces = [
    "panel.png",
    "panel_inset.png",
    "button_normal.png",
    "button_hover.png",
    "button_pressed.png",
    "button_disabled.png",
    "tab_active.png",
    "tab_inactive.png",
    "dialogue.png",
    "name_plate.png",
    "portrait_frame.png",
    "next_arrow_1.png",
    "next_arrow_2.png",
    "tooltip.png",
    "shop_row.png",
]
for theme in ("cottage", "paper"):
    for fn in pieces:
        copy_file(
            os.path.join(CUI_SRC, theme, fn),
            os.path.join("assets", "sprites", "ui", "cozy", theme, fn),
        )
        count += 1

# 2. 16-bit Character Dialogue Voice Blips & Text Advance
for fn in (
    "blip_mid_mid.wav",
    "blip_pip_high.wav",
    "blip_gruff_low.wav",
    "blip_tiny_mid.wav",
    "text_advance.wav",
):
    copy_file(
        os.path.join(BLIP_SRC, fn),
        os.path.join("assets", "audio", "sfx", "blips", fn),
    )
    count += 1

print(f"ADIM5_ASSETS_IMPORTED_OK count={count}")
