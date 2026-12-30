# SHIFT END: SECTOR 04 — ASHFALL 1.3.0 · Detaylı Oyun, Teknik ve Sürüm Raporu

**Rapor tarihi:** 25 Aralık 2026  
**İncelenen sürüm:** 1.3.0 "Ashfall" (`project.godot` sürümü `1.3.0`, Android `versionName=1.3.0`, `versionCode=10300`)  
**Motor:** Godot 4.7.2.stable.official.ed1daf0bf  
**İnceleme yöntemi:** Kaynak kodu incelemesi, 25 Aralık 2026'da son kaynak üzerinde yeniden koşulan otomatik testler (`build/final-*.log` ve kopyaları `evidence/ash/logs/`), 1280×720 Forward+ (Vulkan) ekran görüntüleri, `tools/release.ps1` paketlemesi, paketlenmiş Windows EXE ve Android APK duman testleri.  
**Test ortamı:** Windows 11, RTX 5060 Laptop GPU, 1280×720 render; çok oyunculu testler aynı makinede `127.0.0.1:7777/UDP`; Android duman testi Android SDK `Pixel_6` x86-64 emülatörü (`-gpu host`).

> **Değerlendirme sınırları:** Ses dosyaları insan kulağıyla dinlenmedi; ses puanı yalnızca 33 WAV envanteri, kod yolları ve ses tetikleyicileri üzerinden verildi. Uzun süreli insan oynanış testi, fiziksel Android cihaz testi, gerçek internet/NAT arkası çok oyunculu oturum ve gecikme/paket kaybı testi yapılmadı. Yaratık modelleri düşük poligonlu ve stilizedir; ekran görüntüsü yorumları özneldir. Otomatik görev testleri oyuncuları etkileşim noktalarına taşır ve bazı bölümlerde geçici koruma verir.

---

## 1. Yönetici Özeti

**1.3.0 "Ashfall"**, Codex'in kullanım sınırı nedeniyle yarıda bıraktığı işi tamamlayan ve önceki 1.2.0 "Dead Current" sürümünün üzerine net bir sanat yönü ve oynanış katmanı ekleyen bir sürümdür. Codex'in son çalışması olan "Arc Cutter alındıktan sonra 4. slotun dinleme işlevini koruması" davranışı kaynakta doğrulandı, testle sabitlendi ve dokunmatik arayüzde de görünür hale getirildi.

Sürümün ana eksenleri:

- **Dört slotlu, tek elli envanter:** `LAMP`, `WRENCH`, `RIVETER`, `PROBE → CUTTER`. Fener ışığı ve görünüm modeli yalnızca 1. slot eldeyken çalışır; silah yalnızca 3. veya 4. slot eldeyken ateş eder. Aynı anda iki eşya elde tutulamaz.
- **Yeni korku katmanı:** Üç güvertede 195 dolap, Yasçı (`Mourner`) kişisel takip/uyarı/gizlenme döngüsü ve dolaplarda %3,5 olasılıkla Locker Maw (`Pusu`) jumpscare'i.
- **Yeni araçlar:** Boru anahtarı hızlı kol çevirme ve yakın dövüş; algılayıcı/kesici ile dolap dinleme; Aft Armory'de Arc Cutter.
- **Sanat yönü:** Işıklar ciddi biçimde azaltıldı, renkler soluk/mat hale getirildi; eski teyp masaları, göstergeli dolaplar, paslı makineler, kablolar ve yerdeki döküntülerle "terk edilmiş, kirli, az çalışan sistemli" istasyon görünümü kuruldu.
- **Dokunmatik arayüz:** Dört slot düğmesi, `LISTEN / LOCKER` düğmesi, dolap başında otomatik ateş bastırma, dolap içi `LEAVE` ve CCTV/izleyici/duraklatma akışları güncellendi.

Taze test sonuçları: import temiz; harita 550 bölme, 195 erişilebilir dolap, 1245 navigasyon kontrolünde 0 hata; avcı doğrulaması 560 kararda 0 hata; `tests/ash.gd` 23 kontrol 0 hata (render modunda 36 PASS); dokunmatik 29 kontrol 0 hata; `tests/controls.gd` 11 PASS; solo vardiya 88 PASS; doğal açılış 6 PASS; dört oyunculu oturum 160 PASS ve 0 hata; paketleme exit 0 (EXE 268, APK 272 oyun girdisi); Windows EXE ve Android APK duman testleri başarılı.

