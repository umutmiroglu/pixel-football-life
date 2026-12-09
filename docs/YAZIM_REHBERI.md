# Pixel Football Life — Yazarlık Rehberi (Bot Diyalogları, Sokak Olayları & Yan Hikâyeler)

Bu rehber, GDScript'e dokunmadan yalnızca JSON dosyalarını düzenleyerek:
1. Sokaktaki ve mekânlardaki tüm botlara kısa replikler yazmayı,
2. Yoldan geçerken veya kafede otururken tetiklenen sokak olayları / mikro hikâyeler eklemeyi,
3. Çok perdeli karakter arkları (ör. **Ark 1: Baba**) ve sınırsız yan hikâye üretmeyi anlatır.

---

## 1. Kişilik Motoru Etiket Sözlüğü

Oyundaki tüm sokak ve mekân botları 4 eksenli modüler kişilikle (`NPCProfile`) üretilir (`data/json/personalities.json`):

| Eksen | Geçerli Değerler (İngilizce ID) |
| :--- | :--- |
| **`temperament`** (Mizaç) | `arrogant`, `cheerful`, `calm`, `aggressive`, `introverted` |
| **`interest`** (İlgi) | `nightlife`, `tactics`, `money`, `family`, `cars` |
| **`philosophy`** (Felsefe) | `hedonist`, `perfectionist`, `loyal`, `machiavellian`, `stoic` |
| **`role`** (Bot Rolü) | `fan`, `local`, `student`, `elder`, `regular` |

> **Ana Kadro Rolleri:** `captain`, `teammate`, `coach`, `agent`, `chairman`, `shopkeeper`, `journalist`, `barista`, `secretary`, `realtor`.

### Metin İçinde Kullanılabilen Otomatik Değişkenler
- `{player}` veya `{player_name}` → Oyuncunun adı
- `{club}` veya `{club_name}` → Mevcut kulübün adı
- `{bot_name}` → Karşıdaki botun adı

> **Piksel Font Notu:** Küçük 5px sokak balonlarında karakter bozulması yaşamamak için `bot_barks.json` içinde ASCII-güvenli Türkçe (`c, g, i, o, s, u`) kullanmak en temiz sonucu verir. `StoryDialogueBox` diyalog kutusunda ise hem ASCII hem standart UTF-8 Türkçe çalışır.

---

## 2. Kısa Bot Diyalogları (`data/json/bot_barks.json`)

Oyuncu sokakta veya kafede bir botun yanından geçerken otomatik çıkan baş üstü balonlar ve `[E]` tuşuna basınca açılan kısa sohbetler tamamen `data/json/bot_barks.json` dosyasından okunur.

### Bölümler:
- `street_barks_by_temperament`: Yoldan geçerken çıkan kısa cümleler (ideal uzunluk: **45 karakter ve altı**).
- `street_barks_by_interest`: İlgi alanına göre baş üstü cümleler.
- `street_barks_by_context`: Canlı dünya durumuna göre tepkiler (`after_win`, `after_loss`, `high_fame`, `low_fame`, `hangover`, `night`, `rain`, `match_day`).
- `chat_openings_by_temperament`: `[E]` ile konuşunca ilk cümle.
- `chat_body_by_interest`: İkinci cümle.
- `chat_flavor_by_philosophy`: Üçüncü cümle (hayata bakış).
- `chat_context_lines`: Günün / maçın durumuna göre araya giren cümle.
- `bot_choices` & `choice_reactions`: Oyuncunun verebildiği yanıtlar ve botun kişiliğine göre tepkisi.

**Yeni cümle eklemek için:** İlgili dizinin içine virgül koyup yeni satır eklemeniz yeterlidir:
```json
"stoic": [
  "Kontrol edemedigin seye ofkelenmek sadece kendi enerjini yakar.",
  "Alkisa da yuhalamaya da ayni mesafede dur. Ikisi de gecer.",
  "Buraya kendi yeni cumleni yaz."
]
```

