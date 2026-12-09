# After Hours FC

> **Saha içi yıldızlık ile saha dışı gerçek hayatın ağırlığı arasında geçen 2D piksel-art futbol kariyer RPG'si.**

**After Hours FC**, bir futbolcunun yalnızca 90 dakikadaki gollerini değil; 1+0 stüdyo dairesindeki geciken kirasını, gece kulübü sonrası akşamdan kalmalığını, kafe veya limandaki yan iş vardiyasını, babasıyla olan geçmiş hesaplaşmasını, gazeteci/müzisyen/barista arasındaki ilişki dengesini ve soyunma odası politikalarını aynı yaşam döngüsünde birleştiren tek oyunculu bir futbol kariyer RPG'sidir.

---

## 1. Hızlı Proje Künyesi

| Özellik | Değer |
|---|---|
| **Oyun Motoru** | Godot Engine `4.7.2.stable` (`GL Compatibility`) |
| **Çözünürlük** | `320x180` mantıksal piksel viewport → `1280x720` pencere (`canvas_items`) |
| **Kod Ölçeği** | `73` GDScript dosyası (`71` oyun + `2` test/doğrulama betiği, `35.738` satır oyun kodu) |
| **Sahne & İçerik** | `19` sahne (`scenes/`) + `11` hikâye görevi JSON + `5` kasaba bölgesi + `13` iç mekan (`16` varyant) |
| **Görsel & Ses** | `809` piksel PNG sprite, `92` ses/müzik dosyası, `6` ses kanalı (`Master, MusicDuck, Music, SFX, Ambience, UI`) |
| **Otomatik Doğrulama** | `2.730` headless test + statik sahne/UID denetimi + `.pck` UI yerleşim testi |
| **Derlenmiş Çıktı** | Tek dosya Windows çalıştırılabilir: `build/windows/AfterHoursFC.exe` (`~112.5 MB`, gömülü `.pck`) |
| **Mevcut Aşama** | **Kapsam Dondurulmuş v1.0 Cilalama & Playtest** *(tüm ana sistemler + 4 kulvar refactoring tamamlandı)* |

---

## 2. Oyun Deneyimi & Çekirdek Döngü (Core Loop)

Oyun, **18 haftalık çift devreli lig** sezonları boyunca gün içi gerçek zamanlı saat (`08:00` uyanış → `02:00` bayılma sınırı) ve 7 günlük haftalık tempo etrafında döner:

```mermaid
flowchart LR
    A["Sabah 08:00\nEvde Uyanis"] --> B["Kasaba 5 Bolge &\n13+ Ic Mekan"]
    B --> C["Idman Gunleri\nKart Secimli Antrenman"]
    B --> D["Serbest Gunler\nYan Is, Iliski, Kafe,\nHalısaha, PC/Telefon"]
    B --> E["Mac Gunu\nSoyunma Odasi -> 2D Mac\n+ FM Akisi"]
    C --> F["Gece 20:00+\nAyna & Dis Fircalama\nIc Ses Yansimasi"]
    D --> F
    E --> G["Mac Yankisi\nMedya, Taraftar,\nPuan & Prim"]
    G --> F
    F --> H["Yatakta Uyku\nAtomik Oto-Kayit\nErtesi Gun"]
    H --> A
```

