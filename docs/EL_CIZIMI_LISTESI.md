# Pixel Football Life — El Çizimi Piksel Art Rehberi ve Kontrol Listesi (37 PNG)

Bu liste, oyundaki **düz kod çizimlerinin (`ColorRect`, `Polygon2D`, `[!]` metni)** yerini alacak ve hiçbir hazır RPG paketinde bulunmayan **futbola + bizim hikâyelerimize özel** tüm çizimleri adım adım sıralar.

> **Toplam:** `37` PNG • **5 Faz** (Küçük ve en çok görünenlerden vitrin cilasına doğru sıralı)
> **Hedef:** Her fazı bitirdikçe dosyaları aşağıda yazan klasöre kaydet — tek komutla oyuna bağlayalım.

---

## Altın Çizim Kuralları (Tüm Dosyalar İçin)

1. **Daima `1x` Boyutunda Kaydet:** Oyun `320x180` mantıksal çözünürlükte ve `Nearest` (piksel-keskin) filtrede çalışır. Çizimleri `2x` / `4x` büyütmeden, aşağıda yazan tam piksel boyutunda **şeffaf arka planlı RGBA PNG** olarak dışa aktar.
2. **Anti-Aliasing & Bulanıklık Kapalı:** Fırça sertliği `%100` (1 px kurşun kalem). Yarı saydam kenar bırakma.
3. **Dış Kontur Rengi:** Tam saf siyah (`#000000`) yerine oyunun mevcut Gridwright stiliyle birebir örtüşen koyu lacivert-arduvaz kullan:
   - **Dış Kontur (Koyu):** `#141824` veya `#1e2233`
   - **İç Çizgi / Yumuşak Gölge:** `#353d54`
   - **Krem / Balon İçi:** `#faf6e8` (alt kenar gölgesi `#d8d0ba`)
   - **Altın / Önemli Vurgu:** `#ffe65c` (gölge `#d99b26`, parlama `#fff8c4`)
   - **Saha Kırmızısı / Uyarı:** `#e63b3b` (gölge `#9e2028`)
   - **Turuncu Kuka / Canlı Vurgu:** `#f57c20` (parlama `#ffb84d`, gölge `#b54814`)
   - **Mavi / Bilgi & Kulüp:** `#2e86de` (parlama `#6cc2ff`, gölge `#1c4f8c`)
   - **Çim / Saha Yeşili:** `#3fa34d` (parlama `#6bd46b`, gölge `#246632`)
   - **Mevcut Paletler:** Masaüstündeki `asetler` klasöründe bulunan `.gpl` / `.hex` Gridwright paletlerini Aseprite, LibreSprite veya `Gridwright Pixel Art Editor.html` içine doğrudan yükleyebilirsin.
4. **Dış Mekân Objelerine Zemin Gölgesi Çizme:** `WorldShadow` sistemi çizdiğin PNG'nin silüetini okuyup güneş saatine göre gölgesini otomatik düşürür.
5. **Dinamik Boyanacak Şablonlar (`*_tint.png`):** Faz 4 ve Faz 5'teki armalar/formalar **beyaz–açık gri–koyu gri** tonlarında çizilir; oyun bunları kulüp renklerine otomatik boyar.

---

## FAZ 1 — Duygu Balonları, Etkileşim ve Dünya İşaretçileri (11 PNG)
*En küçük eforla oyunun her saniyesini değiştiren paket. Tüm ara sahnelerdeki düz kutuların ve haritadaki `[!]` / `[BUS!]` yazılarının yerini alır.*

**Şablon Kuralı (`16x16` Balon):**
- Üst `13` piksel (`y: 0..12`) yuvarlatılmış konuşma balonu gövdesi (`#141824` kontur, `#faf6e8` iç dolgu).
- Alt `3` piksel (`y: 13..15`, `x: 7..8`) aşağı bakan sivri konuşma kuyruğu.
- Sembol gövdenin tam ortasına (`x: 3..12`, `y: 2..10`) çizilir.