---

## 3. Yoldan Geçerken Çıkan Sokak Olayları (`data/json/street_events.json`)

Sokakta yürüyen veya mekânlarda oturan botların üzerinde **`[?]`** işareti çıkabilir. Yanından geçerken kendi `bark_hook` cümlesiyle seslenir; `[E]`'ye basınca seçimli bir mikro hikâye açılır.

### Geçerli `zones` (Konum) İsimleri
- **Dış Mekân Bölgeleri:** `residential`, `north_avenue`, `square`, `club_campus`, `waterfront`
- **İç Mekânlar:** `gol_cafe`, `corner_cafe`, `bistro_cafe`, `nightclub`, `press_center`
- **Her Yer:** `any`

### Geçerli `effects` Anahtarları
| Anahtar | Tür | Etki |
| :--- | :--- | :--- |
| `cash_delta` | sayı (`int`) | Para ekler / çıkarır (ör. `-50`, `250`) |
| `stamina_delta` | sayı (`float`) | Stamina ekler / çıkarır |
| `fan_reputation_delta` | sayı (`float`) | Taraftar itibarı |
| `media_reputation_delta` | sayı (`float`) | Medya itibarı |
| `locker_room_morale_delta` | sayı (`float`) | Soyunma odası morali |
| `flags_add` | dizi (`string[]`) | Kalıcı hikâye bayrağı yazar (ileriki görevler bunu kontrol edebilir!) |
| `pc_news` | nesne | `{ "headline": "...", "body": "..." }` → Evdeki PC Haberlere düşer |
| `pc_social` | nesne | `{ "author": "@Hesap", "tag": "#Etiket", "text": "..." }` → Sosyal medyaya düşer |
| `trigger_quest_id` | metin | **Kritik:** Bu seçenek seçilince doğrudan `data/json/quests/` içindeki o tam görevi başlatır! |

### Kopyala-Yapıştır Sokak Olayı Şablonu (Klasik veya Mini Sinematik!)

- Sadece metin/seçim istiyorsan `intro_lines` kullan.
- Haritada **canlı animasyon, figüran, emote (`!`, `!!`, `?`, `...`, `heart`, `angry`), sıçrama (`jump`) ve panik kaçış koşusu (`run`)** istiyorsan `mini_cutscene` ve seçenek başına `outro_sequence` ekle!
- `[dx, dy]` koordinatları olayın başladığı noktaya (`origin`) göre piksel farkıdır; yani olay hangi sokakta çıkarsa çıksın düzgün oynar.

| Mini Sinematik Komutu (`op`) | Örnek | Açıklama |
| :--- | :--- | :--- |
| `spawn` / `place` | `{ "op": "spawn", "actor": "boy", "at": [12, -10], "face": "left" }` | Figüran çağırır / yerleştirir |
| `walk` / `run` | `{ "op": "run", "actor": "boy", "to": [140, 20], "speed": 125 }` | Yürütür veya panikle koşturur |
| `jump` | `{ "op": "jump", "actor": "boy", "height": 7 }` | İrkilme sıçraması |
| `emote` | `{ "op": "emote", "actor": "boy", "kind": "!!", "dur": 0.9 }` | Baş üstü ifade (`!`, `!!`, `?`, `...`, `heart`, `angry`) |
| `face` | `{ "op": "face", "actor": "bot", "toward": "player" }` | Belirli aktöre veya yöne (`up/down/left/right`) döner |
| `say` | `{ "op": "say", "speaker": "boy", "mood": "saskin", "text": "..." }` | Portreli & sesli diyalog satırı |
| `sfx` / `wait` / `despawn` | `{ "op": "despawn", "actor": "boy" }` | Ses çalar, bekler veya figüranı sahneden siler |

