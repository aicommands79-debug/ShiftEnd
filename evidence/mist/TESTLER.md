# Sisli labirent sürümü

Godot 4.7.2 ile Windows x64 üzerinde sınandı.

| Deneme | Sonuç |
| --- | --- |
| Üç katın navigasyon ağını yeniden üretme | 1.049 kontrol, 0 hata. Alt 162, orta 250, üst 138 bölme. Karantina giriş kilidi, rampalar ve kapaklar sınandı. |
| Yaratık davranışları | 560 karar, 2 yakalama, 2 uyarı, 0 hata |
| Girdi ve yürüyüş | Fener, eğilme, sigorta, flaş ve bekleme süresi geçti. Hasar açıkken kayıt cihazına, röleye ve dolaba yürüyen test ilk jumpscare’i tetikledi ve silahı aldı. |
| Jumpscare ve rota | Altı olay, dört 3B model, tehdit bastırması, olay tekrarı, duraklatma, 28 saniyelik bekleme ve altı sigorta hedefi için testler geçti. |
| Görev zinciri | Tek oyuncu ve yerel ağda dört oyuncu ile son sürüm geçti. İki kişilik test ek dış devriyeler eklenmeden önce geçti. |
| Görüntü | RTX 5060 Laptop GPU ile Forward+, Intel grafik işlemcisi ile Forward Mobile çalıştırıldı. |
| Windows paketi | ShiftEnd.exe tek oyunculu oturuma girdi. 44 model ve 28 ses dışa aktarıldı. |

Tam görev testinde görev noktalarına otomatik taşıma ve geçici hasar koruması kullanılır. Açılış yürüyüşü gerçek hareketle yapılır. Ağ testleri tek bilgisayarda ayrı işlemlerle yapılır. Görüntü denemelerinde ses çıkışı kapalıdır.

## Görseller

[Ana menü](menu.png) · [Köprü](bridge.png) · [Balast koridoru](ballast_lane.png) · [Performans modu](fast/bridge.png)

Jumpscare görüntüleri sürprizleri açıklar.

[Kör Avcı](relay.png) · [Skitter](bilge.png) · [Taklitçi](cables.png) · [Matriarch](seal.png)

Komutlar ve varlık üretimi için [README](../../README.md) dosyasına bak.
