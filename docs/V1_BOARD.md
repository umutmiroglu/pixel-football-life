# After Hours FC — v1.0 Görev & Hata Panosu (`V1_BOARD.md`)

> **Kural:** Kapsam donduruldu. Her yeni sohbet yalnızca **tek bir paketten (3–5 madde)** sorumludur. Koda dokunmadan önce aşağıdaki 4 maddelik ön kontrolü yazıp onay alır; Kademe 1 doğrulamasını (test + görselse gerçek GPU ekran görüntüsü) geçmeden `[x]` işaretlemez.

### Yeni Oturum Başlangıç Şablonu (Zorunlu Ön Kontrol)
```text
docs/V1_BOARD.md içindeki [Paket X / Kulvar Y — maddeler] maddelerini uygula. AGENTS.md kurallarına uy.

Koda dokunmadan önce şu 4 maddeyi yaz ve onayım olmadan dosya düzenleme:
1. Sadece hangi dosyalara dokunacaksın? (Kulvar dışına çıkma; açıkça yazılı paket istisnaları hariç)
2. Herhangi bir Autoload değişkenini, sinyali veya host: Variant çağrısını etkiliyor musun?
3. İş bitince hangi testleri ve gerçek GPU ekran görüntüsü kontrollerini alacaksın?
4. AGENTS.md Bölüm 7'ye göre hangi godot-* ve ilgili oyun skill'lerini yükledin? (Gerekmiyorsa neden atladığını 1 cümleyle yaz)
```

### Uygulama Sırası Özeti
1. **Paket 0 (Kulvar 4 — Kritik):** `.exe` maç geçiş crash'i ve maç mantık hataları (`4.1–4.4`)
2. **Paket 1 (Kulvar 1):** İç mekanlar & idman sahası ölçek/yerleşim (`1.1–1.4`)
3. **Paket 2 (Kulvar 1):** Dış mekan, otobüs durağı, tabela & atmosfer (`1.5–1.7`)
4. **Paket 3 (Kulvar 2):** Modallar, piksel tema, tipografi & HUD okunabilirliği (`2.1–2.5`)
5. **Paket 4 (Kulvar 2):** 2D Maç & FM arayüz cilası + tam yayın doğrulama kapısı (`2.6–2.8`)

---

## Paket 0 — Kulvar 4: Maç Crash & Mantık Hataları *(Tamamlandı)*
**Kapsam:** `scripts/match/`, `scenes/match/`, `tests/test_runner.gd` *(İstisna: `4.3` doküman senkronu için `README.md`; `4.1` kök nedenine göre `project.godot`, `scripts/core/scene_transition.gd`)*

- [x] **4.0 — GameState Modülerleştirme (`CareerPersistence`, `CareerLifeSystems`, `CareerSeasonEngine`)** *(tamamlandı)*
- [x] **4.1 — `.exe` maç geçişi crash'i:** `0xc0000005` (`Object::get_class_name` UAF) kök nedenleri giderildi (`project.godot` Windows AccessKit devre dışı + `dummy` sürücü, `SceneTransition` odak bırakma + `call_deferred` geçiş, `ball.gd`/`match_player.gd`/`ai_footballer.gd`/`match_director.gd` sarkan `AIFootballer` referans temizliği ve `is_instance_valid` korumaları, kullanılmayan kök `match_prototype.tscn` silindi). Resmi `tools/export_windows.ps1` ile üretilen `build/windows/AfterHoursFC.exe` (60 kare `exit=0` + gömülü `.pck` GPU tam akış testi) doğrulandı.
- [x] **4.2 — FM 72. dakika çoklu olay kilidi:** Pozisyon başına tek sonuç kilidi (`_scenario_outcome_locked`), direk tekrar engeli, kale ağı çarpışmasını direk sinyalinden ayırma (`ball.gd`), golden sonra direk/aut bloklama, direkten dönüp gol olduğunda eski direk satırını temizleme ve gol/simülasyon dönüşünde `MatchHUD.clear_banner()` eklendi.
- [x] **4.3 — Tekil maç kontrol şeması:** Canlı PES klavye şeması (`Oklar:Koş`, `X:Pas`, `W:Ara`, `D:Orta`, `A:Şut`, `Q+A:Aşırt`, `C:Çalım` / `C+A:Falso`, `E:Hız`) `match_hud.gd`, `scenes/match/match_prototype.tscn`, `scenario_generator.gd`, `nss_strike_widget.gd`, `match_director.gd` ve `README.md` arasında tekilleştirildi.
- [x] **4.4 — Maç saati ve forma numarası tutarsızlığı:** Halısaha turları, hikâye senaryoları, goller ve devre arası (`46'`) dönüşünde `_sync_fm_header()` ile üst saat / FM spiker senkronu sağlandı; `ScenarioGenerator.ensure_unique_shirt_numbers()` tüm 22 senaryo + özel hikâye/halısaha senaryolarında takım içi ve oyuncu mevkisine göre (`CAM=10`, `ST=9`, `WING=11`) benzersiz forma numaralarını garanti altına aldı (`2.898` test + gerçek GPU ekran görüntüsü doğrulandı).

