# After Hours FC — Özel Çizim & Asset Üretim İncili (`ASSET_MASTER_LIST.md`)

> **Amaç:** Uzun soluklu özel piksel-art çizim maratonu için *After Hours FC*'nin **Demo → Perde 2 (Şehir) → Perde 3 (Final) → Steam v1.0** yolculuğundaki tüm özgün görsel ihtiyaçlarını tek merkezde, öncelik sırasıyla ve teknik ölçülerle toplamak.
>
> **Bağlı Rehberler:** [AGENTS.md](../AGENTS.md) · [STORY_BIBLE.md](STORY_BIBLE.md) · [ROADMAP_2027_2028.md](ROADMAP_2027_2028.md) · [V1_BOARD.md](V1_BOARD.md)

---

## 0. Altın Kurallar & Teknik Çizim Standardı

1. **Tekrar Çizim Yasağı:** Bu listede **yalnızca** mevcut paketlerde (`Gridwright`, `pixel16`, `sprint3`) veya kendi `Meins` klasöründe bulunmayan ya da *After Hours FC*'nin özgün kimliğini taşıyan görseller vardır. Bölüm 1'deki hazır kaynaklar **tekrar çizilmeyecektir**.
2. **Çözünürlük ve Izgara:** Oyun mantıksal viewport `320x180`, temel karo `16x16` pikseldir. Tüm oyun içi çizimler `TEXTURE_FILTER_NEAREST` (bulanıksız) piksel-art, **şeffaf arka planlı PNG-32 (RGBA)** olarak kaydedilir.
3. **Animasyon Dosya Kuralı:**
   - **İç/Dış Mekan Objeleri:** `isim_f1.png`, `isim_f2.png`, ... (`assets/sprites/interiors/anim/` standardı) veya tek yatay şerit `isim_strip.png` (`W*kare x H`).
   - **Portreler:** `64x64` taban kare; konuşma/göz kırpma animasyonu için yatay 4 kare şerit (`256x64`: `0=sabit, 1=göz kırp, 2=konuş1, 3=konuş2`).
4. **Ölçek Notu (`AGENTS.md §3`):** `32x32` küçük masa/hikâye objeleri doğrudan ham `1.0` değil, `InteriorPropCatalog` ölçeğiyle yerleştirilir; masaüstü objelerini **`16x16`** veya **`24x16`** çizmek sahneye `1.0` netliğinde en temiz oturumu verir.
5. **Entegrasyon Etiketleri:**
   - `Sahneye Tak` — Çizim bittiği an doğrudan Godot Editör'de `.tscn` içine yerleştirilebilir veya mevcut dosya yerine konabilir (kod değişikliği gerekmez).
   - `Kod Kancası` — Çizim hazır olduğunda küçük bir kod bağlantısı gerekir (ör. tuşlu→akıllı telefon kasası değişimi, şehir soyunma odası varyantı, liman vinci mini-oyun görseli). **Bu belgede hiçbir kod yazılmamıştır; çizimler geldikçe ilgili fazda bağlanır.**

---

## 1. ZATEN VAR — BUNLARI ÇİZME! *(Mevcut Hazine Envanteri — İşlendi & Editöre Hazır!)*

Uzun çizim modunda boşuna emek harcamaman için **zaten iyi durumda elinde olan** varlıklar (tüm 1.1 `Meins` exportları, 1.2 hazır paketler ve 1.3 seçkin masaüstü hazineleri artık proje içinde düzenli klasörlerde ve **8 görsel Godot Editör Vitrin/Palet sahnesinde** kopyala-yapıştır hazır!):

