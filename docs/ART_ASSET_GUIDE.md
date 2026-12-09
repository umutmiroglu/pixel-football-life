# Pixel Football Life — Aseprite Çizim & Varlık (Asset) Rehberi

Oyundaki **tüm görsel detaylar** tek tek bağımsız PNG dosyalarıdır.
**Aşama A, B, C ve D** ile karakterler, portreler, kasaba zemini, binalar, iç mekanlar, mobilyalar, canlı kasaba prop'ları, hayvanlar, iskambil/antrenman kartları, ana menü parallax arka planı, piksel sahne geçişleri, hava efektleri, 6-bant 2D ışıklar, HUD/mağaza/başarım ikonları, pixel fontlar ve ses/müzik paketi **Gridwright Megabundle** varlıklarıyla tam olarak entegre edildi (`Art & Audio: Gridwright — gridwrightstudio.itch.io`).
Buna rağmen herhangi bir PNG'yi **Aseprite**'ta açıp aynı piksel boyutunda kendi çiziminle üzerine kaydettiğinde (`Export -> PNG`), Godot projeyi yeniden başlattığında **kod değişikliği olmadan 1-1 güncellenir!**

> **Aseprite Altın Kuralı:** Şeffaf arka plan (`RGBA`) kullan, Anti-Aliasing kapalı olsun (Nearest Neighbor), dosya adı ve piksel boyutunu değiştirme.

---

## 1. Karakter Katmanları (`assets/sprites/character/modern/`) & Canlı Portreler (`assets/sprites/portraits/layers/`)
**Aşama C** itibarıyla tüm futbolcular ve NPC'ler tek bir `CharacterAppearance` verisinden hem üstten görünümde hem portrede birebir eşleşerek çizilir:

### 1A. Üstten Görünüm Karakter Katmanları (`Gridwright Modern People`)
Her katman **`160x64`** boyutunda **`10 sütun x 4 satır`** (`16x16` kareler) sprite sheet'tir:
- **Satırlar:** `0` = Aşağı, `1` = Sol, `2` = Sağ, `3` = Yukarı
- **Sütunlar:** `0..1` = Nefes alma (idle), `2..5` = Yürüyüş, `6..7` = Oturma, `8..9` = Telefona bakma

| Klasör | Boyut | İçerik |
|---|---|---|
| `assets/sprites/character/shadow_12x5.png` | `12x5` | Ayak altı gölge |
| `assets/sprites/character/modern/body/` | `160x64` | 5 doğal ten rengi (`pale`, `light`, `tan`, `brown`, `dark`) |
| `assets/sprites/character/modern/shoes/` | `160x64` | Renklendirilebilir krampon / bot (`shoes_tint.png`, `boots_tint.png`) |
| `assets/sprites/character/modern/bottom/` | `160x64` | Şort / pantolon / etek (`shorts_tint`, `pants_tint`, `skirt_tint`) |
| `assets/sprites/character/modern/top/` | `160x64` | Forma, atlet, kapüşonlu, kazak, gömlek-kravat, ceket, mont, elbise (`*_tint.png`) |
| `assets/sprites/character/modern/hair/` | `160x64` | 8 saç modeli (`short`, `spiky`, `buzz`, `curly`, `long`, `bob`, `ponytail`, `bun`) |
| `assets/sprites/character/modern/beard/` | `160x64` | Sakal ve bıyık (`beard_tint.png`, `mustache_tint.png`) |
| `assets/sprites/character/modern/accessory/` | `160x64` | Gözlük ve güneş gözlüğü (`glasses.png`, `sunglasses.png`) |

### 1B. `64x64` Konuşan & Göz Kırpan Portre Katmanları (`Gridwright Pixel Portraits`)
Resmi katman sırası: `hair_back -> body -> outfit -> eyes -> beard -> hair -> brows -> accessory`
- Sabit katmanlar (`body`, `outfit`, `hair`, `hair_back`, `beard`, `accessory`): **`64x64`** PNG
- Animasyonlu katmanlar (`eyes`, `brows`): **`256x512`** (`4 sütun x 8 duygu`: `still/blink/talk1/talk2` x `neutral/happy/sad/angry/surprised/thinking/scared/hurt`)
- Kulüp formaları için renklendirilebilir portre forması: `assets/sprites/portraits/layers/outfit/outfit_kit_tint.png` (`64x64`)

