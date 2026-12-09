# After Hours FC — İlerlemeli Playtest Kontrol Listesi

> **Amaç:** Oyunu geliştirici gözüyle değil, ilk kez açan bir oyuncu gözüyle test edip sürtünmeleri, görsel pürüzleri ve denge hatalarını yakalamak.
>
> **Bağlı Yol Haritası:** [ROADMAP_2027_2028.md](ROADMAP_2027_2028.md) · **Hata Panosu:** [V1_BOARD.md](V1_BOARD.md) · **Proje Kuralları:** [AGENTS.md](../AGENTS.md)

---

## Playtest Kuralları (Başlamadan Önce Oku)

1. **Editörden değil, derlenmiş `.exe` üzerinden test et:** `build/windows/AfterHoursFC.exe` (gerçek oyuncunun göreceği deneyim).
2. **Temiz başla:** Mümkünse eski kaydı yedekleyip sıfırdan yeni kariyer aç (`%APPDATA%\Godot\app_userdata\After Hours FC\`).
3. **Oynarken düzeltmeye kalkma!** Gördüğün her şeyi sadece en alttaki **Bulgu Günlüğü**ne 1 satır yaz ve oynamaya devam et (akışı bozma).
4. **Her bulguya tek bir sahip etiketi koy:**
   - `[GÖRSEL]` → Sahne/prop/UI yerleşimi, ölçek, piksel dokunuşu *(Godot Editör'de senin işin — AGENTS.md Madde 6)*.
   - `[KOD/BUG]` → Hata, crash, takılma, yanlış tetikleyici, maç/ekonomi mantığı *(Agent + `V1_BOARD.md`)*.
   - `[METİN/TEMPO]` → Uzun/sıkıcı diyalog, yapay cümle, belirsiz yönlendirme *(Yazarlık / JSON düzenlemesi)*.

---

## Seviye 1 — İlk 10 Dakika: "Yabancı Gözü" *(Açılış & İlk İzlenim)*
*Kendi kendine şu soruyu sor: "Bu oyunu hiç bilmeyen biri 3. dakikada kapatır mı, yoksa merak eder mi?"*

- [ ] **1.1 Ana Menü & Ayarlar:** Menü açılışı, logo, buton tepkileri, ses/müzik seviyesi ve tam ekran / pencere geçişi pürüzsüz mü?
- [ ] **1.2 Karakter & Ülke Oluşturma:** İsim yazma, görünüm/mevki/ülke seçimi anlaşılır mı? Herhangi bir metin kutusundan taşıyor mu?
- [ ] **1.3 İlk 60 Saniye (Evde Uyanış):** Oyuncu uyanır uyanmaz **ne yapması gerektiğini** ekstra rehber okumadan anlayabiliyor mu?
- [ ] **1.4 Temel Kontroller & HUD:** `WASD/Oklar`, `Shift` koşu, `[E]` etkileşim, `[P]` telefon, `[G]` görev günlüğü, `[M]` harita doğal hissettiriyor mu? Üst HUD'da hiçbir yazı kesilmiyor mu?
- [ ] **1.5 Kasaba 5 Bölgesi Göz Taraması:** Mahalle, Meydan, Kulüp Kampüsü, Sahil/Kordon ve Kuzey Bulvarı'nda dolaş — tabelalar, binalar, NPC çarpışmaları, bulut/ışık atmosferi göz tırmalıyor mu?
- [ ] **1.6 Temel İç Mekanlar Göz Taraması:** `1+0 Ev`, `Köşe Kahve`, `Göl Kafe`, `Kulüp Evi`, `İdman Sahası` içine girip çık — kapı geçişleri, prop ölçekleri, mobilya çarpışmaları ve NPC yerleşimleri düzgün mü?

---

## Seviye 2 — Hafta 1–2: "Çekirdek Döngü & Maç Hissi"
*Oyunun her hafta dönecek ana motorunun gerçekten eğlenceli olup olmadığını test et.*

- [ ] **2.1 Kartlı Antrenman (`training_deck_scene`):** İdman günü otobüs durağından tesislere git — kart metinleri rahat okunuyor mu, seçimlerin risk-ödül dengesi hissediliyor mu, süre ideal mi?
- [ ] **2.2 Serbest Gün & Yan İş:** Kahveci Abi / yan iş akışı anlaşılır mı? Harcanan saat ve enerji karşılığında alınan para adil mi, yoksa angarya mı hissettiriyor?
- [ ] **2.3 Akşam Ekonomisi ("After Hours": `18:00–02:00`):** Akşam saatlerinde kasaba canlı mı? 21 masası veya Gece Kulübü cazip ve riskli hissettiriyor mu?
- [ ] **2.4 Gece Rutini & `[İÇ SES]`:** Banyo aynasında diş fırçalama akıcı mı? Gece aynası monologu açıldığında okuma hızı, tonu ve ekran yerleşimi vurucu mu?
- [ ] **2.5 Uyku & Pazartesi Yankı Günü:** Yatakta uyuyunca gün geçişi, haftalık maaş/kira/fatura mahsubu ve PC'deki haber/sosyal medya akışı net anlaşılıyor mu?
- [ ] **2.6 Soyunma Odası & FM Maç Akışı:** Maç öncesi konuşma + FM hız (`1x/2x/4x`), efor (`Eko/Nor/Yuk`), dakika/skor akışı ve devre arası geçişi hatasız mı?
- [ ] **2.7 2D Maç Kontrolü & Tatmin:** Canlı pozisyonlarda `Oklar + X/W/D/A/Q/C/E` ve duran top/şut barı sezgisel mi? Gol atınca / asist yapınca gerçek bir tatmin hissi ("juice") geliyor mu?
- [ ] **2.8 Kayıt / Yükleme Sağlamlığı:** Uyuduktan sonra oyunu tamamen kapat → `.exe`'yi yeniden aç → **Devam Et** de. Gün, saat, para, statlar, görevler ve ilişkiler eksiksiz geri geldi mi?

---

## Seviye 3 — Hafta 3–5: "Ekonomi, Hikaye & Tekrar Oynanabilirlik"
*Oyunun 1 saatten uzun sürede hâlâ merak uyandırıp uyandırmadığını ve imza motorunun gücünü test et.*

- [ ] **3.1 Ana Hikaye & Baba Arkı Temposu:** `main_act1_01` ve `arc_baba_01` tetiklenmeleri doğal mı? Diyaloglarda *"çok uzadı, geçeyim"* dediğin yerler var mı?
- [ ] **3.2 Kaynak Gerilimi (Para / Enerji / Stres / Hoca Güveni / İtibar):**
  - Para çok mu kolay birikiyor yoksa kira ödenemez halde mi?
  - Stres gerçekten kararlarını (gece kulübüne / 21 masasına gitmeyi) etkiliyor mu?
  - Hoca Güveni düşüp yükselince kadro rolü (`BENCH / STARTER / CAPTAIN`) hissiyatı değişiyor mu?
- [ ] **3.3 `0 ms` Tepki Motoru (`DialogueReactionEngine`):** Galibiyet, mağlubiyet, yan işte görülme ve akşamdan kalma sonrasında farklı NPC'lerle konuş — tepkiler kişiliklerine uygun ve doğal mı, yoksa tekrara mı düşüyor?
- [ ] **3.4 Sokak Olayları & Mini Sinematikler:** Sokakta `[?]` olayları ve mini sinematikler (figüran, emote, kaçış) düzgün oynuyor mu, takılma/çakışma oluyor mu?
- [ ] **3.5 İkili Özellik × İsim Motoru Testi *(Faz 2 tamamlandığında işaretle)*:**
  - 2 farklı yeni kariyer aç.
  - Takım arkadaşları/başkan gerçekten farklı isim + farklı özellik çiftleriyle geldi mi?
  - Oyuncu NPC'lerin 2 karakteristik özelliğini arayüzde fark edebiliyor mu?
  - 2. kariyerde **farklı bir ikili-özellik yan hikayesi** tetiklendi mi?

---

## Seviye 4 — Dış Playtest & Steam Next Fest Kapısı *(Haziran – Eylül 2027)*
*Steam Next Fest öncesi son güvenlik duvarı — buradaki her kutu yeşil olmadan demo teslim edilmez.*

- [ ] **4.1 Sessiz İzleme Playtesti (TR — 3–5 kişi):** Oyunu hiç bilmeyen kişileri oturt, **tek kelime yardım etmeden** izle. İlk 60 sn anlama, takıldıkları tuşlar ve diyalog atlama noktalarını not al.
- [ ] **4.2 Sessiz İzleme Playtesti (EN — 3–5 kişi):** İngilizce oynayan oyuncular şakaları, futbol terimlerini ve hikaye tonunu doğal buldu mu?
- [ ] **4.3 TR / EN Çift Dil UI Taşma Testi (`320x180`):** İngilizce dilinde tüm ana sahneler, modallar, kartlı antrenman ve 2D/FM maç HUD'u sıfır kesilme / taşma ile geçiyor.
- [ ] **4.4 Gamepad (Xbox/PS Kolu) Tam Tur Testi:** Fare/klavyeye hiç dokunmadan ana menü → kasaba → diyalog → kartlı antrenman → 2D maç → uyku döngüsü sorunsuz tamamlandı.
- [ ] **4.5 Demo Akış & Kapanış Testi:** 30–60 dakikalık demo sınırı tatmin edici bir kırılma anında bitiyor mu? Kapanış ekranında *"Tekrar oyna, yeni kadro ve yeni yan hikâyelerle karşılaş + Steam İstek Listesine Ekle"* çağrısı net mi?
- [ ] **4.6 Gerçek Steam İndirme & Çalıştırma Testi:** Demo SteamPipe üzerinden beta dalına yüklendi, Steam istemcisinden temiz kurulum yapılıp sıfır hata ile açıldı.

---

## Canlı Bulgu Günlüğü

*Oynarken gördüğün her pürüzü buraya tek satır ekle; oturum bitince `[KOD/BUG]` olanları `V1_BOARD.md`'ye aktar.*

| Tarih | Seviye / Sahne | Etiket (`GÖRSEL` / `KOD` / `METİN`) | Bulgu (Kısa & Net) | Öncelik (`Yüksek/Orta/Düşük`) | Durum |
| :--- | :--- | :--- | :--- | :--- | :---: |
| *(ör. 08.12)* | *(Seviye 1 / Ev)* | *`[GÖRSEL]`* | *(ör. Kapı önündeki paspas karakterin üstünde görünüyor)* | *Orta* | `[ ]` |
| | | | | | `[ ]` |
| | | | | | `[ ]` |
| | | | | | `[ ]` |
| | | | | | `[ ]` |
