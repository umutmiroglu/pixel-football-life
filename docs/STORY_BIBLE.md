# After Hours FC — Hikâye İncili & Senaryo İskeleti (`STORY_BIBLE.md`)
## "Öklid-Dışı Kahramanın Yolculuğu"

> **Çekirdek Felsefi Tersyüz Etme (5. Postulatın Sökülmesi)**
> Klasik spor oyununun sorgulanmayan postulatı: *"Çok çalış -> statlarını optimize et -> büyük kulübe git -> para ve kupa kazan = Mutlu Son."*
> Bizim oyunumuzun postulatı: **Modern futbol endüstrisinin kendisi (piyasa değeri, reyting, stat optimizasyonu, bitmeyen yükselme açlığı) modern zihinsel kölelik makinesidir.** Oyunun kendi RPG stat ekranı ve transfer piyasası, kahramanın içindeki *sahte açlığı* sürekli gıdıklayan bir tuzaktır.
>
> **Bağlı Anayasa:** Bu dosya [AGENTS.md](../AGENTS.md) Bölüm 1.2 ve [ROADMAP_2027_2028.md](ROADMAP_2027_2028.md) ile birebir senkrondur.

---

## 1. Ton, Gölge Yanlar ve `[İÇ SES]` Protokolü

- **Duygusal Ton:** Gündüzleri sıcak, samimi, yer yer absürt ve mizahi mahalle/soyunma odası gerçekçiliği (*Ufak Kaçamak*, *Başkanın Yeğeni*); kırılma anlarında ve gece aynasında ise gerçekçi, buruk-umutlu, sıfır sahte teselli, yer yer keskin kara mizah (*Witcher 3: Kanlı Baron* empatisi × *Disco Elysium* yüzleştirmesi).
- **Kahramanın Gölge Yanları (İç Çelişki):**
  1. **Makineleşme / Kazanma Zorunluluğu:** Sistemin sahte açlığından tiksinirken, sahaya çıkınca *"kazanmak zorundayım"* hırsına kapılıp kendini kusursuz bir makine gibi zorlaması.
  2. **Mikro Olaylara Aşırı Tepki & Sert Yüzleşme:** Küçük bir hakem hatasına, kibirli bir gazeteciye veya takım arkadaşının saçmalığına aniden parlayıp haklıyken köprüleri yakması.
- **`[İÇ SES]` (Sessiz Ayna / Gece Monologu — `data/json/inner_voice.json`):**
  - Sıradan günlerde spam yapmaz; dünya kendi karakterleriyle doğal akar.
  - Yalnızca **büyük kırılma anlarında** (evde yatmadan önce ayna/pencere önünde, kritik maç sonu soyunma odasında, büyük transfer masası sonrası, ağır ahlak/sarmal seçiminde veya *"Tek Bir Saçma Gün"* gecesinde) ekran kararır.
  - **Üslup Kuralı:** Sıfır teselli, sıfır vaaz; 2–3 sert ve analitik cümleyle oyuncunun kendi eylemiyle çelişkisini yüzüne vurur.

---

## 2. Ana Hikâye Omurgası: 3 Perde / 12 Aşama (`18 Haftalık` Sezon Haritası)

Ana hikâye **sezon başına 3–4 vurucu dönüm noktası** olarak ilerler. Aradaki tüm haftalarda oyuncu `5` temel kaynaklı (`Para/Borç`, `Enerji & Maç Formu`, `Stres`, `Hoca Güveni`, `İtibar/İlişkiler`) özgür sandbox, `"After Hours"` (`18:00–02:00`) irade terazisi ve ikili-özellik yan hikâyeleri yaşar.

