# After Hours FC — Proje Anayasası (`AGENTS.md`)

Bu dosya her yeni sohbet ve agent tarafından otomatik yüklenir. Projede yapılan her tasarım, hikâye ve kod değişikliği bu anayasaya uymak zorundadır.

> **İlk Adım:** Herhangi bir Godot kodu, sahnesi, kaynağı veya oyun sistemi işine başlamadan önce mutlaka **Bölüm 7 — Zorunlu Skill Protokolü**'nü kontrol et ve ilgili `godot-*` / oyun geliştirme skill'lerini oku.

## 1. Ürün Kuzey Yıldızı, Oyun Yönü ve Ana Hikâye

### 1.1 Oyun Kimliği, Altın Filtre ve Yayın Yönü
- **Kimlik:** *After Hours FC*, güçlü bir **3 perdelik Kahramanın Yolculuğu** ana omurgasına sahip, yarı-sandbox **2D piksel-art yaşam & futbol kariyer RPG'sidir** (*New Star Soccer × Stardew Valley × Football Manager × Disco Elysium* DNA'sı).
- **Tür Hiyerarşisi ("Altın Filtre"):** Futbol kariyeri (`18 haftalık` çift devreli lig, kadro rolü `BENCH/STARTER/CAPTAIN`, 2D maç, sözleşme/transfer) ana omurgadır; kasaba ve `18:00–02:00` **"After Hours"** gece yaşamı besleyici katmandır. Saha dışındaki her mekanik (yan iş, kira/borç, 21 masası, gece kulübü, ilişki, ayna iç sesi) dönüp dolaşıp oyuncunun **sahadaki formunu (`match_sharpness`), ekonomisini, psikolojisini (`stress`) veya itibarını** etkiler.
- **İmza Özgünlük:** Ana hikâye 3 perdede vurucu kırılma anlarıyla akarken, aradaki haftalarda oyuncu 5 kaynaklı özgür sandbox yaşar ve her yeni kariyerde prosedürel kadronun çektiği **İkili-Özellik × İsim Yan Hikâye Motoru** (`personalities.json` / `required_tags_all`) sayesinde kendine özgü olaylarla karşılaşır.
- **Yayın Rotası (`docs/ROADMAP_2027_2028.md`):**
  1. **Faz 1 (Mevcut):** Gerçek playtest, görsel/UI temizlik ve hata kapatma (`docs/V1_BOARD.md`).
  2. **Faz 2:** İkili-Özellik İmza Motoru (garantili özellik çekilişi, UI etiketleri, `6–8` ikili-özellik yan hikâye), hissedilir stat eşikleri (`60/75`), yeni ses/müzik & gerçek Türkçe piksel font + **`9` haftalık İlk Devre Türkçe Steam Demo** kilidi.
  3. **Faz 3–4:** TR + EN çift dil altyapısı, mağaza sayfası ve **Ekim 2027 Steam Next Fest**.
  4. **Faz 5:** **Perde 3 Finali** (`main_act3` + birikimli 3 bedelli son), tam EN çeviri, Steam Cloud/Başarımlar → **Mart–Nisan 2028 Tam Sürüm v1.0 Çıkış**.

### 1.2 Ana Hikâye: "Öklid-Dışı Kahramanın Yolculuğu" (3 Perde / 12 Aşama)
- **Çekirdek Felsefe (5. Postulatın Sökülmesi):** Klasik spor oyunu *"çok çalış → stat kas → büyük kulübe git → kupa ve para = mutlu son"* der. *After Hours FC*'de modern futbol endüstrisi (piyasa değeri, reyting, bitmeyen yükselme açlığı) modern bir zihinsel kölelik makinesidir; oyunun kendi RPG stat ekranı ve transfer piyasası, kahramanın içindeki *sahte açlığı* sürekli gıdıklayan bir tuzaktır.
- **Duygusal Ton:** Gündüzleri sıcak, samimi, yer yer absürt ve mizahi mahalle/soyunma odası gerçekçiliği (*Ufak Kaçamak*, *Başkanın Yeğeni*); kırılma anlarında ve gece aynasında ise sıfır sahte teselli, buruk-umutlu, sert ve dürüst yüzleşme (*Witcher 3: Kanlı Baron* empatisi × *Disco Elysium* ayna yüzleştirmesi).
- **Kahramanın 2 Gölge Yanı (İç Çelişki):**
  1. **Makineleşme / Kazanma Zorunluluğu:** Çarkın sahte açlığından tiksinirken sahaya çıkınca *"kazanmak zorundayım"* hırsına kapılıp kendini kusursuz bir makine gibi zorlaması.
  2. **Mikro Olaylara Aşırı Tepki & Sert Yüzleşme:** Küçük bir hakem hatasına, kibirli gazeteciye veya saçma bir lafa aniden parlayıp haklıyken köprü yakması.