### Temel Oynanış Sütunları
- **Saha İçi (Maç & Soyunma Odası):** Maç öncesi ve devre arası teknik direktör taktik konuşmaları (`locker_room.tscn`), `FM` tarzı maç akışı (`fm_sim_overlay.gd`), kritik anlarda gerçek zamanlı 2D top-down kontrol (şut, falso, pas, dripling, krampon bonusları, ofsayt/kaleci yapay zekâsı), maç sonu puanlama, Maçın Adamı (MVP) yarışı ve lig/gol krallığı güncellemesi.
- **Kariyer & RPG Gelişimi:** Pozisyona göre stat dağılımı (`FootballerStats`), kullanım bazlı Skyrim tarzı beceri XP'si (`skill_xp`), özel antrenör, krampon ekipmanları, sözleşme ve yurt dışı transfer pazarlığı (`negotiation_modal.tscn`), sezon sonu ödül galası ve emeklilik arşivi (`career_legacy.json`).
- **Saha Dışı Yaşam & Ekonomi:** 1+0 stüdyodan modern 2+1'e, bahçeli eve ve lüks villaya yükseltme; haftalık kira/elektrik-su/internet faturaları (gecikirse ev sahibi kapıya gelir, internet kesilir); Kahveci Abi üzerinden başvurulan saatli yan iş vardiyaları (kafe servisi, spor mağazası deposu, sahil limanı mini oyunları); halısaha maçı ve hastane fizik tedavisi.
- **Hikâye, İlişkiler & `0 ms` Tepki Motoru:**
  - `11` dallanan JSON hikâye görevi (`main_act1_01`, `main_act2_01`, `arc_baba_01`, `arc_barista_01`, `sq_aldatan_es_01`, `sq_baskanin_yegeni_01`, `sq_kayip_cuzdan_01`, `sq_ufak_kacamak_01` ve 3 sarmal kriz görevi) + dinamik sokak olayları (`street_events.json`).
  - `3` farklı ilişki adayı (`barista_main`, `romance_reporter`, `romance_musician`), arkadaş aracılığıyla tanışma, kıskançlık/ihmal mekaniği.
  - **Özgün `0 ms` Türkçe Tepki Motoru (`DialogueReactionEngine`):** Eski yerel LLM (`Qwen 3B`) denemesi 2 GB disk yükü, CPU gecikmesi ve ton kopukluğu nedeniyle tamamen kaldırıldı. Yerine `6` karakter arketipi (`stoic`, `cheerful`, `tense_car`, `strict_coach`, `journalist`, `nightclub_guest`) × `7` canlı bağlam eksenini (kişilik, felsefe, ilgi alanı, son maç yankısı, medya itibarı, yan işte görülme, ilişki düzeyi) `0 ms` içinde harmanlayan, sıfır halüsinasyonlu saf GDScript tepki motoru çalışıyor.

---

## 3. Benzer Oyunlarla Karşılaştırma & Özgünlük Matrisi

After Hours FC, spor simülasyonu ile karakter odaklı yaşam RPG'sini kesiştirir. Hangi referans oyundan hangi DNA'yı aldığı ve nerede ayrıştığı:

| Referans Oyun | Ondan Aldığımız DNA | After Hours FC'nin Özgün Ayrışması |
|---|---|---|
| **New Star Soccer (NSS)** | Kişisel futbolcu kariyeri, kritik maç anlarında doğrudan top kontrolü, saha dışı moral/ilişki/yaşam tarzı dengesi | Menü/buton bazlı soyut hayat yerine **yürünebilir 5 bölgeli kasaba, 13+ iç mekan, gece-gündüz döngüsü** ve derin dallanan Türkçe hikâye görevleri. |
| **Stardew Valley** | Piksel-art kasaba ritmi, sabah uyan → kasabayı gez → gece uyu döngüsü, tek slot gün sonu kayıt felsefesi, yaşayan NPC rutinleri | Çiftçilik yerine **haftalık lig fikstürü, kiralık/profesyonel futbol baskısı, medya itibarı, sakatlık/kadro dışı riski** ve kasaba-şehir transfer yükselişi. |
| **Football Manager (FM)** | Maç akış simülasyonu, soyunma odası konuşmaları, taktik seçimi, lig tablosu, gol krallığı ve sözleşme pazarlığı | Kulüp yöneticisi yerine **tek bir 19 yaşındaki futbolcunun gözünden** sahaya inip kritik pozisyonları bizzat oynama ve maaş yetmeyince limanda kasa taşıma gerilimi. |
| **Reigns / Choice of Life** | Kart çekerek hızlı ama sonuçlu kararlar verme ritmi | Bu mekanik, oyunun **antrenman döngüsüne** (`training_deck_scene.tscn`) entegre edilerek sıkıcı stat tıklamalarını risk-ödül kararlarına dönüştürür. |
| **Disco Elysium** | İç ses (ayna/gece yansımaları), zayıflık ve psikolojik baskı (stres, borç, gece hayatı sarmalı) | Ağır dedektiflik metinleri yerine **kısa, vurucu, futbol soyunma odası ve mahalle kültürüne oturan** gece ayna monologları (`InnerVoiceModal`) ve sarmal kriz görevleri. |