---

## Paket 1 — Kulvar 1: İç Mekanlar & İdman Ölçekleri *(Tamamlandı)*
**Kapsam:** `scripts/world/`, `scenes/world/`, `assets/sprites/`, `data/json/interior_colliders.json`

- [x] **1.0 — Monolit Ayrıştırma & 13 İç Mekan Piksel/WC/Hastane Düzeltmesi** *(tamamlandı)*
- [x] **1.1 — 1+0 Ev banyo temizliği:** Kopya runtime klozet (`home/toilet.png`) kaldırılıp sağ duvara hizalı tek gömülü klozete indirildi; banyo genişliği daraltıldı (`home_bg*.png`: `320x144` → `288x144`, Banyo `x: 112..176`), çamaşır makinesi sol-alt köşeye (`(126, 52)`), çöp kutusu sağ-alt köşeye hizalandı ve banyo aynası/lavabo/lamba parıltısı yeni duvara senkronlandı.
- [x] **1.2 — 1+0 Ev stüdyo yerleşimi:** `6x3` dev halı `4x2` (`64x32`) olarak TV önüne dengelenip karşısına kompakt kanepe eklendi; sağdaki `coffee_table` ile `bar_stool` çakışması giderildi; tavan şeridine taşan duvar saati (`(-13, -55)`), iki tablo ve pencereler duvar yüzüne indirildi; `data/json/interior_colliders.json` `home` kutuları güncellendi.
- [x] **1.3 — Kafe (Köşe Kahve) ölçek ve NPC düzeltmesi:** Sağ kenardaki 4. müdavim kaldırıldı ve `_spawn_interior_regular()` içine oda-içi ilk-isim tekilleştirme koruması eklenerek kopya `Deniz` oluşumu engellendi; `InteriorPropCatalog` ve `_add_table_group()` ile yuvarlak masalar sandalyelere ve iki fincana göre orantılandı; `corner_cafe_bg*.png` içinde tavan şeridine taşan saat ile kitaplık aşağı çekildi, WC arkasındaki kitaplık ve sağ salondaki çakışan gömülü masa/sandalyeler temizlenip `interior_colliders.json` güncellendi.
- [x] **1.4 — İdman sahası asset ölçeği ve çakışma:** `training_ground.gd` içinde turuncu huniler (`0.56`) ve futbol topları (`0.58`) oyuncu boyuna orantılandı; hunilere, toplara ve sarı frikik mankenlerine `StaticBody2D` çarpışması eklendi; `mate_striker` (`(120, 58)`) sarı mankenlerin altından çekilerek isim etiketi çakışması ve `train_capt` huni çakışması giderildi (`2.898` test + fizik çarpışma + 7 gerçek GPU ekran görüntüsü doğrulandı).

---

## Paket 2 — Kulvar 1: Dış Mekan & Atmosfer *(Tamamlandı)*
**Kapsam:** `scripts/world/`, `scenes/world/`, `assets/sprites/`

- [x] **1.5 — Otobüs durağı ve halısaha tabelası:** `starter_town.gd` içinde durak camına binen ön-profil sarı otobüs rozeti (`marker_bus.png`) kaldırılıp standart altın `[!]` rozeti durak çatısının üstüne (`pos + (-20, -51)`) hizalandı; `HALISAHA` çatısındaki düz yeşil `ColorRect` yerine `assets/sprites/props/halisaha_sign.png` piksel-art saha tabelası (çatı ayakları, projektörler, çim şeritleri ve konturlu ortalanmış başlık; kasaba ve şehir çatı yüksekliklerine uyumlu) eklendi.
- [x] **1.6 — Dış mekan NPC çarpışması ve görsel artık:** `town_civilian.gd` (`Yavuz` dahil tüm sokak sivilleri) `Node2D` → `CharacterBody2D` (`collision_layer = 2`, `collision_mask = 3`, `_physics_process` + `move_and_slide()` + oyuncuya yol verme duruşu) yapısına geçirildi ve `starter_town.tscn` içindeki `TownPlayer/CollisionShape2D` ayak merkezine `(0, 3)` hizalanarak tüm yönlerde `12.0 px` fiziksel ayrışma doğrulandı; `town_player.gd` içinde ayak hizasında mavi şerit artığı gibi duran `_sprint_bar_bg`/`_sprint_bar_fill` `ColorRect` kaldırıldı.
- [x] **1.7 — Meydan tabelası ve bulut gölgeleri:** `town_zone_spawner.gd` çıkış yön tabelalarındaki (`MEYDAN ▶`, `◀ MAHALLE`, `▼ KUMSAL & ISKELE`, vb.) yazılar doğrudan ahşap tabela levhasının üstüne (`SignBoard`) yerleştirildi, `world_zone_builder.gd` içinde `residential` demir bisiklet parkı (`(192, -64)`) ve şehir telefon kulübesi (`(196, -64)`) tabelayla çakışmayacak şekilde üst avluya alındı; `weather_overlay.gd` bulut gölgesi opaklığı `0.25/0.16` → `0.08/0.06` (`TEXTURE_FILTER_LINEAR`) seviyesine indirildi (`check_godot_project.py` `0 errors`, `2.898` test `0 failed`, fizik çarpışma + 6 gerçek GPU ekran görüntüsü doğrulandı).