### PERDE 1 — KASABA: "ÇAMURLU SAHA VE İLK ÇATLAĞIN SESİ" *(Sezon 1 · 18 Hafta)*
1. **Sıradan Dünya (`S1 H1–H3`, Açılış Özeti + 1+0 Ev & Köşe Kahve — `OpeningPrologue`, `intro_first_morning` & `arc_baba_01` Akt 1 mevcut):** Karakter oluşturmadan sonra 3 sahneli atlanabilir açılış özeti (`OpeningPrologue`: 2 sezon yağmurlu altyapı idmanı → Başkan'ın sıcak gülümsemeli ilk imzası → 1+0 stüdyo & Perde 1 kartı). Ardından 1+0 evde Baba'nın kuru-stoacı "Anahtar ve Kombi" sahnesi (`intro_first_morning`), sabah PC/İlk Ayna (`iv_first_morning_mirror`) doğal rehberi ve 3. haftada Köşe Kahve'de **Baba** ile soğuk masa sohbeti (*"İmza atmakla topçu olunsa noter kâtipleri milli takımda oynardı"*). Seçenek A (hırslı), B (sert yüzleşme), C (sakin otonomi).
2. **Maceraya Çağrı (`S1 H1–H2`, Antrenman Çıkışı — `main_act1_01` mevcut):** Yağmurlu zemin, kulübeden acil şans; **Hoca** sert ültimatom verir (*"Oyuna girdiğin an fark yaratmazsan bir daha forma yüzü göremezsin"*), **Kaptan** ilk tohumu atar (*"İlk golünde değil, ilk hatanda kimin yanında kaldığına bak"*).
3. **İlk Kuşku & `[İÇ SES]` #1 (`S1 H2–H5`, Kulüp Evi & Gece Aynası — `main_act1_01` + `iv_act1_agent_card` mevcut):** İlk parıltı + Menajer'in kartviziti (*Sahte Açlık* tohumu). `[İÇ SES]`: *"Daha iki hafta önce sadece top oynamak istiyordun. Bir kartvizit uzattılar diye piyasa değerini hesaplamaya başladın."*
4. **Akıl Hocası & İlk Yarı Derbisi (`S1 H8–H10`, Soyunma Odası / Kulüp — `main_act1` genişletilecek):** O anki kulübün **Kaptanı** kulüp çarkının ve yönetimin gerçek yüzünü açar; ilk yarı derbisinde vitrin baskısı ile saha gerçekliği çarpışır. Paralelde **Barista** (`arc_barista_01`, `H9+`) futbol puanının konuşulmadığı tek masayı açar; **Baba** (`arc_baba_01` Akt 3–6) Başkan'ın aynı kirli tezgâhını ve kendi 25 yıllık yarasını ortaya çıkarır.
   - **Steam Next Fest Demo Sınırı (`S1 H9` İlk Devre Sonu & Devre Arası Ön Transfer Kancası):** Sezon 1'in tam ilk yarısı (9 maç) + İlk Yarı Derbisi + Menajer'in getirdiği **Devre Arası Ön Transfer / Gözlemci Masası** *(üst lig kulüpleri radarına alır ve şartları koyar; ancak sözleşme ve stat/gelişim barajı nedeniyle ara transferde hiçbir oyuncu ayrılamaz — 2. devre gelişim kancası)* + `[İÇ SES]` ayna yüzleşmesiyle dramatik zirvede kesilir.
5. **Eşiği Geçiş (`S1 H16–H18`, Sezon Finali & Büyük Şehir Transfer Masası — `main_act1` genişletilecek):** Sezon kırılma maçlarından sonra **Büyük Şehir Kulübü** teklifi gelir — kasabayı, Baba'yı ve Barista'yı geride bırakma eşiği (**zorlama yoktur**; oyuncu isterse S1 sonunda kasabada kalabilir).

### PERDE 2 — ŞEHİR: "SAHTE AÇLIK VE TEK BİR SAÇMA GÜN" *(İlk Şehir / Üst Lig Sezonu)*
> **Esnek Eşik Kuralı:** Oyuncu S1 sonunda kasabada kalmayı seçerse Perde 2 zorla açılmaz; bir sonraki şehir kulübüne transfer olduğunda (veya kasaba kulübüyle üst lige / Süper Lig'e yükseldiğinde) doğal olarak başlar.

6. **Sınavlar, Müttefikler, Düşmanlar (`P2 H2–H4`, Şehir — `main_act2` giriş genişletilecek):** Dev stadyum, yüksek şehir yaşam gideri (`weekly_living_cost`), soğuk soyunma odası, kibirli takım yıldızı, paragöz başkan, tıklama avcısı basın. Çarka uymazsan sistem soğur; uyarsan eski bağların erir.
7. **Mağaranın Derinliği & `[İÇ SES]` #2 (`P2 H8–H10`, Soyunma Odası Aynası — `main_act2` köprü genişletilecek):** Zirve form + ufak bir tahrikte kahramanın **Gölge Yanı** patlar ve haklıyken köprü yakar. `[İÇ SES]` #2: *"İstediğin her sayı yükseldi: maaş, şöhret, reyting. Peki neden geçen sezondan daha öfkeli ve daha açsın?"*
8. **Büyük Sınav — "TEK BİR SAÇMA GÜN" (`P2 H12–H14`, Deplasman + Soyunma Odası — `main_act2_01` mevcut, hafta eşiği hizalanacak):** Her şeyi doğru yaptığın haftanın 82. dakikasında kontrol dışı, absürt bir tesadüf (bozuk zemin + kör hakem) → basının tek cümlelik linçi (`#BalonPatladi`) → sponsor baskısıyla 1 maç kadro dışı. Oyuncu tepkisi: **A (Öfke/Savaş)**, **B (Mükemmeliyetçi Çöküş)**, **C (Absürdist Stoacılık)** + **`[İÇ SES]` #3**.
9. **Gerçek Yüzlerin Açılması (`P2 H13–H15`, Ev — `main_act2_01` & `arc_baba_01` Akt 7 mevcut):** Düştüğün gece telefonun susar; kapını yalnızca gerçekten bağını koruduğun kişi çalar (Barista iki kupa sade kahveyle, Baba 8 saatlik otobüsten sıcak ekmek ve tulum peyniriyle — ya da kimse gelmez: *"geniş metrekareli yalnızlık"*).

### PERDE 3 — ZİRVE: "KENDİ POSTULATINI KURMAK" *(Final Sezonu — Faz 5'te `main_act3` olarak yazılacak)*
10. **Dönüş Yolu — "Dev Vitrin Teklifi" (`P3 H4–H10`):** Küllerinden doğarken önüne çarkın en büyük tuzağı konur: dev marka / Avrupa kontratı ve *"geçmişi, bağları ve kuralları unut; kusursuz ürün ol"* şartı. Paralelde Baba (`arc_baba_01` Akt 8 tribün kapanışı), Barista/Partner ve takım/sarmal hikâyelerinin final düğümleri çözülür.
11. **Diriliş — Kader Finali & `[İÇ SES]` #4 (`P3 H16–H18`):** Sezonun büyük final maçı. Soyunma odasında son **`[İÇ SES]` #4**: *"Bugün kazansan da kaybetsen de çark dönecek. Sahaya bir ürün olarak mı çıkıyorsun, kendi oyununun sahibi olarak mı?"* Maçı kazansan da kaybetsen de hikâye bozulmaz; sahadaki duruşun ve maç sonu masadaki nihai kararın sonu mühürler.
12. **İksirle Dönüş — Birikimli Ahlaki Hafıza & 3 Bedelli Felsefi Son (+ Sonsuz Sandbox Devamı):**
    - Oyun boyunca biriken bayraklar (Baba tavizi/barışı, Barista vitrini/sığınağı, Tek Bir Saçma Gün tepkisi, `[İÇ SES]` duruşları, 3 eşik sarmalı sonuçları) gizli 3 ekseni (**Otonomi / Çark / Barış**) besler. Final masasında yalnızca bu birikime göre hak ettiğin son (veya birbirine yakın iki eksen arasında son bir mühür kararı) açılır:
      - **Son 1 — Öklid-Dışı Oyun (Otonom):** Çarkın sahte açlığını reddettin; en zengin/en popüler değilsin ama zihnin, kramponların ve oyunun bütünüyle sana ait.
      - **Son 2 — Çarkın Efendisi (Makyavelist Zirve):** Her stat, kupa, marka ve para sende; ama geniş lüks evinde ayna karşısında kiminle kutlayacağını arıyorsun.
      - **Son 3 — İksirle Dönüş (Absürdist Barış):** Hayatın rastgeleliğini asilce kabullenip köklerinle kendi sınırların içinde barıştın; futbol artık efendin değil zanaatın.
    - **Epilog Sonrası:** Kariyer kapanmaz; oyuncu dilerse **Sonsuz Sandbox** modunda `35–38` yaş emekliliğine kadar devam eder ve `career_legacy.json` mirasını kaydeder.

---

## 3. Kadro Mimarisi: 2 Sabit Duygusal Çapa + Dinamik İkili-Özellik Kadrosu

Her yeni oyunda **Baba** ve **Barista** sabit duygusal çapalar olarak kalır; diğer tüm kadro üyeleri (`Kaptan`, `Takım Arkadaşları`, `Başkan`, `Menajer`, `Gazeteci`, diğer romantik adaylar) `personalities.json` üzerinden kontrollü rastgele özellik ikilileriyle çekilir (`docs/ROADMAP_2027_2028.md` Faz 2).

### A. Sabit Duygusal Çapalar (Her Kariyerde Değişmez)

#### 1. BABA (`father_main`) — "Sekiz Numaralı Forma" (`arc_baba_01.json` · 8 Perde · Mevcut)
- **Çekirdek Yara (Klişesiz):** Baba masum bir sakatlık kurbanı değil. 25 yıl önce büyük kulübe yükselmek için Başkan/Menajer çevresinin tezgâhında en yakın arkadaşının harcanmasına susup 8 numaralı formayı aldı; ardından aynaya bakamaz hale gelip futbolu bıraktı. **Üslup:** Az konuşan, kuru-stoacı; bağırmaz, çayını karıştırıp tek cümleyle can damarına basar.
- **Kasaba Rutini:** Gündüz/öğleden sonra Köşe Kahve'de (`corner_cafe`), akşamları Sahil/Kordon bankında (`waterfront`).
- **8 Perde Özeti:** `1.` Soğuk Masa (Köşe Kahve) → `2.` Boş Koltuk (Sahil Bankı) → `3.` Başkan'ın Aynı Tezgâhı (Kulüp Evi) → `4.` Boş Dolap / Ağır İdman → `5.` Eski Arkadaşla Yüzleşme → `6.` Tasma ya da Ayna İtirafı → `7.` 8 Saatlik Otobüs & Sıcak Ekmek (veya Sessiz Kapı) → `8.` Final Tribünü (4 Dallı Kapanış: Tam Barış / Otonom Gurur / Yaralı Kurtuluş / Kırık Ayna).

#### 2. ROMANTİK PARTNER — BARİSTA (`barista_main`) — "İki Dünya Arasında" (`arc_barista_01.json` · 4+ Perde · Mevcut)
- **Çekirdek Profil:** 4 yıl büyük şehir reklam ajansında vitrin ve reyting panoları tasarladıktan sonra nefes alamayıp kıyıya kaçmış; kasabada futbol skorunun konuşulmadığı tek masanın sahibi.
- **Akış:** `1.` Sessiz Masa (`gol_cafe`) → `2.` İskele Yürüyüşü (`waterfront`) → `3.` Magazin Fotoğrafı Sızıntısı (Koru / Vitrin Yap / Kop) → `4.` Ev Sığınağı ya da Çatlak → `5.` Perde 2 "Tek Bir Saçma Gün" ziyareti & Perde 3 final kapanışı.

### B. Dinamik Kadro, Akıl Hocası Rolü ve İkili-Özellik Yan Hikâyeleri
- **Akıl Hocası (Kaptan) Rolü:** Perde 1–3'teki Kaptan sahneleri sabit tek bir şahsa değil, **oyuncunun o anki kulübünün Kaptanına** dinamik olarak bağlanır; böylece transfer olduğunda veya yeni kariyer açtığında dünya canlı ve tutarlı kalır.
- **Diğer Romantik Adaylar (`romance_reporter`, `romance_musician`):** `CareerLifeSystems` üzerinden arkadaş aracılığıyla tanışma, kıskançlık/ihmal ve transfer mesafesi mekanikleriyle yaşar; oyuncunun duygusal seçim havuzunu genişletir.
- **İkili-Özellik Yan Hikâye Motoru (`required_tags_all`):**
  - Mevcutlar: `sq_aldatan_es_01` (`teammate`: `introverted` + `nightlife`), `sq_baskanin_yegeni_01` (`chairman`: `aggressive` + `money`).
  - Faz 2 hedef havuzu (`6–8` görev, bkz. `docs/ROADMAP_2027_2028.md`): `arrogant+cars`, `cheerful+money`, `aggressive+family`, `calm+machiavellian`, `introverted+tactics`, `cheerful+nightlife`.
  - Ayrıca serbest mahalle/takım yan hikâyeleri: `sq_ufak_kacamak_01` (*Teneke Kupa / Halısaha*), `sq_kayip_cuzdan_01`.

---

## 4. Üç Sistemik Eşik Sarmalı (Systemic Story Spirals)

Oyuncunun `"After Hours"` (`18:00–02:00`) tercihleri belirli eşikleri aştığında ana hikâyenin ahlaki hafızasına da yazılan 3 sarmal tetiklenir (`docs/CORE_LOOP_VE_YOL_HARITASI.md`):

1. **Kumar ve Borç Sarmalı (`sq_spiral_loan_shark`):** 21 masası kayıpları → tefeci borcu → vade kaçınca Pazar maçında penaltı/şike dayatması (`ls_ended_fixed` vs `ls_ended_defied`).
2. **Gece Hayatı ve Skandal Sarmalı (`sq_spiral_nightlife`):** Haftada 2+ geç saat/kulüp çıkışı → idmana geç kalma & form çöküşü → magazin manşeti, özür ya da kadro dışı isyanı.
3. **Disiplin ve Liderlik Sarmalı (`sq_spiral_clean_captain`):** Temiz haftalar + yüksek Hoca Güveni → Kaptanlık pazubandı → tam da lekelenmemiş itibarın yüzünden karanlık odakların seni satın alma sınavı (`cc_ended_pure_captain` vs `cc_ended_corrupt_captain`).

---

## 5. Bot Kişilik & Kısa Diyalog Motoru (`data/json/bot_barks.json` & `DialogueReactionEngine`)

Sokak sivilleri (`TownCivilian`) ve iç mekân müdavimleri `temperament (5) × interest (5) × philosophy (5)` profiline bağlanır; tüm anlık tepkiler `0 ms` çalışan `DialogueReactionEngine` (`6` arketip × `7` bağlam ekseni) ile üretilir (yerel LLM yoktur):
- `by_temperament`: `arrogant`, `cheerful`, `calm`, `aggressive`, `introverted`
- `by_interest`: `nightlife`, `tactics`, `money`, `family`, `cars`
- `by_context`: `after_win`, `after_loss`, `high_fame`, `low_fame`, `hangover`, `night`, `rain`, `match_day`