**Özet Konumlandırma (USP):** *Stardew Valley'nin yürünür piksel kasabası + New Star Soccer'ın kariyer maç anları + yerel futbol kültürünün ham, duygusal ve ekonomik gerçekliği.*

---

## 4. Oyunun Şu Anki Durumu (Dürüst Mühendislik Özeti)

Proje **kapsam dondurulmuş v1.0 cilalama** fazındadır. Yeni büyük mekanikler eklenmiyor; tüm odak, mevcut sistemlerin gerçek oyun testinde pürüzsüz hissettirmesinde.

### Tamamlanan ve Doğrulanan Temel Taşlar
- **Mimari & Kod Sağlığı:** En büyük 3 monolit dosya (`building_interior.gd`, `game_state.gd`, `starter_town.gd`) döngüsüz (DAG) yardımcı modüllere ayrıldı; kopya kodlar (toast, yan iş doğrulama/ödül, kaçırılan maç simülasyonu) tek kaynağa alındı.
- **Görsel & İç Mekanlar (Kulvar 1):** 13 iç mekanın tamamı gerçek GPU ekran görüntüleriyle denetlendi; `32x32` prop ölçekleri `InteriorPropCatalog` ile normalize edildi, kafe/kulüp WC kabinleri ve hastane mimarisi kuruldu, kopya mobilyalar temizlendi.
- **UI & Export Güvenliği (Kulvar 2):** `StoryDialogueBox` yeniden tasarlandı (`Gridwright-Story.ttf`, klavye/gamepad/fare seçimi, çift tıklama koruması, dengelenmiş yazı/toast süreleri). Export `.pck` içinde `0x0` çökmesine yol açan anchor hatası 10 modalda giderildi ve otomatik `PCK_UI_PASS` denetimi yayın hattına bağlandı.
- **Hikâye & Tepki Motoru (Kulvar 3):** `LocalLLMManager` ve 2 GB `Qwen 3B` dosyaları projeden tamamen çıkarıldı; `DialogueReactionEngine` (`0 ms`, 6 arketip × 7 bağlam) devreye alındı ve `test_runner.gd` ile doğrulandı (`2.730` test).
- **Yayın Hattı:** `tools/export_windows.ps1` tek komutla statik kontrol → testler → `.pck` smoke + UI testi → tek dosya `AfterHoursFC.exe` üretir.

### Şu An Sırada Ne Var?
- **Gerçek Oyuncu Playtest Turları:** Oyunun derlenmiş `.exe` sürümünde baştan sona oynanması ve bulunan her görsel/UI/hikâye/maç pürüzünün [docs/V1_BOARD.md](docs/V1_BOARD.md) içindeki 4 kulvardan ilgili olana 3–5 maddelik küçük paketler halinde işlenip kapatılması.

### Bilinçli Teknik Sınırlar / Tasarım Tercihleri
- **Çevrimdışı & Hafif:** Yerel LLM yoktur; oyun harici internet veya GPU VRAM'i yiyen yapay zekâ sunucusu gerektirmez (`~112.5 MB` tek `.exe`).
- **Tek Slot Gün Sonu Kaydı:** *Stardew Valley* tarzında yalnızca yatakta uyunduğunda (ve kritik kariyer dönemeçlerinde) atomik kayıt alınır.
- **Platform:** Şu an yalnızca `Windows Desktop (x86_64)` export preset'i yapılandırılmıştır (`export_presets.cfg`).

---

## 5. Fiziki Dosya ve Klasör Haritası