- [x] **`assets/sprites/ui/emotes/emote_exclaim.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde kalın altın/turuncu tek ünlem (`!`). Şaşırma anları için.
- [x] **`assets/sprites/ui/emotes/emote_double_exclaim.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde kırmızı çift ünlem (`!!`). Panik, yakalanma, şok anları (örn. `#99` yeğenin soyunma odasındaki paniği).
- [x] **`assets/sprites/ui/emotes/emote_question.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde parlak mavi soru işareti (`?`). Merak / kafa karışıklığı.
- [x] **`assets/sprites/ui/emotes/emote_dots.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde yatay üç koyu gri nokta (`...`). Sessizlik, bıkkınlık, soğuk bakış.
- [x] **`assets/sprites/ui/emotes/emote_angry.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde anime/JRPG tarzı kırmızı **öfke damarı simgesi** (şu anki `#!` yazısının yerine!).
- [x] **`assets/sprites/ui/emotes/emote_heart.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde parlak kırmızı/pembe, sol üstünde 1 px beyaz parlama olan piksel kalp.
- [x] **`assets/sprites/ui/emotes/emote_sweat.png`** — **`16x16`**
  - *Ne Çizilecek:* Balon içinde açık mavi **soğuk ter damlası**. Utanma / gerginlik sahneleri için.
- [x] **`assets/sprites/ui/emotes/marker_quest.png`** — **`32x16`** *(2 kare yatay şerit: `16x16` + `16x16`)*
  - *Ne Çizilecek:* Koyu konturlu parlak altın ünlem rozeti (NPC ve bina kapılarındaki `[!]` yazısının yerine). Kare 1 normal, Kare 2 1-2 px yukarı zıplamış + hafif parlama.
- [x] **`assets/sprites/ui/emotes/marker_event.png`** — **`32x16`** *(2 kare yatay şerit: `16x16` + `16x16`)*
  - *Ne Çizilecek:* Turkuaz/mavi soru işareti rozeti (sokak olayı botlarının üstündeki `[?]` yazısının yerine). Kare 2 hafif yukarı zıplamış.
- [x] **`assets/sprites/ui/emotes/marker_bus.png`** — **`16x16`**
  - *Ne Çizilecek:* Minik sarı kulüp otobüsü veya düdük ikonu (otobüs durağındaki `[BUS!]` yazısının yerine).
- [x] **`assets/sprites/ui/emotes/key_e_prompt.png`** — **`32x16`** *(2 kare yatay şerit: `16x16` + `16x16`)*
  - *Ne Çizilecek:* 3D görünümlü krem klavye tuşu üzerinde koyu **`E`** harfi. Kare 1 normal yüksek tuş, Kare 2 aşağı basılmış hali.

---

## FAZ 2 — Antrenman Sahası ve Maç İçi Futbol Objeleri (7 PNG)
*Hiçbir hazır piksel paketinde olmayan, oyunumuzu gerçek bir futbol RPG'si yapan çekirdek objeler. Antrenman sahasındaki düz turuncu kareleri ve maçtaki düz poligon topu tamamen değiştirir.*

- [x] **`assets/sprites/match/training_cone.png`** — **`16x16`**
  - *Ne Çizilecek:* Üst-ön 3/4 açıdan turuncu-beyaz şeritli antrenman hunisi/kukası. Tabanı `y: 13..15` hizasında otursun (alt gölge çizme).
- [x] **`assets/sprites/match/freekick_dummy.png`** — **`16x24`**
  - *Ne Çizilecek:* Sarı plastik serbest vuruş baraj mankeni (insan silüetli yaylı/çivili antrenman barajı). Ayak/demir uçları `y: 22..23` hizasında.
- [x] **`assets/sprites/match/mini_goal.png`** — **`32x48`**
  - *Ne Çizilecek:* Antrenman sahası sağ kenarında duran, sola bakan (ağı sağa uzanan) 3/4 üst-açı beyaz direkli ve şeffaf kare file dokulu mini antrenman kalesi.
- [x] **`assets/sprites/match/soccer_ball_spin.png`** — **`48x12`** *(4 kare yatay şerit: her kare `12x12`)*
  - *Ne Çizilecek:* Maç sahasındaki gerçek futbol topu. Daire çapı `10x10` (kenarda 1 px boşluk).
    - Kare 0–3: Klasik siyah beşgen desenleri her karede `90°` dönmüş gibi kaydır -> top sahada gerçekten yuvarlanarak döner!
- [x] **`assets/sprites/match/nss_ball_big.png`** — **`38x38`** *(ortalanmış 1x büyük vuruş topu)*
  - *Ne Çizilecek:* Şut, frikik ve penaltıda açılan büyük vuruş topu! Çapı `48x48` (etrafta 2 px boşluk). Beyaz deri paneller, koyu lacivert dikiş çizgileri, üst sol hafif ışık vurgusu, alt sağ yumuşak gölge.
- [x] **`assets/sprites/match/nss_reticle.png`** — **`12x12`**
  - *Ne Çizilecek:* Büyük NSS topunun üstünde vuruş noktasını seçen parlak kırmızı-beyaz piksel nişangâh (ortası delik artı/hedef).
- [x] **`assets/sprites/match/corner_flag.png`** — **`48x24`** *(3 kare yatay şerit: her kare `16x24`)*
  - *Ne Çizilecek:* İnce beyaz direk (`x: 4`, `y: 6..23`), ucunda sarı-kırmızı veya kulüp renkli üçgen bayrak. Kare 0–2 arasında bayrağın ucu rüzgârda dalgalansın.

---

## FAZ 3 — Hikâyelere Özel İkonik Objeler (9 PNG)
*Yazdığımız hikâyelerdeki (**Baba Arkı**, **Ufak Kaçamak**, **Başkanın Yeğeni**, **Gece Aynası**) en unutulmaz detayları fiziksel olarak sahnelere koyacağız.*

- [x] **`assets/sprites/props/story/tin_trophy_taped.png`** — **`16x16`** *(+ 5 bonus kupa: altın, gümüş, bronz, yıldız, altın top!)*
  - *Hikâye:* **Ufak Kaçamak** (Sakatlanarak kazanılan halısaha kupası — kazanınca evindeki masada kalıcı durur!)
  - *Ne Çizilecek:* Hafif yamuk duran ucuz gümüş/teneke kupa; ortasından veya bir kulpundan kahverengi/bej **koli bandıyla** sarılmış komik ama sıcak bir hatıra!
- [x] **`assets/sprites/props/story/framed_vintage_team.png`** — **`16x16`**
  - *Hikâye:* **Baba Arkı** (Köşe Kahve duvarında asılı babanın 25 yıl önceki fotoğrafı)
  - *Ne Çizilecek:* Eski koyu ahşap çerçeve içinde sepya/siyah-beyaz yan yana dizilmiş mini futbolcu silüetleri.
- [x] **`assets/sprites/props/story/bakery_tray_croissant.png`** — **`24x16`**
  - *Hikâye:* **Başkanın Yeğeni — Dal C** (Bulvar Bistro'da yeğenin açtığı fırın köşesi)
  - *Ne Çizilecek:* Metal veya ahşap fırın tepsisi üstünde yan yana dizilmiş 3 adet altın kahverengi kıvrımlı kruvasan (buharı oyun kendisi veriyor).
- [x] **`assets/sprites/props/story/flour_notebook.png`** — **`16x16`** *(+ bonus açık kitap, mavi taktik defteri ve kurdeleli defter!)*
  - *Hikâye:* **Başkanın Yeğeni — Perde 1** (Ekşi maya & kruvasan katlama tablosu defteri)
  - *Ne Çizilecek:* Kahverengi kapaklı açık veya kapalı minik cep defteri, köşesinde beyaz un parmak izi/tozu ve sarı yer imi.
- [x] **`assets/sprites/props/story/pitch_stretcher.png`** — **`32x16`**
  - *Hikâye:* **Başkanın Yeğeni** (15. dk sahte sakatlık tiyatrosu) & Soyunma Odası Revir
  - *Ne Çizilecek:* İki metal saplı, turuncu veya beyaz kumaşlı katlanır saha sedyesi.
- [x] **`assets/sprites/props/story/medkit_bag.png`** — **`16x16`**
  - *Hikâye:* **Soyunma Odası & Sakatlık Sistemi**
  - *Ne Çizilecek:* Beyaz veya koyu mavi spor sağlık çantası, tam ortasında kırmızı artı (`+`) işareti.
- [x] **`assets/sprites/props/story/contract_folder.png`** — **`32x16`**
  - *Hikâye:* **Kulüp Evi — Sözleşme Pazarlık Masası**
  - *Ne Çizilecek:* Masanın üstünde duran lacivert dosya, içinden taşan beyaz sözleşme kâğıdı ve yanında altın uçlu dolma kalem.
- [x] **`assets/sprites/props/story/cash_envelope.png`** — **`16x16`**
  - *Hikâye:* **Başkanın Yeğeni (Dal A) & Baba Arkı** (Gizli prim zarfı)
  - *Ne Çizilecek:* Ağzı hafif aralık sarı/kahverengi kâğıt zarf, ucundan yeşil banknot köşesi görünüyor.
- [x] **`assets/sprites/props/story/toothbrush_mug.png`** — **`16x16`**
  - *Hikâye:* **Zorunlu Gece Banyo Aynası Rutini**
  - *Ne Çizilecek:* Banyo lavabosunun köşesinde duracak seramik bardak içinde çapraz duran mavi diş fırçası + yanında küçük beyaz-kırmızı diş macunu tüpü.

---

## FAZ 4 — Futbolcu Forma & Portre Katmanları (3 PNG)
*Tüm karakterler şu an düz renk tişört giyiyor. Mevcut dosyaları şablon olarak açıp üstüne gri tonlamalı desen çizerek tüm ligdeki takımlara çubuklu forma ve yedek yeleği kazandırabiliriz!*

**Önemli:** Aşağıdaki referans dosyalarını Aseprite'ta aç, kopyasını kaydet ve **sadece beyaz–açık gri–koyu gri** çiz (oyun `self_modulate` ile otomatik renklendirir).

- [x] **`assets/sprites/character/modern/top/kit_striped_tint.png`** — **`160x64`**
  - *Referans Dosya:* `assets/sprites/character/modern/top/tshirt_tint.png` (`10x4` ızgara, her kare `16x16`)
  - *Satır Sırası:* Satır 0 = Aşağı | Satır 1 = Sol | Satır 2 = Sağ | Satır 3 = Yukarı
  - *Sütun Sırası:* `0..1` Idle | `2..5` Yürüyüş | `6..7` Oturma | `8..9` Telefon
  - *Ne Çizilecek:* Mevcut tişörtün üstüne dikey çubuklu (veya göğüs bantlı) açık/koyu gri forma deseni + yakada ince şerit.
- [x] **`assets/sprites/portraits/layers/outfit/outfit_kit_striped_tint.png`** — **`64x64`**
  - *Referans Dosya:* `assets/sprites/portraits/layers/outfit/outfit_kit_tint.png`
  - *Ne Çizilecek:* Portrede omuz ve göğüste dikey çubuklu V-yaka futbol forması (gri tonlamalı).
- [x] **`assets/sprites/portraits/layers/outfit/outfit_bib_tint.png`** — **`64x64`**
  - *Referans Dosya:* `assets/sprites/portraits/layers/outfit/outfit_kit_tint.png`
  - *Ne Çizilecek:* Forma üstüne giyilmiş kolsuz antrenman yeleği (gri tonlamalı — `#99` yeğen ve yedekler konuşurken portrede fosforlu yeşile boyanır!).

