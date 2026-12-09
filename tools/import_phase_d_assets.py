import os
import shutil

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()


def copy_raw(abs_src: str, rel_dst: str) -> None:
    if not os.path.exists(abs_src):
        raise FileNotFoundError(f"Missing Phase D asset: {abs_src}")
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copy2(abs_src, out)


count = 0

# ==============================================================================
# 1. SCREEN TRANSITIONS (320x180 pixel art masks)
# ==============================================================================
TR = os.path.join(SRC, r"Gridwright Screen Transitions\Masks\320x180")
for mask in [
    "circles_centre.png",
    "chevron_wipe.png",
    "diamonds_diagonal.png",
    "eyelids.png",
    "dither_fade.png",
    "doors_horizontal.png",
]:
    copy_raw(os.path.join(TR, mask), os.path.join("assets", "sprites", "transitions", mask))
    count += 1

# ==============================================================================
# 2. WEATHER FX (128x128 seamless 1x loop frames + 32x32 still HUD icons)
# ==============================================================================
WX = os.path.join(SRC, r"Gridwright Weather FX")
weather_loops = {
    "rain_medium": 16,
    "splash_light": 16,
    "god_rays": 16,
    "dust_motes": 16,
    "petals": 16,
    "leaves_autumn": 16,
    "fireflies": 16,
}
for name, n_frames in weather_loops.items():
    for i in range(n_frames):
        fn = f"{name}_{i:02d}.png"
        copy_raw(
            os.path.join(WX, "Overlays", "Frames", "1x", name, fn),
            os.path.join("assets", "sprites", "weather", name, fn),
        )
        count += 1

for w_icon in [
    "icon_sunny.png",
    "icon_sunset.png",
    "icon_clear_night.png",
    "icon_rain.png",
    "icon_rainy_night.png",
    "icon_windy.png",
]:
    copy_raw(
        os.path.join(WX, "Icons", "Still", "1x", w_icon),
        os.path.join("assets", "sprites", "weather", "icons", w_icon),
    )
    count += 1

for cs_folder in ["cloud_shadows_scattered", "cloud_shadows_overcast"]:
    fn = f"{cs_folder}_00.png"
    copy_raw(
        os.path.join(WX, "Overlays", "Frames", "1x", cs_folder, fn),
        os.path.join("assets", "sprites", "weather", "clouds", fn),
    )
    count += 1

# ==============================================================================
# 3. 2D LIGHTS & GLOW (Smooth soft alpha lights + smooth Neon glows + godrays + vignette)
# ==============================================================================
LG = os.path.join(SRC, r"Gridwright 2D Lights & Glow")
light_files = [
    (r"Textures\smooth\alpha\radial\radial_soft_128.png", "radial_soft_128.png"),
    (r"Textures\smooth\alpha\radial\radial_halo_64.png", "radial_halo_64.png"),
    (r"Textures\smooth\alpha\pools\pool_128x64.png", "pool_128x64.png"),
    (r"Textures\smooth\alpha\cones\cone_spot60_128.png", "cone_spot60_128.png"),
    (r"Textures\smooth\alpha\godrays\godrays_1_256x256.png", "godrays_soft_256.png"),
    (r"Tinted\smooth\neon\glow_pink_128.png", "glow_pink_128.png"),
    (r"Tinted\smooth\neon\glow_cyan_128.png", "glow_cyan_128.png"),
    (r"Tinted\smooth\neon\glow_violet_128.png", "glow_violet_128.png"),
    (r"Tinted\smooth\warm\glow_lamp_128.png", "glow_lamp_128.png"),
    (r"Overlays\smooth\vignette_320x180.png", "vignette_320x180.png"),
]
for rel_src, dst_name in light_files:
    copy_raw(os.path.join(LG, rel_src), os.path.join("assets", "sprites", "lights", dst_name))
    count += 1