Proje kökü: `c:\Users\umutm\Documents\deneme`

```text
deneme/
├── README.md                    # Bu ana başucu rehberi
├── AGENTS.md                    # Tüm agent/sohbetlerin otomatik okuduğu proje anayasası
├── project.godot                # Godot 4.7.2 ayarları, 8 autoload, input haritası, 320x180 viewport
├── export_presets.cfg           # Windows Desktop tek dosya (.exe, embed_pck=true, include *.json)
├── default_bus_layout.tres      # 6 kanallı ses mikseri (Master/MusicDuck/Music/SFX/Ambience/UI)
├── match_prototype.tscn         # Kök hızlı maç prototip sahnesi
│
├── scripts/                     # 71 oyun betiği (35.738 satır)
│   ├── core/        (15 dosya, 9.221 satır)  # GameState + Career* modülleri, UniverseDB, DialogueReactionEngine, Quest/CutsceneDirector, SaveManager, SoundFX, MusicManager, SettingsManager
│   ├── world/       (19 dosya, 9.796 satır)  # StarterTown + TownZoneSpawner, BuildingInterior + Interior* modülleri, WorldUIHelpers, LockerRoom, TrainingGround, NPC/Sivil/Hayvan/Hava
│   ├── match/       (12 dosya, 8.592 satır)  # MatchDirector, MatchPlayer, AIFootballer, Ball, ScenarioGenerator, MatchEvaluator, FMSimOverlay, MatchHUD, NSSStrikeWidget
│   ├── ui/          (18 dosya, 6.215 satır)  # StoryDialogueBox, PCHubModal, PhoneModal, NegotiationModal, SeasonEndModal, MainMenu, PixelUITheme, tüm oyun içi modallar
│   ├── minigames/   ( 2 dosya,   974 satır)  # training_deck_scene.gd (kart antrenmanı), cafe_cards_scene.gd (21 iskambil)
│   ├── character/   ( 2 dosya,   502 satır)  # Prosedürel piksel karakter ve portre oluşturucu
│   └── data/        ( 3 dosya,   438 satır)  # FootballerStats, CharacterAppearance, NPCProfile veri sınıfları
│
├── scenes/                      # 19 .tscn sahnesi
│   ├── world/                   # starter_town, building_interior, locker_room, training_ground
│   ├── match/                   # match_prototype
│   ├── minigames/               # training_deck_scene, cafe_cards_scene
│   ├── ui/                      # main_menu, story_dialogue_box, pc_hub_modal, negotiation_modal, season_end_modal, crisis_event_modal, cards_minigame_modal, training_event_modal, sleep_transition_overlay, social_panel
│   └── character/               # procedural_character, character_portrait
│
├── data/json/                   # Veri odaklı oyun içeriği (export'ta *.json olarak gömülür)
│   ├── quests/                  # 11 görev dosyası (main_act1/2, arc_baba, arc_barista, 7 yan/kriz görevi)
│   ├── street_events.json       # Dinamik sokak olayları
│   ├── dialogues.json           # Günlük sohbet şablonları
│   ├── bot_barks.json           # Çevre NPC konuşma balonları
│   ├── inner_voice.json         # Gece ayna iç ses monologları
│   ├── personalities.json       # Kişilik, ilgi ve felsefe havuzları
│   ├── names.json               # Çok uluslu isim/kulüp üretici havuzu
│   ├── world_archetypes.json    # Kasaba/şehir harita arketipleri
│   ├── interior_colliders.json  # Arka plan mobilya çarpışma kutuları
│   ├── shop_items.json          # Mağaza, krampon ve ev yükseltme kataloğu
│   ├── training_deck.json       # Antrenman kart destesi
│   ├── training_events.json     # Antrenman olayları
│   └── crisis_events.json       # Kariyer kriz olayları
│
├── assets/
│   ├── sprites/                 # 809 PNG (interiors, props, character layers, lights, weather, ui, vfx)
│   ├── audio/                   # 92 dosya (music, sfx, ambience)
│   └── fonts/                   # Gridwright-Micro.ttf (HUD), Gridwright-Story.ttf (diyalog)
│
├── tests/
│   └── test_runner.gd           # 11 test grubu, 2.730 assertion koşan SceneTree test koşucusu
│
├── tools/
│   ├── export_windows.ps1       # Resmi 4 aşamalı tek dosya .exe yayın hattı
│   ├── run_godot_tests.ps1      # Import + ses bus + headless test koşucusu
│   ├── check_exported_ui_layout.gd # Export .pck içi UI 320x180 anchor doğrulayıcı
│   └── *.py                     # Piksel sanat / iç mekan / tileset üretim ve import yardımcı betikleri
│
├── docs/                        # Tüm tasarım, mimari, hikâye ve görev dokümanları
└── build/windows/
    └── AfterHoursFC.exe         # Derlenmiş tek dosya Windows sürümü (~112.5 MB)
```