---

## Paket 3 — Kulvar 2: Modallar, Tema & Tipografi *(Tamamlandı)*
**Kapsam:** `scripts/ui/`, `scenes/ui/`, `tools/check_exported_ui_layout.gd` *(Açık Paket İstisnaları: `2.2` için `scripts/minigames/training_deck_scene.gd` & `scenes/minigames/training_deck_scene.tscn`; `2.5` için `scenes/world/starter_town.tscn` & `scenes/world/training_ground.tscn` HUD şeritleri; onaylı `2.3`/`2.4` kök neden istisnaları: `scripts/core/settings_manager.gd`, `project.godot`, `assets/fonts/crisp_ui_font.tres`)*

- [x] **2.0 — StoryDialogueBox Yeniden Tasarım, Okuma Hızı & Export `.pck` `0x0` Anchor Düzeltmesi** *(tamamlandı & `PCK_UI_PASS` doğrulandı)*
- [x] **2.1 — Gece Aynası (`InnerVoiceModal`) ekran taşması:** `inner_voice_modal.gd` içine `_sync_frame_bounds()` (`grow_horizontal = GROW_DIRECTION_END`, `clip_contents = true`, `10..310` / `86..174`), `ScrollContainer` sarmalı seçim kutusu, piksel seçim çerçevesi ve `_title_label` overrun koruması eklendi; 74 karakterlik uzun seçimlerle bile `320x180` içine tam ortalandığı test + GPU ekran görüntüsüyle doğrulandı.
- [x] **2.2 — Kartlı antrenman (`training_deck_scene`) düzeni:** `CardArtRect` sol kırmızı-altın kart çerçevesinin (`LeftDeckCard` `64x96`) sanat penceresine taşındı; Reigns eğim ve fırlatma animasyonu yalnızca `LeftDeckCard`'a indirilip metin/seçenek paneli (`CardPanel`) `rotation = 0` düz tutuldu; üst üste binen `_swipe_stamp_lbl` özel satıra alındı, seçenek buton marjları düzeltilip üst 4 gösterge çubuğu piksel stile geçirildi.
- [x] **2.3 — Ayarlar ve karakter oluşturma piksel tutarlılığı:** `PixelUITheme` içine piksel `HSlider`, `LineEdit`, kompakt buton (`-`/`+`, `<`/`>`) ve `ProgressBar` yardımcıları eklendi; `SettingsManager` 5 ses sürgüsü piksel tutamaçlı hale getirilip `Sarsinti` butonu `Ekran Modu`/`Metin Hizi` ile tam genişlikte hizalandı; Karakter Oluşturma'da `AFTER HOURS FC` başlığı `Gridwright-5x7.ttf` + outline/gölgeyle kesilmesiz hale getirilip isim kutusu ve `-`/`+`/`<`/`>` butonları piksel kenarlığa geçirildi.
- [x] **2.4 — Font boşlukları ve metin kesilmeleri:** `assets/fonts/crisp_ui_font.tres` (`Gridwright-Story.ttf`, `FontVariation`, `spacing_space = 1`) + `project.godot` (`default_font_subpixel_positioning = 3`) ve `PixelUITheme.get_crisp_ui_font()` ile küçük boyutlardaki boşluk çökmesi ve harf kaybı (`SES SEVIYELERI`, `Fizik`, `Kizil`, `kasabasinda herkes`, `Gogsunle yumusatip`, `kaydir veya`, `Baslamamis hikayeler`) giderildi; `QuestJournalModal` `4px` satırları `5px`'e çıkarıldı; `StoryDialogueBox._update_title_pill()` akıllı kesmeye geçirilerek `YENI 1+0 DAIRE & KIRA SOZLESMESI` etiketi tam görünür yapıldı.
- [x] **2.5 — HUD kenar payı ve etkileşim okunabilirliği:** `starter_town.tscn` `TopBar/VBox` sol/sağ `8px` kenar payı + `grow_horizontal = 1` + `QuestHintLabel` `clip_text` ile `[YEDEK]` sol kesilmesi giderildi; `starter_town.tscn` ve `training_ground.tscn` `[E]` alt yazılarının arkasına yarı saydam koyu bant (`StyleBoxFlat_prompt`) eklendi; `interact_bubble.gd` içindeki dev `E` etkileşim ikonu (`0.58`) ve yedek balon küçültüldü (`2.929` test + `check_godot_project.py` `0` hata + 8 gerçek GPU ekran görüntüsü doğrulandı).