# ==============================================================================
# 3b. PARALLAX BACKGROUNDS (meadow sunset + city sunset/night — native 320x180)
# ==============================================================================
PB = os.path.join(SRC, r"Gridwright Parallax Backgrounds\Backgrounds")
for theme, tod, out_folder in [
    ("meadow", "sunset", "meadow_sunset"),
    ("city", "sunset", "city_sunset"),
    ("city", "night", "city_night"),
]:
    src_dir = os.path.join(PB, theme, tod, "1x")
    for fn in sorted(os.listdir(src_dir)):
        if fn.lower().endswith(".png"):
            copy_raw(os.path.join(src_dir, fn), os.path.join("assets", "sprites", "parallax", out_folder, fn))
            count += 1

# ==============================================================================
# 4. ICONS (HUD, Status, Shop, Food, Achievements 32x32 + 176x36 Toast + SFX)
# ==============================================================================
COZY = os.path.join(SRC, r"Gridwright Cozy UI\Icons\1x")
for ic in ["coin.png", "energy.png", "clock.png", "heart_full.png", "mail.png", "star.png", "home.png"]:
    copy_raw(os.path.join(COZY, ic), os.path.join("assets", "sprites", "icons", "hud", ic))
    count += 1

STAT = os.path.join(SRC, r"Gridwright Skill & Status Icons\PNG\1x\status")
for st_ic in ["buff_inspired.png", "buff_haste.png", "buff_regen.png", "buff_attack_up.png", "debuff_confusion.png"]:
    copy_raw(os.path.join(STAT, st_ic), os.path.join("assets", "sprites", "icons", "status", st_ic))
    count += 1

FOOD = os.path.join(SRC, r"Gridwright Food & Cooking Icons\PNG\1x\drinks")
for fd in ["coffee.png", "tea.png"]:
    copy_raw(os.path.join(FOOD, fd), os.path.join("assets", "sprites", "icons", "shop", fd))
    count += 1

ACH = os.path.join(SRC, r"Gridwright Achievement Icons")
# Shop boots & PR badge (32x32 unlocked)
for shop_badge, dst_name in [
    ("exploration_boot_bronze.png", "boots_power.png"),
    ("exploration_boot_silver.png", "boots_curve.png"),
    ("exploration_boot_gold.png", "boots_carbon.png"),
    ("social_speech_silver.png", "pr_agency.png"),
    ("collection_coin_gold.png", "shop_partnership.png"),
    ("collection_trophy_gold.png", "trophy_icon.png"),
]:
    copy_raw(
        os.path.join(ACH, "Badges", "32x32", "unlocked", shop_badge),
        os.path.join("assets", "sprites", "icons", "shop", dst_name),
    )
    count += 1

# 6 Career Achievement Badges (both unlocked and locked 32x32!)
ach_badges = {
    "first_goal": "combat_target_bronze.png",
    "hat_trick": "skill_flame_silver.png",
    "foreign_transfer": "exploration_compass_silver.png",
    "club_champion": "collection_trophy_gold.png",
    "star_level5": "skill_level_up_gold.png",
    "world_legend": "collection_crown_platinum.png",
}
for aid, src_fn in ach_badges.items():
    copy_raw(
        os.path.join(ACH, "Badges", "32x32", "unlocked", src_fn),
        os.path.join("assets", "sprites", "icons", "achievements", f"{aid}_unlocked.png"),
    )
    copy_raw(
        os.path.join(ACH, "Badges", "32x32", "locked", src_fn),
        os.path.join("assets", "sprites", "icons", "achievements", f"{aid}_locked.png"),
    )
    count += 2

# 176x36 Achievement Toast Banner
copy_raw(
    os.path.join(ACH, "Toasts", "1x", "toast_dark_blank.png"),
    os.path.join("assets", "sprites", "icons", "achievements", "toast_dark_blank.png"),
)
count += 1

# Achievement Unlock SFX (16-bit WAV)
copy_raw(
    os.path.join(SRC, r"Gridwright UI Sound Effects\WAV\Clean\rewards\achievement.wav"),
    os.path.join("assets", "audio", "sfx", "achievement.wav"),
)
count += 1

print(f"PHASE_D_IMPORT_OK: total_copied={count}")