---

## 2. Kasaba & Şehir Zemin Tileset (`assets/tilesets/town_tiles_16x16.png`)
Toplam boyut: **`128x128`** (`8 sütun x 8 satır`, her karo **`16x16`** piksel — 3 Kasaba + 3 Şehir haritası ve 4 Stardew bölgesi için genişletildi):

| Satır / Sütun | (0) | (1) | (2) | (3) | (4) | (5) | (6) | (7) |
|---|---|---|---|---|---|---|---|---|
| **Satır 0 (Zemin)** | Çim taban | Çim tutamı | Çiçekli çim | Kaldırım orta | Asfalt yol | Asfalt yatay şerit | Meydan taş parke | Ahşap döşeme |
| **Satır 1 (Ek Zemin)** | Çakıl çatı | Membran çatı | Kırmızı plaza | Toprak patika | Parke taş | Çim 3 | Çim 4 | Koyu ahşap |
| **Satır 2 (Dekor)** | Yuvarlak çalı | Çiçekli çalı | *(boş)* | Bank | Su f1 | Kırmızı plaza | Çim A | Çim B |
| **Satır 3 (Yol/Çiçek)** | Üst bordür | Alt bordür | Dikey yaya geçidi | Kırmızı çiçeklik | Arka sokak taşı | Otobüs sarı şerit | Sarı çiçeklik | Saksı çiçek |
| **Satır 4 (Sahil/Su)** | Kumsal kumu A | Çakıllı kum | Animasyonlu Su f1 | Animasyonlu Su f2 | Animasyonlu Su f3 | Animasyonlu Su f4 | Ahşap iskele A | Ahşap iskele B |
| **Satır 5 (Şehir/Bulvar)** | Dikey asfalt şerit | Yatay yaya geçidi | Şehir plaza açık | Mozaik bulvar | Tuğla rıhtım A | Tuğla rıhtım B | Parke 3 | Sonbahar çimi |
| **Satır 6 (Bordür/Kıyı)** | Sol bordür | Sağ bordür | Taş rıhtım duvarı | Park çizgisi | Kumsal kumu B | Mavi çiçekli çim | Kırmızı çiçekli çim | Köy patikası |
| **Satır 7 (Korkuluk/Detay)** | Demir korkuluk | Ahşap çit | Park çiti | Çalı saksı | Posta kutusu | Çöp kutusu | Yangın musluğu | Rögar kapağı |

---

## 3. Bina Dış Cepheleri (`assets/sprites/buildings/`)
Tüm binalar **güney ön cephe kapılı** olarak üretildi ve gerçek çarpışmalı duvarlara sahiptir. Kasaba haritaları 2 katlı (`80px`), Büyük Şehir haritaları 3 katlı (`96px`) binalar kullanır:

| Kasaba Dosyası (`80px`) | Şehir Dosyası (`96px`) | Bina | Bulunduğu Bölge |
|---|---|---|---|
| `home_ext.png` | `city_home_ext.png` | Senin Evin / Rezidans Dairen | Batı (`residential`) |
| `press_ext.png` | `city_press_ext.png` | Gazetecilik / Basın Merkezi | Merkez (`square`) |
| `sport_shop_ext.png` | `city_sport_shop_ext.png` | Krampon & Spor Mağazası / Megastore | Merkez (`square`) |
| `corner_cafe_ext.png` | `city_corner_cafe_ext.png` | Köşe Kahve / Pub (Çay & 21) | Merkez (`square`) |
| `clubhouse_ext.png` | `city_clubhouse_ext.png` | Kulüp Evi / Kulüp HQ Plaza | Doğu (`club_campus`) |
| `gol_cafe_ext.png` | `city_gol_cafe_ext.png` | Gol Kafe | Güney (`waterfront`) |
| `nightclub_ext.png` | `city_nightclub_ext.png` | Neon Gece Kulübü | Güney (`waterfront`) |
| — | `city_decor_brick.png` / `city_decor_concrete.png` | Şehir arka plan apartman blokları | Şehir sokakları |

---

## 4. Bağımsız Çevre & İç Mekan Eşyaları (`assets/sprites/props/`)