---

## Paket 4 — Kulvar 2: Maç & FM Arayüz Cilası *(Tamamlandı)*
**Kapsam:** `scripts/match/match_hud.gd`, `scripts/match/nss_strike_widget.gd`, `scripts/match/fm_sim_overlay.gd`, `scenes/match/match_prototype.tscn`, `tools/check_exported_ui_layout.gd` *(Not: Paket 0 maç mantık dosyalarına dokunduğu için Paket 4 mutlaka Paket 0 kapandıktan sonra çalıştırılır.)*

- [x] **2.6 — 2D Maç HUD kesilme ve kutu oranları:** `match_hud.gd` ve `match_prototype.tscn` içinde alt aksiyon şeridi (`[NOR]`/`[EKO]`/`[YUK]`, `[YERDEN]`/`[HAVADAN]`, piksel `28x7` `StaminaBar`) `SIZE_SHRINK_BEGIN` ve `ControlsHint` (`5px` + `OVERRUN_TRIM_ELLIPSIS`) korumasıyla sıfır kesilmeye alındı; `nss_strike_widget.gd` içinde sol üstteki `SERI x2` / `ALEV ALDI!` ve `HOCA: Gol/Asist (0/1)` kutuları `_font.get_string_size()` ile tek satır metne göre daraltıldı ve `set_anchors_and_offsets_preset` uygulandı.
- [x] **2.7 — FM ekranı buton ve debug temizliği:** `fm_sim_overlay.gd` ve `match_prototype.tscn` içinde alt kontrol butonları (`1x/2x/4x`, `Eko/Nor/Yuk`, `Pozisyon`, `Soyunma`) ve devre arası butonları köşe çizgisi (`-`) bindirmeyen 1px piksel `StyleBoxFlat` stiline geçirildi, uzun kulüp adlarında üst/alt satırın `320px` dışına taşması giderildi; sağ alttaki `[TAB] Test` ipucu `FMSimOverlay.format_controls_hint()` (`OS.is_debug_build()`) ile release derlemesinde gizlenip `MatchHUD.toggle_debug_panel()` korundu.
- [x] **2.8 — Paket doğrulama kapısı:** `tools/check_exported_ui_layout.gd` `MatchPrototype` (`FMSimOverlay`, `MatchHUD`, `NSSStrikeWidget`) kontrolleriyle genişletildi; resmi `tools/export_windows.ps1` hattı (`check_godot_project.py` `0` hata / `1034` dosya, `--import`, `check_audio_buses.gd` `0` bilinmeyen bus, `test_runner.gd` `2.929 passed, 0 failed`, `.godot/exported/` temizliği, `smoke_test.pck` 120 kare + `PCK_UI_PASS`, tek dosya `build/windows/AfterHoursFC.exe` `112.54 MB`) + `.exe` 60 kare duman testi (`exit=0`) + gömülü `.pck` gerçek GPU ekran görüntüleriyle tüm v1.0 paketleri kapatıldı.

---

## Kulvar 3 — Hikaye, Karakter & Tepki Motoru *(Tamamlandı)*
**Kapsam:** `data/json/`, `scripts/core/universe_db.gd`, `scripts/core/dialogue_reaction_engine.gd`, `scripts/core/dialogue_runner.gd`, `scripts/core/quest_director.gd`, `scripts/core/cutscene_director.gd`

- [x] **3.1 — Local LLM Tam Temizliği:** `LocalLLMManager`, 2 GB model + sunucu ve eski ayar/test kalıntıları tamamen kaldırıldı.
- [x] **3.2 — 0 ms Özgün Türkçe Tepki Motoru:** `DialogueReactionEngine` (`6` arketip × `7` bağlam ekseni) 4 eski LLM noktasına ve `dialogue_runner.gd`'ye bağlandı.
- [x] **3.3 — Yeni Tepki Motoru Testleri:** Tüm 6 arketip ve bağlam kombinasyonları `test_runner.gd` içinde doğrulandı (`2.730` test) + GPU ekran görüntüleriyle kontrol edildi.
- [x] **3.4 — Sıradan Dünya Açılışı & İlk Hafta Doğal Tutorial:** Karakter oluşturma sonrası 3 sahneli atlanabilir piksel-art açılış özeti (`scenes/ui/opening_prologue.tscn`, `scripts/ui/opening_prologue.gd`: yağmurlu altyapı idmanı → kulüp imza masası & gerçek Başkan → 1+0 stüdyo & Perde 1 kartı), 1+0 evde fiziksel kuru-stoacı Baba sahnesi (`data/json/quests/intro_first_morning.json`), ilk sabah ayna yansıması (`data/json/inner_voice.json` `first_morning`), yumuşak çıkış kapısı hatırlatması ve 1. hafta pop-up'sız HUD rehber adımları (`QuestDirector.get_onboarding_hint`) tamamlandı (`test_opening_prologue_and_first_week_onboarding` + 6 gerçek GPU ekran görüntüsü doğrulandı).
- [ ] **3.5 — Playtest Hikâye & Diyalog Bulgu Slotu:** *(Playtestte çıkacak ek hikâye/diyalog pürüzleri buraya eklenir.)*

