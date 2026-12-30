## Shift End 2.1.0 — YANKI (Tam Sürüm)

Part 1 (**USV-04**) bittiğinde oyun artık doğrudan Part 2 (**YANKI**) kampanyasına bağlanıyor. İki bölüm arasındaki sinematik köprü, birleştirilmiş dev harita, yeni düşmanlar, mini oyunlar ve hangar finaliyle tam hikâye deneyimi hazır.

### Neler Yeni
- **Otomatik Part 1 → Part 2 Geçişi ve Envanter Aktarımı**: Part 1 tek oyunculu veya eşli oturumda kazanıldığında `ghost_sacrifice` ve `approach` ara sahneleri oynar; fener pili, yedek pil, kitin, perçin/ark mühimmatı ve seçili ekipman doğrudan Part 2'ye aktarılır.
- **Her Aşamada 3B Sinematikler (17 Ara Sahne)**: `distress`, `lights_on`, `evacuation`, `ghost_sacrifice`, `approach`, `arrival`, `first_breath`, `knock`, `lab_reveal`, `warp`, `silence`, `human_departure`, `tunnel`, `hangar_reveal`, `bait`, `boss_fall`, `launch`.
- **3 Kat Büyük Birleştirilmiş Part 2 Haritası**: Kıyı, Sarnıç ve Koro artık tek bir kesintisiz tesiste birleşik (`671` oda, `27` istasyon, `108.601 m²` — Part 1'in `3.02x` katı). Yükleme ve ışınlanma olmadan yürüyerek geçilir.
- **Harita Şeklini Değiştiren Yaratık — BÜKÜCÜ**: Yakınlaşınca koridor bağlantılarını fiziksel olarak kaydırır (geçitleri hiçbir zaman kalıcı kilitlemez; her bölgeden bypass yolu korunur).
- **İnsan / Yaratık Ayrımı ve Dinamik Aydınlatma**: Derya, Cem, Ali ve güvenli insan odalarında hiçbir yaratık doğmaz ve ortam sıcak/aydınlıktır. Yaratık belirdiğinde ortam karanlıklaşır; insanlarla yaratıklar asla yan yana görünmez.
- **Part 1 ile Birebir Mekanikler ve Kontroller**: 4 slotlu envanter (`1–4` / tekerlek), fener (`F`), anahtar yakın dövüşü, perçin tabancası (`G` / Sol Tık), ark/yankı ikincil ateş (`Sağ Tık`), şarjör/pil yenileme (`R`), kitin üretimi (`C`), ses yemi (`Q`/`X`), flaş (`Boşluk`), harita (`Tab`), çömelme (`Ctrl`), koşma (`Shift`).
- **Among Us Tarzı Etkileşimli Mini Oyunlar (11 İstasyon)**: Vana dengeleme (`pump`, `breath`), boru yönlendirme (`filter`), doku ayrıştırma (`tissue`), dalga eşleştirme/söndürme (`wave`, `voice`, `hangar_trap`), hafıza dizisi (`code`, `hangar_lure`), kablo/sinir ağı bağlama (`core`, `hangar_power`).
- **Gezegen Yüzeyi Pencereli Tünel**: Koro'dan kaçıştan sonra yürüyerek geçilen tünelin seyir galerilerinden dışarıdaki pas rengi gezegen yüzeyi ve yıldızlar görülür.
- **Hangar Labirenti, Anaç Boss Savaşı ve Kalkış Finali**: Hangar labirentini geç, gücü aç, **Anaç**'ı ses yemiyle mekiğin altına çek, kıskaç tuzağıyla zırhını kır ve çekirdeğine ateş et. Mekiğe bindiğinde son sahnede yalnızca **kalkış** oynar ve ekran kararır — devamında hiçbir menü veya yazı gösterilmez.
- **Tutarlı Hikâye**: Mavi rehber USV-04'te kaçabilmen için kapıyı içeriden tutarak kendini feda etti; Part 2'de bu yüzden rehberin yok. Ali'nin bilekliği, üç vuruş işareti ve üç tanık kaydı Kıyı'dan hangara tüm boşlukları kapatır.

### Doğrulama
- `echo21_campaign_test`: **603 kontrol, 0 hata**
- `echo21_world_test`: **75.776 kontrol, 0 hata** (`3.019x` Part 1 alanı, tam BFS erişilebilirliği)
- `echo21_ui_test`: **231 kontrol, 0 hata**
- `echo21_cinema_test`: **157 kontrol, 0 hata**
- `echo21_mechanics_test`: **39 kontrol, 0 hata**
- `echo_hunt_test`: **51 kontrol, 0 hata**
- Gerçek Vulkan Forward+ ekran görüntüleriyle Kıyı, mini oyun, tünel gezegen penceresi ve hangar/mekik/Anaç doğrulandı.