| Dosya | Boyut | Nerede Görünür? |
|---|---|---|
| `assets/sprites/props/tree_oak.png` | `32x32` | Kasaba ve Antrenman Sahası çevresindeki tüm ağaçlar (kasabada gövde çarpışmalı!) |
| `assets/sprites/props/bus_vehicle.png` | `64x32` | Kasaba Otobüs Durağı & Antrenman Sahası park alanı |
| `assets/sprites/props/bus_stop.png` | `48x32` | Kasaba & Antrenman Sahası Otobüs Durağı kulübesi |
| `assets/sprites/props/fountain_f1.png` .. `f3.png` | `32x32` | Kasaba meydanı 3 kareli animasyonlu su çeşmesi |
| `assets/sprites/props/park_bench.png` | `32x16` | Kasaba meydanı tam boy çarpışmalı park bankları |
| `assets/sprites/props/street_lamp_day.png` / `_night.png` | `16x32` | Kasaba sokak lambaları (`19:30` itibarıyla gece ışığına döner) |
| `assets/sprites/props/newspaper_box.png` | `16x16` | Gazetecilik Merkezi önü gazete kutusu |
| `assets/sprites/props/car_red_right.png` | `32x16` | `sport_coupe` satın alındığında Evin önüne park eden spor araba |
| `assets/sprites/props/locker_bench.png` | `32x16` | Soyunma Odası takım bankları & Antrenman Sahası kenar bankları |
| `assets/sprites/props/locker_floor_tile.png` | `16x16` | Soyunma Odası tekrarlı karo zemini |
| `assets/sprites/props/pitch_grass_tile.png` | `16x16` | Antrenman Sahası tekrarlı çim zemini |
| `assets/sprites/props/bed.png` | `32x32` | Senin Evin içi — Yatak |
| `assets/sprites/props/pc_desk.png` | `32x24` | Senin Evin içi — Bilgisayar Masası |
| `assets/sprites/props/negotiation_desk.png` | `56x32` | Kulüp Evi içi — Pazarlık Masası |
| `assets/sprites/props/press_desk.png` | `48x24` | Gazetecilik Merkezi içi — Röportaj Masası |
| `assets/sprites/props/cafe_counter.png` | `64x24` | Gol Kafe & Köşe Kahve içi — Tezgah |
| `assets/sprites/props/card_table.png` | `40x24` | Köşe Kahve içi — 21 İskambil Masası |
| `assets/sprites/props/bar_counter.png` | `64x28` | Neon Gece Kulübü içi — Bar Tezgahı |
| `assets/sprites/props/shop_rack.png` | `48x32` | Spor Mağazası içi — Krampon Vitrini |
| `assets/sprites/props/arcade_tv.png` | `32x32` | Ev Dekoru — Retro Konsol & TV Köşesi |
| `assets/sprites/props/home_gym.png` | `32x24` | Ev Dekoru — Ev İçi Spor Köşesi |
| `assets/sprites/props/trophy_shelf.png` | `16x32` | Ev Dekoru — Kupa & Madalya Dolabı |

---

## 5. Sevilebilir Kasaba Hayvanları (`assets/sprites/animals/`)
Her hayvan sprite sheet'i **`288x64`** (`18 sütun x 4 satır`, `16x16` kareler; Satır 0: Aşağı, 1: Sol, 2: Sağ, 3: Yukarı; Sütun `0..1` idle, `2..5` yürüyüş, `6..9` koşma/gagalama, `12..13` uyuma):
- `assets/sprites/animals/cat_orange_tabby.png` (`288x64`) — Sarman Kedi
- `assets/sprites/animals/cat_calico.png` (`288x64`) — Pamuk Kedi
- `assets/sprites/animals/dog_golden.png` (`288x64`) — Dost Golden
- `assets/sprites/animals/sparrow.png` (`288x64`) — Kasaba Serçesi
- `assets/sprites/animals/shadow_small.png` (`16x16`) — Hayvan ayak altı gölgesi

---

