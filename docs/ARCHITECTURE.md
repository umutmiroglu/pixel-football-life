# After Hours FC — Mimari Harita (`ARCHITECTURE.md`)

**Motor:** Godot `4.7.2.stable` (`GL Compatibility`, `320x180` mantıksal / `1280x720` pencere, `canvas_items`)  
**Ölçek:** `73` `.gd` dosyası, `1.032` proje dosyası, `2.730` otomatik headless test.

---

## 1. Autoload Singleton'lar (`project.godot`)

| Autoload | Dosya | Sorumluluk |
|---|---|---|
| `SettingsManager` | `scripts/core/settings_manager.gd` | Ses, grafik, yazı hızı (`normal=30, slow=20, fast=54`), kullanıcı ayarları |
| `SoundFX` | `scripts/core/sound_fx.gd` | SFX, kapı/vuruş/para sesleri, ortam sesi (`fire`, `rain`, `wind`) |
| `MusicManager` | `scripts/core/music_manager.gd` | Müzik çalar & `MusicDuck` bus kısma |
| `SceneTransition` | `scripts/core/scene_transition.gd` | Sahne geçiş efektleri (`doors_horizontal`, `eyelids`, `diamonds_diagonal`) |
| `GameState` | `scripts/core/game_state.gd` | Kariyer ana cephesi (facade): takvim, kaynaklar, statlar, sinyaller |
| `UniverseDB` | `scripts/core/universe_db.gd` | NPC profilleri, prosedürel botlar, sokak olayları, 0 ms tepki motoru cephesi (`DialogueReactionEngine`) |
| `QuestDirector` | `scripts/core/quest_director.gd` | 10+ JSON görev grafiği, tetikleyiciler, bayraklar, cast değişkenleri |
| `CutsceneDirector` | `scripts/core/cutscene_director.gd` | Sinematik sekans yürütücüsü (`place`, `spawn`, `camera`, `flash`, `say`) |

---

## 2. Kulvar Bazlı Modüler Yapı & DAG Bağımlılıkları

Tüm yeni modüller **tek yönlü (DAG)** bağımlılık izler: Ana sahne/facade → yardımcı modül. Yardımcı modüller ana sahneyi tip olarak referanslamaz.

### Kulvar 1 — Dünya & İç Mekanlar (`scripts/world/`)
- **İç Mekanlar:**
  - `building_interior.gd` *(kontrolcü & etkileşim akışı)*
    - `interior_room_layouts.gd` (`InteriorRoomLayouts`) → 14 oda yerleşimi (4 ev seviyesi, kulüp, basın, kafeler/pub, arkadaş evleri, hastane, halısaha)
    - `interior_atmosphere.gd` (`InteriorAtmosphere`) → gece/gündüz ışıkları, güneş huzmesi, toz, kulüp spotları, ortam sesi & buhar VFX
    - `interior_activities.gd` (`InteriorActivities`) → sezon galası paketi, baba kira açılışı, kulüp barı & ev sahibi modalları
    - `interior_prop_catalog.gd` (`InteriorPropCatalog`) → 32x32 prop ölçek normalizasyonu, kapalı fayans WC kabinleri, hastane mimarisi
- **Kasaba Açık Dünyası:**
  - `starter_town.gd` *(kontrolcü, HUD & bölge geçişleri)*
    - `town_zone_spawner.gd` (`TownZoneSpawner`) → binalar, sokak lambaları/ışıklar, yön tabelaları, hayvanlar, NPC'ler, siviller, arka sokak pususu
    - `world_zone_builder.gd` → harita arketip & 5 bölge tanımları (`residential`, `square`, `club_campus`, `waterfront`, `north_avenue`)
    - `town_tilemap_builder.gd` → piksel zemin, yollar, su kenarı & iskele
    - `world_ui_helpers.gd` (`WorldUIHelpers`) → iç mekan ve kasaba arasında ortak toast + ortalanmış modal üreticisi
- **Diğer Dünya Sahneleri:** `training_ground.gd`, `locker_room.gd`, `town_player.gd`, `town_npc.gd`, `town_civilian.gd`, `town_animal.gd`, `weather_overlay.gd`, `world_shadow.gd`, `pixel_vfx.gd`

