# After Hours FC — Core Loop, Sistem Tasarım Belgesi ve Yol Haritası

**Proje Konsepti:** Futbol Kariyeri Omurgalı Yarı-Sandbox (*New Star Soccer × Stardew Valley* Hibriti)  
**Belge Amacı:** Haftalık oyun döngüsünü, zaman sistemini, 5 temel kaynağı, akşam irade mekaniklerini ("After Hours"), eşik bazlı hikâye sarmallarını, geliştirme iyileştirmelerini ve 4 ana içerik rotasını tek referans olarak netleştirmek.

---

## 1. Oyun Kimliği ve Temel Tasarım Sütunları

### 1.1. Tür Hiyerarşisi ("Altın Filtre")
Oyun iki eşit ağırlıklı türün yan yana konması değil, **tek bir ana omurga ve onu besleyen bir katman** olarak tasarlanır:
- **Ana Omurga:** Futbol kariyer simülasyonu (lig temposu, form, kadro rekabeti, sözleşmeler, transfer ve yükseliş).
- **Besleyici Katman:** Yarı-sandbox kasaba ve gece yaşamı (ekonomi, günlük zaman yönetimi, sosyal ilişkiler, eğlence mekânları, karanlık/derin hikâye hatları).

> **Tasarım Filtresi:** Saha dışındaki her mekanik (yan iş, yemek, 21 masası, gece kulübü, ayna iç sesi, NPC hikâyesi) dönüp dolaşıp oyuncunun **sahadaki formunu, ekonomisini, psikolojisini (stres) veya itibarını** etkilemelidir. Futbolla bağı kopuk, kendi başına yaşayan ikinci bir ekonomi/yaşam simülasyonu kurulmaz.

### 1.2. Çekirdek Deneyim Hedefi
- Oyuncuya **"kısıtlı zaman, enerji ve para içinde kariyerini mi, cebini mi, psikolojisini mi yoksa ilişkilerini mi kurtaracağını"** tarttırmak.
- Hem **disiplinli kariyer** hem **riskli/yoldan çıkan kariyer** tarzlarını aktif oynanışla ödüllendirmek; hiçbir oyun tarzını sadece "günü geç / uyu" döngüsüne düşürmemek.

---

## 2. Zaman Sistemi ve Haftalık Takvim

### 2.1. Haftalık Dağılım (7 Günlük Lig Döngüsü)
- **Pazartesi — Maç Ertesi Yankı & Rejenerasyon Günü (Serbest 1):** Haftalık maaş yatar, sabit kira/yaşam gideri kesilir, gazete manşetleri ve esnaf/taraftar tepkileri güncellenir, kadro rolü (`BENCH / STARTER / CAPTAIN`) belli olur.
- **Salı & Perşembe — Kulüp Antrenmanı (2 Gün):** Kulüp takviminde sabittir ve akşamüstüne (~`17:30–18:00`) kadar blok zaman tüketir.
- **Çarşamba, Cuma, Cumartesi — Serbest Günler (3 Gün; Pazartesi ile toplam 4 Serbest Gün):** Yan iş, hazırlık, derin NPC hikâyeleri ve kasaba etkileşimleri için ayrılan yarı-sandbox alanı.
- **Pazar — Maç Günü (1 Gün):** Haftanın gerilim zirvesi ve tüm haftalık kararların faturasının kesildiği gün.

### 2.2. Hibrit Saat Mekaniği (Stardew Akışı + Blok Tüketimi)
- **Sürekli Akan Saat:** Haritada gezerken zaman gerçek zamanlı akar (`08:00 – 02:00`). Dükkan açılış/kapanış saatleri ve NPC günlük rutinleri bu saate bağlıdır.
- **Blok Zaman Tüketimi:** Antrenmanlar akşama dek sürer; derin bir hikâyeye veya yan işe girmek günün büyük bloğunu ileri sarar. Bu yapı serbest günlerin "boş vakit doldurma" tuzağına düşmesini engeller ve her seçime **fırsat maliyeti** kazandırır.