### 1.1 Senin Kendi Çizimlerin (Projede Aktif — Tekrar Çizme · `Kit 07`)
- **Maç & Antrenman:** `mini_goal.png` (`32x48`, `goalv.2.aseprite`), `pitch_stretcher.png` (`32x16`), `freekick_dummy.png` (`16x24`), `training_cone.png` (`16x16`), `corner_flag.png` (`48x24`, 3 kare animasyonlu), `nss_ball_big.png`, `soccer_ball_spin.png` (4 kare), `nss_reticle.png`.
- **Hikâye & Kupa Propları (`props/story/`):** `bakery_tray_croissant.png`, `book_open/angled/tactics.png`, `cash_envelope.png`, `contract_folder.png`, `flour_notebook.png`, `framed_vintage_team.png`, `medkit_bag.png`, `tin_trophy_taped.png`, `toothbrush_mug.png`, `trophy_bronze/silver/gold/golden_ball/star.png`.
- **UI & Başarımlar:** `ui/game_logo.png` (`192x48`), `ui/emotes/*` (`11` duygu/E tuşu/marker), `ui/crests/crest_01..06.png`, `icons/shop/` (`boots_power/curve/carbon`, `coffee`, `croissant`, `espresso`, `pr_agency`, `shop_partnership`, `tea`, `trophy_icon`), `icons/achievements/` (`6` mevcut başarım: `first_goal`, `hat_trick`, `foreign_transfer`, `club_champion`, `star_level5`, `world_legend`).
- **`Meins` `.aseprite` Çıktıları (`assets/sprites/props/meins_export/` — İncelendi & PNG'ye Çıkarıldı!):**
  - `[x]` `whistle.png` (`16x16`): **Kırmızı ipli hakem/hoca düdüğü!** *(Not: `A079`/`A091`/`A114` düdük ikonları için doğrudan kullanılabilir!)*
  - `[x]` `wall_painting.png` (`16x16`): **Ahşap çerçeveli eski siyah-beyaz takım duvar tablosu** (1+0 / Kulüp / Kahve duvarına hazır).
  - `[x]` `bus_icon.png` (`16x16`): **Sarı otobüs ikonu** (durak/harita menüsü için).
  - `[x]` `embles_strip.png` (`96x16`): 6 kulüp arması kaynak şeridi (`crest_01..06` şablonu).
  - `[x]` `goal_64.png` (`64x64`) & `ball_small.png` (`16x16`): Büyük 3D açılı kale & klasik 16x16 futbol topu.
  - `[x]` `sprite_0009.png` (`32x32` yeşil başlı ördek — sahil/park için), `sprite_0010.png` (`16x16` kırmızı kapaklı defter), `sprite_0011.png` (`16x16` balık çizimi).

### 1.2 Projede Kurulu Ama Henüz Az Kullanılan Hazır Paketler (Editör Kitlerine Alındı — Çizme, Yerleştir!)
- **`assets/sprites/pixel16/` (`260` PNG → `Kit 03`, `Kit 04`, `Kit 06`):** 6 renk × 3 yönlü koltuk/kanepeler, 12 yatak, sıcak abajur/lambaderler (`floor_lamp`, `table_lamp`), 14 saksı/sarmaşık bitkisi, duvar rafları & tablolar, animasyonlu şömine (`stone_fireplace_f1..5` → `Kit 01` & `Kit 03`), 25 mutfak objesi, 24 bar/pub objesi (`bar_back_shelf`, fıçı, şişe, tabaklar), 26 paspas/halı/puf (halılar çarpışmasız `z=-3`), 28 pazar & 46 doğa objesi.
- **`assets/sprites/interiors/anim/` (`11` animasyonlu obje → `Kit 01`):** `candle_stand_f1..3`, `desk_crt_f1..2`, `desk_monitor_f1..3`, `fireplace_f1..4`, `server_rack_f1..3`, `shower_f1..3`, `tv_stand_f1..4`, `vending_machine_f1..2`, `wall_clock_f1..4`, `washer_f1..4`, `water_cooler_f1..3`.
- **`assets/sprites/sprint3/food/` (`Kit 01` & `Kit 05`):** Animasyonlu `pan_f1..4`, `pot_f1..4`, `steam_f1..4` ve `InteriorPropCatalog` ölçekli içecek/tabaklar.
- **`assets/sprites/playing_cards/`:** 52 iskambil kartı + yeni aktarılan arka yüzler, çipler, masalar ve zarlar.

### 1.3 Masaüstünden (`C:\Users\umutm\Desktop\asetler\`) İçeri Alınan Seçkin Hazır Hazineler (`566` PNG · Toplam `0,30 MB`)
- `[x]` **`Gridwright Modern Town` → `assets/sprites/props/town_modern/` (`Kit 01` & `Kit 06`):** 26 sokak objesi (bisiklet, posta kutusu, parkmetre, geri dönüşüm, yangın musluğu, yol bariyeri, durak, telefon kulübesi, yol tabelaları, sokak ağaçları), `anim/` (`pigeon_left/right_f1..2`, `traffic_light_f1..3`, `fountain_f1..3`), `awnings/` (12 dükkan tentesi), `roof/` (8 çatı detayı), `signs/` (6 mini dükkan tabelası).
- `[x]` **`Gridwright Modern Office & Home` → `assets/sprites/props/office_home/` (`Kit 01` & `Kit 02`):** `wall/` (20 duvar objesi: `ac_unit`, `bath_mirror`, `cork_board`, `exit_sign`, `fire_extinguisher`, `menu_board`, `towel_rail`, `whiteboard`, `window_blinds`, kapılar/posterler), `anim/` (`sliding_door_f1..4`), `furniture/` (27 ofis/kafe/ev mobilyası: `copier`, `printer`, `reception_desk`, `meeting_table`, `filing_cabinet`, `shop_shelf`, ofis sandalyeleri, bölmeler).
- `[x]` **`Gridwright Food & Cooking Icons` → `assets/sprites/props/food_extra/` (`Kit 01` & `Kit 05`):** `anim/` (`coffee_steaming_f1..4`), `bakery/` (25 ekmek/pasta/muffin/donut/kruvasan), `drinks/` (8 içecek), `meals/` (17 yemek), `kitchen/` (13 mutfak/kiler objesi). Tümü `InteriorPropCatalog.FOOD_EXTRA_CATEGORY_SCALES` (`0.30..0.38`) ile 16x16 masa ölçeğine hazır!
- `[x]` **`Gridwright Pixel Portraits` & `Modern People` (Seçkin `.pck`-Dostu Set → `Kit 08`):**
  - `assets/sprites/portraits/layers/accessory/`: `acc_bandage_beige`, `acc_scar_red`, `acc_earrings_gold/silver`, `acc_monocle_gold`, `acc_eyepatch_black`.
  - `assets/sprites/portraits/layers/headwear/` *(16)*: bere (4), şapka (3), bandana (3), `head_headset_black/white`, `head_chef_hat_white`, baret (2), polis şapkası.
  - `assets/sprites/portraits/layers/outfit/` *(14 yeni)*: `outfit_labcoat_white`, `outfit_chef_white/black`, `outfit_suit_brown`, 2 gömlek-kravat, `outfit_police_navy`, 3 tişört, 4 üniforma.
  - `assets/sprites/portraits/layers/hair/` *(+30)* & `beard/` *(+6)*: 5 yeni saç (`braids`, `mohawk`, `pigtails`, `sidepart`, `slick` × 6 doğal renk) + 6 `beard_long`.
  - `assets/sprites/character/modern/accessory/` *(10)*: `beanie/cap/headphones/backpack/hardhat` (`_tint` + siyah/sarı).
- `[x]` **`Gridwright 2D Lights & Glow` → `assets/sprites/lights/anim/` & `lights/` (`Kit 01`):** Animasyonlu `fluorescent_f1..12`, `alarm_f1..8`, `police_f1..8`, `candle_f1..8`, `fireflies_f1..12`, `fireplace_glow_f1..8` (ADD blend materyali hazır!) + 9 yeni statik ışık/neon/pencere dokusu.
- `[x]` **`Gridwright Weather FX` & `Pixel VFX` → `weather/icons_anim/` & `vfx/` (`Kit 08`):** 21 adet 8 kare animasyonlu hava/mevsim ikon şeridi (`hframes=8`) + 12 yeni gerçekçi/spor VFX şeridi (`explosion_fire`, `fire_fire`, `hit_holy`, `hit_ice`, `lightning_holy`, `pickup_holy`, `shockwave_fire/steel`, `smoke_shadow`, `sparkle_steel`, `splash_nature`, `splat_nature`).
- `[x]` **`Gridwright Cozy UI / Icons` → `assets/sprites/icons/ui_cozy/` (`Kit 08`):** 24 UI ikonu (`map`, `journal`, `settings`, `sound`, `music`, `bag`, `gift`, `close`, `check`, oklar, kalpler, mevsim/hava ikonları).
- `[x]` **`Gridwright Cards & Dice` & `Deckbuilder Card UI` → `playing_cards/` & `card_ui/` (`Kit 08`):** 30 kart arkası (`backs/`), 40 çip (`chips/`), 10 masa/dealer (`tables/`), 18 zar (`dice/`), 41 kart çerçevesi (`frames/`), 22 kart efekti (`fx/`), 12 relik ikonu (`relics/`).

### 1.4 Godot Editör Vitrin / Palet Sahneleri (`scenes/editor_kits/` — Senin Çalışma Tezgâhın)

Herhangi bir iç mekan sahnesini (`scenes/world/interiors/*.tscn`) düzenlerken aşağıdan ilgili kiti yeni sekmede aç, beğendiğin objeyi tıkla (**`Backdrop` kilitlidir, yazılar kopyalanmaz**), **`Ctrl+C` → oda sahnesinde `Props` (mobilya) veya `Visuals` (duvar/halı/ışık) altına `Ctrl+V`** yap:

| Kit Sahnesi (`scenes/editor_kits/...`) | İçerik | Hazır Özellik |
| :--- | :--- | :--- |
| `01_animated_props_and_lights.tscn` | `28` animasyonlu obje & 2D ışık (`interiors/anim`, `sliding_door`, `stone_fireplace`, `coffee_steaming`, `pan/pot/steam`, `corner_flag`, güvercin/trafik/çeşme, `fluorescent`/alarm/polis/mum ışıkları) | `InteriorSceneLoader` yeni klasörleri (`pixel16`, `office_home`, `food_extra`, `town_modern`, `lights`) + şeritleri (`anim_strip_frames`) + doğrudan `res://` öneklerini otomatik oynatır! |
| `02_office_and_home_modern.tscn` | `47` modern ofis/klinik/ev objesi (20 duvar + 27 mobilya) | Duvarlar `z=-2` gölgesiz; mobilyalar `StaticBody2D` + `CollisionShape2D` hazır |
| `03_pixel16_furniture_and_rugs.tscn` | `133` Pixel16 koltuk, yatak, lamba, bitki, masa, tablo & halı | Halılar/paspaslar çarpışmasız `z=-3` (`no_shadow`) |
| `04_pixel16_kitchen_and_pub.tscn` | `49` Pixel16 bar/pub tezgâhı, raf, fıçı, şişe & mutfak objesi | Tezgâh/masalar çarpışmalı; şişe/tabaklar çarpışmasız üst dekor |
| `05_food_and_cafe_decor.tscn` | `74` kafe, fırın, yemek, içecek & animasyonlu mutfak objesi | Tümü `InteriorPropCatalog` (`0.28..0.38`) ile 16x16 masa ölçeğine normalize |
| `06_town_outdoor_and_nature.tscn` | `126` sokak objesi, tente, çatı, Pixel16 pazar & doğa | Dış mekan & bahçeli ev/villa dekorasyonu için hazır |
| `07_story_match_and_meins.tscn` | `33` kendi çizimin (`mini_goal`, kupa/hikâye propları & `Meins` exportları) | `mini_goal.png` halısaha için, `story` propları `InteriorPropCatalog` ölçekli |
| `08_ui_portraits_and_cards_showcase.tscn` | `141` görsel katalog öğesi (Cozy UI, animasyonlu hava, yeni portre katmanları, kart/çip/zar/çerçeve) | İnceleme ve seçim vitrini (kod değişmeden hazır kaynaklar) |

> **Yeniden Üretim Komutları:** İleride masaüstünden tekrar aktarım gerekirse `python tools/import_section1_ready_assets.py`, vitrin panolarını yenilemek için `python tools/generate_editor_kits.py` çalıştırılabilir.

---

## 2. Özet Çizim Sayacı

| Faz | Odak | Görev Satırı | Bireysel Görsel / İkon | Canlı / Animasyonlu Set |
| :--- | :--- | :---: | :---: | :---: |
| **Faz A — Demo & Temel Kimlik** | Placeholder temizliği, mahalle/futbol iç mekanları, dış cephe tabelaları, Tuşlu→Akıllı telefon, Demo UI & stat/arma/bayrak ikonları, Baba & Barista portreleri, 2D Kasaba maçı & mini-oyunlar | **127** | **220** | **43** |
| **Faz B — Perde 2 Şehir, Evrimler & Next Fest** | Lüks telefon/PC/ev "Sahte Açlık" koleksiyonu, Şehir stadyumu & lüks soyunma odası, Perde 2 & 3 sarmal objeleri, `320x180` kırılma tabloları, Steam Mağaza kapsülleri | **41** | **56** | **24** |
| **Faz C — Perde 3 Final & Tam Steam v1.0** | Final objeleri, `[İÇ SES]` #4, 3 Bedelli Felsefi Son (`320x180`) + Baba tribün karesi, 16 yeni Steam başarım rozeti (`unlocked` + `locked`) | **23** | **40** | **7** |
| **TOPLAM** | **Sıfır gereksiz tekrar, %100 *After Hours FC* özel üretimi** | **191 satır** | **316 görsel** | **74 animasyonlu set** |

---

# FAZ A — STEAM DEMO & TEMEL KİMLİK *(Öncelik 1 · İlk Çizilecekler)*

> Bu faz tamamlandığında oyundaki tüm sırıtan placeholder'lar yok olur, tüm 18 iç mekan futbol/mahalle ruhuna kavuşur, telefon evrimi başlar, Baba & Barista el çizimi ifadelerle canlanır ve 2D Maç + Kart + Yan İş ekranları Steam Demo kalitesine çıkar.

## A1. Kritik Placeholder Temizliği *(Halısaha, Gece Kulübü, Spor Mağazası, Hastane)*

### Halısaha Arena (`scenes/world/interiors/halisaha_arena.tscn`)
*Not: `mini_goal.png` (`32x48`) zaten senin çizimin — halısahadaki beyaz `ColorRect` kaleler onunla değişecek, yeniden kale çizme!*

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A001` | Halısaha Tel Örgü Duvar Paneli (yatay, tekrarlanabilir) | `32x32` | `1f` | `props/football/halisaha_fence_h.png` | Halısaha etrafındaki düz gri duvar yerine metal yeşil-gri tel örgü | `Sahneye Tak` |
| `[ ]` | `A002` | Halısaha Tel Örgü Köşe/Yan Panel | `16x32` | `1f` | `props/football/halisaha_fence_v.png` | Sol/sağ kenar tel çit ve file direği | `Sahneye Tak` |
| `[ ]` | `A003` | Halısaha Projektör Direği (Gece Yanar) | `16x40` | `2f` | `props/football/halisaha_floodlight_f1..2.png` | Hafif ısınma/parıltı titremeli saha kenarı projektörü | `Sahneye Tak` |
| `[ ]` | `A004` | Halısaha Dijital Skor Tabelası | `32x16` | `3f` | `props/football/halisaha_scoreboard_f1..3.png` | Kırmızı-yeşil LED skor & dakika yanıp sönmesi | `Sahneye Tak` |
| `[ ]` | `A005` | Saha Kenarı Su Kasası & Yedek Yelek Sepeti | `24x16` | `1f` | `props/football/pitch_water_crates.png` | Plastik su şişesi kasası + turuncu/yeşil antrenman yelekleri | `Sahneye Tak` |
| `[ ]` | `A006` | Halısaha Zemin Çimi (Kauçuk Siyah Noktalı Karo) | `32x32` | `1f` | `props/football/halisaha_turf_tile.png` | Gerçek yapay çim dokusu (mevcut düz yeşil yerine) | `Sahneye Tak` |
| `[ ]` | `A007` | Halısaha Dış Cephe Binası (Kasaba) | `128x80` | `1f` | `buildings/halisaha_ext.png` | Şu an `sport_shop_ext.png` ödünç alıyor; tel örgülü/branda çatılı özgün cephe | `Kod Kancası` |

### Gece Kulübü — "After Hours" (`scenes/world/interiors/nightclub.tscn`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A008` | DJ Kabini & Dönen Pikap / Ekolayzer | `48x28` | `4f` | `props/nightlife/dj_booth_f1..4.png` | Şu anki ofis monitörünün yerine ışıklı ekolayzerli gerçek DJ seti | `Sahneye Tak` |
| `[ ]` | `A009` | Dev Kulüp Hoparlör Kulesi (Bas Titreşimli) | `16x32` | `3f` | `props/nightlife/club_speaker_f1..3.png` | DJ kabininin iki yanına bas vurdukça şişen hoparlör | `Sahneye Tak` |
| `[ ]` | `A010` | Işıklı Dans Pisti Karosu (Neon Izgara) | `32x32` | `4f` | `props/nightlife/dancefloor_tile_f1..4.png` | Mor/pembe/camgöbeği ritmik parlayan dans pisti döşemesi | `Sahneye Tak` |
| `[ ]` | `A011` | Tavandan Sarkan Disko Topu / Lazer Barı | `24x16` | `4f` | `props/nightlife/disco_lights_f1..4.png` | Gece kulübü tavan/duvar üst kenarına hareketli ışık | `Sahneye Tak` |
| `[ ]` | `A012` | VIP Kadife Şerit Bariyer (Altın Direkli) | `32x16` | `1f` | `props/nightlife/vip_velvet_rope.png` | VIP köşesini ayıran kırmızı kadife ip | `Sahneye Tak` |
| `[ ]` | `A013` | Neon Işıklı İçki Rafı & Kokteyl Shaker | `32x32` | `2f` | `props/nightlife/neon_bar_shelf_f1..2.png` | Bar arkasına neon arka ışıklı modern kulüp rafı | `Sahneye Tak` |
| `[ ]` | `A014` | Neon Duvar Yazısı (`AFTER HOURS` / `VIP`) | `48x16` | `4f` | `props/nightlife/neon_afterhours_f1..4.png` | Ara sıra tek harfi titreyen pembe/camgöbeği neon tabela | `Sahneye Tak` |

### Spor Mağazası (`scenes/world/interiors/sport_shop.tscn`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A015` | Krampon Vitrin Standı (3 Kademe Sergili) | `32x32` | `1f` | `props/shop/cleat_display_stand.png` | Raflarda kırmızı/mavi/altın kramponların göründüğü ışıklı stand | `Sahneye Tak` |
| `[ ]` | `A016` | Formalı Cansız Manken | `16x32` | `1f` | `props/shop/jersey_mannequin.png` | Mağaza girişinde vitrin mankeni | `Sahneye Tak` |
| `[ ]` | `A017` | Metal Futbol Topu Kafesi/Sepeti | `24x24` | `1f` | `props/shop/ball_cage.png` | İçi klasik/modern futbol toplarıyla dolu tel sepet | `Sahneye Tak` |
| `[ ]` | `A018` | Duvar Forma & Atkı Askılığı | `32x24` | `1f` | `props/shop/wall_jerseys_rack.png` | Mağaza arka duvarında dizili renkli kulüp formaları | `Sahneye Tak` |
| `[ ]` | `A019` | Kasa Tezgâhı & POS Cihazı | `32x20` | `2f` | `props/shop/shop_register_f1..2.png` | Küçük yeşil ekranı yanıp sönen modern kasa | `Sahneye Tak` |

### Hastane & Revir (`scenes/world/interiors/hospital.tscn`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A020` | Duvar Röntgen Işık Kutusu (Ayak Bileği Filmi) | `24x20` | `2f` | `props/hospital/xray_lightbox_f1..2.png` | Futbol sakatlığı temalı hafif titreşimli röntgen panosu | `Sahneye Tak` |
| `[ ]` | `A021` | Fizyoterapi Matı & Pilates Topu | `32x24` | `1f` | `props/hospital/physio_mat_ball.png` | Sporcu rehabilitasyon köşesi | `Sahneye Tak` |
| `[ ]` | `A022` | Soğuk Sprey & Buz Kovası Sehpası | `16x16` | `1f` | `props/hospital/ice_spray_stand.png` | Spor hekimliği detayı | `Sahneye Tak` |
| `[ ]` | `A023` | Boy Ölçer & Sporcu Tartısı | `16x28` | `1f` | `props/hospital/medical_scale.png` | Muayene köşesi | `Sahneye Tak` |
| `[ ]` | `A024` | Sıramatik Dijital Ekran (`SIRA: 08`) | `24x16` | `3f` | `props/hospital/queue_display_f1..3.png` | Bekleme salonu duvarına kırmızı LED numaratör | `Sahneye Tak` |
| `[ ]` | `A025` | Hastane/Klinik Dış Cephe Binası (Kasaba) | `112x80` | `1f` | `buildings/hospital_ext.png` | Şu an `neighbor_home_2_ext.png` ödünç alıyor; kırmızı haçlı klinik cephesi | `Kod Kancası` |

---

## A2. Dış Cephe Özel Tabelaları & Sokak İmzaları *(Hibrit Kimlik Yıldızı)*

*Mevcut bina gövdelerini korurken binaların üstüne/kapı yanına asılacak, sokaktan geçerken her mekanı 1 saniyede tanıtan özel tabelalar!*

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A026` | Tabela: Köşe Kahve (Ahşap + Çay Bardağı) | `32x14` | `1f` | `props/signs/sign_corner_cafe.png` | Geleneksel sıcak kahvehane tabelası | `Sahneye Tak` |
| `[ ]` | `A027` | Tabela: Gol Kafe (Modern Kafe + Kahve/Top) | `32x14` | `2f` | `props/signs/sign_gol_cafe_f1..2.png` | Barista'nın işlettiği sıcak ışıklı kafe tabelası | `Sahneye Tak` |
| `[ ]` | `A028` | Tabela: Kasaba Spor Kulübü (Arma + Flama) | `40x16` | `1f` | `props/signs/sign_clubhouse.png` | Kulüp binası girişine resmi tabela | `Sahneye Tak` |
| `[ ]` | `A029` | Tabela: Basın Merkezi (`PRESS / ON AIR`) | `32x14` | `2f` | `props/signs/sign_press_f1..2.png` | Kırmızı "ON AIR" ışığı yanıp sönen tabela | `Sahneye Tak` |
| `[ ]` | `A030` | Tabela: Gece Kulübü Dış Neon | `40x16` | `4f` | `props/signs/sign_nightclub_f1..4.png` | Gece sokakta parlayan ikonik neon tabela | `Sahneye Tak` |
| `[ ]` | `A031` | Tabela: Spor Mağazası (Krampon İkonlu) | `32x14` | `1f` | `props/signs/sign_sport_shop.png` | Spor mağazası cephesi | `Sahneye Tak` |
| `[ ]` | `A032` | Tabela: Emlak Ofisi (Anahtar & Ev) | `32x14` | `1f` | `props/signs/sign_real_estate.png` | Kuzey Bulvarı emlak ofisi | `Sahneye Tak` |
| `[ ]` | `A033` | Tabela: Bistro Kafe (Sıcak Ampullü) | `32x14` | `2f` | `props/signs/sign_bistro_f1..2.png` | Kuzey Bulvarı bistro cephesi | `Sahneye Tak` |
| `[ ]` | `A034` | Tabela: Klinik / Acil Kırmızı Haç (Işıklı) | `20x20` | `2f` | `props/signs/sign_hospital_f1..2.png` | Klinik girişinde gece parlayan haç | `Sahneye Tak` |
| `[ ]` | `A035` | Kasaba Maç Günü İlan Panosu (Camlı) | `24x32` | `1f` | `props/town/matchday_board.png` | Meydanda "PAZAR 16:00 MAÇ VAR!" afişli ahşap pano | `Sahneye Tak` |
| `[ ]` | `A036` | Sokak Çay/Simit Arabası (Kırmızı Tenteli) | `32x24` | `2f` | `props/town/simit_cart_f1..2.png` | Sahil/meydana Anadolu kasaba ruhu katan hafif buharlı araba | `Sahneye Tak` |
| `[ ]` | `A037` | Dalgalanan Kulüp Sancağı / Sokak Bayrağı | `16x32` | `4f` | `props/town/club_banner_pole_f1..4.png` | Kulüp kampüsü ve stadyum girişi için rüzgârda dalgalanan bayrak | `Sahneye Tak` |
| `[ ]` | `A038` | Sahil İskele Babası & Martı (Canlı) | `16x24` | `4f` | `props/town/pier_bollard_seagull_f1..4.png` | Sahil kordonunda kafasını çeviren/kanat çırpan martı | `Sahneye Tak` |

---

## A3. İç Mekan Ruh Katmanı *(Futbolcu Evi, Mahalle Kahvesi, Kulüp, Basın, Soyunma Odası)*

*Koltuk, yatak, halı ve bitkileri `pixel16`'dan kullanıyoruz; burada odaları jenerik apartmandan çıkarıp **"burada 19 yaşında bir futbolcu yaşıyor"** dedirtecek özel objeler var.*

### 1+0 Ev & Arkadaş Evleri (`home_studio`, `student_house`, `teammate_house`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A039` | Kapı Önünde Çamurlu Eski Kramponlar | `16x12` | `1f` | `props/home/muddy_cleats_floor.png` | Giriş paspasının hemen yanında çamur lekeli krampon çifti | `Sahneye Tak` |
| `[ ]` | `A040` | Eski Tüplü TV (Maç / Karıncalı Yayın) | `24x24` | `4f` | `props/home/crt_tv_match_f1..4.png` | 1+0 ve öğrenci evine özel yeşil saha pikselli eski tüplü TV | `Sahneye Tak` |
| `[ ]` | `A041` | Duvar Futbol Posteri (Klasik Stadyum/10 No) | `16x24` | `1f` | `props/home/poster_football_1.png` | Duvara bantlanmış hafif kıvrık futbol posteri | `Sahneye Tak` |
| `[ ]` | `A042` | Duvara Asılı Kulüp Atkısı | `24x12` | `1f` | `props/home/wall_club_scarf.png` | Yatak başı veya kapı üstü kulüp atkısı | `Sahneye Tak` |
| `[ ]` | `A043` | Duvar Fikstür Takvimi (Kırmızı İşaretli) | `16x16` | `1f` | `props/home/wall_fixture_calendar.png` | Pazar günleri yuvarlak içine alınmış lig takvimi | `Sahneye Tak` |
| `[ ]` | `A044` | Kirli Çamaşır Sepeti (Taşan Forma/Çorap) | `16x18` | `1f` | `props/home/laundry_basket.png` | Banyo/yatak yanı yaşanmışlık detayı | `Sahneye Tak` |
| `[ ]` | `A045` | Eski Kalorifer Peteği (Üstünde Kuruyan Çorap) | `24x16` | `1f` | `props/home/radiator_socks.png` | 1+0 evin kış/kasaba atmosferi | `Sahneye Tak` |
| `[ ]` | `A046` | Futbolcu Spor Çantası (Yerde, Fermuarı Açık) | `20x16` | `1f` | `props/home/gym_duffel_floor.png` | İdmandan yeni dönülmüş hissi | `Sahneye Tak` |
| `[ ]` | `A047` | Gecikmiş Kira/Fatura Yığını & Kırmızı Damga | `16x12` | `1f` | `props/home/overdue_bills_desk.png` | S1 H1-3 geçim geriliminin masa üstü sembolü | `Sahneye Tak` |
| `[ ]` | `A048` | Eski Laptop + Dağınık Kulaklık Masası | `24x16` | `2f` | `props/home/old_laptop_desk_f1..2.png` | 1+0 PC köşesi (hafif ekran parıltılı) | `Sahneye Tak` |

### Köşe Kahve, Gol Kafe & Bistro (`corner_cafe`, `gol_cafe`, `bistro_cafe`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A049` | Bakır Çay Kazanı / Semaver (Buharlı) | `24x28` | `4f` | `props/cafe/tea_samovar_f1..4.png` | Köşe Kahve'nin kalbi! İnce buhar döngülü | `Sahneye Tak` |
| `[ ]` | `A050` | İnce Belli Çay Tepsisi (Masa Üstü) | `16x12` | `2f` | `props/cafe/turkish_tea_tray_f1..2.png` | Baba'nın masasına konacak sıcak buharlı 2 çay | `Sahneye Tak` |
| `[ ]` | `A051` | Açık Tavla Tahtası & Zarlar | `16x14` | `1f` | `props/cafe/backgammon_board.png` | Köşe Kahve masalarına anında mahalle ruhu | `Sahneye Tak` |
| `[ ]` | `A052` | Profesyonel Çift Başlıklı Espresso Makinesi | `24x24` | `3f` | `props/cafe/espresso_machine_f1..3.png` | Gol Kafe (Barista tezgâhı) & Bistro için ışıklı/buharlı | `Sahneye Tak` |
| `[ ]` | `A053` | Camlı Kruvasan & Pasta Vitrini | `32x24` | `1f` | `props/cafe/pastry_display_case.png` | Gol Kafe / Bistro tezgâhı yanı | `Sahneye Tak` |
| `[ ]` | `A054` | Duvar Maç TV'si (Köşede Asılı, Canlı Skor) | `28x20` | `4f` | `props/cafe/wall_match_tv_f1..4.png` | Köşe Kahve ve Gol Kafe duvarında maç özetleri | `Sahneye Tak` |
| `[ ]` | `A055` | Duvar Dart Tahtası | `16x16` | `1f` | `props/cafe/dartboard_wall.png` | Gol Kafe / Teammate evi sosyal köşesi | `Sahneye Tak` |
| `[ ]` | `A056` | Karatahta Kafe Menüsü (Küp/Tebeşir Yazılı) | `24x20` | `1f` | `props/cafe/chalkboard_menu.png` | Barista'nın tezgâh arkası | `Sahneye Tak` |
| `[ ]` | `A057` | Kahve Çekirdeği Çuvalı & El Değirmeni | `16x20` | `1f` | `props/cafe/coffee_beans_sack.png` | Gol Kafe köşe dokusu | `Sahneye Tak` |

### Kulüp Evi, Basın Merkezi, Emlak & Kasaba Soyunma Odası (`clubhouse`, `press_center`, `real_estate`, `locker_room`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A058` | Ayaklı Manyetik Futbol Taktik Tahtası | `28x32` | `1f` | `props/club/tactics_easel_board.png` | Yeşil saha çizimli, kırmızı/mavi mıknatıslı | `Sahneye Tak` |
| `[ ]` | `A059` | Büyük Duvar Kulüp Flaması & Şeref Panosu | `32x24` | `1f` | `props/club/club_honor_banner.png` | Kulüp evi & soyunma odası duvarı | `Sahneye Tak` |
| `[ ]` | `A060` | Kaide Üstünde İmzalı Maç Topu | `16x20` | `1f` | `props/club/signed_ball_pedestal.png` | Başkan'ın odası / Kulüp lobisi | `Sahneye Tak` |
| `[ ]` | `A061` | Stüdyo TV Kamerası (Tripodlu, Kırmızı REC) | `24x32` | `2f` | `props/press/studio_tv_camera_f1..2.png` | Basın merkezinde yanıp sönen kırmızı kayıt ışıklı kamera | `Sahneye Tak` |
| `[ ]` | `A062` | Stüdyo Softbox Işık Standı | `20x32` | `1f` | `props/press/studio_softbox_light.png` | Basın odası sağ/sol profesyonel aydınlatma | `Sahneye Tak` |
| `[ ]` | `A063` | Sponsor Logolu Basın Panosu (Arka Plan Duvarı) | `96x40` | `1f` | `props/press/sponsor_backdrop_wall.png` | Röportaj masası arkasına satranç desenli kulüp/sponsor panosu | `Sahneye Tak` |
| `[ ]` | `A064` | Çoklu Masa Mikrofonu Seti (3-4 Kanal Renkli) | `24x14` | `1f` | `props/press/press_microphones.png` | Röportaj masası üstüne süngerli basın mikrofonları | `Sahneye Tak` |
| `[ ]` | `A065` | Mimari Villa Maketi (Cam Fanusta Masa Üstü) | `32x24` | `1f` | `props/realestate/house_model_case.png` | Emlak ofisinin odak objesi! | `Sahneye Tak` |
| `[ ]` | `A066` | Duvar İmar & Şehir Haritası (Kırmızı İğneli) | `40x28` | `1f` | `props/realestate/city_zoning_map.png` | Emlak ofisi arka duvarı | `Sahneye Tak` |
| `[ ]` | `A067` | Emlak Duvar Anahtarlık Panosu | `20x20` | `1f` | `props/realestate/key_rack_board.png` | Sıralı ev anahtarları | `Sahneye Tak` |
| `[ ]` | `A068` | Metal Soyunma Dolabı (Yarı Açık + Asılı Forma) | `20x32` | `1f` | `props/club/locker_cabinet_open.png` | Kasaba soyunma odası duvarlarına derinlik | `Sahneye Tak` |
| `[ ]` | `A069` | Soyunma Odası Krampon Çantası (3 Renk Varyantlı) | `16x16` | `1f` | `props/club/boot_bag_icon.png` | `locker_room.gd` oyuncunun bankındaki interaktif çanta | `Sahneye Tak` |

---

## A4. Telefon & Cihaz Evrimi — Kademe 1 & 2 *(Tuşlu → Dokunmatik!)*

*Senin hayal ettiğin efsane mekanik: Kariyere 1+0'da eski tuşlu takoz telefonla başlayıp para kazanınca dokunmatik akıllı telefona (Faz B'de de lüks amiral gemisine) geçmek!*

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A070` | **Telefon Kasa 1: Eski Tuşlu Takoz (Nokia Tarzı)** | `136x164` | `1f` | `ui/phone/phone_chassis_keypad.png` | Antenli/kalın gri-lacivert plastik kasa, altta fiziksel `0-9` tuş takımı, üstte yeşilimsi LCD ekran penceresi | `Kod Kancası` |
| `[ ]` | `A071` | Tuşlu Telefon Ekran Arka Planı (Piksel Yeşil LCD) | `108x92` | `1f` | `ui/phone/screen_keypad_lcd.png` | Monokrom piksel retro ekran dokusu (üstte sinyal çubuğu & pil) | `Kod Kancası` |
| `[ ]` | `A072` | **Telefon Kasa 2: Orta Segment Akıllı Telefon** | `140x164` | `1f` | `ui/phone/phone_chassis_smart.png` | Siyah ince çerçeveli, altta tek home çizgili modern dokunmatik kasa | `Kod Kancası` |
| `[ ]` | `A073` | Akıllı Telefon Duvar Kağıdı (Kasaba/Gece) | `124x144` | `1f` | `ui/phone/screen_smart_bg.png` | Temiz koyu arayüz dokusu | `Kod Kancası` |
| `[ ]` | `A074` | Telefon Uygulama İkonları (`6` Adet: Mesaj, Banka/Fatura, İlişki/Kalp, Haberler, Takvim, Ayarlar) | `16x16` ×6 | `1f` | `ui/phone/app_*.png` | `phone_modal.gd` sekmelerini gerçek telefon uygulamalarına dönüştürür | `Kod Kancası` |
| `[ ]` | `A075` | Telefon Bildirim Zarfı / Titreşim İkonu | `16x16` | `3f` | `ui/phone/phone_notify_f1..3.png` | HUD sağ/sol köşesinde yeni mesaj gelince sallanan telefon (tuşlu & akıllı 2 varyant!) | `Kod Kancası` |
| `[ ]` | `A076` | PC Çerçevesi Kademe 1: Eski 1+0 Monitör/Laptop Kenarı | `256x164` | `1f` | `ui/pc/pc_frame_basic.png` | `pc_hub_modal.gd` penceresine gerçek bilgisayar ekranı hissi | `Kod Kancası` |

---

## A5. UI, HUD, RPG Stat İkonları, Mağaza İkonları & Kulüp/Ülke Kimliği

*Kod tabanında `pc_hub_modal.gd` ve `town_map_modal.gd` içinde düz kare / tekrar kullanılan `bed.png` / `star.png` yerlerini tamamen temizler.*

### Mağaza & Yükseltme Eksik İkonları (`32x32`, `assets/sprites/icons/shop/`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A077` | Yıpranmış Başlangıç Kramponu | `32x32` | `1f` | `icons/shop/boots_worn.png` | Oyuna ilk başlanan eski siyah/çamurlu krampon | `Kod Kancası` |
| `[ ]` | `A078` | VIP Kulüp Kartı (Altın/Neon) | `32x32` | `1f` | `icons/shop/club_vip_card.png` | Şu an `star.png` kullanıyor (`shop_items.json`) | `Kod Kancası` |
| `[ ]` | `A079` | Özel Bireysel Antrenör (Kronometre & Düdük) | `32x32` | `1f` | `icons/shop/personal_trainer.png` | Şu an `star.png` kullanıyor (`shop_items.json`) | `Kod Kancası` |
| `[ ]` | `A080` | Ortopedik Sporcu Yatağı İkonu | `32x32` | `1f` | `icons/shop/ortho_bed.png` | Şu an `props/bed.png` kullanıyor | `Kod Kancası` |
| `[ ]` | `A081` | Gol Kafe %10 Hisse Senedi | `32x32` | `1f` | `icons/shop/cafe_share.png` | Şu an `coffee.png` kullanıyor; mühürlü ortaklık belgesi | `Kod Kancası` |
| `[ ]` | `A082` | Modern 2+1 Daire Anahtarı & İkonu | `32x32` | `1f` | `icons/shop/home_upgrade_1.png` | Şu an `props/bed.png` kullanıyor | `Kod Kancası` |
| `[ ]` | `A083` | Bahçeli Müstakil Ev İkonu | `32x32` | `1f` | `icons/shop/home_upgrade_garden.png` | Şu an `props/bed.png` kullanıyor | `Kod Kancası` |
| `[ ]` | `A084` | Lüks Futbolcu Villası İkonu | `32x32` | `1f` | `icons/shop/home_upgrade_2.png` | Şu an `trophy_icon.png` kullanıyor | `Kod Kancası` |
| `[ ]` | `A085` | Klasik Spor Coupe İkonu | `32x32` | `1f` | `icons/shop/sport_coupe.png` | Şu an ham dış mekan arabası kullanıyor | `Kod Kancası` |
| `[ ]` | `A086` | Akıllı Telefon Yükseltmesi İkonu | `32x32` | `1f` | `icons/shop/phone_smart.png` | Tuşlu→Dokunmatik satın alım mağaza ikonu | `Kod Kancası` |
| `[ ]` | `A087` | Lüks Amiral Gemisi Telefon İkonu | `32x32` | `1f` | `icons/shop/phone_luxury.png` | Perde 2 lüks telefon mağaza ikonu | `Kod Kancası` |
| `[ ]` | `A088` | Ekipman Seti İkonları (`4` Adet: Tekmelik, Spor Çantası, Lüks Saat, Takım Elbise) | `32x32` ×4 | `1f` | `icons/shop/gear_*.png` | Karakter ekipman/yaşam tarzı vitrini için | `Kod Kancası` |