```json
{
  "id": "se_benim_mini_sinematigim_01",
  "title": "Olay Basligi",
  "zones": ["square", "waterfront"],
  "required_tags_any": ["cheerful", "student"],
  "min_fame": 0,
  "max_fame": 100,
  "night_only": false,
  "once_per_save": true,
  "bark_hook": "Hey {player}, dur bir dakika!",
  "actors": {
    "pal": { "name": "Can", "is_female": false, "style": "casual", "top_color": "#4f7d58" }
  },
  "mini_cutscene": [
    { "op": "spawn", "actor": "pal", "at": [18, 0], "face": "left" },
    { "op": "jump", "actor": "bot", "height": 7 },
    { "op": "emote", "actor": "bot", "kind": "!!", "dur": 0.9, "wait": true },
    { "op": "say", "speaker": "bot", "mood": "saskin", "text": "Botun repligi..." }
  ],
  "choices": [
    {
      "label": "Birinci secenek (asla parantez ici stat spoiler'i yazma)",
      "mood": "mutlu",
      "outro_sequence": [
        { "op": "emote", "actor": "bot", "kind": "heart", "dur": 0.8, "wait": true },
        { "op": "run", "actor": "pal", "to": [110, 12], "speed": 115, "wait": true }
      ],
      "outcome_text": "Secimin sonucu...",
      "effects": {
        "fan_reputation_delta": 2,
        "flags_add": ["benim_olayim_secim_1"],
        "trigger_quest_id": ""
      }
    }
  ]
}
```

---

## 4. Çok Perdeli Karakter Arkları & Yan Hikâyeler (`data/json/quests/*.json`)

`QuestDirector`, `data/json/quests/` klasörüne attığınız **her `.json` dosyasını otomatik yükler**. Hiçbir yere kaydetmeniz veya kod değiştirmeniz gerekmez.

### Görev Nasıl Tetiklenir? (`triggers.location`)
- `"street_encounter"` → Yoldan geçerken bir sokak botunun üzerinde **`[!]`** olarak belirir!
- `"corner_cafe"` → Köşe Kahve'ye girildiğinde (Baba Arkı için aktif!)
- `"waterfront_baba"` → Sahil/Kordon'da Baba ile konuşulduğunda
- `"clubhouse"` → Kulüp Evi'ne girildiğinde
- `"cafe_interior"` → Göl Kafe'ye girildiğinde
- `"nightclub_interior"` → Gece Kulübü'ne girildiğinde
- `"cafe_back_alley"` → Kafe Arka Sokağı'nda `[E]`'ye basıldığında
- `"training_ground_exit"` → Antrenman Tesisleri'nde
- `"locker_room_pre_match"` → Maç öncesi Soyunma Odası'nda
- `"home_pc_messages"` → Evdeki PC'de Mesajlar açıldığında
- Veya herhangi bir `street_events.json` seçeneğinden `"trigger_quest_id": "gorev_id"` ile doğrudan zincirleme başlatılabilir!

### Görev İçi Hazır Karakter Değişkenleri (`cast`)
`{player_name}`, `{club_name}`, `{father_name}`, `{chairman_name}`, `{agent_name}`, `{coach_name}`, `{captain_name}`, `{bot_name}`, `{teammate_name}`

---

## 5. `[İÇ SES]` Gece Aynası Monologları (`data/json/inner_voice.json`)

- `reflections`: Yalnızca belirli kırılma bayrakları (`required_flags`), maç sonucu (`require_after_win`, `require_after_loss`), akşamdan kalma (`require_hangover`) veya gün/şöhret eşiği tuttuğunda **uyumadan hemen önce otomatik** çıkar (aynı gün veya soğuma içinde spam yapmaz).
- `mirror_ambient`: Oyuncu evindeki banyo aynasında **`[E] Aynaya Bak ([IC SES])`** yaptığında bekleyen büyük kırılma yoksa rastgele seçilen kısa, stoacı ayna cümleleridir.
- Yeni bir `[İÇ SES]` monologu eklemek için `reflections` dizisine yeni bir nesne eklemeniz yeterlidir (`priority` yüksek olan öncelikli oynar).