### Çalışma Zamanı Kayıt Dosyalarının Fiziki Yeri
Oyun kayıtları proje klasörüne değil, Godot'nun `user://` kullanıcı veri dizinine yazılır:
- **Windows yolu:** `%APPDATA%\Godot\app_userdata\After Hours FC\`
  - `career_save.json` — Ana kariyer kaydı (`SaveManager`, şema v2, `.tmp → .bak → .json` atomik yazım + bozulma halinde `.bak` kurtarma)
  - `career_save.json.bak` — Otomatik yedek
  - `settings.cfg` — Ses, grafik ve metin hızı ayarları
  - `career_legacy.json` — Emeklilik / kariyer özeti dışa aktarımı

---

## 6. Teknik Mimari (Autoload & DAG Yapısı)

Oyunun genel durumu `8` global **Autoload Singleton** üzerinden yönetilir; ağır sahne ve çekirdek sınıfları ise **döngüsüz (DAG)** yardımcı modüllere bölünmüştür:

```mermaid
flowchart TD
    subgraph Autoloads["8 Global Autoload (project.godot)"]
        GS["GameState\nKariyer Cephesi"]
        UDB["UniverseDB\nNPC & Tepki Cephesi"]
        QD["QuestDirector\n11 JSON Gorev"]
        CD["CutsceneDirector\nSinematik Motoru"]
        SFX["SoundFX / MusicManager\nSceneTransition / Settings"]
    end

    GS --> CP["CareerPersistence\nKayit / Yukleme"]
    GS --> CLS["CareerLifeSystems\nFatura / Yan Is / Romantizm"]
    GS --> CSE["CareerSeasonEngine\nLig / MVP / Oduller"]
    CP --> SM["SaveManager\nAtomik .tmp -> .bak -> .json"]

    UDB --> DRE["DialogueReactionEngine\n0 ms 6 Arketip x 7 Baglam"]

    BI["BuildingInterior"] --> IRL["InteriorRoomLayouts\n14 Oda"]
    BI --> IA["InteriorAtmosphere\nIsik / Ses / Buhar"]
    BI --> IAC["InteriorActivities\nGala / Bar / Kira"]
    BI --> IPC["InteriorPropCatalog\n32x32 Olcek & WC"]
    BI --> WUI["WorldUIHelpers\nOrtak Toast & Modal"]

    ST["StarterTown"] --> TZS["TownZoneSpawner\nBina / NPC / Sivil"]
    ST --> WUI