### 2.3. Zaman Sistemi Koruma Kuralları (Kritik UX Kısıtları)
1. **Diyalog ve Arayüzde Saat Dondurma:** NPC diyalogları, ara sahneler, PC arayüzü ve mini-oyunlarda dünya saati mutlaka durur *(mevcut kodda aktif)*.
2. **Harita Ölçeği ve Yürüme Cezası:** Bölgeler arası yürüme süresi oyuncuyu cezalandırmaz; harita kompakt tutulur.
3. **"Yanlışlıkla Gün Yakma" Koruması:** Günü blok halinde tüketecek bir hikâyeye, yan işe veya idmana girmeden önce oyuncuya net süre bilgisi/onay gösterilir *(ör. `[+4 Saat — Çıkış: 18:00]`)*.
4. **Akşam Ekonomisi ("After Hours": `18:00 – 02:00`):** Antrenmanlar akşama dek sürdüğü için kasaba `18:00`'de kapanmaz. Gece mekânları, kahvehane, bistro ve ev içi rutinler özellikle akşam bloğunu canlı tutacak şekilde çalışır.
5. **Gece Saati ve Futbolcu Disiplini:** `00:00` sonrasına kalmak ve `02:00` bayılması sadece enerji kaybı üretmez; ertesi sabah uyuyakalma, antrenmana geç kalma, Hoca Güveni kaybı ve Maç Formu düşüşünü kademeli olarak tetikler.

---

## 3. Beş Temel Kaynak ve Çapraz Gerilim Ağı

Dengeyi korunabilir tutmak için sistem **5 ana kaynak** (artı borç ve haftalık form keskinliği) üzerine kurulur. Her aksiyon en az bir kaynağı artırırken başka bir kaynaktan bedel alır (**bedelsiz dominant strateji yasaktır**).

| Kaynak | Ölçek | Temel İşlevi | Artıran Eylemler | Düşüren Eylemler / Bedeller |
|---|---|---|---|---|
| **Para (Nakit & Borç)** | Sayısal (TL + Borç) | Alt ligde kira, beslenme ve ekipman; üst ligde lüks gider, yatırım ve gece hayatı | Maaş, maç primi, yan işler, işletme ortaklığı, 21 masası kazancı | Haftalık kira/yaşam gideri, kaliteli beslenme, kulüp harcaması, kumar kayıpları |
| **Enerji & Maç Formu** | Enerji `0–100` + Form Oku (`↓↓..↑↑`) | Enerji günlük eylem yakıtıdır; Maç Formu haftalık antrenman/beslenme ile biriken saha çarpanıdır | Düzenli antrenman, evde kaliteli beslenme, erken uyku, duş | Ağır yan işler, antrenmanı ekmek, geç saatte bayılma, akşamdan kalma |
| **Stres / Baskı** | `0 – 100` | **Karşı ağırlık dişlisi.** Yüksek stres maçta beceri penceresini daraltır; disiplinli oyuncuyu bile cazibeye iter | Derbi/kritik maç baskısı, borç, art arda sadece çalışma/disiplin, medya baskısı | Gece kulübü (`-25..-35`), 21 masası (riskli), derin ilişki sahneleri, ev rutini (`-5..-10`) |
| **Hoca Güveni** | `0 – 100` | Kadro rolü (`BENCH / STARTER / CAPTAIN`), maç süresi ve sözleşme gücü | Antrenman katılımı, maç kaseti izleme, maç puanı, taktik disiplini | Antrenmanı ekmek, uyuyakalıp geç kalmak, gece hayatı skandalları |
| **İtibar & İlişkiler** | `0 – 100` (Global + NPC bazlı) | Saha içi pas uyumu (`pitch_trust`), kasaba fırsatları, sponsorluklar ve hikâye dalları | Hikâyelere gün ayırmak, kritik goller/asistler, temiz kamuoyu imajı | Borç takmak, basına sızan krizler, takım arkadaşlarını ve yakınları ihmal etmek |

