import os
import shutil
import struct

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()


def copy_file(rel_src: str, rel_dst: str) -> None:
    s = os.path.join(SRC, rel_src)
    d = os.path.join(DST, rel_dst)
    if not os.path.exists(s):
        raise FileNotFoundError(f"Missing source asset: {s}")
    os.makedirs(os.path.dirname(d), exist_ok=True)
    shutil.copy2(s, d)


def png_size(path: str) -> tuple:
    with open(path, "rb") as f:
        header = f.read(24)
        if header[:8] == b"\x89PNG\r\n\x1a\n":
            w, h = struct.unpack("!II", header[16:24])
            return (w, h)
    return (0, 0)


# 1. Pixel Fonts (TTF)
fonts = [
    (r"Gridwright Pixel Fonts 2\TTF\Gridwright-Micro.ttf", r"assets\fonts\Gridwright-Micro.ttf"),
    (r"Gridwright Pixel Fonts 2\TTF\Gridwright-Story.ttf", r"assets\fonts\Gridwright-Story.ttf"),
    (r"Gridwright Pixel Fonts 2\TTF\Gridwright-Arcade-Shadow.ttf", r"assets\fonts\Gridwright-Arcade-Shadow.ttf"),
    (r"Gridwright Pixel Fonts\TTF\Gridwright-5x7.ttf", r"assets\fonts\Gridwright-5x7.ttf"),
]
for s, d in fonts:
    copy_file(s, d)

# 2. Chiptune Music Loops & Jingles (OGG 16-bit)
music = [
    (r"Gridwright Chiptune Music\OGG\16-bit\title\title_loop.ogg", r"assets\audio\music\title_loop.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\town\town_loop.ogg", r"assets\audio\music\town_loop.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\night\night_loop.ogg", r"assets\audio\music\night_loop.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\shop\shop_loop.ogg", r"assets\audio\music\shop_loop.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\arcade\arcade_loop.ogg", r"assets\audio\music\arcade_loop.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\battle\battle_loop.ogg", r"assets\audio\music\battle_loop.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\jingles\victory.ogg", r"assets\audio\music\jingle_victory.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\jingles\level_complete.ogg", r"assets\audio\music\jingle_level_complete.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\jingles\inn_rest.ogg", r"assets\audio\music\jingle_inn_rest.ogg"),
    (r"Gridwright Chiptune Music\OGG\16-bit\jingles\item_get.ogg", r"assets\audio\music\jingle_item_get.ogg"),
]
for s, d in music:
    copy_file(s, d)

# 3. 16-bit & Clean UI Sound Effects (WAV)
sfx = [
    (r"Gridwright UI Sound Effects\WAV\Clean\buttons\click.wav", r"assets\audio\sfx\click.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\buttons\confirm.wav", r"assets\audio\sfx\confirm.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\buttons\error.wav", r"assets\audio\sfx\error.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\rewards\coin.wav", r"assets\audio\sfx\cash.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\rewards\level_up.wav", r"assets\audio\sfx\level_up.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\text\type_blip_mid.wav", r"assets\audio\sfx\type_blip.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\text\notification.wav", r"assets\audio\sfx\notification.wav"),
    (r"Gridwright UI Sound Effects\WAV\Clean\game\drag_pick.wav", r"assets\audio\sfx\card.wav"),
    (r"Gridwright Retro Sound Effects\WAV\16-bit\doors\door_open_01.wav", r"assets\audio\sfx\door.wav"),
    (r"Gridwright Retro Sound Effects\WAV\16-bit\hits\punch_01.wav", r"assets\audio\sfx\kick.wav"),
    (r"Gridwright Retro Sound Effects\WAV\16-bit\hits\block_01.wav", r"assets\audio\sfx\post.wav"),
    (r"Gridwright Retro Sound Effects\WAV\16-bit\jingles\level_complete_01.wav", r"assets\audio\sfx\goal.wav"),
]
for s, d in sfx:
    copy_file(s, d)

