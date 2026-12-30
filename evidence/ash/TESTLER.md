# Shift End 1.3.0 — Ashfall · Test Raporu

[GitHub sürümü](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.3.0) · [Oyun içi galeri](index.html) · [Türkçe kılavuz](../../OYNA.txt) · [Ham kayıtlar](logs/)

Tüm testler 25 Aralık 2026'da bu sürümün son kaynak kodu ve paketlenmiş çıktıları üzerinde yeniden koşuldu. Render alınan testler 1280×720, Forward+ (Vulkan), RTX 5060 Laptop GPU üzerinde; diğer testler `--headless` altında çalıştı. Dört oyuncu sınaması aynı makinede `127.0.0.1:7777/UDP` üzerinden yapıldı.

## Sonuçlar

| Sınama | Sonuç | Gözlem |
| --- | --- | --- |
| İçe aktarma | Geçti | `--import` çıkış kodu 0; `ERROR`, `WARNING` veya `SCRIPT` satırı yok. |
| Harita ve ortam | Geçti | Üç katta 550 bölme (250 orta, 162 alt, 138 üst), 195 erişilebilir dolap (60 / 98 / 37). Navigasyon 1245 kontrol, 0 hata. Poligonlar: orta 1824, alt 646, üst 582. |
| Avcı doğrulaması | Geçti | 560 karar, 2 yakalama, 2 uyarı, 0 hata. |
| Ashfall özellikleri (`tests/ash.gd`) | Geçti | 23 kontrol, 0 hata. Aşağıdaki listede. |
| Görüntü kayıtlı Ashfall testi (`tests/ash.gd --shots`) | Geçti | 23 kontrol + 13 ekran görüntüsü kaydı, 0 hata (36 PASS). |
| Dokunmatik kontrol (`tests/touch.gd --touch`) | Geçti | 29 kontrol çağrısı, 0 hata. Slot düğmeleri ve görünüm modelleri dahil. |
| Dokunmatik görüntü kaydı (`tests/touch.gd --shots --touch`) | Geçti | 0 hata; menü, spawn, duraklatma, kamera ve silahlı ekran görüntüleri `build/touch_*.png`. |
| Sis / atmosfer (`tests/mist.gd`) | Geçti | 0 hata; 8 bölge farklı dinlenme süreleri ve çizim sırası üretti. |
| Kontroller (`tests/controls.gd`) | Geçti | 11 PASS, 0 hata. |
| Tek oyunculu vardiya (`-- --qa --solo`) | Geçti | 88 PASS, `SOLO CHECKS COMPLETED failures=0`; 87,6 s. |
| Doğal açılış (`-- --qa --solo --opening`) | Geçti | 6 PASS, 0 hata; dalgalar ve hasar açıkken 18, 27 ve 28 numaralı istasyonlara canlı yürüdü, Rivet Gun bulundu. `Opening scares: { 0: 1 }`. |
| Dört oyuncu (`check.ps1 -Count 4 -Regroup`) | Geçti | 1 sunucu + 3 istemci; 160 PASS. HOST ve 3 CLIENT `failures=0`; dört görev, tahliye, yeniden gruplanma, yeniden deneme ve sunucu çıkışı. |
| Paketleme (`tools/release.ps1`) | Geçti | Exit 0. EXE'de 268, APK'da 272 oyun girdisi doğrulandı; ikisi de izin verilen dosya listesiyle eşleşti. |
| Windows EXE duman testi | Geçti | Pencere başlığı `SHIFT END: SECTOR 04 — ASHFALL`. `-- --solo` ile köprüde tek oyunculu vardiya başladı (`smoke-exe-shift.png`). |
| Android APK duman testi | Geçti | Pixel 6 x86-64 emülatörüne `adb install -r` ile kuruldu; `versionName=1.3.0`, `versionCode=10300`. Menüden SOLO SHIFT seçildi, yükleme ekranı ve 4 slotlu oyun içi HUD görüntülendi (`smoke-android.png`, `smoke-android-shift.png`). Logcat'te FATAL/AndroidRuntime hatası yok. |
| APK imzası | Geçti | `apksigner verify --print-certs`: v2/v3 imzalı. Sertifika DN `CN=Shift End`, SHA-256 `30d778f89fd4a12d326c6e890e5817a0ddb578a50e70513594442e2774b7b582`. |