### 12 RPG Stat, 3 Pozisyon & HUD İkonları (`12x12` / `16x16`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A089` | **12 Futbolcu Stat İkonu** (`speed`, `dribbling`, `passing`, `vision`, `positioning`, `shooting`, `curve`, `physical`, `stamina`, `marking`, `tackling`, `team_trust`) | `12x12` ×12 | `1f` | `icons/stats/stat_*.png` | `FootballerStats` ile birebir; PC Hub RPG sekmesi ve antrenman kartı ödülleri | `Kod Kancası` |
| `[ ]` | `A090` | **3 Pozisyon Rozeti** (`CAM 10`, `ST 9`, `WING 11`) | `16x16` ×3 | `1f` | `icons/stats/pos_*.png` | Oyuncu profil kartı ve yeni kariyer ekranı | `Kod Kancası` |
| `[ ]` | `A091` | **Psikoloji & Kaynak HUD İkonları (`7` Adet):** Stres (3 kademe: sakin/gergin/kırmızı 2f), Maç Formu/Keskinlik (alev), Hoca Güveni (düdük), Taraftar İtibarı (atkı/megafon), Medya İtibarı (mikrofon), Borç/Fatura Uyarı (2f), Akşamdan Kalma | `16x16` ×7 | `1–2f` | `icons/hud/hud_*.png` | Hem dış mekan hem `building_interior.tscn` üst barındaki çıplak yazıları ikonlu hale getirir | `Kod Kancası` |
| `[ ]` | `A092` | **Harita Pin İkonları (`11` Adet):** Ev, Kulüp/Stadyum, Antrenman, Kafe, Gece Kulübü, Spor Mağazası, Hastane, Halısaha, Emlak, Basın, Oyuncu Konum İğnesi (2f nabız) | `12x12` ×11 | `1–2f` | `icons/map/pin_*.png` | `town_map_modal.gd`'deki düz renkli karelerin yerine! | `Kod Kancası` |
| `[ ]` | `A093` | **İkili-Özellik Kişilik Etiket İkonları (`10` Adet — Faz 2 İmza Motoru):** `arrogant`, `cheerful`, `calm`, `aggressive`, `introverted`, `nightlife`, `tactics`, `money`, `family`, `cars` | `12x12` ×10 | `1f` | `icons/traits/trait_*.png` | Telefonda/İlişkilerde NPC ile tanıştıkça açılan 2 kişilik etiketinin ikonu! | `Kod Kancası` |
| `[ ]` | `A094` | **+10 Yeni Kulüp Arması** (`crest_07` .. `crest_16`) | `16x16` ×10 | `1f` | `ui/crests/crest_07..16.png` | Mevcut 6 armayı 16'ya çıkarır (10 takımlı lig + şehir/yabancı kulüpler tekrara düşmez) | `Sahneye Tak` |
| `[ ]` | `A095` | **7 Ülke Bayrağı** (`TR`, `EN`, `ES`, `IT`, `DE`, `BR`, `FR`) | `16x12` ×7 | `1f` | `ui/flags/flag_*.png` | `world_archetypes.json`'daki 7 ülke; transfer masası ve lig tablosu için | `Kod Kancası` |
| `[ ]` | `A096` | Köşe Kısayol Buton İkonları (`[P]` Telefon, `[G]` Görev, `[M]` Harita, `[ESC]` Menü) | `16x16` ×4 | `1f` | `icons/hud/btn_shortcut_*.png` | Ekranda tıklanabilir modern RPG kısayol kutuları | `Kod Kancası` |

