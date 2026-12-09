import os
import shutil

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

VFX_SRC = os.path.join(SRC, r"Gridwright Pixel VFX\Sheets\1x")
SFX_SRC = os.path.join(SRC, r"Gridwright Retro Sound Effects\WAV\16-bit")


def copy_file(src_path: str, rel_dst: str) -> None:
    if not os.path.exists(src_path):
        raise FileNotFoundError(f"Missing Adim 4 asset: {src_path}")
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copy2(src_path, out)


count = 0

# 1. Gridwright Pixel VFX 1x sheets (32x32 frames)
vfx_sheets = [
    "dust_sand.png",
    "dust_nature.png",
    "dust_smoke.png",
    "smoke_smoke.png",
    "sparkle_holy.png",
    "splash_ice.png",
    "hit_fire.png",
    "shockwave_sand.png",
]
for fn in vfx_sheets:
    copy_file(os.path.join(VFX_SRC, fn), os.path.join("assets", "sprites", "vfx", fn))
    count += 1

# 2. Gridwright 16-bit Footstep WAVs (grass, stone, wood — 4 variations each)
for surf in ("grass", "stone", "wood"):
    for idx in range(1, 5):
        fn = f"step_{surf}_{idx:02d}.wav"
        copy_file(
            os.path.join(SFX_SRC, "footsteps", fn),
            os.path.join("assets", "audio", "sfx", "steps", fn),
        )
        count += 1

# 3. Gridwright 16-bit World Ambience Loops & Water SFX
for fn in ("rain_loop_01.wav", "wind_loop_01.wav", "fire_loop_01.wav", "splash_01.wav", "splash_02.wav"):
    copy_file(
        os.path.join(SFX_SRC, "world", fn),
        os.path.join("assets", "audio", "ambience", fn),
    )
    count += 1

print(f"ADIM4_ASSETS_IMPORTED_OK count={count}")