---

## 6. Altın Yazım Kuralları & Anlatı Anayasası

### Teknik Yazım Kuralları
1. **Seçeneklerde Stat Spoiler'ı Yok:** Diyalog butonlarına asla `"(+10 İtibar)"` veya `"(-100 TL)"` gibi parantez içi sayısal ipucu yazmayın. Oyuncu kararın bedelini sonuçta görmelidir.
2. **Geçerli `mood` Değerleri:** `mutlu`, `neseli`, `kizgin`, `uzgun`, `saskin`, `dusunuyor`, `sakin`, `utangac`, `yorgun`, `ciddi`, `soguk`, `kibirli` (portre yüz ifadesi buna göre değişir).
3. **JSON Sözdizimi Kontrolü:** Yeni bir JSON yazdıktan sonra terminalde sözdizimini ve ardından `tools/run_godot_tests.ps1` paketini koşun.

### İmza Anlatı & Komedi Kuralları (`/grill-me` ile Kilitlenen Yazarlık DNA'sı)
1. **Sıfır Göz Kırpma (Ölümüne Ciddi Absürtlük):** Hiçbir karakter komedi sahnesinde olduğunu bilmez. En uçuk saçmalığın ortasında bile kaparo, makbuz, mesai saati, muhtar/belediye prosedürü gibi ufak gündelik hesapları ölümüne ciddiye alırlar.
2. **Ana Karakter "Siniri Bozuk Aklıselim"dir:** Kahramanımız iyilik meleği değil; `"olum"`, `"lan"`, `"abi"`, `"kanka"` diye konuşan, üşengeç ama vicdanlı, saçmalığın tam mantık hatasına parmak basan 19 yaşında bir gençtir.
3. **Görsel Yanılgı + Utanç Kilidi (*Show, Don't Tell*):** Yanlış anlaşılmalar sadece sözden değil mekânın görüntüsünden doğar; karakterler kötü niyetli dolandırıcı oldukları için değil, yaşlarından/gururlarından utandıkları için gerçeği o an düzeltemezler.
4. **Katalizör Yan Karakter:** Kahramanı belaya veya iyiliğe azizlikten değil, patavatsız ama iyi niyetli bir yan karakterin herkesin önünde gaz vermesiyle sok; kahramanın hem "hayır" diyemeyişi hem de alkıştan gizlice hoşlanması doğal görünsün.
5. **Evrensel Küçük Kasaba Spesifikliği:** Yalnızca tek bir ülkede anlaşılan yerel folklor yerine, dünyanın her küçük kasabasında gülünecek somut, ezik ve spesifik detaylar kullan *(ör. plastik kuğulu üç katlı pasta, duman makinesi öksürten klavyeci, kanepenin altındaki küflü makarna)*.
6. **Kahramanı Yanılgıya Ortak Etmek:** Büyük ifşadan önce karşı tarafa itiraf fırsatı ver ama bizim karakter kendi "alçakgönüllü kahraman" pozunu bozmamak için onun lafını ağzına tıkasın; böylece finalde tek suçlu karşı taraf kalmaz.
7. **İkili Vuruş (Önce Kahkaha, Tam Öfke Zirvesinde İnsanî Tokat):** Okuru önce pişkin/normal yaşanan absürtlükle güldür; kahraman haklı öfkeyle patladığı saniyede alttaki gerçek yalnızlığı veya insanî yarayı gösterip sahneyi buz kestir.
8. **Alt Metinle Yüzleşme (*Subtext*):** Mesajı uzun nutuklarla veya her yan görevde `[İÇ SES]` açarak bağırma (`[İÇ SES]` yalnızca büyük ana kırılmalara saklanır); amcanın kameraya zoraki gülümsemesi veya masaya bırakılan buruşuk zarf zaten oyuncunun vicdanına yeter.