**Ağırlıklı puan: 9.06 / 10** — ölçülebilir istek kapsamı, test kapsamı ve sürüm mühendisliği çok güçlü; görsel sanat yönü istekle tutarlı ancak düşük poligonlu yaratık sunumu, fiziksel cihaz/gerçek ağ testi eksikliği ve insan oynanışı doğrulaması puanı 9.5+ bandından uzak tutuyor.

> Not: Önceki `RAPOR.md` kaydındaki 7.2/10 puanı, 1.2.0 öncesi dönemde oyun içi aydınlatmanın neredeyse tamamen kaybolduğu ve CCTV'nin siyah kaldığı bir build için düzenlenmiş bağımsız denetimdi. Bu rapor 1.3.0'ın taze kaynak kodu ve taze çıktıları üzerinedir; eski raporun P0 bulguları bu sürüm için geçerli değildir.

---

## 2. Puan Kartı

| Kategori | Ağırlık | Puan | Kısa gerekçe |
| --- | ---: | ---: | --- |
| İstenen özellik kapsamı | %14 | **9.4** | 4 slot, tek el kuralı, 195 dolap, Yasçı, Pusu, dinlemenin CUTTER sonrası korunması, dokunmatik LISTEN, soluk/eski istasyon sanat yönü ve sürüm 1.3.0 markalaması tamamlandı. |
| Envanter, tek el kuralı ve kontroller | %12 | **9.3** | `tests/ash.gd` 23, `tests/touch.gd` 29, `tests/controls.gd` 11 kontrol; slot görünüm modelleri, fener/silah ayrımı ve CUTTER dinleme ipuçları testli. Gamepad ve tuş yeniden atama yok. |
| Korku mekanikleri ve yaratık AI | %12 | **9.0** | Avcılar 560 karar/0 hata; Yasçı uyarı 12–26 sn, 6 sn bekleme, 78–137 sn ara; Pusu %3,5 ve solo ölüm testli. Denge ve korku dozajı insan oynanışıyla doğrulanmadı; görsel sunum düşük poligonlu. |
| Görsel sunum ve atmosfer | %13 | **8.9** | Taze render görüntülerinde soluk, paslı, loş ve tozlu istasyon okunuyor; teyp masası, dolaplar, döküntüler ve yeni materyaller isteği karşılıyor. Düşük poligonlu yaratıklar, key art uyumsuzluğu, parlaklık/gamma ayarı olmaması ve bazı karelerin çok karanlık kalması puanı sınırlıyor. |
| Seviye tasarımı ve yön bulma | %9 | **9.0** | 550 bölme, üç güverte, V1→B1→G4 zinciri, 195 dolap (60/98/37), 1245 navigasyon kontrolü 0 hata; Yasçı hedefi yürünebilir mesafeyle seçiliyor. Eski bölge adı tekrarları ve harita yoğunluğu tam giderilmedi. |
| Tek oyunculu vardiya döngüsü | %10 | **9.0** | 88 PASS; `--opening` doğal dalgalar ve hasar açıkken 6 PASS; tahliye, yeniden deneme ve menü dönüşü çalışıyor. Sabit hedef yerleşimi ve tek harita tekrar oynanabilirliği sınırlıyor; 87,6 sn'lik otomasyon insan oturumu değil. |
| Çok oyunculu ve ağ altyapısı | %9 | **8.9** | 1 sunucu + 3 istemci: 160 PASS, 0 hata; dört görev, tahliye, yeniden gruplanma, yeniden deneme ve sunucu çıkışı doğrulandı. Test yalnızca aynı makinede `127.0.0.1` üzerinden; gerçek ağ/NAT/gecikme/paket kaybı denenmedi. |
| Android ve dokunmatik deneyim | %7 | **8.8** | İmzalı APK Pixel 6 emülatöründe kuruldu, menüden oyuna girildi, 4 slotlu HUD ve LISTEN davranışı testli (29 kontrol). Fiziksel cihazda performans, ısı ve dokunma gecikmesi sınanmadı. |
| Kararlılık, test ve sürüm mühendisliği | %7 | **9.4** | Tüm 12 test/derleme günlüğü exit 0, hata/FAIL yok; release 26,2 sn'de tamamlandı, 268/272 paket girdisi doğrulandı, imza ve SHA-256 kayıtlı, EXE/APK duman testleri yapıldı. |
| Dokümantasyon ve kanıt | %3 | **9.4** | README, OYNA, TESTLER, galeri, ham loglar, paket/duman özetleri ve SHA-256 tablosu bu sürüm için yenilendi; eski 1.2.0 kanıtları korundu. |
| Ses ve işitsel geri bildirim (dinlenmedi) | %4 | **8.2** | 16'dan 33 WAV'a çıkan envanter, 3B konumsal çalma, rastgele perde, tehlikeye bağlı kalp atışı ve yeni yaratık sesleri kodda mevcut; miks kalitesi ve korkutuculuk dinlenmedi, müzik/dinamik katman yok. |
| **Ağırlıklı toplam** | **%100** | **9.06 / 10** | **Güçlü, kanıtlanmış indie eşli korku sürümü; insan oynanışı, fiziksel Android ve gerçek ağ testleriyle 9.3+ bandına açık.** |