```

### Kritik Teknik Kurallar (Yeni Kod Yazarken Bilinmesi Gerekenler)
1. **Döngüsüz (DAG) Tip Kuralı:** Yardımcı modüller (`InteriorRoomLayouts`, `CareerPersistence`, `TownZoneSpawner` vb.) ana kontrolcü sınıfını (`BuildingInterior`, `StarterTown`) parametre tipi olarak yazmaz (`host: Variant` veya `Node2D` kullanır).
2. **`class_name` Önbelleği:** Yeni `class_name` ekleyen/silen her değişiklikten sonra test koşmadan önce `--headless --import` çalıştırılmalıdır (`.godot/global_script_class_cache.cfg` yenilenir).
3. **Export `.pck` UI Anchor Kuralı:** Tüm tam ekran/ortalanmış UI modalları `.tscn` kökünde `layout_mode = 3` ve `_ready()` içinde açık `set_anchors_and_offsets_preset(...)` kullanır. Yayın hattı her export öncesi `.godot/exported/` klasörünü temizleyerek bayat `.scn` önbelleğinin anchor'ları sıfırlamasını engeller.
4. **Diyalog Tipografisi:** `StoryDialogueBox` okunabilirlik için `Gridwright-Story.ttf` kullanır; eksik glifli semboller (`▶▼✕✓↑↓♥`) yerine güvenli karakterler (`»`, `>>`, `[X]`) tercih edilir.

Detaylı dosya-modül dökümü için [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) dosyasına bakın.

---

## 7. Kurulum, Çalıştırma, Test ve Derleme Rehberi

### Gereksinimler
- **Godot Engine `4.7.2.stable`** (konsol sürümü önerilir; bu makinede `C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe`)
- **Godot 4.7.2 Export Templates** (yalnızca `.exe` derlemek için; Godot Editör → *Editor > Manage Export Templates*)
- **Python 3.12+** (statik proje bütünlük denetimi `check_godot_project.py` için)
- **Windows PowerShell** (yayın ve test betikleri için)

### A. Oyunu Geliştirme Modunda Çalıştırma
- **Godot Editöründen:** `project.godot` dosyasını açıp `F5` ile başlatın (ana sahne: `res://scenes/ui/main_menu.tscn`).
- **Komut Satırından:**
  ```powershell
  & "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe" --path "c:\Users\umutm\Documents\deneme"
  ```

### B. Kod ve Test Doğrulaması (Kademe 1 — ~15 saniye)
Her kod değişikliğinden sonra çalıştırılacak doğrulama komutları:
```powershell
# 1. Statik sahne / res:// / UID bütünlük denetimi
python .agents/skills/godot-nodes-scenes/scripts/check_godot_project.py c:\Users\umutm\Documents\deneme

# 2. Yeni class_name varsa sınıf önbelleğini yenile
& "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe" --headless --path "c:\Users\umutm\Documents\deneme" --import

# 3. Ses bus + 2.730 otomatik headless testi çalıştır
powershell -ExecutionPolicy Bypass -File tools/run_godot_tests.ps1 -GodotExe "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe"
```
> Görsel veya UI değişikliği yapıldıysa, ek olarak gerçek GPU üzerinde pencere açan ekran görüntüsü kontrolü zorunludur (bkz. [AGENTS.md](AGENTS.md)).

### C. Tek Dosya Windows `.exe` Derleme Hattı (Kademe 2)
Manuel editör export'u yerine **her zaman** resmi yayın hattı kullanılır:

```mermaid
flowchart LR
    S1["1. Statik Denetim\ncheck_godot_project.py"] --> S2["2. Test Kapisi\n--import + Audio Bus\n+ 2730 Test"]
    S2 --> S3["3. Paket Smoke Testi\n.godot/exported temizle\nsmoke_test.pck 120 kare\n+ PCK_UI_PASS"]
    S3 --> S4["4. Release Export\nbuild/windows/\nAfterHoursFC.exe"]
```

```powershell
# Resmi tek dosya .exe derlemesi (tüm kapılar otomatik koşar)
powershell -ExecutionPolicy Bypass -File tools/export_windows.ps1 -GodotExe "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe"

# Üretilen .exe için 60 karelik duman testi
.\build\windows\AfterHoursFC.exe --headless --quit-after 60
```

**Export Yapılandırması (`export_presets.cfg`):**
- `binary_format/embed_pck=true` → Tüm oyun verisi tek `.exe` içine gömülür.
- `include_filter="*.json"` → Tüm görev, diyalog ve veri JSON'ları pakete dahil edilir.
- `exclude_filter="tests/*,tools/*,build/*,.agents/*,skills-lock.json"` → Geliştirme/test dosyaları dağıtıma girmez.