- **`[İÇ SES]` Gece Aynası Protokolü (`data/json/inner_voice.json`):** Sıradan günlerde spam yapmaz; yalnızca büyük kırılma anlarında (uyku öncesi banyo aynası, kritik maç/transfer/ahlak eşiği) ekran kararır ve 2–3 sert, analitik cümleyle oyuncunun kendi eylemiyle çelişkisini yüzüne vurur.

#### PERDE 1 — KASABA: "ÇAMURLU SAHA VE İLK ÇATLAĞIN SESİ" *(Sezon 1 · 18 Hafta)*
1. **Sıradan Dünya (`S1 H1–H3`, 1+0 Ev & Köşe Kahve):** 19 yaşında kasaba kulübünün yedeği; geciken kira, yan iş gerilimi. Köşe Kahve'de **Baba** ile soğuk masa (`arc_baba_01` Akt 1: *"İmza atmakla topçu olunsa noter kâtipleri milli takımda oynardı"*).
2. **Maceraya Çağrı (`S1 H1–H2`, Antrenman — `main_act1_01` mevcut):** Yağmurlu zeminde yedek kulübesinden acil fırsat. Hoca'nın sert ültimatomu + Kaptan'ın uyarısı (*"İlk golünde değil, ilk hatanda kimin yanında kaldığına bak"*).
3. **İlk Kuşku & `[İÇ SES]` #1 (`S1 H2–H5`, Kulüp Evi & Gece Aynası — `main_act1_01` mevcut):** Menajer'in ilk kartviziti (*Sahte Açlık* tohumu) + gece aynasında ilk çatlak.
4. **Akıl Hocası & İlk Yarı Derbisi (`S1 H8–H10`, Soyunma Odası/Kulüp — genişletilecek):** O anki kulübün Kaptanı sistemin ve yönetimin gerçek yüzünü açar; ilk yarı derbisinde vitrin baskısı ile saha gerçekliği çarpışır. Paralelde **Barista** (`arc_barista_01`, `H9+`) puanın konuşulmadığı tek masayı açar; **Baba** (`arc_baba_01` Akt 3–6) Başkan'ın aynı kirli tezgâhını ve kendi 25 yıllık yarasını yüzeye çıkarır.
   - *Steam Next Fest Demo Sınırı (`S1 H9` İlk Devre Sonu):* 9 maçlık ilk devre + İlk Yarı Derbisi + **Devre Arası Ön Transfer / Gözlemci Masası** (üst lig kulüpleri ön şartları koyar ancak gelişim/sözleşme barajı nedeniyle ara transferde ayrılık olmaz) + `[İÇ SES]` yüzleşmesiyle kesilir; kayıt `v1.0`'a (`H10`) devreder.
5. **Eşiği Geçiş (`S1 H16–H18`, Sezon Finali & Transfer Masası — genişletilecek):** Sezon kırılma haftalarında Büyük Şehir Kulübü masaya oturur. Kasabayı, Baba'yı ve Barista'yı geride bırakma eşiği — **zorlama yoktur**; oyuncu S1 sonunda kasabada kalabilir.