### Ashfall testinin kapsadığı kontroller (23)

`wrench replaces flashlight`, `wrench swing`, `locked slot unavailable`, `riveter in one hand`, `light stows weapon`, `lamp cannot fire weapon`, `Mourner found a path`, `reachable locker interaction` (iki ayrı dolap), `probe reads safe locker`, `shelter and vent camera`, `hidden player cannot shoot`, `normal enemies lose target`, `waiting dismisses visitor`, `exit restores player camera`, `cutter replaces probe in slot four`, `cutter prompt offers locker check`, `cutter listens without spending ammo`, `probe hears the maw before entry`, `locker maw jumpscare`, `locker attack ends solo shift`, `second warning`, `missing the shelter is fatal`.

Test, Arc Cutter sonrası 4. slotun PROBE'dan CUTTER'a dönüştüğünü, dolap önünde istemin `LISTEN / CHECK LOCKER` sunduğunu ve sol tıkla dinlemenin mermi harcamadığını doğrular. Pusu dalı için sabit tohumla 3,5% olasılığın altına düşen bir çekirdek seçilir; önce dinleme `BREATHING` sonucunu verir, ardından dolaba giriş `LOCKER MAW` jumpscare'ı ve tek oyunculu vardiyanın sonunu getirir.

### Dokunmatik testin kapsadığı kontroller (29)

Mobil varsayılan ayarlar, ayarlar/lisans geri dönüşü, çubukla koşma, eşzamanlı bakış + kullanma, ilgisiz parmak bırakma, iptal, eğilme, kayıt açma/kapatma, lamba, duraklatmanın işaretçileri iptal etmesi, CCTV ileri/geri/kapatma, canlandırma basılı tutma, izleyici döngüsü, slot düğmeleriyle LAMP → WRENCH → RIVETER → CUTTER geçişi ve görünüm modelleri (fener, anahtar, riveter, kesici birbirini gizler), ateş etme, ateş ederken nişan, odak kaybında duraklatma ve geri tuşuyla devam.

## Yeniden üretme komutları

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
```

Ekran görüntüleri için `tests/ash.gd` ve `tests/touch.gd`, `--audio-driver Dummy --no-focus --resolution 1280x720 --disable-vsync --fixed-fps 60 --quit-after 1100 --script res://tests/... -- --shots` biçiminde (dokunmatik için ayrıca `--touch`) çalıştırıldı.

## Ham kayıtlar

- [import.log](logs/import.log) · [env.log](logs/env.log) · [hunters.log](logs/hunters.log)
- [ash.log](logs/ash.log) · [ash-shot.log](logs/ash-shot.log) · [touch.log](logs/touch.log) · [touch-shot.log](logs/touch-shot.log)
- [mist.log](logs/mist.log) · [controls.log](logs/controls.log) · [solo.log](logs/solo.log) · [opening.log](logs/opening.log) · [four.log](logs/four.log)
- [package.log](logs/package.log) · [smoke.txt](logs/smoke.txt)

## Sınırlamalar

Görev sınamaları test oyuncularını belirli konumlara taşır ve bazı bölümlerde geçici koruma verir. Fiziksel Android cihazda performans, gerçek internet/NAT arkası çok oyunculu oturum, insan kulağıyla ses miksajı ve baştan sona elle dokunmatik oynanış bu turda sınanmadı. Android duman testi Pixel 6 emülatöründe donanım hızlandırmalı Vulkan ile yapıldı.

## Dağıtım dosyaları

- [ShiftEnd-1.3.0-Windows-x64.exe](../../build/Ashfall/ShiftEnd-1.3.0-Windows-x64.exe) — 122.063.568 bayt — SHA-256 `3f8d61200e37ba6a262642c4d87da513dbef9a0095a311ea19c4bedfb8af8845`
- [ShiftEnd-1.3.0-Android.apk](../../build/Ashfall/ShiftEnd-1.3.0-Android.apk) — 91.010.523 bayt — SHA-256 `47abaf197de513d52cbfcd8cd1afa33f59d53bff5b2ac7eab9b32cccb6f5bb68`