---

## Hibrit Editör `.tscn` İç Mekan Geçişi — Kulvar 1 *(Tamamlandı: Pilot + Paket H1–H4 / 18 Oda)*
**Kapsam:** `scenes/world/interiors/*.tscn`, `scripts/world/interior_scene_loader.gd`, `scripts/world/interior_room_scene.gd`, `scripts/world/interior_interactable.gd`, `scripts/world/building_interior.gd`, `tests/test_runner.gd`
**Ortak Standart (Her Oda İçin Zorunlu):**
- Her oda sahnesi 4 net gruptan oluşur: `Visuals` (`RoomBackground` `_edit_lock_ = true`), `Props` (`y_sort_enabled = true`, her prop kendi `CollisionShape2D` çocuğu + `metadata/_edit_group_ = true`), `Markers` (tüm `CutsceneDirector` / aktivite / NPC `Marker2D` isimleri birebir korunur), `Interactables` (`visible = false` varsayılan, hareketli prop'lara `linked_prop` bağlı).
- Dönüştürülmemiş odalar mevcut `InteriorRoomLayouts` kod yolunda geriye tam uyumlu çalışmaya devam eder; kullanıcı tarafından editörde kaydedilmiş mevcut `.tscn` koordinatlarına dokunulmaz (`AGENTS.md` §6).
- Her paket sonunda `check_godot_project.py` (`0` hata), `run_godot_tests.ps1` (`0 failed` + yeni oda testleri) ve gerçek GPU ekran görüntüsü doğrulaması zorunludur.

- [x] **Pilot (2 oda):** `home` (`scenes/world/interiors/home_studio.tscn` — kompakt `208x144` L-tipi 1+0, yarım boy banyo, güncel marker'lar) & `corner_cafe` (`scenes/world/interiors/corner_cafe.tscn` — TR + Pub varyantı, 4 kare animasyonlu `tv_stand` Maç TV, `TableGroup1..9`, sağ alt gömülü kanepe temizliği). (`3.014 passed, 0 failed` + gerçek GPU doğrulaması tamamlandı.)
- [x] **Paket H1 — Oyuncu Evleri (3 oda):**
  - `home_apt` (`scenes/world/interiors/home_apt.tscn` — 1+1 / 2+1 Daire; `448x160`, 3 bölge, 13 prop, 20 marker, 10 interactable)
  - `home_garden` (`scenes/world/interiors/home_garden.tscn` — 2+1 Bahçeli Ev; `464x160`, 3 bölge, 14 prop, 20 marker, 10 interactable)
  - `home_villa` (`scenes/world/interiors/home_villa.tscn` — 3+1 Villa; `528x176`, 3 bölge, animasyonlu şömine, 14 prop, 20 marker, 10 interactable)
  - (`InteriorSceneLoader` 4 oyuncu evi için ortak dinamik içerik desteğine geçirildi; `check_godot_project.py` `0` hata / `0` uyarı, `3.230 passed, 0 failed` headless test + 7 gerçek GPU ekran görüntüsü doğrulandı.)
- [x] **Paket H2 — Sosyal & Mağaza (4 oda):**
  - `gol_cafe` (`scenes/world/interiors/gol_cafe.tscn` — Gol Kafe; `384x144`, 3 bölge, 5 masa grubu + romantizm varyantı, fayanslı WC kabini, 21 marker, 6 interactable)
  - `bistro_cafe` (`scenes/world/interiors/bistro_cafe.tscn` — Bulvar Bistro & Kafe; `384x144`, 2 bölge, tezgâh + `nephew_free_croissant` koşullu kruvasan/defter propları, 3 bistro masası, duvar saati, 14 marker, 3 interactable)
  - `nightclub` (`scenes/world/interiors/nightclub.tscn` — Neon Club; `432x144`, 3 bölge, VIP `knock_doors` kapısı, bar + içkiler, animasyonlu DJ standı & 4 mumluk, dans pisti, koyu WC kabini, 14 prop, 37 marker, 5 interactable)
  - `sport_shop` (`scenes/world/interiors/sport_shop.tscn` — Spor Mağazası; `384x144`, 2 bölge, krampon vitrini, animasyonlu enerji otomatı, 5 marker, 5 interactable)
  - (`InteriorRoomScene` `knock_doors` ve `InteriorSceneLoader` `required_flag`/romantizm varyantı/4 oda dinamik içerik desteğine geçirildi; `check_godot_project.py` `0` hata / `0` uyarı (`1049` dosya), `check_audio_buses.gd` `0` bilinmeyen bus, `3.514 passed, 0 failed` headless test + 9 gerçek GPU ekran görüntüsü doğrulandı.)
- [x] **Paket H3 — Kulüp & Ofis (3 oda):**
  - `clubhouse` (`scenes/world/interiors/clubhouse.tscn` — Kulüp Binası; `448x160`, 2 bölge, Başkan Ofisi `knock_doors` kapısı, 2 animasyonlu duvar saati, su sebili, pazarlık masası + `contract_folder` + `nephew_chairman_favor` koşullu `cash_envelope`, 4 kupa sergisi (`required_trophy`), 15 marker, 3 interactable + `knock_door_0`)
  - `press_center` (`scenes/world/interiors/press_center.tscn` — Basın Merkezi; `448x160`, 2 bölge, Canlı Yayın Stüdyosu ON AIR `knock_doors` kapısı, duvar saati, sunucu rafı, otomat, basın masası, 12 marker, 3 interactable + `knock_door_0` + dinamik `training_clash` & `< 17:00` muhabir)
  - `real_estate` (`scenes/world/interiors/real_estate.tscn` — Emlak Ofisi; `384x144`, 2 bölge, Tapu & Proje Odası `knock_doors` kapısı, duvar saati, su sebili, 4 marker, 3 interactable + `knock_door_0`)
  - (`InteriorSceneLoader` `required_trophy` filtresi ve 3 oda dinamik içerik desteğine geçirildi; `check_godot_project.py` `0` hata / `0` uyarı (`1312` dosya), `check_audio_buses.gd` `0` bilinmeyen bus, `3.682 passed, 0 failed` headless test + 9 gerçek GPU ekran görüntüsü doğrulandı.)
- [x] **Paket H4 — Arkadaş Evleri & Özel Mekanlar (4 şablon / 6 oda):**
  - `friend_home_1` (`scenes/world/interiors/student_house.tscn` — Öğrenci Evi; `336x144`, 2 bölge, 7 zemin lekesi/decal + 3 dağınıklık objesi, animasyonlu `FriendTV` + duvar saati, 8 prop, 18 marker (`flat_*` dahil), 2 interactable)
  - `friend_home_2`, `friend_home_3`, `friend_home_4` (`scenes/world/interiors/teammate_house.tscn` — Takım Arkadaşı Evi varyantları; `336x144`, 2 bölge (`friend_home_2/3/4` dinamik salon adları), `captain`/`teammate` kanepe varyantları (`SofaTeal`/`SofaGrey`), animasyonlu `FriendTV` + duvar saati, 5 prop (çalışma zamanı 4), 4 marker, 2 interactable)
  - `hospital` (`scenes/world/interiors/hospital.tscn` — Şehir Hastanesi; `384x144`, 2 bölge, kilitli `HospitalArchitecture` fayans/kırmızı haç/bölme duvarı, animasyonlu duvar saati, 14 prop, 11 marker (`hosp_*` dahil), 2 interactable, 3 NPC)
  - `halisaha_arena` (`scenes/world/interiors/halisaha_arena.tscn` — Gece Halısaha Arena; `432x160`, 1 bölge, kilitli `PitchVisuals` çim şeritleri/`Line2D` saha & orta yuvarlak/kaleler, 3 projektör, 5 prop (2 bank + 3 huni), 20 marker (`halisaha_*` & `uk_*` dahil), 3 interactable, 4 NPC)
  - (`InteriorSceneLoader` 6 yeni oda eşlemesi, `captain`/`teammate` varyantı, oda-bazlı bölge adı ve 4 şablon dinamik NPC desteğiyle 18/18 tam kapsamaya geçirildi; `check_godot_project.py` `0` hata / `0` uyarı (`1316` dosya), `check_audio_buses.gd` `0` bilinmeyen bus, `3.966 passed, 0 failed` headless test + `0` ObjectDB sızıntısı + 9 gerçek GPU ekran görüntüsü doğrulandı.)

---

## Tamamlanan Temel Devir Altyapısı
- [x] `AGENTS.md` proje anayasası (otomatik yüklenir; Bölüm 6 **Görsel ve Yerleşim Alanı Kilidi** eklendi)
- [x] `README.md` ana başucu rehberi
- [x] `docs/ARCHITECTURE.md` güncel modül haritası ve komutlar
- [x] `docs/V1_BOARD.md` 5 paketli, ön-kontrol kapılı v1.0 görev panosu + Hibrit İç Mekan `.tscn` geçiş serisi (H1–H4)
- [x] **Kulvar 1 — Hibrit Editör İç Mekan Pilotu (`home` & `corner_cafe`):** `InteriorRoomScene`, `InteriorInteractable`, `InteriorSceneLoader` ve editörde sürükle-bırak düzenlenebilir `scenes/world/interiors/home_studio.tscn` + `scenes/world/interiors/corner_cafe.tscn` sahneleri tamamlandı (`check_godot_project.py` `0` hata, `3.014` headless test `0 failed`, `smoke_test.pck` + `PCK_UI_PASS`, gerçek GPU ekran görüntüleri doğrulandı).
- [x] **Bölüm 1 ("Zaten Var") Editör Hazırlık Paketi (`ASSET_MASTER_LIST.md` §1):** Masaüstünden seçkin 1.3 varlıkları + 1.1 `Meins/*.aseprite` çıktıları (`566` PNG, `0,30 MB`) düzenli `assets/sprites/` klasörlerine aktarılıp Godot `--import` ile tanıtıldı (`tools/import_section1_ready_assets.py`); `InteriorSceneLoader` (`7` animasyon klasörü + yatay şerit `AtlasTexture` + doğrudan `res://` önek desteği) ve `InteriorPropCatalog` (`food_extra` `32x32` merkezi ölçekleme) genişletildi; `scenes/editor_kits/01..08_*.tscn` (`631` kopyalanabilir düğüm) görsel palet sahneleri (`tools/generate_editor_kits.py`) üretilip `check_godot_project.py --strict` (`0` hata / `0` uyarı), `test_section1_ready_assets_and_editor_kits` ve 8 kitin gerçek GPU ekran görüntüleriyle doğrulandı.

---

## Bölüm 1 Varlık Yerleştirme & Entegrasyon Serisi *(Onaylı 4 Dalga Planı)*
> **Kaynak:** `/grill-me` tasarım oturumu — `AGENTS.md` §1.3 oturum disiplinine uygun olarak 4 kontrollü dalga halinde uygulanır; her dalga sonunda `check_godot_project.py --strict`, `test_runner.gd` ve gerçek GPU ekran görüntüsü doğrulaması zorunludur.

- [x] **Dalga 1 — NPC & Karakter Katmanları (Kulvar 3 / Karakter):** *(Tamamlandı)*
  - **Kapsam:** `scripts/data/character_appearance.gd`, `scripts/character/character_portrait.gd`, `scenes/character/character_portrait.tscn`, `scripts/character/procedural_character.gd`, `scenes/character/procedural_character.tscn`, `scripts/core/universe_db.gd`, `scripts/core/cutscene_director.gd`, `scripts/ui/main_menu.gd`, `tests/test_runner.gd`
  - **Sonuç:** `CharacterAppearance` (`13` saç + 16x16 siluet fallback, `6` sakal / `long`, `7` yüz aksesuarı, geriye uyumlu `headwear_id`, `with_kit_colors` saha temizliği), `CharacterPortrait` (`HeadwearSprite` + `doctor`/`chef`/`uniform` + genişletilmiş takım/sivil havuzları), `ProceduralCharacter` (`HeadwearSprite` + `16x16` şapka/bere/kulaklık/sırt çantası/baret), `UniverseDB`/`CutsceneDirector` doğal rol eşlemeleri (Baba & Barista sade/klişesiz korundu) ve `MainMenu` Karakter Oluşturma (`Akses.` + tüm yeni saç/sakal/aksesuarlar, `320x180` sıfır taşma) tamamlandı (`check_godot_project.py --strict` `0` hata / `0` uyarı, `test_dalga1_npc_character_layers` %100 geçti — toplam `4.188 passed`, `0` ObjectDB sızıntısı, 12 rol + Karakter Oluşturma gerçek GPU ekran görüntüleriyle doğrulandı).
- [x] **Dalga 2 — 18 İç Mekan Cerrahi Zenginleştirme (Kulvar 1):** *(Tamamlandı)*
  - **Kapsam:** `scenes/world/interiors/*.tscn`, `tests/test_runner.gd`
  - **Sonuç:** Mevcut mobilya koordinatları, etkileşimler ve `CutsceneDirector` marker'ları korunarak tüm 16 şablon sahnesi (18 oda) cerrahi olarak zenginleştirildi (`+161` görsel/animasyonlu detay, `+23` güvenli köşe/kale/sedye objesi, `-2` beyaz kale placeholder'ı): `halisaha_arena.tscn` beyaz kaleleri `mini_goal.png` (`GoalLeft`/`GoalRight`) + 4 animasyonlu `corner_flag.png` + `PitchStretcher`/`SidelineMedkit`/`PitchBall` ile değiştirildi; tüm diğer odalara boş duvar detayları (`ac_unit`, `bath_mirror`, `towel_rail`, `menu_board`, `exit_sign`, `fire_extinguisher`, `cork_board`, `whiteboard`, `wall_painting`, `shelf_wall`, `plant_hanging_vine`), masaüstü yiyecek/içecek (`coffee_steaming_f1..4`, fırın/pasta, bar/mutfak), çarpışmasız `pixel16/rugs` paspas/halıları (`z=-3`), animasyonlu ADD ortam ışıkları (`fluorescent`, `fireplace_glow`, `candle`) ve güvenli köşe propları eklendi; `hospital.tscn` el emeği 13-prop yerleşimi korunup yalnızca boş duvar detayları + tavan floresanları + `min_props: 13` senkronu yapıldı (`check_godot_project.py --strict` `0` hata / `0` uyarı (`1.893` dosya), `check_audio_buses.gd` `0` bilinmeyen bus, `test_dalga2_interior_surgical_enrichment` %100 geçti — toplam `4.505 passed, 0 failed`, `0` ObjectDB sızıntısı ve 16/16 şablon gerçek RTX GPU ekran görüntüleriyle sıfır taşma/çakışma doğrulandı).
- [ ] **Dalga 3 — Kasaba & Şehir Dış Mekanı (Kulvar 1):**
  - **Kapsam:** `scripts/world/world_zone_builder.gd`, `scripts/world/town_zone_spawner.gd`, `scripts/world/starter_town.gd`, `tests/test_runner.gd`
  - **Hedef:** Perde 1 Kasaba vs. Perde 2 Şehir kontrastlı sokak zenginleştirmesi — tüm haritalarda meydana animasyonlu güvercinler (`pigeon_left/right_f1..2`), mahalleye bisiklet & posta kutusu, Basın Merkezi önüne gazete kutusu, kulüp kampüsüne yol bariyeri, sahile fıçı/kova + sazlık + `Meins` piksel ördek (`sprite_0009.png`); animasyonlu trafik ışığı (`traffic_light_f1..3`), parkmetre ve geri dönüşüm kutuları yalnızca Şehir haritalarına (`is_city`). Mevcut bina tenteleriyle çakışmamak için yeni `awnings` şimdilik eklenmez.
- [ ] **Dalga 4 — UI, Mini-Oyunlar, Hava & VFX (Kulvar 2 / 4):**
  - **Kapsam:** `scripts/world/starter_town.gd`, `scripts/world/weather_overlay.gd`, `scripts/minigames/cafe_cards_scene.gd`, `scripts/minigames/training_deck_scene.gd`, `scripts/ui/town_map_modal.gd`, `scripts/ui/quest_journal_modal.gd`, `scripts/core/settings_manager.gd`, `scripts/match/match_director.gd`, `scripts/match/ball.gd`, `tests/test_runner.gd`
  - **Hedef:** Dış mekan HUD hava ikonunu 8 kare animasyonlu yap (`weather/icons_anim/`); 21 masasında değer yazılı çipler + dealer pulu + mekana göre masa/kart arkası varyantı; Kartlı Antrenmanda nadirlik çerçeveleri (`epic`/`legendary`) + kart FX; Harita/Görev Günlüğü/Ayarlar başlıklarına `Cozy UI` ikonları (`320x180` ve `PCK_UI_PASS` bozulmadan); 2D maç şut/gol/yağmur anlarına yeni `Pixel VFX` (`shockwave`/`sparkle`/`splash`).

---

## Faz 2 — İmza Motoru & Demo Hazırlığı (`ROADMAP_2027_2028.md`)

- [x] **Faz 2 — Paket A (2.1, 2.2 ve 2.4): Dinamik & Garantili Kadro Çekilişi, NPC Piksel Etiket UI & Erken Demo Zamanlaması** *(Tamamlandı)*
  - **Kapsam:** `scripts/core/universe_db.gd`, `scripts/core/career_persistence.gd`, `scripts/core/dialogue_runner.gd`, `scripts/core/quest_director.gd`, `scripts/ui/phone_modal.gd`, `scripts/ui/social_panel.gd`, `data/json/quests/sq_aldatan_es_01.json`, `data/json/quests/sq_baskanin_yegeni_01.json`, `tests/test_runner.gd` *(hiçbir `.tscn` dosyasına dokunulmadı)*
  - **Sonuç:** `father_main` ve `barista_main` sabit duygusal çapa olarak korunurken 8 dinamik rol (`capt_main`, `mate_nightlife`, `mate_striker`, `mate_mid`, `chairman_main`, `agent_main`, `press_main`, `shop_owner`) kontrollü havuzlardan dinamik çekilmeye ve her oyunda en az 2–3 `required_tags_all` yan hikâyesinin eşleşmesi garanti altına alınmaya başlandı; çekilen kadro ve özellik keşif durumu `CareerPersistence` (`universe_state`) ile kayıt/yükleme sonrası korunuyor (eski kayıtlar için güvenli fallback'li). `PhoneModal` (`Mesaj` Kadro Dosyası `#XXXX` + `Iliski` sekmesi piksel etiketleri) ve `SocialPanel` üzerinde 0→1→2 aşamalı piksel özellik etiketleri (`??? · ???` → `Ice Donuk · Gece Hayati`) eklendi. `sq_aldatan_es_01` (Hafta 2) ve `sq_baskanin_yegeni_01` (Hafta 4) + S1 H1–4 için 3 günlük görev aralığı ayarlandı (`check_godot_project.py` `0` hata / `0` uyarı, `check_scripts_compile.gd` `77/77`, `test_runner.gd` `4.505 passed, 0 failed` + 5 gerçek GPU ekran görüntüsü doğrulandı).