### Kritik Denge Mekaniği: Stres Basıncı
Eğer evde yemek yapıp kaset izlemek her koşulda en kârlı ve risksiz hamle olursa, oyuncu kumar ve gece kulübü mekaniklerine hiç uğramaz. **Stres** bu yüzden sistemin kalbidir:
- Disiplinli rutinler Form ve Hoca Güvenini yükseltir ama Stresi çok yavaş düşürür (hatta üst üste ağır idman + derbi haftasında Stres birikir).
- Kritik bir maç öncesi biriken yüksek Stres sahada doğrudan baskı yaratır; bu durum en disiplinli oyuncuyu bile *"sadece bu akşamlık kafayı dağıtayım"* diyerek kulübe veya hızlı nakit için 21 masasına çeker.

---

## 4. Haftalık Core Loop Akışı (4 Faz)

### Faz 1: Hafta İçi Gündüz (2 Antrenman + 4 Serbest Gün)
- **Antrenman Günleri (Kilitli Zorunluluk Değil, Bedelli Beklenti):**
  - Oyuncu fiziksel olarak antrenmana kilitlenmez; antrenman saatinde açılan özel bir yan fırsata (gizli sponsor çekimi, acil aile/hikâye olayı, scout görüşmesi) gidebilir.
  - **Bedeli:** Hoca Güveni düşüşü, Maç Formu kaybı ve Pazar günü kulübeye (`BENCH`) çekilme riski.
- **Serbest Günler (Fırsat Maliyeti Motoru):**
  1. **Ekonomi / Yan İş:** Nakit üretir, Enerji tüketir, Stres artırır (`+4 Saat` blok).
  2. **Derin Karakter Hikâyesi:** Günün büyük bloğunu yer; İtibar/İlişki, saha içi pas uyumu veya kalıcı dünya fırsatları açar.
  3. **Toparlanma / Hazırlık:** Ekstra frikik çalışması, krampon/ekipman bakımı veya sakin sosyal gezinti.

### Faz 2: Akşam Terazisi — "After Hours" (`18:00 – 02:00`)
Antrenman veya gündüz uğraşı bittiğinde elde kalan `18:00 – 02:00` aralığı oyunun asıl **irade ve karakter terazisidir**:

#### A. Disiplin Hattı (Temiz Kariyerin Aktif Oynanışı)
- **Evde Kaliteli Beslenme Hazırlığı:** Nakit ve kısa zaman harcar → ertesi gün/maç için **Form & Enerji Toparlanma bonusu** verir.
- **PC'de Maç Kaseti / Rakip Analizi:** Enerji tüketmeden zaman harcar → **Hoca Güveni** ve Pazar maçında taktik görüş/radar bonusu sağlar.
- **Erken Uyku (`23:00` Öncesi):** Ertesi günkü antrenman verimini ve sabah enerjisini maksimize eder.
- *Zayıf Yönü:* Stresi çok az düşürür (`-5 / -8`); hızlı nakit üretmez.

#### B. Cazibe Hattı (Hızlı Rahatlama ve Yüksek Risk)
- **Köşe Kahve 21 Masası:** Hızlı nakit kazanma ve anlık heyecan/stres tahliyesi sunar; ancak nakit erimesi ve **Borç Sarmalı** riskini taşır.
- **Neon Gece Kulübü:** Yüksek Stresi tek gecede hızla eritir (`-25 / -35`) ve özel VIP hikâye kapıları açar; ancak yüksek nakit tüketir, geç saat/akşamdan kalma ve magazin skandalı riski üretir.

#### C. Gece Kapanış Mührü: Banyo Aynası & `[İÇ SES]`
- Yatmadan önce banyoda diş fırçalarken o günkü Stres, Borç, Form ve ahlaki seçimlerin muhasebesi aynada oyuncunun yüzüne vurur; kırılma gecelerinde sunulan içsel duruş seçimleri ertesi günün psikolojisini şekillendirir.

### Faz 3: Maç Günü (Haftanın Zirvesi)
- **Kadro Rolü Etkisi:**
  - `BENCH` (`Hoca Güveni < 45`): Maça yedek başlar, 65. dakikada oyuna girip kısıtlı pozisyonda kendini kanıtlamaya çalışır.
  - `STARTER` (`45 – 79`): İlk 11 başlar, tam maç oynar.
  - `CAPTAIN` (`80+`): İlk 11 + devre arası soyunma odası konuşmasında takıma moral/odak seçimi yapar + duran topları kullanır.