**Hesap:** (14×9.4 + 12×9.3 + 12×9.0 + 13×8.9 + 9×9.0 + 10×9.0 + 9×8.9 + 7×8.8 + 7×9.4 + 3×9.4 + 4×8.2) / 100 = **9.06**.

---

## 3. Codex'in Bıraktığı Yer ve Tamamlanan İşler

Codex'in son mesajı, Arc Cutter alındıktan sonra 4. slotun dinleme davranışını ve mobil slot düğmelerini sınayacağını söylüyordu. Kaynakta bu davranış şu şekilde çalışıyor:

- `scripts/operator.gd` içinde slot 4 tek bir enum değeridir: `Slot.CUTTER`. `has_cutter` false iken `slot_name()` bu slotu `PROBE`, `probing()` true döner; Arc Cutter alınınca `has_cutter` true olur ve slot `CUTTER` olarak görünür.
- `scripts/shift.gd` içinde `_act()` fonksiyonu, `hand == Slot.CUTTER` ve `event == "fire"` olduğunda hedef bir `refuge` dolabıysa dinleme yoluna girer: 0,62 sn bekleme uygular, `haunt.listen()` çağırır ve **mermi harcamaz**. Elde gerçek silah yokken (`weapon < 0`) ateş/echo zaten engellidir.
- `prompt()` dolap önünde 4. slot seçiliyken `LISTEN / CHECK LOCKER` gösterir; bu, hem PROBE hem CUTTER için geçerlidir.
- `ui/touch.gd` aynı durumu `LISTEN / LOCKER` (PROBE'da `LISTEN / PROBE`) düğmesiyle sunar; dolap başındayken `FLASH`, `ECHO`, `CRAFT` düğmelerini gizler ve otomatik ateşi bastırır.
- `scripts/haunt.gd` dinleme sonucunu `SILENT / LOCKER CLEAR` veya `BREATHING / USE ANOTHER LOCKER` olarak bildirir ve dolabın Pusu durumunu ilk dinlemede sabitler (`MAW_CHANCE := .035`).

Codex'in bıraktığı noktadan sonra bu turda tamamlanan başlıca işler:

1. 4 slotlu kemer ve tek el kuralının tüm istemci/sunucu senkronizasyonuyla tamamlanması; fener, anahtar, riveter ve kesici görünüm modellerinin yalnızca doğru slotta görünmesi.
2. Boru anahtarının hızlı kol çevirme (1,75 sn / 3,2 sn) ve yakın dövüş savurması; Aft Armory Arc Cutter ödülü; CUTTER sonrası dinleme ve keşfedilebilirlik düzeltmeleri.
3. 195 dolabın yerleştirilmesi; Yasçı işaretleme, uyarı, dolaba girme, 6 saniye bekleme, erken çıkışta ölüm, yeniden hedefleme ve ziyaret aralığı döngüsü.
4. Pusu (Locker Maw) %3,5 olasılığı, ilk açılışta tetiklenme, solo ölüm / ekipte devam etme ve dinlemeyle önceden tespit.
5. Soluk, mat, eski ve kirli istasyon sanat yönü; yeni istasyon parçaları (`tape_desk`, `refuge`, `litter_0..3`, `spanner`, `probe`, `mourner`, `cupboard_maw`) ve eskitilmiş yüzey/CCTV son işleme shader'ları.
6. On yüzlü jumpscare seti (8 avcı + Yasçı + Pusu) ve `FULL / REDUCED / OFF` yoğunluk ayarı.
7. Tüm testlerin tazelenmesi ve genişletilmesi (`tests/ash.gd` 23 kontrol, `tests/touch.gd` 29 kontrol, `evidence/ash/TESTLER.md`, yeni galeri ve loglar).
8. 1.3.0 sürüm numarası, pencere başlığı, export preset'leri, imzalı EXE/APK derlemesi, paket doğrulaması, duman testleri ve GitHub sürümü.

---

## 4. Mekanik Dökümü

| Sistem | Davranış | Doğrulama |
| --- | --- | --- |
| Slotlar | `1` LAMP, `2` WRENCH, `3` RIVETER (07 dolabı sonrası), `4` PROBE → CUTTER (Arc Cutter sonrası). `1–4` veya tekerlek ile seçim. | `ash.gd`, `touch.gd`, `controls.gd` |
| Tek el kuralı | Fener ışığı yalnızca `hand == LAMP` iken yanar; silah yalnızca `hand >= RIVETER`, `weapon >= 0` ve `HUNT` evresinde ateş eder; PROBE ateş edemez. Silah veya anahtar tutarken fener kapalıdır. | `wrench replaces flashlight`, `riveter in one hand`, `light stows weapon`, `lamp cannot fire weapon` |
| Fener ve flaş | `F` feneri açar/kapatır (gerekirse 1. slota döner). `LMB`/`G`/`Boşluk` ≥%2 şarjla 14 m içindeki Skitter'ları 2,8 sn sersemletir; 4 sn yenilenir. | `solo lamp toggle`, `flash` kontrolleri |
| Boru anahtarı | `E` basılı kol çevirme süresi 3,2 sn → 1,75 sn (≈1,8 kat). `LMB`/`G` savurma: 2,1 m, 1 hasar, 0,45 sersemletme, 15 dayanıklılık, 0,83 sn bekleme, 15 m ses. | `wrench swing`, `ash-shot` |
| PROBE / CUTTER dinleme | Dolap önünde `LISTEN / CHECK LOCKER`; 0,62 sn bekleme; mermi harcamaz; `SILENT / LOCKER CLEAR` veya `BREATHING / USE ANOTHER LOCKER`. CUTTER gerçek silah olarak da kullanılabilir. | `cutter replaces probe in slot four`, `cutter prompt offers locker check`, `cutter listens without spending ammo`, `probe reads safe locker`, `probe hears the maw before entry` |
| Dolaplar | 195 erişilebilir dolap (alt 60, orta 98, üst 37). `E` ile gir/çık; 0,48 sn gecikme. İçeride havalandırma kamerası, hareket/ateş kilidi; normal avcılar hedefi kaybeder. | `reachable locker interaction`, `shelter and vent camera`, `inside`, `hidden player cannot shoot`, `normal enemies lose target` |
| Yasçı (Mourner) | HUNT evresinde yürünebilir mesafeyle hedef seçer; uyarı 12–26 sn; süre bitmeden dolaba girilir, en az 6 sn daha kalınır; erken çıkış veya dışarıda kalma ölümcül. İlk ziyaret 24–45 sn, sonrakiler 78–137 sn; dolu dolap seçilmez; Pusu olduğu belirlenen dolap atlanır. | `Mourner found a path`, `warning`, `waiting dismisses visitor`, `exit restores player camera`, `second warning`, `missing the shelter is fatal` |
| Pusu (Locker Maw) | Dolap başına %3,5 olasılık, ilk dinleme/açılışta belirlenir. Girişte `LOCKER MAW` jumpscare'i; solo vardiyayı bitirir, ekipte diğerleri devam eder. | `locker maw jumpscare`, `locker attack ends solo shift` |
| Jumpscare | 10 yüz: 8 avcı + Yasçı + Pusu. `FULL`, `REDUCED`, `OFF`; `OFF` görsel/sesi kapatır, gerçek yaratık hasarı devam eder. | `scripts/startle.gd`, `opening` |
| Sanat yönü | Azaltılmış/titreyen lambalar, düşük doygunluk, eski makineler, teyp masası, döküntü ve kablo detayları; `aged_steel` + `horror_post` (CCTV pozlama telafisi). | `evidence/ash/*.png` |

### Silah parametreleri (kaynak sabitleri)

`RIVET GUN`: 32 m, 1 mermi, 1 hasar, 0,42 sn bekleme, 44 m ses. `ARC CUTTER`: 24 m, 2 mermi, 3 hasar, 0,68 sn bekleme, 54 m ses, 0,65 sersemletme. `ECHO`: 38 m, 1 Echo mermisi, 5 hasar, 0,58 sn bekleme, 55 m ses, 0,72 sersemletme. Cephane üst sınırı 36; kutu +12.

---

## 5. Görsel ve Sanat Yönü İncelemesi

Taze render görüntüleri `evidence/ash/` altındadır: `bridge.png`, `cargo.png`, `engine.png`, `pumps.png`, `weapon.png`, `wrench.png`, `locker.png`, `probe.png`, `cutter.png`, `inside.png`, `maw.png`, `mourner.png`, `warning.png`, `menu.png`, `mobile.png`, `mobile-cutter.png`, `smoke-exe.png`, `smoke-android.png`.

**Güçlü yönler**

- **Tutarlı "Ashfall" paleti:** Önceki sürümün daha renkli/endüstriyel görünümü yerine soluk gri-kahve, düşük doygunluklu, mat yüzeyler ve sarı-turuncu sıcak vurgular öne çıkıyor. Işık kaynakları azaltılmış; tavan lambaları loş, titrek ve yerel.
- **Eski makine dili:** Köprüde teyp masası, kargoda göstergeli dolaplar, motor salonunda büyük paslı gövdeler, pompa galerisinde borular ve döküntüler görünür durumda. "Az çalışan sistemli, terk edilmiş istasyon" hedefi görüntülerde okunuyor.
- **HUD ve tipografi:** 1280×720'de slot çubuğu (`1 LAMP / 2 WRENCH / 3 — / 4 PROBE` ve silahlıyken `RIVETER / CUTTER`), görev kutusu, etkileşim istemi ve kan/şarj göstergeleri net. CUTTER dolap önünde `LISTEN / CHECK LOCKER` istemi belirgin.
- **Korku anları:** Yasçı uyarı ekranında `HIDE IN A LOCKER / 13.3 s` ve soluk ziyaretçi silueti; dolap içi havalandırma kamerasında `KEEP STILL / DO NOT LEAVE`; Locker Maw yakın planında diş halkası; Yasçı yakın planında maskeli yüz.
- **Mobil HUD:** Dokunmatik ekran görüntülerinde alt slot düğmeleri ve `LISTEN` düğmesi okunur; CUTTER sonrası dördüncü düğme `CUTTER` oluyor.

**Sınırlı yönler**

- **Düşük poligonlu stilize yaratıklar:** Yasçı maskesi ve Pusu diş halkası iyi bir siluet oluşturuyor ancak detay ve doku çözünürlüğü düşük; yarı-gerçekçi key art ile oyun içi modeller arasındaki dil farkı sürüyor.
- **Karanlık okunabilirlik:** Işıkların azaltılması istekle uyumlu olsa da bazı sahneler (özellikle uzak köşeler ve `cargo`/`engine` arka planları) yalnızca yüksek parlaklıklı ekranlarda rahat seçiliyor. Parlaklık/gamma ayarı, FOV ve renk körlüğü seçenekleri yok.
- **Tekrar eden yüzeyler:** Prosedürel modeller ve sınırlı doku çeşitliliği yakın planda tekdüze görünebiliyor; uzun oturumlarda çevresel çeşitlilik sınırlı.
- **Dil:** Arayüz İngilizce; Türkçe oyuncular için rehber `OYNA.txt` kapsamlı olsa da oyun içi metinlerde Türkçe seçeneği yok.

---

## 6. Teknik İnceleme

- **Dil ve boyut:** Godot 4.7.2, GDScript. `scripts/` + `ui/` altında 17 oyun GDScript'i, `tests/` altında 7 test betiği, `tools/` altında 2 araç betiği; 60 GLB model (önceki 50 + `tools/relics.py` ile 10 yeni model), 33 WAV ses, 8 `.gdshader`.
- **Çok oyunculu:** `ENetMultiplayerPeer`, UDP 7777, en fazla 4 oyuncu, `MultiplayerSpawner`, `server_relay = false`, sunucu yetkili mantık. İstemci girdisi sıra numarasıyla gönderiliyor; sunucu eski paketleri eliyor. Avcı pozları ~25 Hz yayınlanıyor. Vardiya sırasında yeni oyuncu alınmıyor; sunucu çıkınca herkes menüye dönüyor.
- **Slot senkronizasyonu:** `Operator.snapshot` listesine `hand`, `shelter`, `marked`, `warning`, `doomed`, `swing`, `has_cutter` gibi yeni alanlar eklendi; istemciler kendi girdilerini sunucuya gönderiyor, sunucu `Operator.equip()` içinde sahiplik ve tek el kuralını doğruluyor.
- **Harita ve navigasyon:** `scenes/bunker.tscn` / `scripts/bunker.gd` / `scripts/deck_layout.gd` 550 bölme üretiyor: orta 250, alt 162, üst 138. 195 dolap (60/98/37) ve yeni istasyon parçaları yerleştirilmiş. Üç navigasyon dosyası ortak geometriden pişirilmiş; `environment_check.gd` 1245 kontrol, 0 hata, poligonlar 1824 / 646 / 582.
- **Yasçı / Pusu:** `scripts/haunt.gd` sunucu tarafında `checked`, `listened`, `delay`, `marked`, `warning` durumlarını tutar; işaretleme `NavigationServer3D.map_get_path` ile yürünebilir mesafeyi kullanır. Dolap içi kamera `present()` içinde havalandırma noktasından bakar; `Game.me` kamera sahipliği değiştirilir. Ölüm `doomed` sayacı ve `_fatal` RPC'siyle jumpscare'e bağlanır.
- **Jumpscare:** `scripts/startle.gd` 10 yüz için model, ses ve yakın plan çekim açıları içerir; her oyuncu kendi sırasını ve yoğunluk ayarını kullanır. `OFF` seçiliyken görsel/ses tetiklenmez; Pusu/Yasçı ölümü oyun mantığında yine gerçekleşir.
- **Atmosfer ve render:** `scripts/atmosphere.gd` 9 havuzlu bölge, 6 `FogVolume` (Forward+), 0,10 sn örnekleme; performans modunda hacimsel sis kapanır. `shaders/horror_post.gdshader` CCTV için pozlama telafisi, film greni, hafif kromatik ayrışma ve yaralanma vinyeti uygular. `shaders/aged_steel.gdshader` yüzeyleri eskitir.
- **Dokunmatik:** `ui/touch.gd` dört slot düğmesi, `LISTEN / LOCKER`, `SWING`, `FLASH`, `FIRE`, `ECHO`, `CRAFT +4`, `CELL`, `CROUCH`, `USE`, dolap içi `LEAVE`, CCTV `PREV/NEXT/CLOSE FEED`, izleyici `NEXT SURVIVOR` ve duraklatma akışlarını yönetir. CUTTER ile dolap başında otomatik ateş `_cooldown` ve `_at_locker()` ile bastırılır; `FLASH/ECHO/CRAFT` düğmeleri gizlenir.
- **Paketleme:** `export_presets.cfg`: Windows `build/Ashfall/ShiftEnd-1.3.0-Windows-x64.exe`, Android `build/Ashfall/ShiftEnd-1.3.0-Android.apk`, `version/name="1.3.0"`, `version/code=10300`, `targetSdk=36`, `minSdk=24`, launcher `com.aicommands79.shiftend04/com.godot.game.GodotAppLauncher`. Paket dışlama listesi test/tool/evidence/build/SonZil ve gizli anahtar dosyalarını kapsıyor.

---

## 7. Test ve Doğrulama Sonuçları

Tüm testler 25 Aralık 2026'da, son kaynak değişikliklerinden sonra koşuldu. Ham kayıtlar `evidence/ash/logs/` altındadır; ayrıntılı tablo `evidence/ash/TESTLER.md` içindedir.

| Sınama | Sonuç | Ölçüm |
| --- | --- | --- |
| İçe aktarma (`--import`) | Geçti | Exit 0; ERROR/WARNING/SCRIPT satırı yok. |
| Harita ve ortam (`environment_check.gd`) | Geçti | 550 bölme (250/162/138), 195 dolap (60/98/37), 1245 navigasyon kontrolü 0 hata; poligon 1824/646/582. |
| Avcı doğrulaması (`verify_hunters.gd`) | Geçti | 560 karar, 2 yakalama, 2 uyarı, 0 hata. |
| Ashfall testi (`tests/ash.gd`) | Geçti | 23 PASS, 0 FAIL; tek el kuralı, kesici dinleme, Yasçı, Pusu ve solo ölüm kontrolleri. |
| Ashfall render kaydı (`tests/ash.gd --shots`) | Geçti | 36 PASS; 13 sahne görüntüsü. |
| Dokunmatik test (`tests/touch.gd --touch`) | Geçti | 29 kontrol çağrısı, `failures=0`; slot düğmeleri, görünüm modelleri, LISTEN. |
| Dokunmatik render kaydı (`--shots --touch`) | Geçti | `failures=0`; `mobile.png`, `mobile-cutter.png`. |
| Sis/atmosfer (`tests/mist.gd`) | Geçti | 0 hata; 8 bölge farklı dinlenme süresi ve çizim sırası `[3,7,0,1,4,5,6,2]`. |
| Kontroller (`tests/controls.gd`) | Geçti | 11 PASS, 0 hata. |
| Solo vardiya (`-- --qa --solo`) | Geçti | 88 PASS, `SOLO CHECKS COMPLETED failures=0`; 87,6 sn. |
| Doğal açılış (`-- --qa --solo --opening`) | Geçti | 6 PASS; 18, 27, 28 istasyonlarına yürüdü, Rivet Gun bulundu; `Opening scares: { 0: 1 }`. |
| Dört oyuncu (`check.ps1 -Count 4 -Regroup`) | Geçti | 160 PASS; HOST + 3 CLIENT `failures=0`; dört görev, tahliye, yeniden gruplanma, yeniden deneme. |
| Paketleme (`tools/release.ps1`) | Geçti | Exit 0, 26,2 sn; EXE 268, APK 272 oyun girdisi doğrulandı. |
| Windows EXE duman testi | Geçti | Pencere başlığı `SHIFT END: SECTOR 04 — ASHFALL`; menü ve `-- --solo` köprü başlangıcı görüntülendi (`smoke-exe.png`, `smoke-exe-shift.png`). |
| Android APK duman testi | Geçti | `adb install -r` başarılı; `versionName=1.3.0`, `versionCode=10300`; menü → SOLO SHIFT → yükleme → 4 slotlu HUD (`smoke-android.png`, `smoke-android-shift.png`); logcat'te FATAL/AndroidRuntime yok. |
| APK imzası | Geçti | `apksigner verify --print-certs`: v2/v3 imzalı; `CN=Shift End`; sertifika SHA-256 `30d778f89fd4a12d326c6e890e5817a0ddb578a50e70513594442e2774b7b582`. |

**Testlerin kapsamadığı alanlar:** fiziksel Android cihaz performansı, gerçek internet/NAT arkası çok oyunculu oturum, yapay gecikme/paket kaybı, insan kulağıyla ses miksajı, uzun insan oynanışı, farklı GPU/CPU kombinasyonlarında kare hızı.

---

## 8. Sürüm, Paketleme ve Dağıtım

| Dosya | Boyut | SHA-256 |
| --- | ---: | --- |
| `build/Ashfall/ShiftEnd-1.3.0-Windows-x64.exe` | 122.063.568 bayt | `3F8D61200E37BA6A262642C4D87DA513DBEF9A0095A311EA19C4BEDFB8AF8845` |
| `build/Ashfall/ShiftEnd-1.3.0-Android.apk` | 91.010.523 bayt | `47ABAF197DE513D52CBFCD8CD1AFA33F59D53BFF5B2AC7EAB9B32CCCB6F5BB68` |

- GitHub sürümü: <https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.3.0> (herkese açık depo).
- Android imza anahtarı kullanıcı profilindeki `.android\ShiftEnd04-release` klasöründedir; depoya veya paketlere dahil edilmez. APK yanında üretilen `.idsig` (v4 imza) isteğe bağlıdır; yükleme için APK yeterlidir.
- Windows'ta EXE tek başına çalışır; Android'de APK'yı yüklemek için bilinmeyen kaynaklardan yüklemeye izin vermek gerekir. Oyun yatay açılır.
- Önceki 1.2.0 "Dead Current" sürümü `v1.2.0` etiketiyle, eski kanıtlar `evidence/current/` altında korunmaktadır; bu sürümün kanıtları `evidence/ash/` altındadır.

---

## 9. Dürüst Sınırlamalar ve Riskler

1. **Otomasyon insan oynanışının yerini tutmaz.** Görev testleri oyuncuları ışınlar ve bazı bölümlerde koruma verir; `--opening` testi gerçek yürüme ve hasar açıkken ilk hedefleri doğrular ama 87,6 saniyelik solo koşu gerçek bir oturumun temposu, sıkıcılığı veya adaletini ölçmez. Uzun insan oynanışı ve denge ayarı hâlâ gereklidir.
2. **Yaratık görselleri düşük poligonlu ve stilize.** Yasçı ve Pusu siluetleri okunur ve ürkütücüdür; ancak yakın plan detayı, animasyon zenginliği ve key art ile görsel bütünlük sınırlıdır.
3. **Karanlık sahne okunabilirliği ekrana bağlı.** Işıkların azaltılması bilinçli bir sanat kararıdır; parlaklık/gamma ayarı olmadığından düşük parlaklıklı ekranlarda bazı koridorlar zor seçilebilir.
4. **Ses miksajı dinlenmedi.** 33 WAV envanteri, 3B konumsal çalma ve olay tetikleyicileri kodda doğrulandı; miks dengesi, kırpılma, stereo uyumu ve uzun oturumda tekdüzelik değerlendirilmedi.
5. **Android yalnızca emülatörde sınandı.** Pixel 6 x86-64 emülatöründe kurulum, açılış, menü, oyun ve 4 slotlu HUD doğrulandı; fiziksel ARM cihazda FPS, ısı, pil tüketimi ve dokunma gecikmesi ölçülmedi.
6. **Çok oyunculu yalnızca yerel makinede sınandı.** Dört süreçli oturum ve `-Regroup` testi güçlü bir mühendislik kanıtıdır; fakat gerçek internet, NAT geçişi, yüksek gecikme ve paket kaybı altında oynanabilirlik sınanmadı.
7. **İçerik tekrarı.** Tek harita, sabit hedef noktaları ve sabit zorluk; tekrar oynanabilirlik rastgele avcı/Yasçı/Pusu olaylarına ve eşli oyun doğaçlamasına bağlı. Zorluk seçeneği, günlük tohum veya ilerleme sistemi yok.
8. **Erişilebilirlik ve ayar eksikleri.** Gamepad, tuş yeniden atama, FOV, parlaklık/gamma, renk körlüğü ve arayüz dili seçeneği bulunmuyor; arayüz İngilizce.

---

## 10. Sonuç ve Öneriler

1.3.0 "Ashfall", istenen özellik setini eksiksiz uygulamış, Codex'in yarım bıraktığı dinleme/slot davranışını hem masaüstünde hem dokunmatikte çalışır hale getirmiş ve tüm bunları taze otomatik testler, paket doğrulaması ve iki platformda duman testiyle kanıtlamış durumda. **Ağırlıklı 9.06/10** puan, ölçülebilir mühendislik ve içerik kapsamına dayanıyor; görsel sanat yönü istekle uyumlu, ancak insan oynanışı, fiziksel Android ve gerçek ağ testleri yapılmadan daha yüksek bir puan iddia etmek doğru olmaz.

**Sonraki öncelikler:**

1. Fiziksel bir Android cihazda performans, ısı ve dokunma gecikmesi ölçümü; ardından dokunmatik yerleşim ince ayarı.
2. Gerçek ağ üzerinden (veya en az yapay gecikme/kayıp enjekte edilmiş ENet testiyle) 2–4 kişilik oturum doğrulaması.
3. İnsan oyuncularla en az birkaç tam vardiya oynanışı; Yasçı/Pusu sıklığı, karanlık seviyesi ve tempo ince ayarı.
4. Ses miksajı ve katmanlı ambiyans geçişi; parlaklık/gamma, FOV, gamepad ve tuş yeniden atama seçenekleri.
5. Yaratık animasyonları ve yakın plan detaylarının zenginleştirilmesi; isteğe bağlı zorluk/tohum çeşitliliği.

---

## Ek: Kanıt Dosyaları ve Komutlar

**Kanıtlar**

- [Ashfall galerisi](evidence/ash/index.html) · [Test raporu](evidence/ash/TESTLER.md) · [Türkçe kılavuz](OYNA.txt) · [README](README.md)
- Loglar: [import](evidence/ash/logs/import.log), [env](evidence/ash/logs/env.log), [hunters](evidence/ash/logs/hunters.log), [ash](evidence/ash/logs/ash.log), [ash-shot](evidence/ash/logs/ash-shot.log), [touch](evidence/ash/logs/touch.log), [touch-shot](evidence/ash/logs/touch-shot.log), [mist](evidence/ash/logs/mist.log), [controls](evidence/ash/logs/controls.log), [solo](evidence/ash/logs/solo.log), [opening](evidence/ash/logs/opening.log), [four](evidence/ash/logs/four.log), [package](evidence/ash/logs/package.log), [smoke](evidence/ash/logs/smoke.txt)
- Görseller: `evidence/ash/menu.png`, `bridge.png`, `cargo.png`, `engine.png`, `pumps.png`, `weapon.png`, `wrench.png`, `locker.png`, `probe.png`, `cutter.png`, `inside.png`, `maw.png`, `mourner.png`, `warning.png`, `mobile.png`, `mobile-cutter.png`, `smoke-exe.png`, `smoke-exe-shift.png`, `smoke-android.png`, `smoke-android-shift.png`
- Paketler: [Windows EXE](build/Ashfall/ShiftEnd-1.3.0-Windows-x64.exe) · [Android APK](build/Ashfall/ShiftEnd-1.3.0-Android.apk)

**Yeniden üretme komutları (Godot 4.7.2 konsol çalıştırıcısı ile)**

```powershell
godot --headless --path . --import
godot --headless --path . --quit-after 300 --script res://tools/environment_check.gd
godot --headless --path . --quit-after 400 --script res://scripts/ai/verify_hunters.gd
godot --headless --path . --quit-after 1300 --script res://tests/ash.gd
godot --headless --path . --quit-after 600 --script res://tests/touch.gd -- --touch
godot --headless --path . --max-fps 60 --quit-after 9400 --script res://tests/mist.gd
godot --headless --path . --max-fps 60 --quit-after 9400 --script res://tests/controls.gd
godot --headless --path . --max-fps 60 --quit-after 9400 -- --qa --solo
godot --headless --path . --max-fps 60 --quit-after 9400 -- --qa --solo --opening
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check.ps1 -Count 4 -Godot godot -Regroup
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\release.ps1
```
