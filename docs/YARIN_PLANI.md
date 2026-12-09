# Yarınki Çalışma Planı — Adım 2 (`[İÇ SES]` + `Baba` NPC + Perde 1 & Ark 1)

## Bugün Kilitlenen Mimari (Tamamlananlar)
- Klasik PES maç kontrol düzeni (`Ok Tuşları + X/A/W/D/Q/C/E`), savunma baskısı/müdahale, orta saha akışı, 22 senaryo ve stamina dengesi.
- Hikâye İncili ([STORY_BIBLE.md](STORY_BIBLE.md)) ve Yazarlık Rehberi ([YAZIM_REHBERI.md](YAZIM_REHBERI.md)).
- **Adım 1:** Tüm sokak/mekân botlarının 4 etiketli kişilik motoruna bağlanması (`bot_barks.json`), 2 günlük soğumalı günlük olaylar (`street_events.json`), canlı mini sinematik motoru (`CutsceneDirector.play_street_event_cutscene`), 4 komedi mini sinematiği (*Kafe Arkası Kaçamak*, *Yanlış Futbolcu!*, *Kaçak Övgüler*, *Falso Dersi*), erkek saç havuzu ve kaçış animasyonu düzeltmeleri.

---

## Yarınki Sıralı İş Listesi

### 1. Kısa Tasarım Oturumu: Ark 1 — Baba (5–6 Bölümlük Derin Silsile)
- Baba'nın futbolcu olmamızı **neden** istemediğinin gerçek psikolojik kökeni (klişesiz: kendi yarası, kasaba/emek gerçekliği, sistemin insanı öğütmesi).
- 5–6 bölümün her birinin duygusal dönüm noktası, mekanı (`corner_cafe`, `waterfront`, `home`, stadyum çıkışı) ve oyuncunun kararlarına göre dallanan final durumu.
- Bu arkın Perde 1–2–3 ana hikâyesiyle kesişme noktaları (`story_flags` bağlantıları).

### 2. `[İÇ SES]` Gece Aynası Sistemi
- **Veri dosyası:** `data/json/inner_voice.json` (yazarın kolayca ekleyip düzenleyebileceği sert, 2–3 cümlelik yüzleştirici iç ses monologları + isteğe bağlı içsel duruş seçimleri).
- **Tetikleme ritmi (kilitli karar):**
  - Her gece spam olmayacak — yalnızca **kırılma anlarında** (büyük galibiyet/mağlubiyet, akşamdan kalma, sert sokak/ahlak kararı, perde dönüm noktası) uyku geçişinden hemen önce otomatik açılacak.
  - Evdeki banyo/ayna istasyonunda **`[E] Aynaya Bak`** ile oyuncu istediği zaman manuel olarak bakabilecek.
- **UI:** Karanlık, minimalist, ayna çerçeveli + oyuncu portreli `[İÇ SES]` katmanı (`inner_voice_modal.gd`).

### 3. `father_main` (Baba) NPC & Kasaba Rutini
- `personalities.json` içine `father` rolü + `UniverseDB` içine sabit `father_main` profili (özel yaşlı/kır saçlı görünüm, portre, ilişki ekseni).
- **Fiziksel rutin (kilitli karar):**
  - Serbest saatlerde **Köşe Kahve** (`corner_cafe`) veya **sahil/mahalle bankında** bulunacak.
  - Ark bölümlerinde `CutsceneDirector` ile özel sahnelere (`home`, `corner_cafe`, `waterfront`, stadyum çıkışı) dinamik olarak gelecek.
- Günlük sohbetlerinin Baba'nın o anki ark aşamasına (`story_flags`) göre değişmesi.

### 4. Perde 1 (Ana Hikâye) & Ark 1 Oynanabilir JSON İskeleti
- `data/json/quests/main_act1_01.json` — Kasaba başlangıcı, ilk vitrin baskısı / menajer-medya teması (*Sahte Açlık* tohumu).
- `data/json/quests/arc_baba_01.json` — Tasarım oturumunda kilitlediğimiz 5–6 bölümlük Baba silsilesinin oynanabilir, mini sinematikli ilk bölümleri (gün gecikmeli `unlock_trigger`, PC mesaj/haber yankıları ve `[İÇ SES]` bağlantılarıyla).

### 5. Doğrulama & Oynanış Testi
- `check_godot_project.py` + genişletilmiş JSON/GDScript doğrulaması (`0` hata / `0` uyarı).
- Yarın akşam için kalan opsiyonel notlar: ileriki turlarda Adım 3 (Perde 2 *"Tek Bir Saçma Gün"* + Perde 3 3 bedelli son) ve son cila turu.
