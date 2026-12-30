# Shift End 1.2.0 — Dead Current

[GitHub sürümü](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.2.0) · [Oyun içi galeri](index.html) · [Türkçe kılavuz](../../OYNA.txt)

## Sonuçlar

| Sınama | Gözlem |
| --- | --- |
| Harita | Üç katta 550 bölme, 1.049 navigasyon kontrolü, sıfır hata. Altı tasarım 312 bölmede kullanılıyor. |
| Yaratıklar | Sekiz modelde 24 animasyon. Davranış sınamasında 560 karar, iki yakalama ve iki uyarı, sıfır hata. |
| Jumpscare | Sabit tohumlu testte sekiz farklı yüz, değişken süreler, yeni döngü sınırı, hareketsiz bekleme, kamera olasılığı, tehlike, son çatışma, duraklatma, azaltılmış ve kapalı ayar kontrolleri geçti. |
| Görüntüler | Sekiz model ve sekiz yakın plan oyun kamerasıyla kaydedildi. Çekim sahnelerinde karakterler konumlandırıldı ve gerçek saldırılar durduruldu. Video 902 kare, 1280×720, 30 fps. |
| Tek oyuncu | Açılışta işareti izleyerek silaha hasar açıkken ulaşıldı. Ayrı görev sınamasında 88 kontrol, yeniden deneme, tahliye ve menü dönüşü geçti. |
| Çok oyuncu | Aynı bilgisayarda bir sunucu ve üç istemciyle eş zamanlı tahliye sınaması geçti. Dört işlem de sıfır hata bildirdi. |
| Dokunmatik kontrol | Üç bağımsız dokunuş, hareket, kamera, etkileşim, silah değiştirme, izleyici, canlandırma, dokunmayı iptal etme ve duraklatma testleri geçti. |
| Windows | Oyun verisi gömülü EXE bağımsız çalıştı ve tek oyunculu vardiya başladı. Vulkan Forward+ ile çıkış kodu sıfır. Authenticode imzası yok. |
| Android | İmzalı APK, Pixel 6 x86-64 emülatöründe kuruldu. Hızlandırılmış Vulkan ile ana menü, oyun, dokunmatik yürüyüş, lamba düğmesi ve Android geri tuşu denendi. İmza v2 ve v3 doğrulandı. |
| Dağıtım | EXE içindeki 246 ve APK içindeki 250 oyun girdisi izin verilen dosyalarla karşılaştırıldı. Özel konuşma kayıtları paketlerin dışında. GitHub'a yüklenen iki dosyanın boyutu ve SHA-256 özeti yerel kopyalarla eşleşti. |

Görev sınamaları test oyuncularını belirli konumlara taşır ve bazı bölümlerde geçici koruma sağlar. Fiziksel telefonlarda performans, farklı cihazlar arasında çevrimiçi oyun ve tüm vardiyanın dokunmatik kontrollerle elle bitirilmesi sınanmadı. Yazılımsal Vulkan emülatörü ilk denemede oyun sahnesini zamanında gösteremedi. Android ekran görüntüleri, donanım hızlandırmalı emülatörde son APK'dan alındı.

## Dağıtım dosyaları

- [ShiftEnd-1.2.0-Windows-x64.exe](../../build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe) · 121.069.032 bayt · SHA-256 `7dafefc82a8054f2a79e26765420b407e6198976f8668ff07f07274da6e44d14`
- [ShiftEnd-1.2.0-Android.apk](../../build/DeadCurrent/ShiftEnd-1.2.0-Android.apk) · 90.008.918 bayt · SHA-256 `2648bc0a9ea1d85b4f061ab956eaa613f0ebb5a643d67d71caa6b17548f4001f`