- **Saha Dışının Sahaya Sızması:** Aktif borç veya karanlık hikâye eşiğindeysen maç sıradan bir karşılaşma olmaktan çıkar; saha içi manipülasyon baskıları (*"şut çekme pas ver"*, *"penaltıyı kaçır"*, *"15. dakikada sakatlık tiyatrosu"*) doğrudan oynanışa sızar.

### Faz 4: Pazartesi Yankı Günü ve Kariyer Evrimi
- **Yankı Günü:** Gazete manşeti, sosyal medya akışı, kasaba esnafının tepkileri, maç primi ve haftalık maaş – kira/yaşam gideri mahsubu Pazartesi sabahı işlenir.
- **Ekonominin Kariyer Evresine Göre Evrimi:**
  - *Alt Lig (`town`):* Kulüp maaşı kira ve kaliteli beslenmeye ucu ucuna yeter; serbest günlerde yan iş veya riskli 21 masası caziptir.
  - *Üst Lig (`city`):* Yüksek maaş yan işi geride bırakır; fakat yüksek şehir yaşam gideri (`weekly_living_cost`), lüks harcamalar, işletme ortaklıkları, menajer komisyonları ve yüksek bahisli VIP masalar nakit/stres baskısını üst ligde de diri tutar.

---

## 5. Eşik Değerlerine Bağlı Hikâye Sarmalları (Systemic Story Spirals)

1. **Kumar ve Borç Sarmalı:** 21 masası kayıp serisi → nakit sıfırlanınca "yardımsever" bir tefeciden vadeli borç kapısı → vade kaçınca Pazar maçında saha içi şike/manipülasyon dayatması.
2. **Gece Hayatı ve Skandal Sarmalı:** Haftada 2+ kez geç saat/kulüp çıkışı → sabah idmana geç kalma ve Form düşüşü → kasaba & soyunma odası dedikodusu → magazin manşeti, sponsor iptali ve kadro dışı krizi.
3. **Disiplin ve Liderlik Sarmalı:** İstikrarlı temiz haftalar + yüksek Hoca Güveni → özel mentor idmanları → Kaptanlık pazubandı ve temiz sponsorluklar → **Temiz Profilin Sınavı:** tam da lekelenmemiş itibarın yüzünden karanlık odakların seni satın almaya veya komployla kirletmeye çalışması.

---

## 6. Tasarım Geliştirmeleri & Mevcut Kod Köprüsü (7 Kritik İyileştirme)

1. **Stres'te "Gizli RNG Kaybettirme" Yerine "Görünür Beceri Penceresi Daralması":**
   - Yüksek stres oyuncunun iyi vurduğu şutu rastgele auta atmamalı; [nss_strike_widget.gd](../scripts/match/nss_strike_widget.gd) içinde **güç barını hızlandırmalı, yeşil Mükemmel aralığını (`sweet_width`) daraltmalı, nişangâha hafif nabız titremesi vermeli ve baskı halkasını hızlandırmalı**. Soğukkanlı oyuncu bilek gücüyle bu baskıyı yenebilmeli!
   - *Tatlı Maç Heyecanı:* `20–45` arası Stres hafif pozitif odak verirken `65+` panik bölgesine geçer.
2. **Günlük Enerji (`current_stamina`) ile Haftalık Maç Formu (`match_sharpness`) Ayrımı:**
   - İkisi tek bar olursa oyuncu kulüp gecesinin cezasını sabah 2 kahve içerek silebilir. Günlük Enerji gün içi eylem yakıtı olarak kalmalı; **Maç Formu (`0–100`)** ise yalnızca idman, maç kaseti, düzenli beslenme ve maç puanıyla değişen haftalık keskinlik olmalı.
