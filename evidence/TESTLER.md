# Karantina sürümü

Godot 4.7.2 ile Windows'ta yapılan kontroller aşağıda. Oyun içi görüntülerde [fener açıkken](shift/corridor.png) ve [fener kapalıyken](shift/unlit.png) aynı koridoru görebilirsin. Ayrıca [silahsız başlangıç](shift/hub.png), [Skitter](shift/skitter.png), [Matriarch](shift/matriarch.png), [verici savunması](shift/defense.png) ve [gemi kayıtları](shift/logbook.png) var.

| Deneme | Sonuç |
| --- | --- |
| Betikler ve ortam | 16 betik derlendi. 337 bölmede 683 navigasyon kontrolü geçti. Kapalı ve açık karantina kapısı ayrı ayrı sınandı. |
| Klavye ve fare | Kayıt, CCTV, eğilme, koşu, sigorta alma, flaş ve tekrar kullanım süresi geçti. |
| Silahsız rota | Sabit rastgelelik tohumu ile oyuncu HUD yönlerini izledi. Hasar açıkken ve hiç ışınlanmadan üç flaş kullanarak 22 saniyede silaha ulaştı. Bu süre otomatik rota ölçümüdür. |
| Avcı davranışı | 560 karar, iki yakalama ve iki uyarı gözlendi. Doğrulama hatası çıkmadı. |
| Tek kişi | 88 kontrol geçti. Sabit tohumlu av örneğinde on öldürmede üç parça toplandı. Her parçada şans sayacı sıfırlandı. |
| İki kişi | Sunucu ve istemci birlikte boss aşamalarını bitirip aynı sayaçla tahliye oldu. |
| Dört kişi | Bir istemci Skitter'ı vurdu. Yalnızca kendi kitinini harcayarak dört Echo üretti. Üç istemci ve sunucu aynı tahliye sonucunu gördü. |
| Bağlantı kopması | Ayrı bir dört kişilik oturumda üç oyuncu ayrıldı. Ortak anahtar parçaları ve gemi gücü korundu. Sunucu tek başına finali bitirdi. |
| Windows | Dışa aktarılan PCK yüklendi. EXE, Forward+ ve Mobile çizicilerle tek kişilik vardiyaya girdi. İki çalıştırma da sıfır çıkış koduyla kapandı. ZIP içindeki sekiz dosya kaynaklarıyla karşılaştırıldı. |

Ağ denemeleri aynı bilgisayarda ayrı işlemler ve gerçek ENet bağlantıları kullandı. Tam görev denemelerinde otomasyon karakterleri istasyonlara taşıdı, hasarı geçici olarak engelledi ve bazı dalgaları tek bir saldırgana indirdi. Silahsız yürüyüş denemesi normal düşman ve hasar kurallarıyla çalıştı. İnternet gecikmesi, oyuncuların tamamlanma süreleri ve zorluk algısı ölçülmedi.

---

# Önceki sürümün arşiv kaydı

Testler Windows üzerinde Godot 4.7.2.stable.official.ed1daf0bf ile yapıldı.

- Başlangıç ve derleme kontrolünde 13 oyun ve test betiği, üç sahne ve dışa aktarılmış paket yüklendi. Kaynak projenin oyun ve test betiklerinde derleme hatası bulunmadı. Üretim araçları ayrıca çalıştırıldı.
- 157 bölüm ve 1.023 navigasyon çokgeni üzerinde 426 rota kontrolü geçti. Başlangıç noktaları, geçitler, iki terminal koridoru, görev konumları ve devriye noktaları denetlendi.
- Bağımsız yapay zekâ testinde 290 karar, bir yakalama ve iki uyarı gözlendi. Dört kişilik sınamada avcının gerçek haritada hareketi de denetlendi.
- Klavye ve fare sınaması terminale yürüdü, kameraları değiştirdi, batı kapısından koştu, eğildi, feneri kapattı ve ilk sigortayı aldı.
- Aynı bilgisayarda UDP 7777 üzerinden bir sunucu ve üç istemci çalıştı. Toplu düşüşten sonra dört kişi yeniden başladı. Sunucu hareket ve ışık girdisini aldı. Canlandırma, altı sigorta, dört jeneratör, istemcilerin ayrılması, ilerlemenin korunması ve sekiz saniyelik tahliye geçti.
- Ayrı bir iki kişilik sınamada kapı diğer oyuncuyu bekledi. Sayaç iki tarafta ilerledi. Her iki taraf da tahliye sonucunu aldı. Sunucu çıkınca istemci menüye döndü.
- Bu kontroller gerçek ENet oturumlarını kullandı. Uzaktan internet veya VPN bağlantısı denenmedi. Tam görev testinde otomasyon oyuncuları etkileşim noktalarına taşıdı ve görev sırasında yakalanmaya karşı geçici koruma verdi.
- Çıktıdaki Windows EXE'si hem görüntüsüz hem Mobile çiziciyle tek oyunculu vardiyaya girdi ve sıfır çıkış koduyla kapandı.

## Önceki sürümün görüntü performansı

1280 × 720 pencere, görüntülü sunucu ile bir görüntüsüz yerel istemci. Kontrol merkezi başlangıç görünümünde ısınma sonrasında yaklaşık 3,5 saniyelik ölçümler yapıldı. Dikey eşitleme kapalıydı. Fizik 60 Hz çalıştı.

| Mod | GPU | Ortalama FPS | Kare süresi, yüzde 95 |
| --- | --- | ---: | ---: |
| Forward+ ve kalite | RTX 5060 Laptop | 30,0 | 36,58 ms |
| Mobile ve performans, ilk koşu | Intel UHD | 69,0 | 23,05 ms |
| Mobile ve performans, ekip tahliyesi koşusu | Intel UHD | 91,1 | 13,17 ms |

Performans ayarında 3B çizim 640 × 360, arayüz 1280 × 720 olarak çalıştı. Sonuçlar tüm sahnelerde sabit 60 FPS kanıtı değildir. Dizüstü test sırasında pille çalışıyordu. Aynı bilgisayarda ikinci GPU'yu seçmek için Windows paketindeki Performans.cmd kullanılabilir.