### Kulvar 2 — UI & Diyalog (`scripts/ui/`)
- `story_dialogue_box.gd` (`StoryDialogueBox`) → ayrıştırılmış `DialogueCard` + `ChoicePanel` + `TopMetaBar`, anti-double-tap kilidi (`_advance_lock`), klavye/gamepad/fare seçimi
- `pc_hub_modal.gd`, `phone_modal.gd`, `negotiation_modal.gd`, `season_end_modal.gd`, `crisis_event_modal.gd`, `quest_journal_modal.gd`, `town_map_modal.gd`, `inner_voice_modal.gd`, `side_job_minigame_modal.gd`, `cards_minigame_modal.gd`, `training_event_modal.gd`, `sleep_transition_overlay.gd`, `main_menu.gd`, `pixel_ui_theme.gd`
- Export doğrulayıcısı: `tools/check_exported_ui_layout.gd` (`.pck` içindeki 8 ana UI sahnesinin `320x180` yerleşimini kontrol eder)

### Kulvar 3 — Hikaye, Karakter & Tepki Motoru
- `scripts/core/universe_db.gd` *(0 ms tepki cephesi)* + `scripts/core/dialogue_reaction_engine.gd` (`DialogueReactionEngine`: 6 arketip × 7 bağlam ekseni) + `scripts/core/dialogue_runner.gd` + `scripts/core/name_generator.gd`
- `scripts/core/quest_director.gd` + `scripts/core/cutscene_director.gd`
- `data/json/quests/*.json`, `data/json/street_events.json`, `data/json/world_archetypes.json`
- Yazım kaynakları: `docs/STORY_BIBLE.md`, `docs/YAZIM_REHBERI.md`

### Kulvar 4 — Maç Motoru, Kariyer Çekirdeği & Mini Oyunlar
- **Kariyer Çekirdeği (`scripts/core/`):**
  - `game_state.gd` *(100% geriye uyumlu facade)*
    - `career_persistence.gd` (`CareerPersistence`) → `save_to_disk`, `load_from_disk`, `export_career_legacy` (crash-safe `save_manager.gd` üzerinden)
    - `career_life_systems.gd` (`CareerLifeSystems`) → haftalık faturalar, tek kaynaklı yan iş doğrulama/ödül motoru, bayılma kurtarıcı, 3 karakterli romantizm motoru
    - `career_season_engine.gd` (`CareerSeasonEngine`) → 18 haftalık lig/fikstür, gol krallığı, tek kaynaklı kaçırılan maç simülasyonu, MVP & sezon sonu ödülleri
- **Maç Motoru (`scripts/match/`):**
  - `match_director.gd`, `match_player.gd`, `ai_footballer.gd`, `ball.gd`, `scenario_generator.gd`, `match_evaluator.gd`, `fm_sim_overlay.gd`, `match_hud.gd`, `match_camera.gd`, `match_stadium_visuals.gd`, `nss_strike_widget.gd`, `tactics_helper.gd`
- **Mini Oyunlar (`scripts/minigames/`):**
  - `training_deck_scene.gd` (kart seçimli antrenman), `cafe_cards_scene.gd` (21 iskambil)

---

## 3. Sık Kullanılan Komutlar

```powershell
# 1. Yeni class_name sonrası sınıf önbelleğini güncelle
& "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe" --headless --path "c:\Users\umutm\Documents\deneme" --import

# 2. Hızlı statik + headless test paketi (2730 test)
python .agents/skills/godot-nodes-scenes/scripts/check_godot_project.py c:\Users\umutm\Documents\deneme
& "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe" --headless --path "c:\Users\umutm\Documents\deneme" -s res://tests/test_runner.gd

# 3. Tam Windows tek dosya (.exe) yayın & .pck UI doğrulama hattı
powershell -ExecutionPolicy Bypass -File tools/export_windows.ps1 -GodotExe "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe"

# 4. Export edilen .exe duman testi
.\build\windows\AfterHoursFC.exe --headless --quit-after 60
```
