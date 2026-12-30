# Shift End: Sector 04 — Ashfall 1.3.0

Terk edilmiş, tozlu ve soluk bir uzay istasyonunda geçen eşli korku oyunu **Shift End**'in 1.3.0 sürümü. Bu sürüm, dört slotlu tek elli envanteri, dolap saklanmasını, Yasçı'yı, Pusu'yu (Locker Maw) ve yenilenen "Ashfall" sanat yönünü getiriyor.

## İndirilebilir dosyalar

| Dosya | Platform | Boyut | SHA-256 |
| --- | --- | ---: | --- |
| `ShiftEnd-1.3.0-Windows-x64.exe` | Windows x64 (tek dosya) | 122.063.568 bayt | `3F8D61200E37BA6A262642C4D87DA513DBEF9A0095A311EA19C4BEDFB8AF8845` |
| `ShiftEnd-1.3.0-Android.apk` | Android (ARM64, ARMv7, x86-64) | 91.010.523 bayt | `47ABAF197DE513D52CBFCD8CD1AFA33F59D53BFF5B2AC7EAB9B32CCCB6F5BB68` |

- Windows: EXE'yi indirip çalıştır.
- Android: APK'yi kur; oyun yatay açılır ve dokunmatik kontroller otomatik etkinleşir.
- APK imzası `apksigner` ile doğrulandı: v2/v3, `CN=Shift End`, sertifika SHA-256 `30d778f89fd4a12d326c6e890e5817a0ddb578a50e70513594442e2774b7b582`.

## 1.3.0 "Ashfall" yenilikleri

- **Dört slot, tek elde tek eşya:** `1` LAMP, `2` WRENCH, `3` RIVETER (07 kurtarma dolabından sonra), `4` PROBE → CUTTER (Aft Armory'deki Arc Cutter'dan sonra). Fener ışığı yalnızca 1. slot eldeyken yanar; silah yalnızca 3. veya 4. slot eldeyken ateş eder.
- **Arc Cutter sonrası dinleme korunur:** 4. slot PROBE'dan CUTTER'a dönüştükten sonra dolap önünde `LISTEN / CHECK LOCKER` istemi çıkar. Sol tık / G mermi harcamadan dinler (0,62 sn bekleme); `SILENT / LOCKER CLEAR` ya da `BREATHING / USE ANOTHER LOCKER` sonucunu verir. Dokunmatikte `LISTEN / LOCKER` düğmesi aynı işi yapar ve otomatik ateşi bastırır.
- **Boru anahtarı:** Jeneratör kolunu yaklaşık 1,8 kat hızlı çevirir; sol tık / G ile 2,1 m yakın dövüş savurması yapar.
- **195 dolap:** Üç güvertedeki 60 / 98 / 37 dolaba `E` ile girilir; dolap içinde havalandırma kamerasına geçilir, hareket ve ateş kilitlenir, normal avcılar oyuncuyu kaybeder.
- **Yasçı (Mourner):** Oyuncuyu işaretler ve 12–26 saniyelik uyarı verir. Süre dolmadan güvenli bir dolaba girip en az 6 saniye daha beklemek gerekir (`KEEP STILL / DO NOT LEAVE` → `QUIET / CLEAR TO LEAVE`). Erken çıkmak veya dışarıda kalmak ölümcüldür.
- **Pusu (Locker Maw):** Her dolapta ilk dinleme/açılışta %3,5 olasılıkla belirlenir; giren oyuncuyu jumpscare ile öldürür. Solo vardiyayı bitirir, ekipte diğerleri devam eder. Girmeden önce 4. slotla dinlemek uyarı verir.
- **Ashfall sanat yönü:** Işıklar azaltıldı; renkler soluk ve mat, yüzeyler eski ve kirli. Teyp masaları, göstergeli dolaplar, paslı makineler, kablolar ve döküntüler eklendi. 60 GLB model, 33 WAV ses ve 8 shader.
- **Jumpscare seti:** 8 avcı + Yasçı + Pusu olmak üzere 10 yüz; `SETTINGS → JUMPSCARES` ile `FULL`, `REDUCED` veya `OFF`.
- **Dokunmatik HUD:** Dört slot düğmesi (`LAMP / WRENCH / — / PROBE` → `LAMP / WRENCH / RIVETER / CUTTER`), `LISTEN`, `SWING`, `FLASH`, `FIRE / ECHO / CRAFT`, dolap içi `LEAVE`, CCTV ve izleyici akışları.

## Test özeti (25 Aralık 2026)

- İçe aktarma: exit 0, hata/uyarı yok.
- Harita: 550 bölme, 195 erişilebilir dolap (60 / 98 / 37), 1245 navigasyon kontrolü, 0 hata.
- Avcı AI doğrulaması: 560 karar, 0 hata.
- `tests/ash.gd`: 23 PASS (render kaydıyla 36 PASS); tek el kuralı, CUTTER dinleme, Yasçı ve Pusu dahil.
- Dokunmatik: 29 kontrol, 0 hata.
- Kontroller: 11 PASS. Sis/atmosfer: 0 hata.
- Solo vardiya: 88 PASS. Doğal açılış: 6 PASS.
- Dört oyuncu (1 sunucu + 3 istemci): 160 PASS, 0 hata; dört görev, tahliye, yeniden gruplanma, yeniden deneme.
- Paketleme: exit 0; EXE 268, APK 272 oyun girdisi doğrulandı.
- Windows EXE ve Android APK (Pixel 6 emülatörü) duman testleri başarılı; APK imzası doğrulandı.

## Bilinen sınırlar

- Ses miksajı insan kulağıyla dinlenmedi; yalnızca envanter ve kod yolları doğrulandı.
- Android yalnızca Pixel 6 x86-64 emülatöründe sınandı; fiziksel cihaz performansı ölçülmedi.
- Çok oyunculu testler aynı makinede `127.0.0.1:7777/UDP` üzerinden yapıldı; gerçek internet/NAT koşulları sınanmadı.
- Yaratık modelleri düşük poligonlu ve stilize; uzun insan oynanışı ile denge testi yapılmadı.
- Arayüz İngilizce; Türkçe rehber `OYNA.txt` dosyasındadır.

## Bağlantılar

- Türkçe oynanış kılavuzu: `OYNA.txt`
- Test raporu: `evidence/ash/TESTLER.md`
- Oyun içi galeri: `evidence/ash/index.html`
- Detaylı değerlendirme: `RAPOR.md`
- Önceki sürüm: [v1.2.0 — Dead Current](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.2.0)