---

## FAZ 5 — Vitrin Cilası: Ana Menü Logosu ve Kulüp Armaları (7 PNG)
*Oyunu ilk açtığında ve 10 takımlı lig tablosuna baktığında indie vitrin kalitesi veren son dokunuşlar.*

- [x] **`assets/sprites/ui/game_logo.png`** — **`192x48`** *(AFTER HOURS FC!)*
  - *Ne Çizilecek:* **`PIXEL FOOTBALL LIFE`** özel el çizimi piksel logosu! Altın-beyaz parlak harfler, kalın koyu lacivert dış çizgi, köşesinde küçük dönen futbol topu veya stadyum projektörü ışıltısı.
- [x] **`assets/sprites/ui/crests/crest_01.png`** — **`16x16`** *(Gri/beyaz şablon: Dikey çubuklu klasik kalkan)*
- [x] **`assets/sprites/ui/crests/crest_02.png`** — **`16x16`** *(Gri/beyaz şablon: Çapraz kuşaklı modern kalkan)*
- [x] **`assets/sprites/ui/crests/crest_03.png`** — **`16x16`** *(Gri/beyaz şablon: Ortada tek yıldızlı yuvarlak arma)*
- [x] **`assets/sprites/ui/crests/crest_04.png`** — **`16x16`** *(Gri/beyaz şablon: Çift renkli parçalı/dama kalkan)*
- [x] **`assets/sprites/ui/crests/crest_05.png`** — **`16x16`** *(Gri/beyaz şablon: Taçlı / kanatlı üst lig kalkanı)*
- [x] **`assets/sprites/ui/crests/crest_06.png`** — **`16x16`** *(Gri/beyaz şablon: Altında futbol topu detaylı kasaba arması)*

---

## İlerleme Özeti

| Faz | Paket Adı | Dosya Sayısı | Tahmini Zorluk | Oyundaki Görsel Etki |
| :---: | :--- | :---: | :---: | :--- |
| **1** | Duygu Balonları & İşaretçiler | 11/11 ✅ | Kolay (`16x16`) | Çok Yüksek (Her sahnede!) |
| **2** | Antrenman & Maç Objeleri | 7/7 ✅ | Orta | Çok Yüksek (Maç + İdman!) |
| **3** | Hikâyelere Özel Objeler | 9/9 ✅ *(+8 bonus!)* | Kolay–Orta | Yüksek (Dünya hafızası!) |
| **4** | Forma & Yelek Katmanları | 3/3 ✅ | Orta–Zor (`160x64`) | Yüksek (Tüm futbolcular!) |
| **5** | Logo & Kulüp Armaları | 7/7 ✅ | Orta | Vitrin Cilası |

> **İpucu:** Hepsini tek seferde bitirmene gerek yok! Örneğin **Faz 1'in 11 ufak ikonunu** bitirip klasöre at, bana `"Faz 1'i çizdim, oyuna bağla"` de — hemen entegre edip oyunda canlı görelim!