---

## A6. Sabit Çapa Portreleri, Ayna Çerçevesi & Perde 1–Faz 2 Hikâye Objeleri

### El Çizimi Portreler & Futbolcu Katmanları (`64x64` Standart)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A097` | **BABA (`father_main`) Portre Seti — 4 Duygu** (`neutral`, `stoic_stern`, `rare_warm`, `hurt_guilt`) | `256x64` ×4 | `4f` ×4 | `portraits/custom/baba_*.png` | Kır saçlı, yorgun ama vakur, sade hırka/ceket; `4f` = sabit/göz kırp/konuş1/konuş2 | `Kod Kancası` |
| `[ ]` | `A098` | **BARİSTA (`barista_main`) Portre Seti — 4 Duygu** (`neutral`, `warm_smile`, `guarded_tired`, `hurt_angry`) | `256x64` ×4 | `4f` ×4 | `portraits/custom/barista_*.png` | Kafe önlüklü, doğal sıcak ama keskin gözlemci bakış; `4f` = sabit/göz kırp/konuş1/konuş2 | `Kod Kancası` |
| `[ ]` | `A099` | **`[İÇ SES]` Banyo Aynası Çerçevesi (3 Aşama + Buğu/Damla)** | `64x64` ×3 | `4f` | `ui/mirror/mirror_frame_stage1..3.png` | `inner_voice_modal.gd`'deki düz `PanelContainer` yerine: Aşama 1 buğulu, Aşama 2 ince çatlak, Aşama 3 derin kırık ayna! | `Kod Kancası` |
| `[ ]` | `A100` | Prosedürel Kadro Futbol Katmanları (`6` Adet `64x64` overlay): Hoca boyun düdüğü, Kaptan yaka/pazubandı, Basın yaka kartı, Kulüp atkısı, Barista önlüğü, Yağmurdan ıslak saç/su damlaları | `64x64` ×6 | `1f` | `portraits/layers/custom/*.png` | Mevcut `CharacterPortrait` sistemine cuk oturur (yara bandı, gözlük, şapka, doktor önlüğü zaten Gridwright'tan gelecek!) | `Kod Kancası` |

### Perde 1 & Faz 2 İkili-Özellik Hikâye Objeleri

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A101` | Baba'nın Eski **#8 Numaralı Forması** (Katlı + Çerçeveli 2 Varyant) | `20x20` ×2 | `1f` | `props/story/baba_jersey_8_*.png` | `arc_baba_01` ana sembolü (eski, soluk kumaşlı 8 numara) | `Sahneye Tak` |
| `[ ]` | `A102` | Menajer'in Altın Yaldızlı Kartviziti (Parıltılı) | `24x16` | `3f` | `props/story/agent_business_card_f1..3.png` | `main_act1_01` & `[İÇ SES]` #1 "Sahte Açlık" tohumu | `Sahneye Tak` |
| `[ ]` | `A103` | Kıyıdaki Kayıp Deri Cüzdan | `16x14` | `1f` | `props/story/lost_wallet.png` | `sq_kayip_cuzdan_01` sahil prosu | `Sahneye Tak` |
| `[ ]` | `A104` | Gece Kulübü VIP Bilekliği & Alyans | `16x16` | `1f` | `props/story/club_wristband_ring.png` | `sq_aldatan_es_01` gizli ipucu objesi | `Sahneye Tak` |
| `[ ]` | `A105` | *(Faz 2 — `arrogant+cars`)* Spor Araba Anahtarı / Çizik Tampon Parçası | `16x16` | `1f` | `props/story/sq_race_keys.png` | Gece yarışı / kaza örtbası yan hikâyesi | `Sahneye Tak` |
| `[ ]` | `A106` | *(Faz 2 — `cheerful+money`)* Kırışık Bahis Kuponu | `16x16` | `1f` | `props/story/sq_betting_slip.png` | Soyunma odası hızlı kazanç/bahis tuzağı | `Sahneye Tak` |
| `[ ]` | `A107` | *(Faz 2 — `aggressive+family`)* Yırtık Taraftar Atkısı | `20x14` | `1f` | `props/story/sq_torn_scarf.png` | Tribün hakareti yüzleşmesi | `Sahneye Tak` |
| `[ ]` | `A108` | *(Faz 2 — `calm+machiavellian`)* Dijital Ses Kayıt Cihazı (Kırmızı Işıklı) | `16x16` | `2f` | `props/story/sq_voice_recorder_f1..2.png` | Soyunma odası sızıntısı / hoca darbesi | `Sahneye Tak` |
| `[ ]` | `A109` | *(Faz 2 — `introverted+tactics`)* Karalanmış Yedek Taktik Defteri | `16x16` | `1f` | `props/story/sq_bench_notebook.png` | Kimsenin dinlemediği yedeğin maç çözen notları | `Sahneye Tak` |
| `[ ]` | `A110` | *(Faz 2 — `cheerful+nightlife`)* Flaşlı Magazin Fotoğrafı | `20x16` | `1f` | `props/story/sq_tabloid_photo.png` | Gece kulübü çıkışı şantaj fotoğrafı | `Sahneye Tak` |

---

## A7. 2D Maç Sahası (Kasaba), Kartlı Antrenman, Yan İş Mini-Oyunları & Demo Finali

*Steam'de oyuncunun ilk 5 saniyede göreceği ve fragmanın kalbi olacak ekranlar!*

### 2D Maç Görselleri — Kasaba Stadyumu (`scripts/match/match_stadium_visuals.gd` & `match_hud.gd`)

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A111` | Kasaba Yedek Kulübesi (Üstü Sac, Ahşap Bank) | `48x20` | `1f` | `match/dugout_town.png` | Şu an saha kenarı düz dikdörtgen; takımlar için gerçek kulübe | `Kod Kancası` |
| `[ ]` | `A112` | Kasaba Saha Kenarı Reklam Panosu (Yerel Esnaf) | `64x12` | `1f` | `match/ad_board_town.png` | *"Köşe Kahve · Kasaba Emlak · Gol Kafe"* piksel panosu! | `Kod Kancası` |
| `[ ]` | `A113` | Saha Kenarı Fotoğrafçı (Flaş Patlatan) | `16x16` | `3f` | `match/sideline_photographer_f1..3.png` | Gol sonrası saha kenarında flaş patlatan muhabir | `Kod Kancası` |
| `[ ]` | `A114` | Yan Hakem / Ofsayt Bayrağı + Hakem Düdüğü İkonu | `16x16` ×2 | `2f` | `match/ref_flag_whistle_*.png` | Maç içi olay/karar görselliği | `Kod Kancası` |
| `[ ]` | `A115` | Sarı Kart & Kırmızı Kart HUD Pop-up | `16x24` ×2 | `1f` | `match/card_yellow.png`, `card_red.png` | Faul/kritik anlarda ekrana düşen keskin piksel kartlar | `Kod Kancası` |
| `[ ]` | `A116` | Tahta Kasaba Tribünü Modülü + Sallanan Taraftar Bayrakları | `64x24` + `16x16` | `4f` | `match/stand_town.png`, `crowd_flag_f1..4.png` | Procedural noktaları canlı piksel tribün dokusuyla güçlendirir | `Kod Kancası` |
| `[ ]` | `A117` | Şut Alev İzi & Çim/Çamur Sıçraması VFX | `32x16` ×2 | `4f` | `match/vfx_power_trail_f1..4.png`, `vfx_turf_mud_f1..4.png` | `boots_power` alevli şutu ve çamurlu kasaba zemini kayma/vuruş hissi | `Kod Kancası` |
| `[ ]` | `A118` | Gol Meşale Dumanı / Taraftar Konfeti Şeridi | `32x32` | `6f` | `match/vfx_goal_flare_f1..6.png` | Gol atınca tribün kenarından yanan meşale/duman | `Kod Kancası` |
| `[ ]` | `A119` | Maç HUD Skor Tabelası Çerçevesi (TV Yayın Tarzı) | `160x22` | `1f` | `match/hud_scoreboard_frame.png` | `match_hud.gd`'deki düz `ColorRect` üst bar yerine gerçek yayın grafiği | `Kod Kancası` |

### Kartlı Antrenman, Yan İş Mini-Oyunları & Demo Bitiş Kartpostalı

> **Önemli Denetim Notu (Mevcut 9 Kart PNG'si):** `assets/sprites/cards/` altındaki mevcut 9 dosya (`card_1v1`, `card_default`, `card_freekick`, `card_gk_duel`, `card_hangover`, `card_rondo`, `card_scrimmage`, `card_sprint`, `card_weights` — `96x44`) şu an diskte `~250 byte` düz geometrik kutu placeholder'ıdır; `A120–A122` çizilirken bu 9 temel kart görseli de aynı piksel vinyet stiliyle yenilenmelidir.

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `A120` | Antrenman Kartı: Vole / Orta (`card_volley_cross`) | `96x44` | `1f` | `cards/card_volley_cross.png` | Şu an `card_freekick.png` tekrarlanıyor! | `Sahneye Tak` |
| `[ ]` | `A121` | Antrenman Kartı: Uzaktan Füze (`card_freekick_far`) | `96x44` | `1f` | `cards/card_freekick_far.png` | Şu an `card_freekick.png` tekrarlanıyor! | `Sahneye Tak` |
| `[ ]` | `A122` | Antrenman Kartı (Ekstra 3): Video Analiz, Buz Banyosu, Zihinsel Odak | `96x44` ×3 | `1f` | `cards/card_video_analysis.png`, `card_ice_bath.png`, `card_mental_focus.png` | İdman destesinin görsel çeşitliliği | `Kod Kancası` |
| `[ ]` | `A123` | **Yan İş — Liman Vinci Mini-Oyunu Seti:** Çelik vinç rayı, hareketli kanca, ahşap yük kasası, hedef bölge konteyneri | `160x16` + `24x24` ×3 | `2f` | `ui/minigames/harbor_*.png` | `side_job_minigame_modal.gd`'deki 3 düz `ColorRect` yerine gerçek piksel liman vinci! | `Kod Kancası` |
| `[ ]` | `A124` | **Yan İş — Barista Sipariş Mini-Oyunu Seti:** Tezgâh bandı, 4 sipariş içeceği (filtre, latte, Türk kahvesi, soğuk kahve) | `24x24` ×4 | `2f` | `ui/minigames/barista_order_*.png` | `cafe_barista` yan işini görsel şölene çevirir | `Kod Kancası` |
| `[ ]` | `A125` | **Yan İş — Mağaza Stok Dizme Seti:** Ayakkabı kutusu, krampon çifti, katlı forma, raf gözü | `24x24` ×4 | `1f` | `ui/minigames/shop_stock_*.png` | `shop_stock` yan işi görselleri | `Kod Kancası` |
| `[ ]` | `A126` | 21 Masası Arka Oda Çerçevesi (Ahşap Kenar, Çay Bardağı, Sarkan Ampul) | `320x180` | `2f` | `ui/minigames/cards_table_overlay_f1..2.png` | Kartlar ve çuha zaten var; bu üst/kenar katmanı kasaba arka oda atmosferini kurar | `Kod Kancası` |
| `[ ]` | `A127` | **Demo Sonu Kartpostalı (`320x180`)** — *"Yolun Başındasın"* | `320x180` | `4f` | `illustrations/demo_outro_wishlist_f1..4.png` | Çamurlu kasaba sahası kenarında kramponlarını bağlayan kahraman, uzakta parlayan büyük şehir silueti; hafif yağmur/ışık animasyonlu (Steam Next Fest Wishlist ekranı!) | `Kod Kancası` |

---

# FAZ B — PERDE 2 ŞEHİR, "SAHTE AÇLIK" EVRİMLERİ & STEAM NEXT FEST MAĞAZA *(Öncelik 2)*

> Oyuncu kasabadan büyük şehre transfer olduğunda tüm görsel dil soğuk parıltıya, lükse ve "Sahte Açlık" kontrastına evrilir. Ayrıca Ekim 2027 Steam Next Fest için resmi mağaza vitrin görselleri bu fazdadır.

## B1. "Sahte Açlık" Evrimi — Lüks Telefon, Pro PC, 2+1 / Bahçeli / Villa Koleksiyonu

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `B001` | **Telefon Kasa 3: Lüks Amiral Gemisi (Altın/Titanyum Çerçevesiz)** | `142x166` | `1f` | `ui/phone/phone_chassis_luxury.png` | Çentiksiz dev ekran, altın kenar parıltısı — lüks şehir yaşamının sembolü | `Kod Kancası` |
| `[ ]` | `B002` | Lüks Telefon Karanlık Ekran & Sosyal Medya Bildirim Seli | `126x146` + `32x12` | `3f` | `ui/phone/screen_luxury_bg.png`, `trending_pill_f1..3.png` | `#Trending` ve durmadan akan bildirim rozeti | `Kod Kancası` |
| `[ ]` | `B003` | **PC Çerçevesi Kademe 2:** Çift Monitörlü Pro Oyuncu/Analiz Arayüzü | `264x168` | `1f` | `ui/pc/pc_frame_pro.png` | Şehir/villa evlerinde PC açınca arayüz de seviye atlar | `Kod Kancası` |
| `[ ]` | `B004` | Pro Çift Monitör + LED Şeritli Çalışma Masası (Oda İçi) | `48x28` | `4f` | `props/home/pro_pc_desk_f1..4.png` | Villa ve 2+1 dairede RGB/analiz ekranlı canlı masa | `Sahneye Tak` |
| `[ ]` | `B005` | Dev Işıklı Akvaryum (Yüzen Balıklar) | `48x28` | `6f` | `props/home/luxury_aquarium_f1..6.png` | Villa/2+1 salonunun en çarpıcı canlı objesi | `Sahneye Tak` |
| `[ ]` | `B006` | Dev OLED TV + Modern Konsol & 2 Işıklı Gamepad | `48x32` | `4f` | `props/home/oled_console_setup_f1..4.png` | 1+0 tüplü TV'nin tam zıttı lüks evrim! | `Sahneye Tak` |
| `[ ]` | `B007` | Duvara Asılı Çerçeveli Kariyer Formaları (`3` Kademe: Kasaba / Şehir / Milli-Avrupa) | `16x24` ×3 | `1f` | `props/home/framed_jersey_t1..3.png` | Kariyer ilerledikçe duvarında biriken formalar | `Kod Kancası` |
| `[ ]` | `B008` | Cam Işıklı Kupa & Madalya Vitrini (Parıltılı) | `32x40` | `4f` | `props/home/glass_trophy_cabinet_f1..4.png` | Lüks evin kupa vitrini (mevcut basit rafın üst kademesi) | `Sahneye Tak` |
| `[ ]` | `B009` | Ev Tipi Lüks Espresso Barı & Şarap Dolabı | `32x28` | `2f` | `props/home/home_espresso_wine_f1..2.png` | Villa mutfağı | `Sahneye Tak` |
| `[ ]` | `B010` | Minimalist Modern Heykel & Soğuk Dev Soyut Tablo | `16x28`, `32x20` | `1f` | `props/home/modern_sculpture.png`, `abstract_painting.png` | *"Geniş metrekareli yalnızlık"* estetiğini veren soğuk lüks | `Sahneye Tak` |
| `[ ]` | `B011` | Bahçeli Ev / Villa Teras Şezlongu, Barbekü (Dumanlı) & Süs Havuzu | `32x20`, `24x24` (4f), `48x32` (4f) | `1–4f` | `props/home/garden_lounger.png`, `bbq_f1..4.png`, `pool_tile_f1..4.png` | `home_garden` ve `home_villa` bahçe/teras ruhu | `Sahneye Tak` |
| `[ ]` | `B012` | Lüks Spor Araba (Park Halinde — 2 Renk: Kırmızı & Mat Siyah) | `48x24` ×2 | `2f` | `props/town/luxury_coupe_red_f1..2.png`, `luxury_coupe_black_f1..2.png` | Far parıltılı; evinin önüne park edilen `sport_coupe`! | `Kod Kancası` |

## B2. Büyük Şehir Dış Mekan, Dev Stadyum & Lüks Soyunma Odası

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `B013` | Dev Dijital Şehir Billboard'u (Sponsor & Yıldız Reklamı) | `64x40` | `4f` | `props/city/digital_billboard_f1..4.png` | Şehir meydanında parlayan devasa reklam ekranı (*Sahte Açlık* atmosferi) | `Sahneye Tak` |
| `[ ]` | `B014` | Metro İstasyonu Giriş Kemeri & Işıklı `M` Tabelası | `48x32` | `2f` | `props/city/metro_entrance_f1..2.png` | Şehir ulaşım dokusu | `Sahneye Tak` |
| `[ ]` | `B015` | Modern Camlı Otobüs/Ekspres Durağı (Işıklı Haritalı) | `48x32` | `2f` | `props/city/modern_bus_stop_f1..2.png` | Kasaba durağının şehir karşılığı | `Kod Kancası` |
| `[ ]` | `B016` | Uydu Antenli Canlı Yayın / Basın Minibüsü | `48x28` | `2f` | `props/city/press_van_f1..2.png` | Şehir basın merkezi & stadyum önüne park eden TV aracı | `Sahneye Tak` |
| `[ ]` | `B017` | Şehir Gece Neon Tabelaları Seti (`4` Adet: `STADIUM`, `VIP LOUNGE`, `LIVE 24H`, `LUXURY`) | `32x16` ×4 | `4f` | `props/city/neon_city_*.png` | `city_metropolis` / `neon_strip` geceleri için | `Sahneye Tak` |
| `[ ]` | `B018` | Şehir Hastane / Özel Spor Kliniği Dış Cephesi | `112x96` | `1f` | `buildings/city_hospital_ext.png` | Cam cepheli özel spor hekimliği merkezi (`city_decor_concrete` yerine) | `Kod Kancası` |
| `[ ]` | `B019` | **2D Maç (Şehir): Animasyonlu LED Saha Kenarı Reklam Şeridi** | `96x12` | `4f` | `match/ad_board_city_led_f1..4.png` | Kayan ışıklı global sponsor panosu (`match_stadium_visuals.gd`) | `Kod Kancası` |
| `[ ]` | `B020` | **2D Maç (Şehir): Camlı Modern Teknik Direktör Kulübesi** | `48x20` | `1f` | `match/dugout_city.png` | Spor koltuklu modern Şampiyonlar Ligi tarzı kulübe | `Kod Kancası` |
| `[ ]` | `B021` | **2D Maç (Şehir): Dev Dijital Stadyum Skorbordu & Yayın Kamerası** | `64x24` (2f), `24x24` (2f) | `2f` | `match/stadium_jumbotron_f1..2.png`, `tv_crane_cam_f1..2.png` | Şehir stadyumunun görkemini 1 saniyede hissettirir | `Kod Kancası` |
| `[ ]` | `B022` | **Şehir Kulübü Lüks Soyunma Odası Arka Planı (`272x160`)** | `272x160` | `1f` | `interiors/locker_room_city_bg.png` | LED ışıklı modern dolaplar, parlak zemin, geniş tünel (`locker_room.gd` şehir tier!) | `Kod Kancası` |
| `[ ]` | `B023` | Şehir Soyunma Odası Propları: Kriyoterapi Buz Küveti (Buharlı 3f), Duvar LED Taktik Ekranı (3f), Fizyo Masaj Masası | `32x20`, `40x24`, `32x16` | `1–3f` | `props/club/cryo_tub_f1..3.png`, `led_tactics_f1..3.png`, `massage_table.png` | Kasaba vs Şehir soyunma odası kontrastı | `Kod Kancası` |

## B3. Perde 2, Üç Eşik Sarmalı & `320x180` Kırılma İllüstrasyonları

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `B024` | **Baba'nın Sıcak Ekmek & Tulum Peyniri Çıkını** | `24x16` | `2f` | `props/story/baba_bread_cheese_f1..2.png` | Perde 2 "Tek Bir Saçma Gün" sonrası 8 saatlik otobüsten gelen sıcak çıkın (ince buharlı!) | `Sahneye Tak` |
| `[ ]` | `B025` | **Barista'nın İki Kupa Sade Kahvesi** | `24x16` | `2f` | `props/story/barista_two_mugs_f1..2.png` | Perde 2 yalnız gecede kapıyı çalan iki sade kahve | `Sahneye Tak` |
| `[ ]` | `B026` | **Tam Sayfa Piksel Gazete Manşeti: `#BalonPatladi`** | `160x120` | `1f` | `illustrations/newspaper_balon_patladi.png` | Perde 2 H12-14 linç gecesi ekrana düşen dramatik gazete kapağı! | `Kod Kancası` |
| `[ ]` | `B027` | *(Kumar/Borç Sarmalı)* Tefeci Borç Defteri & Kırmızı Mühürlü Zarf | `20x16` | `1f` | `props/story/loan_shark_ledger.png` | `sq_spiral_loan_shark` şike baskısı sahnesi | `Sahneye Tak` |
| `[ ]` | `B028` | *(Gece Hayatı Sarmalı)* Magazin Kapağı & Paparazi Flaş Çerçevesi | `140x110` | `2f` | `illustrations/tabloid_nightlife_scandal_f1..2.png` | `sq_spiral_nightlife` gece yarısı manşeti! | `Kod Kancası` |
| `[ ]` | `B029` | *(Disiplin Sarmalı)* Altın Kaptanlık Pazubandı vs Siyah Rüşvet Çantası | `20x16` ×2 | `2f` | `props/story/captain_armband_gold_f1..2.png`, `bribe_briefcase.png` | `sq_spiral_clean_captain` temiz kaptanın satın alınma sınavı | `Sahneye Tak` |
| `[ ]` | `B030` | **`320x180` İllüstrasyon — `[İÇ SES]` #1 (1+0 Banyo Aynası)** | `320x180` | `4f` | `illustrations/iv_01_studio_mirror_f1..4.png` | Dar banyo, titreyen soğuk floresan ışığı, lavabo kenarında parlayan menajer kartviziti | `Kod Kancası` |
| `[ ]` | `B031` | **`320x180` İllüstrasyon — `[İÇ SES]` #2 (Şehir Soyunma Aynası)** | `320x180` | `4f` | `illustrations/iv_02_city_mirror_f1..4.png` | Parlak stadyum soyunma odası aynası; terli yüz, arkada soğuk LED ışıklar ve öfkeli yansıma | `Kod Kancası` |
| `[ ]` | `B032` | **`320x180` İllüstrasyon — "Tek Bir Saçma Gün" (82. Dakika)** | `320x180` | `4f` | `illustrations/act2_absurd_day_f1..4.png` | Şiddetli yağmurda yerinden kalkmış bozuk çim parçası, sahanın ortasında çamurlu krampon, arkada patlayan kamera flaşları | `Kod Kancası` |
| `[ ]` | `B033` | **`320x180` İllüstrasyon — "Geniş Metrekareli Yalnızlık"** | `320x180` | `4f` | `illustrations/act2_empty_apartment_f1..4.png` | Kimse gelmezse: Dev camlı lüks daire, karanlık şehir manzarası, sehpa üstünde hiç çalmayan sessiz telefon (ekranı hafif yanıp söner) | `Kod Kancası` |

## B4. Steam Mağaza & Next Fest Vitrin Paketi *(Valve Resmi Ölçüleri)*

> **Piksel-Art İpucu:** Bu yüksek çözünürlüklü kapsülleri tek tek 1232 piksel boyamak yerine **1/4 ölçekte** (ör. `308x176`) Aseprite'ta çizip **`400% Nearest Neighbor`** ile büyütmek hem kusursuz otantik piksel-art görünümü verir hem süreyi 10 kat kısaltır! Ana görsel kompozisyonu: *Gece ışıkları altında yarı çamurlu saha / yarı neon şehir silueti, önde sırtında formasıyla stadyum tünelinden bakan kahraman + `AFTER HOURS FC` logosu.*

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/steam/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `B034` | Steam **Header Capsule** | `920x430` | `1f` | `steam/header_capsule_920x430.png` | Mağaza sayfası sağ üst & arama listeleri (logo net okunur!) | `Steamworks` |
| `[ ]` | `B035` | Steam **Main Capsule** | `1232x706` | `1f` | `steam/main_capsule_1232x706.png` | Ana vitrin, Next Fest vitrini ve öneriler | `Steamworks` |
| `[ ]` | `B036` | Steam **Small Capsule** | `462x174` | `1f` | `steam/small_capsule_462x174.png` | Küçük liste görünümü (sadece güçlü siluet + iri logo) | `Steamworks` |
| `[ ]` | `B037` | Steam **Vertical Capsule** | `748x896` | `1f` | `steam/vertical_capsule_748x896.png` | Dikey mağaza kartları & indirim etkinlikleri | `Steamworks` |
| `[ ]` | `B038` | Steam **Library Capsule** | `600x900` | `1f` | `steam/library_capsule_600x900.png` | Oyuncunun Steam kütüphane rafındaki dikey kapak | `Steamworks` |
| `[ ]` | `B039` | Steam **Library Hero** (Logosuz Geniş Manzara) | `1920x620` | `1f` | `steam/library_hero_1920x620.png` | Kütüphane üst banner'ı (ortası boş bırakılır, logo üstüne biner) | `Steamworks` |
| `[ ]` | `B040` | Steam **Library Logo** (Şeffaf PNG) | `1280x720` | `1f` | `steam/library_logo_1280x720.png` | `game_logo.png`'nin yüksek ölçekli, keskin, gece parıltılı sürümü | `Steamworks` |
| `[ ]` | `B041` | Steam Uygulama & Masaüstü İkonu | `256x256` + `32x32` | `1f` | `steam/app_icon_256.png`, `app_icon.ico` | Windows `.exe` ve Steam kısayol ikonu | `Steamworks` |

---

# FAZ C — PERDE 3 FİNALİ, 3 BEDELLİ SON & TAM STEAM v1.0 *(Öncelik 3)*

> Oyunun tüm duygusal ve felsefi ağırlığını mühürleyen son çizimler: Dev Avrupa vitrin teklifi, `[İÇ SES]` #4, üç unutulmaz `320x180` final tablosu ve 20+ Steam başarımı.

## C1. Perde 3 Final Objeleri & Unutulmaz `320x180` Final Tabloları

| Durum | ID | Varlık Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/...`) | Kullanım & Not | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `C001` | Dev Avrupa / Marka Sözleşmesi (Altın Mühürlü Deri Dosya) | `32x24` | `2f` | `props/story/mega_brand_contract_f1..2.png` | Perde 3 H4-10 "Kusursuz Ürün Ol" çark tuzağı | `Sahneye Tak` |
| `[ ]` | `C002` | Büyük Şampiyonluk Kupası (Parıltılı) & Emeklilik Çerçeveli Forması | `24x32` (4f), `24x28` | `1–4f` | `props/story/grand_cup_f1..4.png`, `retired_jersey_frame.png` | Sezon finali ve `career_legacy.json` emeklilik mirası | `Kod Kancası` |
| `[ ]` | `C003` | **`320x180` — `[İÇ SES]` #4 (Kader Finali Tüneli)** | `320x180` | `4f` | `illustrations/iv_04_final_tunnel_f1..4.png` | Final maçı öncesi tünel ağzı; yüzünün yarısı dev stadyum projektöründe, yarısı kasaba çamuru gölgesinde | `Kod Kancası` |
| `[ ]` | `C004` | **`320x180` — Baba Final Tribünü (`arc_baba_01` Akt 8)** | `320x180` | `2f` | `illustrations/baba_final_stands_f1..2.png` | Tribünde sessizce oturan Baba, dizinde katlı eski #8 forma, gözleri sahada | `Kod Kancası` |
| `[ ]` | `C005` | **`320x180` — SON 1: ÖKLİD-DIŞI OYUN (Otonom)** | `320x180` | `4f` | `illustrations/ending_01_autonomy_f1..4.png` | Akşamüstü sade bir sahada çocuklarla/tek başına gülümseyerek top sektiren kahraman; gökyüzü açık, çarkın dışında özgür | `Kod Kancası` |
| `[ ]` | `C006` | **`320x180` — SON 2: ÇARKIN EFENDİSİ (Makyavelist Zirve)** | `320x180` | `4f` | `illustrations/ending_02_wheel_f1..4.png` | Gökdelen penthouse'tan ışıl ışıl şehre bakan lüks salon; raflar altın kupalarla dolu, masada tek kadeh ve camda soğuk yansıma | `Kod Kancası` |
| `[ ]` | `C007` | **`320x180` — SON 3: İKSİRLE DÖNÜŞ (Absürdist Barış)** | `320x180` | `4f` | `illustrations/ending_03_elixir_f1..4.png` | Yağmur sonrası gün batımında sahil bankı veya Köşe Kahve masası; sıcak çay/kahve buharı, yanında sakinçe duran krampon çantası | `Kod Kancası` |

## C2. Tam Steam Başarım Rozetleri *(Mevcut 6 + 16 Yeni = 22 Özgün Başarım)*

*Ölçü: **`64x64`** (Steam `64x64` ister; oyun içi `32x32` kutuya kusursuz 1/2 ölçeklenir). Her başarım için **`_unlocked.png`** (renkli) + **`_locked.png`** (koyu gri/kilitli) üretilir. Mevcut 6 başarım zaten projede olduğu için listeye alınmadı.*

| Durum | ID | Başarım ID & Adı | Boyut (px) | Kare | Hedef Yol (`assets/sprites/icons/achievements/...`) | Görsel Fikri (Sembol) | Entegrasyon |
| :---: | :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `[ ]` | `C008` | `muddy_debut` — **Çamurlu İlk Maç** | `64x64` ×2 | `1f` | `muddy_debut_unlocked/locked.png` | Çamurlu krampon ve yağmur damlası | `Kod Kancası` |
| `[ ]` | `C009` | `first_crack` — **İlk Çatlak** | `64x64` ×2 | `1f` | `first_crack_unlocked/locked.png` | İnce çatlaklı küçük ayna + altın kartvizit köşesi | `Kod Kancası` |
| `[ ]` | `C010` | `after_hours_owl` — **Gece Kuşu (02:00)** | `64x64` ×2 | `1f` | `after_hours_owl_unlocked/locked.png` | Neon ay altında `02:00` dijital saat | `Kod Kancası` |
| `[ ]` | `C011` | `blackjack_shark` — **21 Masası Kurtları** | `64x64` ×2 | `1f` | `blackjack_shark_unlocked/locked.png` | Maça Ası + Papaz + çip yığını | `Kod Kancası` |
| `[ ]` | `C012` | `tin_trophy_hero` — **Teneke Kupa Efsanesi** | `64x64` ×2 | `1f` | `tin_trophy_hero_unlocked/locked.png` | Koli bantlı parlak teneke halısaha kupası | `Kod Kancası` |
| `[ ]` | `C013` | `dual_trait_witness` — **Her Kariyer Başka** | `64x64` ×2 | `1f` | `dual_trait_witness_unlocked/locked.png` | Birbirine geçen iki farklı kişilik maskesi/etiketi | `Kod Kancası` |
| `[ ]` | `C014` | `no_excuses` — **Temiz Pazubandı** | `64x64` ×2 | `1f` | `no_excuses_unlocked/locked.png` | Parlayan sade kaptanlık pazubandı | `Kod Kancası` |
| `[ ]` | `C015` | `white_spot_stain` — **Beyaz Noktadaki Leke** | `64x64` ×2 | `1f` | `white_spot_stain_unlocked/locked.png` | Penaltı noktası üstünde kırmızı mühürlü zarf | `Kod Kancası` |
| `[ ]` | `C016` | `tabloid_storm` — **#BalonPatladi** | `64x64` ×2 | `1f` | `tabloid_storm_unlocked/locked.png` | Patlayan flaşlar içinde gazete kupürü | `Kod Kancası` |
| `[ ]` | `C017` | `warm_bread_bus` — **8 Saatlik Otobüs** | `64x64` ×2 | `1f` | `warm_bread_bus_unlocked/locked.png` | Sıcak ekmek çıkını + #8 forma yakası | `Kod Kancası` |
| `[ ]` | `C018` | `quiet_table` — **Skorsuz Masa** | `64x64` ×2 | `1f` | `quiet_table_unlocked/locked.png` | İki sade buharlı kahve kupası | `Kod Kancası` |
| `[ ]` | `C019` | `false_hunger_villa` — **Geniş Metrekare** | `64x64` ×2 | `1f` | `false_hunger_villa_unlocked/locked.png` | Altın villa anahtarı ve soğuk mavi pencere | `Kod Kancası` |
| `[ ]` | `C020` | `ending_autonomy` — **Öklid-Dışı Oyun** | `64x64` ×2 | `1f` | `ending_autonomy_unlocked/locked.png` | Kırılmış zincir üstünde özgür futbol topu | `Kod Kancası` |
| `[ ]` | `C021` | `ending_wheel` — **Çarkın Efendisi** | `64x64` ×2 | `1f` | `ending_wheel_unlocked/locked.png` | Altın taç ve dönen dişli çark | `Kod Kancası` |
| `[ ]` | `C022` | `ending_elixir` — **İksirle Dönüş** | `64x64` ×2 | `1f` | `ending_elixir_unlocked/locked.png` | Gün batımı ufku + ince belli sıcak çay | `Kod Kancası` |
| `[ ]` | `C023` | `career_legacy` — **Kramponları Asmak** | `64x64` ×2 | `1f` | `career_legacy_unlocked/locked.png` | Çiviye asılmış efsane krampon çifti (emeklilik) | `Kod Kancası` |

---

## 3. Önerilen Çizim Başlangıç Sprintleri *(Tükenmeden Maksimum Etki)*

> **`/grill-me` Demo Kapsam Kararı:** Haftada 6–8 saatlik sürdürülebilir tempoyu korumak için Faz A'daki **220 görselin tamamı Steam Demo'ya ön şart koşulmaz**. Ekranda görsel kimliği hemen yukarı taşıyan **~25–30 parçalık "Çekirdek Ruh Paketi"** (9 dış mekan tabelası `A026–A034`, kasaba 2D maç saha kenarı kulübe/pano/çamur `A111–A112/A117`, antrenman kartı piksel çizimleri `card_*.png` + `A120–A122` ve 1+0 ev / Köşe Kahve futbol-çay imzaları `A039–A043`, `A049–A051`) ilk Demo hedefidir; kalan çizimler geldikçe kademeli takılır.

Uzun çizim modunda motivasyonu en yüksek tutacak sıra:
1. **Sprint 1 — Hemen Gözle Görünür Fark (15–20 çizim):** `A001–A019` (Halısaha tel/skor + Gece Kulübü DJ/neon + Spor Mağazası vitrinleri) + `A026–A034` (dış cephe tabelaları). Bir akşamda tüm kasaba ve özel mekanlar bambaşka görünür.
2. **Sprint 2 — İmza Kimlik & UI Devrimi:** `A070–A075` (Tuşlu → Akıllı telefon kasaları & uygulama ikonları) + `A077–A096` (mağaza, 12 RPG stat, harita pinleri, +10 kulüp arması, 7 ülke bayrağı).
3. **Sprint 3 — Odaların & Hikâyenin Ruhu:** `A039–A069` (1+0 çamurlu krampon/tüplü TV, semaver/tavla, taktik tahtası, basın kameraları, emlak maketi) + `A097–A110` (Baba & Barista portreleri, `[İÇ SES]` çatlak ayna, hikâye objeleri).
4. **Sprint 4 — Maç & Mini-Oyun Parlatma:** `A111–A127` (2D Maç kulübesi/reklam panosu/VFX, 2 eksik antrenman kartı, liman vinci & barista mini-oyun görselleri, Demo kartpostalı).
5. **Sprint 5 — Perde 2–3, `320x180` Tablolar & Steam:** `B001–B041` ve `C001–C023`.

> **Kullanım İpucu:** Çizdiğin her grubu ilgili klasöre koyduğunda bu dosyada `[x]` olarak işaretle; `"Kod Kancası"` etiketli bir seti bitirdiğinde (ör. `A070–A075` Telefon Evrimi) yeni bir ajan oturumunda ID'lerini söylemen yeterli — doğrudan temiz entegrasyonu yapılır.