#### PERDE 2 — ŞEHİR: "SAHTE AÇLIK VE TEK BİR SAÇMA GÜN" *(İlk Şehir / Üst Lig Sezonu)*
- *Esnek Eşik Kuralı:* Oyuncu S1 sonunda kasabada kalırsa Perde 2 zorla açılmaz; bir sonraki şehir kulübüne transfer olduğunda (veya kasaba kulübüyle üst lige / Süper Lig'e çıktığında) doğal olarak tetiklenir.
6. **Sınavlar, Müttefikler, Düşmanlar (`P2 H2–H4` — genişletilecek):** Dev stadyum, ağır şehir yaşam gideri, soğuk soyunma odası, kibirli takım yıldızı, paragöz başkan, tıklama avcısı basın. Çarka uymazsan sistem soğur; uyarsan eski bağların erir.
7. **Mağaranın Derinliği & `[İÇ SES]` #2 (`P2 H8–H10` — genişletilecek):** Zirve formdayken ufak bir olayda kahramanın **Gölge Yanı** patlar; haklıyken köprü yakar. Soyunma odası aynasında `[İÇ SES]` #2: *"İstediğin her sayı büyüdü: maaş, şöhret, reyting. Peki neden geçen sezondan daha öfkeli ve daha açsın?"*
8. **Büyük Sınav — "Tek Bir Saçma Gün" (`P2 H12–H14` — `main_act2_01` mevcut):** Her şeyi doğru yaptığın haftanın 82. dakikasında kontrol dışı absürt tesadüf (bozuk zemin + kör hakem) → medyanın tek cümlelik linçi (`#BalonPatladi`) → sponsor baskısıyla 1 maç kadro dışı. Oyuncu duruşu: **A (Öfke/Savaş)**, **B (Mükemmeliyetçi Çöküş)** veya **C (Absürdist Stoacılık)** + `[İÇ SES]` #3.
9. **Gerçek Yüzlerin Açılması (`P2 H13–H15` — `main_act2_01` & `arc_baba_01` Akt 7 mevcut):** Düştüğün gece telefonun susar; kapını yalnızca bağını koruduğun kişi çalar (Barista iki kupa kahveyle, Baba 8 saatlik otobüsten sıcak ekmek ve tulum peyniriyle — ya da kimse gelmez: *"geniş metrekareli yalnızlık"*).

#### PERDE 3 — ZİRVE: "KENDİ POSTULATINI KURMAK" *(Final Sezonu — Faz 5'te `main_act3` olarak yazılacak)*
10. **Dönüş Yolu — "Dev Vitrin Teklifi" (`P3 H4–H10`):** Küllerinden doğarken çarkın en büyük tuzağı önüne konur: dev marka / Avrupa kontratı ve *"geçmişi, bağları ve kuralları unut; kusursuz ürün ol"* şartı. Paralelde Baba (`arc_baba_01` Akt 8 tribün kapanışı), Barista/Partner ve takım/sarmal hikâyelerinin final düğümleri kapanır.
11. **Diriliş — Kader Finali & `[İÇ SES]` #4 (`P3 H16–H18`):** Sezonun büyük final maçı. Soyunma odasında son `[İÇ SES]` #4: *"Bugün kazansan da kaybetsen de çark dönecek. Sahaya bir ürün olarak mı çıkıyorsun, kendi oyununun sahibi olarak mı?"* Maçı kazansan da kaybetsen de hikâye bozulmaz; sahadaki duruş ve maç sonu masadaki nihai karar finali mühürler.
12. **İksirle Dönüş — Birikimli Ahlaki Hafıza & 3 Bedelli Felsefi Son (+ Sonsuz Sandbox):**
    - Oyun boyunca biriken bayraklar (Baba tavizi, Barista vitrini, Tek Bir Saçma Gün duruşu, `[İÇ SES]` cevapları, 3 eşik sarmalı) gizli 3 ekseni (**Otonomi / Çark / Barış**) besler; finalde yalnızca birikimine göre hak ettiğin son (veya yakın iki eksen arasında son mühür kararı) açılır:
      - **Son 1 — Öklid-Dışı Oyun (Otonom):** Çarkın sahte açlığını reddettin; en zengin ya da en popüler değilsin ama zihnin, kramponların ve oyunun bütünüyle sana ait.
      - **Son 2 — Çarkın Efendisi (Makyavelist Zirve):** Her stat, kupa, marka ve para sende; ama boş lüks evinde ayna karşısında kiminle kutlayacağını arıyorsun.
      - **Son 3 — İksirle Dönüş (Absürdist Barış):** Hayatın rastgeleliğini asilce kabullenip köklerinle kendi sınırların içinde barıştın; futbol artık efendin değil zanaatın.
    - Epilog sonrası oyun kapanmaz: oyuncu isterse **Sonsuz Sandbox** olarak 35–38 yaş emekliliğine dek oynayıp `career_legacy.json` mirasını yazar.

#### Kadro Mimarisi ve Eşik Sarmalları (Tüm Agent'lar İçin Bağlayıcı)
- **2 Sabit Duygusal Çapa (Her Oyunda Değişmez):**
  - **Baba (`father_main`, `arc_baba_01` — 8 Perde):** Klişesiz yara (25 yıl önce en yakın arkadaşının harcanmasına susup formasını aldı, aynaya bakamayıp bıraktı). Kuru-stoacı, bağırmaz; Köşe Kahve ve Sahil Bankı rutini.
  - **Barista (`barista_main`, `arc_barista_01` — 4+ Perde):** Büyük şehir reklam ajansının vitrin/reyting cehenneminden kıyıya kaçan, kasabada futbol puanı konuşulmayan tek masanın sahibi.
- **Dinamik Kadro & İmza Motoru:** Kaptan (Perde 1–3'teki Akıl Hocası rolü o anki kulübün kaptanına bağlanır), Takım Arkadaşları (`#7` dahil), Başkan, Menajer, Gazeteci ve diğer 2 romantik aday (`romance_reporter`, `romance_musician`) her yeni oyunda `personalities.json` ikili-özellik havuzundan dinamik çekilir ve oyuncuya özel yan hikâyeleri tetikler.
- **3 Sistemik Eşik Sarmalı:** **Kumar/Borç** (`sq_spiral_loan_shark` → şike baskısı), **Gece Hayatı/Skandal** (`sq_spiral_nightlife` → manşet & kadro dışı), **Disiplin/Liderlik** (`sq_spiral_clean_captain` → temiz kaptanı satın alma sınavı).

Detaylı sahne, bayrak ve yazım rehberi için `docs/STORY_BIBLE.md` ve `docs/YAZIM_REHBERI.md` dosyalarına bak.

### 1.3 Kontrollü Kapsam, Oturum Limiti ve Kesin Yasaklar
- **Kontrollü Kapsam Kuralı:** Kullanıcı açıkça ilgili fazı/görevi açmadıkça `docs/ROADMAP_2027_2028.md` ve `docs/V1_BOARD.md` dışına çıkıp yeni mekanik, yeni harita veya yeni alt-sistem uydurma. Aktif fazda (`Faz 1`) odak yalnızca playtest bulgusu, hata düzeltme, görsel/UI cilalama, diyalog/denge iyileştirme ve sadeleştirmedir.
- **Oturum Limiti:** Tek bir sohbet/oturumda **en fazla 3–5 odaklı madde** işle. Görevleri `docs/V1_BOARD.md` (veya aktif yol haritası fazı) üzerinden takip et; bitince işaretle ve yeni kulvar için temiz sohbet öner.
- **Local LLM Yasağı:** Yerel LLM (`Qwen 3B` / `llama-server.exe`) projeden kalıcı olarak çıkarılmıştır. Yeni LLM bağımlılığı ekleme; tüm tepkiler `0 ms` çalışan yerel kişilik × bağlam × hafıza motoruyla (`DialogueReactionEngine`) üretilir.

## 2. Dört Uzmanlık Kulvarı (Dosya Sahipliği)
Her sohbet yalnızca **tek bir kulvar** üstlenir; gerekmedikçe diğer kulvarların dosyalarına dokunmaz:

1. **Kulvar 1 — Dünya & İç Mekan Sanat/Yerleşim:** `scripts/world/`, `scenes/world/`, `assets/sprites/interiors/`, `assets/sprites/props/`, `data/json/interior_colliders.json`
2. **Kulvar 2 — UI, Diyalog Kutusu & UX:** `scripts/ui/`, `scenes/ui/`, `tools/check_exported_ui_layout.gd`
3. **Kulvar 3 — Hikaye, Karakter & Tepki Motoru:** `data/json/quests/`, `data/json/street_events.json`, `scripts/core/universe_db.gd`, `scripts/core/quest_director.gd`, `scripts/core/cutscene_director.gd`, `docs/STORY_BIBLE.md`, `docs/YAZIM_REHBERI.md`
4. **Kulvar 4 — Maç Motoru, Kariyer & Denge:** `scripts/match/`, `scenes/match/`, `scripts/core/game_state.gd`, `scripts/core/career_*.gd`, `scripts/minigames/`

Detaylı modül haritası için `docs/ARCHITECTURE.md` dosyasına bak.

## 3. Değişmez Teknik Kurallar (Godot 4.7.2)
- **Motor & Çözünürlük:** Godot `4.7.2.stable` (`C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe`), mantıksal viewport `320x180`, pencere `1280x720`, `canvas_items`, `GL Compatibility`.
- **Döngüsüz Mimari (DAG) & Spagetti Yasağı:**
  - Yeni kodları mevcut büyük kontrolcülere (`building_interior.gd`, `game_state.gd`, `starter_town.gd`) yığmak yerine ilgili yardımcı modüle ekle (`InteriorRoomLayouts`, `InteriorAtmosphere`, `InteriorActivities`, `InteriorPropCatalog`, `CareerPersistence`, `CareerLifeSystems`, `CareerSeasonEngine`, `TownZoneSpawner`, `WorldUIHelpers`).
  - Yardımcı sınıflar ana kontrolcü tipini (`BuildingInterior`, `StarterTown`, `GameState`) parametre olarak hard-type etmez (`host: Variant` veya `Node2D` kullan) — döngüsel derleme hatası kesinlikle oluşmamalı.
  - Kopya kod üretme (ör. yan iş kontrolü `GameState.validate_side_job_start()`, toast `WorldUIHelpers.show_toast()` üzerinden tek kaynak kullanır).
- **`class_name` Kuralı:** Yeni `class_name` ekleyen veya silen her değişiklikten sonra test koşmadan önce mutlaka `--headless --import` çalıştır (`.godot/global_script_class_cache.cfg` yenilenmeli).
- **UI & Export `.pck` Anchor Kuralı:**
  - Tüm tam ekran/ortalanmış UI modalları `.tscn` kökünde `layout_mode = 3` ve `_ready()` içinde açık `set_anchors_and_offsets_preset(...)` kullanır (`set_anchors_preset` tek başına yetmez, `.pck` binary `.scn` önbelleğinde `0x0` çökmesine yol açar).
  - Diyalog metinlerinde `Gridwright-Story.ttf` (`SUBPIXEL_POSITIONING_ONE_QUARTER`, `HINTING_NONE`, `spacing_space = 1`) kullanılır; eksik glifli semboller (`▶▼✕✓↑↓♥`) yerine güvenli karakterler (`»`, `>>`, `[X]`) kullanılır.
- **İç Mekan Prop Ölçeği:** `32x32` yemek/içecek/hikaye assetleri ham `1.0` ölçekle yerleştirilmez; tüm ölçekler `InteriorPropCatalog` üzerinden tek merkezden yönetilir.
- **Test Runner Kuralı:** `tests/test_runner.gd` içinde autoload'lara dokunan UI sahne sınıflarını `class_name` ile değil `load(...)` ile yükle.
- **Çalışma Alanı Temizliği:** Geçici test/ekran görüntüsü betiklerini ve PNG çıktıları asla proje klasörüne (`c:\Users\umutm\Documents\deneme`) kaydetme; yalnızca agent scratch klasörüne yaz.

## 4. İki Kademeli Doğrulama Kapısı (Definition of Done)

### Kademe 1 — Her Görev / Değişiklik Sonrası (Zorunlu)
1. Yeni/değişen sınıf varsa `--headless --import` çalıştır.
2. Headless test paketini koş ve `0 failed` + sıfır `SCRIPT ERROR` / ObjectDB sızıntısı doğrula:
   ```powershell
   & "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe" --headless --path "c:\Users\umutm\Documents\deneme" -s res://tests/test_runner.gd
   ```
3. **Görsel/UI Kuralı:** Herhangi bir sahneye, iç mekana, haritaya, prop'a veya UI bileşenine dokunduysan, **gerçek GPU ile ekran görüntüsü alıp `read_file` ile gözle incelemeden** işin bittiğini iddia etme.

### Kademe 2 — Kulvar / Playtest Teslimi Öncesi (Zorunlu)
Kullanıcının oynayacağı `.exe` teslim edilmeden önce yalnızca resmi yayın hattını çalıştır (elle export alma):
```powershell
powershell -ExecutionPolicy Bypass -File tools/export_windows.ps1 -GodotExe "C:\Users\umutm\Desktop\Godot_v4.7.2-stable_win64_console.exe"
```
Ardından üretilen `.exe` için 60 karelik duman testi koş:
```powershell
.\build\windows\AfterHoursFC.exe --headless --quit-after 60
```
Bu hat `check_godot_project.py`, `--import`, `check_audio_buses.gd`, `test_runner.gd`, `.godot/exported/` temizliği, `smoke_test.pck` + `PCK_UI_PASS` doğrulaması ve tek dosya `build/windows/AfterHoursFC.exe` üretimini otomatik denetler.

## 5. İletişim Standardı
- Yanıtlar kısa, net ve dürüst Türkçe olmalı.
- Doğrulanmamış hiçbir şey "çözüldü" olarak raporlanmaz.
- Görev bitiminde `docs/V1_BOARD.md` güncellenir.

## 6. Görsel ve Yerleşim Alanı Kilidi (Geliştirici Sahipliği)
- `assets/sprites/` altındaki tüm görseller, `.tscn` sahnelerindeki `position`, `scale`, `rotation`, `z_index`, `y_sort` ve UI `anchor/offset/margin` değerleri geliştiricinin (insan) kontrolündedir.
- Açıkça istenmedikçe hiçbir görevde mobilya koordinatı, prop ölçeği, harita yerleşimi veya UI hizalaması tahmin edilerek değiştirilemez.
- Agent'ın sorumluluğu: oyun mantığı, sistem mimarisi, veri/JSON doğrulama, testler ve geliştiricinin Godot Editöründe rahat düzenleyebileceği sahne/prop altyapısını sağlamaktır.
- `CutsceneDirector` görev noktaları (`Marker2D`) silinemez veya yeniden adlandırılamaz; görsel yerleşim değişse bile marker isimleri korunur.

## 7. Zorunlu Skill Protokolü (Godot & Oyun Geliştirme)
- **Kapsam:** `.agents/skills/` altındaki proje kapsamındaki **13 `godot-*` skill'i** (`godot-gdscript`, `godot-nodes-scenes`, `godot-signals-groups`, `godot-2d-movement`, `godot-tilemap`, `godot-physics`, `godot-ui-control`, `godot-animation`, `godot-audio`, `godot-resources`, `godot-shaders`, `godot-gdscript-headless-testing`, `godot-export`) ile bunlara eşlik eden motor-bağımsız oyun geliştirme skill'leri (`game-ui-ux`, `save-systems`, `dialogue-systems`, `audio-design`, `game-feel`, `rpg`, `camera-systems`, `input-systems`, `game-ai`, `level-design`, `physics-tuning`, `shader-programming`, `create-game-assets`, `performance-optimization`, `steam-publish`, `itch-publish`, `game-docs`, `router`) asla unutulmaz.
- **Kapsam Dışı Skill'ler (Yükleme):** Bu proje 2D tek oyunculu GDScript projesidir; `godot-3d-essentials`, `godot-csharp`, `godot-multiplayer` ve diğer motor skill'leri (`unity-*`, `unreal-*`, `roblox-*`, `phaser-*`, `pixijs-*`, `threejs-*`, `bevy-ecs`, `defold-core`, `love2d-core`, `pygame-core`, `ebitengine-game`) yüklenmez.
- **Seçim & Yükleme Kuralı (Toplu Yükleme Yasak):**
  - Kod (`.gd`), sahne (`.tscn`), kaynak (`.tres`), shader (`.gdshader`), test veya export değişikliği yapmadan **önce** yalnızca görevin dokunduğu alt sistemle eşleşen **1–3 skill'in** `.agents/skills/<skill>/SKILL.md` dosyası okunur.
  - Tüm `godot-*` skill'lerini tek seferde toplu okuma; hangi skill'in uyacağından emin değilsen önce `router` skill'ine başvur.
  - Saf metin/belge düzenlemesi veya Godot API / oyun sistemine dokunmayan tekil JSON yazım düzeltmelerinde atlanabilir.
  - İş bir alt-ajana (`subagent`) devrediliyorsa, ilgili skill adları alt-ajan görev tanımında açıkça belirtilir.
- **Görünürlük & Kanıt Protokolü (Unutmama Kapısı):**
  - Kod/sahne düzenlemeden önce okunan skill'ler kullanıcıya **1 satırda açıkça bildirilir** (ör. `Yüklenen skill'ler: godot-ui-control, game-ui-ux`).
  - Görev için hiçbir skill gerekmiyorsa neden atlandığı yine **1 cümleyle** belirtilir (ör. `Skill atlandı: Yalnızca doküman/JSON metin düzeltmesi yapılıyor.`).
- **Çatışma Önceliği (`AGENTS.md` Üstünlüğü):**
  - Bir skill'deki genel öneri `AGENTS.md`'nin projeye özel bir kuralıyla çakışırsa (ör. Bölüm 3 `host: Variant` DAG ve `.pck` anchor kuralları, Bölüm 4 `tools/export_windows.ps1` yayın hattı ve `tests/test_runner.gd` yapısı, Bölüm 6 Görsel ve Yerleşim Alanı Kilidi), **her zaman `AGENTS.md` üstündür** ve agent bu çakışmayı kısaca belirtir.

### Konu / Kulvar → Skill Eşleşme Tablosu
| Görev / Kulvar | Zorunlu `godot-*` Skill'i | Eşlik Eden Oyun Skill'i (Gerektikçe) |
|---|---|---|
| **Genel GDScript, statik tip, `await`, `@onready`, `@export`** | `godot-gdscript` | — |
| **Sahne ağacı, `.tscn`, `instantiate()`, Autoload, UID / `res://`** | `godot-nodes-scenes` | — |
| **Sinyaller, `Callable`, event-bus, node grupları** | `godot-signals-groups` | — |
| **Kulvar 1 — 2D hareket, dış/iç mekan haritası, TileMapLayer, çarpışma** | `godot-2d-movement`, `godot-tilemap`, `godot-physics` | `camera-systems`, `level-design`, `physics-tuning`, `create-game-assets` |
| **Kulvar 2 — Control düğümleri, HUD, modal, tema, odak/gamepad** | `godot-ui-control` | `game-ui-ux`, `input-systems` |
| **Kulvar 3 — Diyalog, görev/olay, custom Resource (`.tres`) veri** | `godot-resources`, `godot-signals-groups` | `dialogue-systems`, `rpg`, `game-docs` |
| **Kulvar 4 — Maç fiziği/AI, kariyer/kayıt, minigame, animasyon/juice** | `godot-physics`, `godot-2d-movement`, `godot-animation`, `godot-resources` | `game-ai`, `game-feel`, `save-systems`, `rpg`, `physics-tuning` |
| **Ses, bus düzeni, müzik/SFX, shader & görsel efekt** | `godot-audio`, `godot-shaders`, `godot-animation` | `audio-design`, `shader-programming` |
| **Performans, FPS/takılma profili** | İlgili alt sistemin `godot-*` skill'i | `performance-optimization` |
| **Headless test & yayın/export (`.pck`, `.exe`, Steam/itch)** | `godot-gdscript-headless-testing`, `godot-export` | `steam-publish`, `itch-publish` |