3. **"Antrenmanı Ekmek" İçin Gerçek Çakışan Fırsatlar:**
   - Oyuncunun Salı/Perşembe antrenmanını ekmesi için **yalnızca idman saatinde (`10:00–17:00`) açılan** nadir yüksek ödüllü/acil olaylar (gizli sponsor çekimi, scout yemeği, acil aile/partner krizi) olmalı + *"Hastayım"* bahanesi söyleyip sokakta yakalanma riski eklenmeli!
4. **Yan İşlerde Mini-Oyun Angaryasından Kaçınma:**
   - Alt lig yan işleri (liman, spor mağazası vardiyası, garsonluk) her seferinde uzayan mini-oyunlar yerine **hızlı saat bloğu (`+4 Saat`) + %25 ihtimalle 1 seçmeli mikro-karar olayı** (ör. seni çalışırken gören taraftar/gazeteci) olarak işlemeli.
5. **Kadro Rolünün (`BENCH / STARTER / CAPTAIN`) Mevcut FM Simülasyonuna Bağlanması:**
   - [match_director.gd](../scripts/match/match_director.gd) ve [fm_sim_overlay.gd](../scripts/match/fm_sim_overlay.gd) zaten dakika bazlı simülasyona sahip; `BENCH` rolünde maça 65. dakikada girmek sıfır ekstra sahneyle yüksek gerilim yaratır.
6. **Pazartesi Haftalık Mahsup Kartı:**
   - [game_state.gd](../scripts/core/game_state.gd) içinde Pazartesi sabahı `Maaş + Pasif Gelir - Haftalık Kira/Yaşam Gideri - Borç Taksiti` tek net özet satırıyla kesilmeli.
7. **Mevcut Kodla Birebir Eşleşme Tablosu:**
   - `GameState` içinde halihazırda var olanlar: Saat (`08:00–02:00`), `current_stamina`, `cash`, `weekly_wage`, `passive_weekly_income`, `manager_trust`, `fan_reputation`, `media_reputation`, `brushed_teeth_today`, 18 haftalık çift devreli lig.
   - Eklenecek yeni çekirdek alanlar: `stress: float = 25.0`, `match_sharpness: float = 70.0`, `debt: int = 0`, `debt_due_week: int = 0`, `weekly_living_cost: int = 300`, `squad_role: StringName = &"starter"`, `spiral_trackers: Dictionary`.

---

## 7. Kaydedilen 4 Ana Geliştirme Rotası (Sonraki Adımlar Havuzu)

Core Loop omurgasıyla paralel olarak ilerleyeceğimiz, onaylanmış 4 içerik ve cila yönü:

1. **Rota 1 — Yeni Büyük Hikâyeler / Arklar ("After Hours" Ruhu):**
   - Eşik sarmallarıyla da konuşan 3–4 perdelik yeni hikâyeler: *Magazin / Gece Kulübü Şantaj Krizi*, *Barista Romantik Arkı*, *Eski Takımına Karşı İntikam Derbisi* ve *Temiz Kaptanı Satın Alma Girişimi*.
2. **Rota 2 — Maç & Kariyer Oynanış Derinliği:**
   - Stres/Form/Kadro Rolü (`BENCH / STARTER / CAPTAIN`) saha içi entegrasyonu, maç sonu **Maçın Adamı & Detaylı İstatistik Kartı**, krampon/ekipmanların sahada hissedilir farkı ve **Sezon Sonu Ödül Gecesi** (el çizimi Altın Top, Yıldız ve Şampiyonluk kupalarının töreni!).
3. **Rota 3 — Yaşayan Kasaba & Akşam ("After Hours") Etkileşimleri:**
   - Evde **Kaliteli Beslenme** ve **PC Maç Kaseti Analizi** istasyonları, alt lig **Yan İş** noktaları, genişletilmiş sokak olayları, kulüp içi mini etkileşimler (taraftarla imza/selfie, menajer görüşmesi) ve yeni `[İÇ SES]` gece aynası monologları.
4. **Rota 4 — Demo / Yayın Cilası (`itch.io` & Windows Export):**
   - Uçtan uca 1 tam sezon denge testi (ekonomi + stres + idman eğrisi), ses/müzik miks cilası, kayıt/yükleme sağlamlık kontrolü ve tek tıkla oynanabilir **Windows / Web paketleme**.