---

## 8. Kontroller

| Bağlam | Tuş / Girdi | İşlev |
|---|---|---|
| **Kasaba & İç Mekan** | `W A S D` / Ok Tuşları | Yürü |
| | `Shift` | Koş (sprint) |
| | `E` | Etkileşim / Konuş / Kapıdan Gir-Çık |
| | `F` | Gece kulübünde NPC'ye içki ısmarla |
| | `P` | Telefon (mesajlar, ilişkiler, faturalar) |
| | `G` veya `J` | Görev Günlüğü |
| | `M` veya `Tab` | Kasaba Haritası |
| **Diyaloglar** | `Space` / `Enter` / Sol Tık | Metni tamamla / İlerle |
| | Ok Tuşları + `Enter` / Fare | Seçenek seç |
| **Maç İçi (2D — PES Şeması)** | Ok Tuşları (`pes_move_*`) | Koş / Hareket & Köşe Nişanı |
| | `E` (`pes_sprint`) | Sprint (Hızlanma) |
| | `X` (`pes_pass_short`) | Kısa Pas / Savunmada Pres (basılı) / Topsuz Pas İste |
| | `W` (`pes_pass_through`) | Ara Pası |
| | `D` (`pes_cross_long`) | Orta / Havadan Uzun Pas (Duran topta iptal) |
| | `A` (`pes_shoot`) | Şut / Vole / Savunmada Müdahale (Duran topta güç kilitle & vur) |
| | `Q` (`pes_chip_mod`) | Aşırtma (`Q + A`) / Topsuz Pas İste |
| | `C` veya `Shift` (`pes_finesse_feint`) | Tek tık: Vücut Çalımı / Basılı (`C + A`): Falsolu Plase Şut |
| | `Space` (`call_for_pass`) | Topsuz Pas İste / Gol Sevincini Geç |
| | `V` / `1-2-3` / `H` | Efor Modu (Eko/Nor/Yuk) / FM Sim Hızı / Maç Rehberi |
| **Gamepad** | Sol Analog / D-Pad + A / B / X / Y | Tam destek (`GameState._register_gamepad_bindings`) |

---

## 9. Çalışma Düzeni ve Diğer Proje Belgeleri

Proje, bağlam şişmesini ve yan etki hatalarını önlemek için **4 uzmanlık kulvarı** (1. Dünya/Sanat, 2. UI/UX, 3. Hikâye/Tepki Motoru, 4. Maç/Kariyer) halinde yürütülür. Her yeni oturum tek bir kulvardan en fazla 3–5 madde üstlenir.

| Belge | İçerik |
|---|---|
| [AGENTS.md](AGENTS.md) | Kapsam dondurma, 4 kulvar dosya sahipliği, teknik yasaklar ve 2 kademeli doğrulama anayasası |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Autoload'lar, DAG yardımcı modül haritası ve sık kullanılan komutlar |
| [docs/V1_BOARD.md](docs/V1_BOARD.md) | 4 kulvarlı canlı v1.0 hata & görev panosu + yeni sohbet başlangıç şablonları |
| [docs/GDD.md](docs/GDD.md) | Oyun tasarım belgesi (mekanik ve sistem tasarımı) |
| [docs/STORY_BIBLE.md](docs/STORY_BIBLE.md) | Evren, ana hikâye arkları ve karakter rehberi |
| [docs/YAZIM_REHBERI.md](docs/YAZIM_REHBERI.md) | Türkçe diyalog tonu ve karakter dili kuralları |
| [docs/CORE_LOOP_VE_YOL_HARITASI.md](docs/CORE_LOOP_VE_YOL_HARITASI.md) | Oynanış döngüsü ve geliştirme geçmişi |
| [docs/ART_ASSET_GUIDE.md](docs/ART_ASSET_GUIDE.md) | Piksel-art standartları, ölçekler ve asset yerleşim kuralları |