# 4. Cards & Dice (Full 52 classic deck + card back + felt + chips)
cards_src_dir = os.path.join(SRC, r"Gridwright Cards & Dice\PNG\1x\cards_classic")
cards_count = 0
for fname in sorted(os.listdir(cards_src_dir)):
    if fname.lower().endswith(".png") and not fname.startswith("card_classic_joker"):
        copy_file(os.path.join(r"Gridwright Cards & Dice\PNG\1x\cards_classic", fname),
                  os.path.join(r"assets\sprites\playing_cards\cards", fname))
        cards_count += 1

copy_file(r"Gridwright Cards & Dice\PNG\1x\card_backs\back_lattice_blue.png", r"assets\sprites\playing_cards\back_lattice_blue.png")
copy_file(r"Gridwright Cards & Dice\PNG\1x\table\felt_green.png", r"assets\sprites\playing_cards\felt_green.png")
copy_file(r"Gridwright Cards & Dice\PNG\1x\chips\chip_red.png", r"assets\sprites\playing_cards\chip_red.png")
copy_file(r"Gridwright Cards & Dice\PNG\1x\chips\chip_blue.png", r"assets\sprites\playing_cards\chip_blue.png")
copy_file(r"Gridwright Cards & Dice\PNG\1x\chips\chip_stack_black_5.png", r"assets\sprites\playing_cards\chip_stack_black_5.png")
copy_file(r"Gridwright Cards & Dice\PNG\1x\chips\chip_stack_blue_5.png", r"assets\sprites\playing_cards\chip_stack_blue_5.png")

# 5. Deckbuilder Card UI (4 category card frames + playable glow)
card_ui = [
    (r"Gridwright Deckbuilder Card UI\PNG\1x\cards\card_attack_rare.png", r"assets\sprites\card_ui\card_attack_rare.png"),
    (r"Gridwright Deckbuilder Card UI\PNG\1x\cards\card_skill_common.png", r"assets\sprites\card_ui\card_skill_common.png"),
    (r"Gridwright Deckbuilder Card UI\PNG\1x\cards\card_power_common.png", r"assets\sprites\card_ui\card_power_common.png"),
    (r"Gridwright Deckbuilder Card UI\PNG\1x\cards\card_curse_common.png", r"assets\sprites\card_ui\card_curse_common.png"),
    (r"Gridwright Deckbuilder Card UI\PNG\1x\card_fx\glow_playable.png", r"assets\sprites\card_ui\glow_playable.png"),
]
for s, d in card_ui:
    copy_file(s, d)

# 6. Parallax Backgrounds (meadow/day/1x — native 320x180!)
meadow_dir = os.path.join(SRC, r"Gridwright Parallax Backgrounds\Backgrounds\meadow\day\1x")
parallax_files = []
for fname in sorted(os.listdir(meadow_dir)):
    if fname.lower().endswith(".png"):
        copy_file(os.path.join(r"Gridwright Parallax Backgrounds\Backgrounds\meadow\day\1x", fname),
                  os.path.join(r"assets\sprites\parallax\meadow_day", fname))
        parallax_files.append(fname)

# Print verified dimensions of key sprites for pixel-exact layout!
print("PHASE_A_IMPORT_OK")
print("CARDS_COPIED:", cards_count)
print("PARALLAX_LAYERS:", parallax_files)
print("DIM_PLAYING_CARD:", png_size(os.path.join(DST, r"assets\sprites\playing_cards\back_lattice_blue.png")))
print("DIM_FELT:", png_size(os.path.join(DST, r"assets\sprites\playing_cards\felt_green.png")))
print("DIM_CHIP_STACK:", png_size(os.path.join(DST, r"assets\sprites\playing_cards\chip_stack_blue_5.png")))
print("DIM_DECKBUILDER_CARD:", png_size(os.path.join(DST, r"assets\sprites\card_ui\card_skill_common.png")))
print("DIM_PARALLAX_01:", png_size(os.path.join(DST, r"assets\sprites\parallax\meadow_day\01_sky.png")))