## 6. Bina İç Mekan Arka Plan Şablonları (`assets/sprites/interiors/`)
Aşağıdaki 7 hazır **`224x144`** şablon PNG zaten klasörde oluşturuldu ve oyun bunları **otomatik yüklüyor**. Aseprite'ta açıp duvar/kapı hizasına göre doğrudan kendi iç mekan çizimini üzerine kaydedebilirsin!
- `assets/sprites/interiors/home_bg.png` (`224x144`)
- `assets/sprites/interiors/clubhouse_bg.png` (`224x144`)
- `assets/sprites/interiors/press_center_bg.png` (`224x144`)
- `assets/sprites/interiors/gol_cafe_bg.png` (`224x144`)
- `assets/sprites/interiors/nightclub_bg.png` (`224x144`)
- `assets/sprites/interiors/sport_shop_bg.png` (`224x144`)
- `assets/sprites/interiors/corner_cafe_bg.png` (`224x144`)

---

## 7. Antrenman Kartı İllüstrasyonları (`assets/sprites/cards/`)
Choice of Life tarzı antrenman kartlarının üstündeki **`96x44`** illüstrasyonlar:
- `assets/sprites/cards/card_freekick.png` (`96x44`) — Serbest vuruş / baraj önü
- `assets/sprites/cards/card_gk_duel.png` (`96x44`) — Kaleciyle karşı karşıya
- `assets/sprites/cards/card_1v1.png` (`96x44`) — Stoperle 1v1 çalım
- `assets/sprites/cards/card_rondo.png` (`96x44`) — 5v2 dar alan pas / taktik
- `assets/sprites/cards/card_weights.png` (`96x44`) — Ağırlık salonu
- `assets/sprites/cards/card_sprint.png` (`96x44`) — Sprint & hız merdiveni
- `assets/sprites/cards/card_scrimmage.png` (`96x44`) — Çift kale maç
- `assets/sprites/cards/card_hangover.png` (`96x44`) — Akşamdan kalma kriz kartı
- `assets/sprites/cards/card_default.png` (`96x44`) — Varsayılan yedek kart görseli

---

## 8. Aşama D — Sahne Geçişleri, Hava Efektleri, 2D Işıklar & İkonlar

| Klasör / Dosya | Boyut | İçerik |
|---|---|---|
| `assets/shaders/transition_mask.gdshader` | Shader | `SceneTransition` autoload ve `SleepTransitionOverlay` için piksel geçiş maskesi shader'ı |
| `assets/sprites/transitions/*.png` | `320x180` | 6 gri tonlamalı geçiş maskesi (`circles_centre`, `chevron_wipe`, `diamonds_diagonal`, `eyelids`, `dither_fade`, `doors_horizontal`) |
| `assets/sprites/weather/<loop>/<loop>_00..15.png` | `128x128` | 7 kesintisiz döngülü piksel hava katmanı (`rain_medium`, `splash_light`, `god_rays`, `dust_motes`, `petals`, `leaves_autumn`, `fireflies`) |
| `assets/sprites/weather/icons/*.png` | `32x32` | 6 canlı HUD hava ikonu (`icon_sunny`, `icon_sunset`, `icon_clear_night`, `icon_rain`, `icon_rainy_night`, `icon_windy`) |
| `assets/sprites/lights/*.png` | `64x64`..`320x180` | 6-bant piksel `PointLight2D` maskeleri (`radial_soft_128`, `radial_halo_64`, `pool_128x64`, `cone_spot60_128`), neon/lamba parıltıları (`glow_pink/cyan/violet/lamp_128`) ve `vignette_320x180.png` |
| `assets/sprites/icons/hud/*.png` | `16x16` | Üst bar HUD ikonları (`coin`, `energy`, `clock`, `heart_full`, `mail`, `star`, `home`) |
| `assets/sprites/icons/status/*.png` | `16x16` | Buff/Debuff ikonları (`buff_inspired`, `buff_haste`, `buff_regen`, `buff_attack_up`, `debuff_confusion`) |
| `assets/sprites/icons/shop/*.png` | `16x16` | PC & Spor Mağazası eşya ikonları (`boots_power`, `boots_curve`, `boots_carbon`, `pr_agency`, `coffee`, `tea`, `shop_partnership`, `trophy_icon`) |
| `assets/sprites/icons/achievements/` | `32x32` + `176x36` | 6 kilitli/açık kariyer başarım rozeti (`first_goal`, `hat_trick`, `foreign_transfer`, `club_champion`, `star_level5`, `world_legend`) ve `toast_dark_blank.png` toast çerçevesi |
| `assets/audio/sfx/achievement.wav` | WAV | Başarım açıldığında çalan fanfar SFX'i |
