# yaratıklsrı daha korkunç olucak şekilde geliştir jumpscarel…

> yaratıklsrı daha korkunç olucak şekilde geliştir jumpscarelar ekle haritayı büyüt daha labirent gibi olsun  ve tüm oyun assetlrrini yenile internetten cc0 lar alabilirsin atmosfer daha puslu olsun cc0 sesde alabilirsin  [$find-skills](~//.agents/skills/find-skills/SKILL.md)

<details><summary>11 previous messages</summary>

> Önce oyunun motorunu, haritasını ve mevcut varlıklarını inceleyeceğim. İstediğin `find-skills` becerisiyle de korku oyunu geliştirmeye uygun araçları kontrol edeceğim.
>
> Proje Godot 4.7.2 ile yapılmış. Üç katlı geminin, sekiz yaratık türünün ve seslerin üretim dosyaları mevcut. Bunları kullanarak görselleri ve sesleri yenileyeceğim. Harita ve oynanış için `level-design` ile `godot-gdscript-headless-testing` becerilerinden yararlanacağım.
>
> Haritada uzun ve düz koridorlar var. Üç kata da dönüşlü yan yollar, tekrar ana hatta çıkan döngüler ve malzeme saklı çıkmazlar ekleyeceğim. Yeni ana menü görseli için `imagegen` becerisini kullanacağım.
>
> Üç katın yeni koridorlarını çizdim. Bazı sigortaları bu bölgelere taşıyorum ki labirent görev rotasının parçası olsun. Karantina kapısının yeni yollarla atlanamadığını da navigasyon testinde kontrol edeceğim.
>
> Harita 337’den 550 bölmeye çıktı. Godot’un 1.041 navigasyon kontrolü hatasız geçti. Sesleri de yeniden ürettim. Jumpscare’ler için kısa bir nefes sesi ve üç farklı saldırı sesi hazırladım.
>
> Sekiz yaratığın modelini Blender’da yeniden ürettim. Kör Avcı’nın çenesi ve kulakları ayrı hareket ediyor. Taklitçi’nin vizörünün altına dişler, Matriarch’ın ağzına da açılıp kapanan dikenli uzantılar ekledim. Şimdi bu modelleri yakın plan jumpscare’lerde kullanacağım.
>
> Dosya karşılaştırmasında önceki 44 modelin ve 24 sesin tamamının değiştiğini doğruladım. Şimdi sisin görüşü nasıl etkilediğini ve jumpscare’lerin kamerada doğru görünüp görünmediğini oyun içinden kontrol edeceğim.
>
> İlk görüntülerde köprüdeki iki tabelayı tavan desteklerinin kısmen kapattığını gördüm. Destekleri düzelteceğim. Jumpscare sırasında görev yazılarını da kısa süreliğine gizleyip renk ayrışmasını azaltacağım.
>
> Tek ve iki kişilik görev testleri geçti. Yeni labirentte yön işaretinin duvarın arkasındaki bir sigortaya dönüp durmaması için hedef seçimini yürüme mesafesine göre değiştirdim. Son sürümü dört oyuncuyla ve performans modunda da sınayacağım.
>
> Dört kişilik testte sunucu ve üç istemci tahliyeyi hatasız tamamladı. Açılış testinde ilk jumpscare’in yürüyüş sırasında tetiklendiğini de doğruladım. Windows sürümünü çalıştırdım, şimdi oyun ve kaynak kod paketlerini hazırlayıp içeriklerini kontrol ediyorum.
>
> Generated image
>
> ![Generated image](/C:/Users/Ege/.codex/generated_images/01a2abbc-21bb-7123-833a-5434dac01ca3/exec-a83b12b5-8bb6-4f70-a249-653f562b8420.png)
</details>

Oyunu güncelledim! **Harita %63 büyüdü ve korku atmosferi yoğunlaştı.**

- **8 yaratık** yeni dişler, pençeler, dokular ve ürkütücü animasyonlarla yenilendi.
- **6 farklı jumpscare** noktası ve 4 hareketli yaratık yakın planı eklendi.
- Harita 337’den **550 bölmeye** çıkarıldı. Labirentler, çıkmazlar ve alternatif kaçış yolları eklendi.
- Sis, buhar, karanlık ve ortam sesleri güçlendirildi.
- 44 model ve 28 ses dosyası yenilendi. Harici CC0 paketleri yerine özgün varlıklar üretildi.

**Tek ve dört kişilik oyun testleri başarıyla geçti.**

### Oyunu başlat
[🎮 ShiftEnd.exe](<./build/Windows/ShiftEnd.exe>) · [Windows ZIP](<./build/ShiftEnd-Windows-x64.zip>) · [Kaynak kod](<./build/ShiftEnd-Godot-4.7.2.zip>)

### Yeni ana menü

![Yeni ana menü](<./evidence/mist/menu.png>)

### Yeni puslu koridorlar

![Puslu koridor](<./evidence/mist/ballast_lane.png>)

> yaratıkların yeni hallerini ve jumpscareları oyun içinden görüntülerle göster oyunu puanla eksikleri eleştir sonra eksik yerleri tamamla yeni sürüm

<details><summary>9 previous messages</summary>

> Önce sekiz yaratığı ve jumpscare’leri oyun motorunda görüntüleyip mevcut sürümü puanlayacağım. Ardından görüntülerde ve oynanış testlerinde gördüğüm eksikleri giderip yeni Windows sürümünü hazırlayacağım.
>
> Mevcut sürüme **7/10** veriyorum. Sis ve yaratıkların sesli uyarıları gerilimi destekliyor. Ancak üst kattaki Gözetleyici kablo kanalının içinde kayboluyor, Kırıcı ile Pas Zalimi uzaktan birbirine benziyor ve dört jumpscare de aynı ritimde ilerliyor. Ayrıca gerçek bir düşman yaklaşırken görüntü hâlâ ekranı kapatabiliyor. Yeni sürümde önce bunları düzelteceğim.
>
> <details><summary>Edited a file, explored a file</summary>
>
> <details><summary>Explored a file</summary>
>
> - Read `./tools/characters.py`
>
> </details>
>
> - Wrote `./tools/characters.py` (+38 -1)
>
> </details>
>
> Gözetleyici’yi kablo kanalının altına indirdim ve isabet alanını yeni konumuyla eşleştirdim. Pas Zalimi’ne çatallı boynuzlar ve hareketli bir alt çene, Matriarch’a dişlerle çevrili bir göz ekledim. Şimdi sekiz türe ayrı saldırı görüntüleri ve sesleri veriyorum.
>
> <details><summary>Edited a file, explored a file</summary>
>
> <details><summary>Explored a file</summary>
>
> - Read `./scripts/shift.gd`
>
> </details>
>
> - Wrote `./scripts/shift.gd` (+2 -1)
>
> <details><summary>Explored a file</summary>
>
> - Read `./scripts/shift.gd`
>
> </details>
>
> - Wrote `./scripts/shift.gd` (+15 -10)
>
> </details>
>
> Yeni çekimde Gözetleyici artık kabloların altında net görünüyor. Sekiz jumpscare ve tehlike anında görüntünün kesilmesi için yazdığım testler geçti. Ayarlara da tam, azaltılmış ve kapalı seçeneklerini ekledim. Şimdi aynı yaratığın koridordaki hâliyle jumpscare’ini yan yana görebileceğin galeriyi ve sesli videoyu hazırlıyorum.
>
> <details><summary>Edited a file, explored a file</summary>
>
> <details><summary>Explored a file</summary>
>
> - Read `./scripts/bunker.gd`
>
> </details>
>
> - Wrote `./scripts/bunker.gd` (+16 -1)
>
> </details>
>
> Sekiz yakın planı kontrol ettim. Gözetleyici ilk çekimde ekranın üstünde kaldığı için kamerayı yeniden hizaladım. Labirentteki mesafe göstergesi de artık duvarları ve kat geçişlerini hesaba katıyor. Video kaydıyla birlikte tek ve dört kişilik görev testleri çalışıyor.
>
> Tek kişilik test ve dört kişilik yerel ağ testi tahliyeye kadar geçti. 1.049 navigasyon kontrolünde hata çıkmadı. 29,6 saniyelik videoda sekiz karşılaşma var. Bunları karşılaştırabilmen için oyun içinde sahneledim, normal oynanışta aralarında en az 28 saniye var. Galerinin mobil görünümünü ve Windows paketini son kez kontrol ediyorum.
</details>

# SHIFT END — NIGHT WATCH

Yeni sürümü hazırladım. Sekiz yaratığın da kendine özgü jumpscare’i var.

## 👹 Yaratıklar ve jumpscare’ler

Her yaratığın solda oyun içindeki hâli, sağda jumpscare görüntüsü bulunuyor.

![Sekiz yaratık ve jumpscare karşılaştırması](<./evidence/nightwatch/arsiv.png>)

**[🎬 Sesli jumpscare videosunu izle](<./evidence/nightwatch/Night-Watch.mp4>)** · [Önceki ve yeni sürümü karşılaştır](<./evidence/nightwatch/index.html>)

Görüntüler doğrudan oyun motorundan alındı. Video için karşılaşmaları özel olarak sahneledim.

## ⭐ Oyun değerlendirmem

| Kategori | Önceki sürüm | Yeni sürüm |
|---|---:|---:|
| Korku atmosferi | 8/10 | 8,5/10 |
| Yaratık tasarımları | 6,5/10 | 8/10 |
| Jumpscare | 6/10 | 8,5/10 |
| Harita | 7/10 | 8/10 |
| Ses tasarımı | 7,5/10 | 8,5/10 |
| Oynanış | 7/10 | 8/10 |
| **Genel** | **7/10** | **8/10** |

## 🔧 Eleştirdiğim ve düzelttiğim eksikler

- **Jumpscare’ler tekrarlıyordu.** Sekiz farklı animasyon, saldırı yönü ve ses ekledim.
- **Bazı yaratıklar birbirine benziyordu.** Boynuzlar, çeneler, dişler ve gözleri geliştirdim.
- **Gözetleyici tavanda kayboluyordu.** Modelin konumunu ve isabet alanını düzelttim.
- **Labirentte yön bulmak zordu.** Işıklı bölge tabelaları ve gerçek yürüme mesafesi göstergesi ekledim.
- **Jumpscare sırasında oyuncu savunmasız kalabiliyordu.** Gerçek tehlike yaklaşınca görüntü artık kesiliyor.
- Jumpscare yoğunluğu için üç ayar ekledim.

**Hâlâ geliştirilmesi gerekenler:** Bazı koridorlar birbirine fazla benziyor. Yaratıkların özellikle yakın plandaki geometrileri yer yer köşeli görünüyor. Korkutma noktaları tekrar oynandığında tahmin edilebiliyor.

## 🎮 Yeni sürümü oyna

- [Oyunu doğrudan başlat](<./build/Windows/ShiftEnd.exe>)
- [Windows sürümünü indir — 55 MB](<./build/ShiftEnd-Windows-x64.zip>)
- [Godot kaynak kodları](<./build/ShiftEnd-Godot-4.7.2.zip>)
- [Görüntüler ve video arşivi](<./build/Night-Watch-Galeri.zip>)

✅ Tek oyunculu ve dört kişilik testler geçti.  
✅ 1.049 navigasyon kontrolü hatasız tamamlandı.  
✅ Sekiz jumpscare ve performans modu doğrulandı.

> kalan eksikleri de tamamla koridorları çeşitlendir yaratıkları daha gerçekçi ve korkunç yap jumpscarelar rastgele olsun oyunu 10/10 yap yeni sürümü hazırla ekstra olarak oyunu mobile uyarla [@GitHub](plugin://github@openai-curated-remote) a apk ve exeyi yükle

<details><summary>34 previous messages</summary>

> Yeni sürümde koridorları, yaratıkları ve jumpscare sistemini yenileyip Android’e dokunmatik kontroller ekleyeceğim. Windows ve Android paketleri için `godot-export` becerisini kullanacağım. Önce GitHub’daki hedef depoyu ve kurulu derleme araçlarını kontrol ediyorum.
>
> <details><summary>Ran a command</summary>
>
> - Ran `git remote -v; git status --short; Get-Command gh,adb,java,Godot* -ErrorAction SilentlyContinue | Format-Table Name,Source; Get-ChildItem "$env:APPDATA/Godot/export_templates/4.7.2.stable" -Name; Get-ChildItem "$env:LOCALAPPDATA/Android/Sdk" -Name; Get-Content C:/Users/Ege/.agents/skills/godot-export/SKILL.md -Raw; Get-ChildItem -Name; Get-Content project.godot`
>
> </details>
>
> <details><summary>Ran a command</summary>
>
> - Ran `Get-Content export_presets.cfg; Get-ChildItem "$env:LOCALAPPDATA/Android/Sdk/build-tools" -Name; Get-ChildItem "$env:APPDATA/Godot" -Name; Get-ChildItem "$env:APPDATA/Godot" -Filter 'editor_settings*.tres' | Select-String -Pattern 'java_sdk_path|android_sdk_path'; Get-ChildItem "$env:USERPROFILE/.android" -Filter '*.keystore' -Name; & "$env:LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" -list-avds; adb devices; Get-Content C:/Users/Ege/.agents/skills/godot-export/references/presets-and-cli.md -Raw`
>
> </details>
>
> Context compaction
>
> Source: automatic
> Status: completed
>
> <details><summary>Ran a command, called 2 tools</summary>
>
> - Ran `Get-Location; gh api user --jq .login; Get-ChildItem "$env:LOCALAPPDATA/Android/Sdk/build-tools" -Name; Get-ChildItem "$env:APPDATA/Godot" -Filter 'editor_settings*.tres' | Select-String -Pattern 'java_sdk_path|android_sdk_path'; & "$env:LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" -list-avds; adb devices; Get-Content project.godot,export_presets.cfg`
>
> MCP tool call
>
> codex_apps.github.get_user_login
>
> ```json
> {}
> ```
>
> ```text
> Action completed.
> ```
>
> ```json
> {
>   "login": "aicommands79-debug",
>   "id": 298299250
> }
> ```
>
> MCP tool call
>
> codex_apps.github.list_repositories
>
> ```json
> {
>   "owner": "aicommands79-debug",
>   "page_size": 100
> }
> ```
>
> ```text
> Action completed.
> ```
>
> ```json
> {
>   "repositories": [
>     {
>       "id": "1363741727",
>       "name": "Wifi-Hotspot-for-Windows-",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/Wifi-Hotspot-for-Windows-",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/Wifi-Hotspot-for-Windows-.git",
>       "size": 193,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/Wifi-Hotspot-for-Windows-/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/Wifi-Hotspot-for-Windows-/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/Wifi-Hotspot-for-Windows-.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/Wifi-Hotspot-for-Windows-",
>       "display_url": "https://github.com/aicommands79-debug/Wifi-Hotspot-for-Windows-"
>     },
>     {
>       "id": "1366408162",
>       "name": "andinwin",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/andinwin",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/andinwin.git",
>       "size": 138,
>       "default_branch": "master",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/andinwin/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/andinwin/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/andinwin.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/andinwin",
>       "display_url": "https://github.com/aicommands79-debug/andinwin"
>     },
>     {
>       "id": "1427254890",
>       "name": "raptoreverse",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/raptoreverse",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/raptoreverse.git",
>       "size": 3905,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/raptoreverse/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/raptoreverse/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/raptoreverse.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/raptoreverse",
>       "display_url": "https://github.com/aicommands79-debug/raptoreverse"
>     },
>     {
>       "id": "1464008890",
>       "name": "kul-vadisi",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/kul-vadisi",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/kul-vadisi.git",
>       "size": 236,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/kul-vadisi/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/kul-vadisi/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/kul-vadisi.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/kul-vadisi",
>       "display_url": "https://github.com/aicommands79-debug/kul-vadisi"
>     },
>     {
>       "id": "1470339311",
>       "name": "esnafsimulator",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/esnafsimulator",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/esnafsimulator.git",
>       "size": 0,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/esnafsimulator/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/esnafsimulator/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/esnafsimulator.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/esnafsimulator",
>       "display_url": "https://github.com/aicommands79-debug/esnafsimulator"
>     },
>     {
>       "id": "1479177828",
>       "name": "flying-employee",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/flying-employee",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/flying-employee.git",
>       "size": 8711,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/flying-employee/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/flying-employee/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/flying-employee.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/flying-employee",
>       "display_url": "https://github.com/aicommands79-debug/flying-employee"
>     },
>     {
>       "id": "1483082209",
>       "name": "isonun-fedaileri",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/isonun-fedaileri",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/isonun-fedaileri.git",
>       "size": 0,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/isonun-fedaileri/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/isonun-fedaileri/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/isonun-fedaileri.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/isonun-fedaileri",
>       "display_url": "https://github.com/aicommands79-debug/isonun-fedaileri"
>     },
>     {
>       "id": "1491520303",
>       "name": "transkript-r-eviri",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/transkript-r-eviri",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/transkript-r-eviri.git",
>       "size": 25,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/transkript-r-eviri/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/transkript-r-eviri/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/transkript-r-eviri.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/transkript-r-eviri",
>       "display_url": "https://github.com/aicommands79-debug/transkript-r-eviri"
>     },
>     {
>       "id": "1493159931",
>       "name": "aicommands79-debug.github.io",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/aicommands79-debug.github.io",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/aicommands79-debug.github.io.git",
>       "size": 1131,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/aicommands79-debug.github.io/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/aicommands79-debug.github.io/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/aicommands79-debug.github.io.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/aicommands79-debug.github.io",
>       "display_url": "https://github.com/aicommands79-debug/aicommands79-debug.github.io"
>     },
>     {
>       "id": "1494267035",
>       "name": "ez4dev-source",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/ez4dev-source",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/ez4dev-source.git",
>       "size": 301,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/ez4dev-source/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/ez4dev-source/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/ez4dev-source.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/ez4dev-source",
>       "display_url": "https://github.com/aicommands79-debug/ez4dev-source"
>     },
>     {
>       "id": "1497577267",
>       "name": "kronojel-tubitak",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/kronojel-tubitak",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/kronojel-tubitak.git",
>       "size": 76,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/kronojel-tubitak/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/kronojel-tubitak/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/kronojel-tubitak.git",
>       "master_branch": null,
>       "visibility": "private",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/kronojel-tubitak",
>       "display_url": "https://github.com/aicommands79-debug/kronojel-tubitak"
>     },
>     {
>       "id": "1497586389",
>       "name": "kronojel-tubitak-public",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/kronojel-tubitak-public",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/kronojel-tubitak-public.git",
>       "size": 74,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/kronojel-tubitak-public/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/kronojel-tubitak-public/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/kronojel-tubitak-public.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/kronojel-tubitak-public",
>       "display_url": "https://github.com/aicommands79-debug/kronojel-tubitak-public"
>     },
>     {
>       "id": "1502234902",
>       "name": "dortnumaral-mevzi",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/dortnumaral-mevzi",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/dortnumaral-mevzi.git",
>       "size": 80061,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/dortnumaral-mevzi/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/dortnumaral-mevzi/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/dortnumaral-mevzi.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/dortnumaral-mevzi",
>       "display_url": "https://github.com/aicommands79-debug/dortnumaral-mevzi"
>     },
>     {
>       "id": "1502262393",
>       "name": "dortnumaral-mevzi-web",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/dortnumaral-mevzi-web",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/dortnumaral-mevzi-web.git",
>       "size": 46962,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/dortnumaral-mevzi-web/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/dortnumaral-mevzi-web/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/dortnumaral-mevzi-web.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/dortnumaral-mevzi-web",
>       "display_url": "https://github.com/aicommands79-debug/dortnumaral-mevzi-web"
>     },
>     {
>       "id": "1508650249",
>       "name": "X2Insta",
>       "owner": {
>         "login": "aicommands79-debug",
>         "id": 298299250,
>         "type": "User",
>         "avatar_url": "https://avatars.githubusercontent.com/u/298299250?v=4",
>         "url": "https://api.github.com/users/aicommands79-debug"
>       },
>       "repository_full_name": "aicommands79-debug/X2Insta",
>       "permissions": {
>         "admin": true,
>         "maintain": true,
>         "pull": true,
>         "push": true,
>         "triage": true
>       },
>       "allow_auto_merge": null,
>       "allow_merge_commit": null,
>       "allow_rebase_merge": null,
>       "allow_squash_merge": null,
>       "allow_update_branch": null,
>       "clone_url": "https://github.com/aicommands79-debug/X2Insta.git",
>       "size": 382,
>       "default_branch": "main",
>       "git_commits_url": "https://api.github.com/repos/aicommands79-debug/X2Insta/git/commits{/sha}",
>       "git_refs_url": "https://api.github.com/repos/aicommands79-debug/X2Insta/git/refs{/sha}",
>       "git_url": "git://github.com/aicommands79-debug/X2Insta.git",
>       "master_branch": null,
>       "visibility": "public",
>       "archived": false,
>       "is_code_search_indexed": null,
>       "display_title": "aicommands79-debug/X2Insta",
>       "display_url": "https://github.com/aicommands79-debug/X2Insta"
>     }
>   ]
> }
> ```
>
> </details>
>
> GitHub’da bu projeye bağlı bir depo bulamadım. APK ve EXE’yi hangi depoda yayımlayayım?
> - Yeni bir özel ShiftEnd deposu oluştur
> - Yeni bir herkese açık ShiftEnd deposu oluştur
> - Mevcut bir depoyu kullan (adını yaz)
>
> <details><summary>Ran a command</summary>
>
> - Ran `Get-Content scripts/startle.gd,tests/mist.gd; Get-Content scripts/shift.gd | Select-String 'startle|_guide|_next_fuse' -Context 1,2; Get-ChildItem -Name ; Get-ChildItem "$env:USERPROFILE/.android" -Name | Where-Object {$_ -match "shift"}; Get-Content $env:USERPROFILE/.android/avd/Pixel_6.avd/config.ini | Select-String 'abi|image.sysdir|hw.lcd'`
>
> </details>
>
> GitHub bağlantısını doğruladım. Eklenti sürüme dosya yüklemeyi desteklemediği için aynı hesaba bağlı GitHub CLI’ı kullanacağım. Oyunda jumpscare’ların hep aynı noktalarda tetiklendiğini gördüm. Karşılaşmaların yerini, zamanını ve sırasını değişken hale getiriyorum.
>
> <details><summary>Ran 3 commands</summary>
>
> - Ran `Get-Content README.md,OYNA.txt -TotalCount 80; Get-Content scripts/brood.gd -TotalCount 20; Get-ChildItem $env:USERPROFILE/.android/avd/*.avd/config.ini | Select-String 'image.sysdir' | ForEach-Object {$_.Path + $_.Line}; Get-ChildItem -Name build; Get-Content ui/sector.svg -TotalCount 6; Get-Command convert,magick,inkscape,ffmpeg -ErrorAction SilentlyContinue | Select-Object Name,Source; Get-Content .gitignore; Get-Content tests/encounters.gd | Select-String 'watch|_trigger|SHOTS|res://evidence|face'`
> - Ran `Get-Content tests/encounters.gd | Select-String 'watch|_trigger|SHOTS|res://evidence|face'; Get-Content README.md | Select-Object -Last 23; Get-Content OYNA.txt -TotalCount 15; Get-ChildItem ui -Filter '*.gd' | Select-String 'NIGHT WATCH|Night Watch|FULL SCALE|license|v1\.'; Get-Content scripts/shift.gd | Select-String 'startle.tick' -Context 14,12; Get-ChildItem -Recurse -File assets | Measure-Object -Property Length -Sum; Get-PSDrive C | Select-Object Used,Free; Get-ChildItem $env:LOCALAPPDATA/Android/Sdk/system-images -Recurse -Filter system.img | ForEach-Object FullName; Get-ChildItem build/Windows -Name`
> - Ran `Get-ChildItem scripts,ui -Recurse -Filter *.gd | Select-String 'NIGHT WATCH|FULL SCALE|volumetric_fog|rendering_method|performance =|ssao|SDFGI'; Get-Content scripts/session.gd | Select-String 'qa|exercise' -Context 1,2; Get-Content tools/notices.gd ; Get-Content OYNA.txt | Select-Object -Skip 14 -First 6; Get-Content tests/encounters.gd | Select-Object -Last 60; Get-Content scripts/hunters.gd | Select-String 'func danger' -Context 0,16`
>
> </details>
>
> <details><summary>Explored 2 files, ran 4 commands</summary>
>
> - Ran `New-Item -ItemType Directory -Path build/DeadCurrent,evidence/current -Force | Out-Null
> Copy-Item -LiteralPath build/Windows/Godot-LICENSE.txt -Destination assets/Godot-LICENSE.txt
> Get-Content ui/sector.svg.import -TotalCount 12; Get-Content build/Windows/Godot-LICENSE.txt -TotalCount 2; (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source; Get-Date; Get-Content shaders/*.gdshader | Select-String 'hint_depth|hint_screen|CLIP_SPACE'`
>
> <details><summary>Explored 3 files</summary>
>
> - Read `./project.godot`
> - Read `./export_presets.cfg`
> - Read `./project.godot`
>
> </details>
>
> - Ran `@'
> ; Engine configuration file.
> ; It's best edited using the editor UI and not directly,
> ; since the parameters that go here are not all obvious.
> ;
> ; Format:
> ;   [section] ; section goes between []
> ;   param=value ; assign values to parameters
>
> config_version=5
>
> [application]
>
> config/name="SHIFT END: SECTOR 04 — DEAD CURRENT"
> config/version="1.2.0"
> run/main_scene="res://scenes/main.tscn"
> config/use_custom_user_dir=true
> config/custom_user_dir_name="ShiftEnd04"
> config/features=PackedStringArray("4.7", "Forward Plus")
> boot_splash/bg_color=Color(0.019, 0.025, 0.028, 1)
> boot_splash/show_image=false
> config/icon="res://ui/sector.svg"
>
> [display]
>
> window/size/viewport_width=1440
> window/size/viewport_height=810
> window/size/window_width_override=1280
> window/size/window_height_override=720
> window/stretch/mode="canvas_items"
> window/stretch/aspect="keep"
> window/handheld/orientation=0
>
> [physics]
>
> 3d/physics_engine="GodotPhysics3D"
>
> [rendering]
>
> renderer/rendering_method.mobile="mobile"
> textures/vram_compression/import_etc2_astc=true
> lights_and_shadows/positional_shadow/atlas_size.mobile=1024
>
> environment/defaults/default_clear_color=Color(0.012, 0.016, 0.018, 1)
> anti_aliasing/quality/screen_space_aa=1
> lights_and_shadows/positional_shadow/atlas_size=2048
> '@ | Set-Content -Encoding utf8 -LiteralPath 'project.godot'`
>
> <details><summary>Explored a file</summary>
>
> - Read `./export_presets.cfg`
>
> </details>
>
> - Ran `@'
> [runnable_presets]
>
> "Windows Desktop"="Windows Desktop"
> "Android"="Android"
>
> [preset.0]
>
> name="Windows Desktop"
> platform="Windows Desktop"
> dedicated_server=false
> custom_features=""
> export_filter="all_resources"
> include_filter="ui/fonts/*-OFL.txt,assets/Godot-LICENSE.txt"
> exclude_filter="tests/*,tools/*,scripts/ai/verify_hunters.gd"
> export_path="build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe"
> patches=PackedStringArray()
> patch_delta_encoding=false
> patch_delta_compression_level_zstd=19
> patch_delta_min_reduction=0.1
> patch_delta_include_filters="*"
> patch_delta_exclude_filters=""
> encryption_include_filters=""
> encryption_exclude_filters=""
> seed=0
> encrypt_pck=false
> encrypt_directory=false
> script_export_mode=2
>
> [preset.0.options]
>
> custom_template/debug=""
> custom_template/release=""
> debug/export_console_wrapper=0
> binary_format/embed_pck=true
> texture_format/s3tc_bptc=true
> texture_format/etc2_astc=false
> shader_baker/enabled=false
> binary_format/architecture="x86_64"
> codesign/enable=false
> codesign/timestamp=true
> codesign/timestamp_server_url=""
> codesign/digest_algorithm=1
> codesign/description=""
> codesign/custom_options=PackedStringArray()
> application/modify_resources=false
> application/icon=""
> application/console_wrapper_icon=""
> application/icon_interpolation=4
> application/file_version="1.2.0.0"
> application/product_version="1.2.0.0"
> application/company_name=""
> application/product_name="SHIFT END: SECTOR 04 — DEAD CURRENT"
> application/file_description="SHIFT END: SECTOR 04 — DEAD CURRENT"
> application/copyright=""
> application/trademarks=""
> application/export_angle=0
> application/export_d3d12=0
> application/d3d12_agility_sdk_multiarch=true
> ssh_remote_deploy/enabled=false
> ssh_remote_deploy/host="user@host_ip"
> ssh_remote_deploy/port="22"
> ssh_remote_deploy/extra_args_ssh=""
> ssh_remote_deploy/extra_args_scp=""
> ssh_remote_deploy/run_script="Expand-Archive -LiteralPath '{temp_dir}\\{archive_name}' -DestinationPath '{temp_dir}'
> $action = New-ScheduledTaskAction -Execute '{temp_dir}\\{exe_name}' -Argument '{cmd_args}'
> $trigger = New-ScheduledTaskTrigger -Once -At 00:00
> $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
> $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings
> Register-ScheduledTask godot_remote_debug -InputObject $task -Force:$true
> Start-ScheduledTask -TaskName godot_remote_debug
> while (Get-ScheduledTask -TaskName godot_remote_debug | ? State -eq running) { Start-Sleep -Milliseconds 100 }
> Unregister-ScheduledTask -TaskName godot_remote_debug -Confirm:$false -ErrorAction:SilentlyContinue"
> ssh_remote_deploy/cleanup_script="Stop-ScheduledTask -TaskName godot_remote_debug -ErrorAction:SilentlyContinue
> Unregister-ScheduledTask -TaskName godot_remote_debug -Confirm:$false -ErrorAction:SilentlyContinue
> Remove-Item -Recurse -Force '{temp_dir}'"
> '@ | Set-Content -Encoding utf8 -LiteralPath 'export_presets.cfg'`
>
> - Ran `@'
>
> [preset.1]
>
> name="Android"
> platform="Android"
> dedicated_server=false
> custom_features=""
> export_filter="all_resources"
> include_filter="ui/fonts/*-OFL.txt,assets/Godot-LICENSE.txt"
> exclude_filter="tests/*,tools/*,scripts/ai/verify_hunters.gd"
> export_path="build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"
> script_export_mode=2
>
> [preset.1.options]
>
> gradle_build/use_gradle_build=false
> gradle_build/export_format=0
> architectures/armeabi-v7a=true
> architectures/arm64-v8a=true
> architectures/x86=false
> architectures/x86_64=true
> version/code=10200
> version/name="1.2.0"
> package/unique_name="com.aicommands79.shiftend04"
> package/name="Shift End"
> package/signed=true
> launcher_icons/main_192x192="res://assets/sector192.png"
> screen/immersive_mode=true
> screen/support_small=true
> screen/support_normal=true
> screen/support_large=true
> screen/support_xlarge=true
> permissions/internet=true
> '@ | Add-Content -LiteralPath export_presets.cfg -Encoding utf8
> @'
> extends SceneTree
> func _initialize() -> void:
> 	var icon := Image.new()
> 	if icon.load_svg_from_string(FileAccess.get_file_as_string("res://ui/sector.svg"),1.5) == OK:
> 		quit(icon.save_png("res://assets/sector192.png"))
> 	else:
> 		quit(1)
> '@ | Set-Content -LiteralPath build/app_icon.gd -Encoding utf8
> Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://build/app_icon.gd
> Godot_v4.7.2-stable_win64_console.exe --headless --path . --import > build/current-import.log 2>&1; Get-Content build/current-import.log | Select-String 'error' | Select-Object -First 6`
>
> </details>
>
> <details><summary>Edited a file, explored 3 files, ran 4 commands</summary>
>
> <details><summary>Explored 4 files</summary>
>
> - Read `./scripts/startle.gd`
> - Read `./scripts/shift.gd`
> - Read `./tests/encounters.gd`
> - Read `./scripts/startle.gd`
>
> </details>
>
> - Ran `@'
> extends Node
> ## Local hallucinations. No colliders, RPC, input capture or modifications to player aim.
> const Sound := preload("res://scripts/sound.gd")
> const Phase := preload("res://scripts/brood.gd").Phase
> enum Face { LISTENER, INSECT, MIMIC, QUEEN, WATCHER, BREACHER, CRAWLER, BRUTE }
> enum Intensity { FULL, REDUCED, OFF }
> # Each rig has a lens position, attack direction, inhale time, travel and hold.
> const SHOTS := [
> 	[preload("res://assets/models/blind_stalker.glb"),"rupture",Vector2(1.35,1.13),Vector2(.38,.12),.32,.19,.34,"ffcbb9"],
> 	[preload("res://assets/models/skitter.glb"),"rattle",Vector2(.36,1.04),Vector2(.06,.83),.17,.14,.26,"b2e9ff"],
> 	[preload("res://assets/models/mimic_warden.glb"),"split",Vector2(1.84,.72),Vector2(-.79,-.08),.43,.19,.40,"ff975a"],
> 	[preload("res://assets/models/matriarch.glb"),"hive_cry",Vector2(1.84,1.50),Vector2(-.22,.49),.38,.24,.48,"f7b4a1"],
> 	[preload("res://assets/models/ceiling_watcher.glb"),"lens_snap",Vector2(-.45,.98),Vector2(0,-1.12),.22,.17,.33,"97ccff"],
> 	[preload("res://assets/models/breacher.glb"),"iron_bite",Vector2(1.94,.98),Vector2(.69,-.37),.29,.23,.36,"ffab75"],
> 	[preload("res://assets/models/hull_crawler.glb"),"hull_scrape",Vector2(.78,1.15),Vector2(-.52,.78),.18,.15,.29,"a1e8da"],
> 	[preload("res://assets/models/rust_brute.glb"),"boiler",Vector2(1.99,1.12),Vector2(-.28,-.62),.46,.25,.47,"ff804a"],
> ]
> var intensity := Intensity.FULL
> var _event := ""
> var _animators: Array[AnimationPlayer] = []
> var fired := {}
> var rest := 0.0
> var face := -1
> var age := 0.0
> var impact := false
> # Draw without replacement. The bag, timing and audio are local to the player.
> var _rng := RandomNumberGenerator.new()
> var _bag: Array[int] = []
> var _last := -1
> var _anchor := Vector3.INF
> var _travel := 0.0
> var _next_distance := 0.0
> var _on_feed := false
> var _monitor_delay := -1.0
> var _side := 1.0
> var _speed := 1.0
> var _slant := 0.0
> var _pitch := 1.0
> var _stage := SubViewport.new()
> var _lens := Camera3D.new()
> var _key := OmniLight3D.new()
> var _models: Array[Node3D] = []
> var _fx: ShaderMaterial
> var _image := TextureRect.new()
> var _shade := ColorRect.new()
> var _voice: AudioStreamPlayer
>
> func setup(layer: CanvasLayer, post: ColorRect) -> void:
> 	_rng.randomize()
> 	_next_distance = _rng.randf_range(8.0,25.0)
> 	_fx = post.material
> 	_stage.own_world_3d = true
> 	_stage.transparent_bg = true
> 	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
> 	add_child(_stage)
> 	_lens.rotation.y = PI
> 	_lens.fov = 61.0
> 	_lens.near = .025
> 	_stage.add_child(_lens)
> 	_stage.add_child(_key)
> 	_key.omni_range = 2.4
> 	_key.shadow_enabled = true
> 	var rim := OmniLight3D.new()
> 	_stage.add_child(rim)
> 	rim.position = Vector3(.86,1.27,.3)
> 	rim.light_color = Color("42d1da")
> 	rim.light_energy = 3.8
> 	rim.omni_range = 3.0
> 	for shot: Array in SHOTS:
> 		var rig := (shot[0] as PackedScene).instantiate() as Node3D
> 		_stage.add_child(rig)
> 		for mesh: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
> 			for i in mesh.mesh.get_surface_count():
> 				var mat := mesh.get_active_material(i).duplicate() as StandardMaterial3D
> 				preload("res://scripts/ai/hunter.gd").finish_skin(mat)
> 				if mat.emission_enabled:
> 					mat.emission_energy_multiplier = .27
> 					if _models.size() == Face.QUEEN:
> 						mat.emission = Color("f03812")
> 						mat.albedo_color = Color("9f1805")
> 				mesh.set_surface_override_material(i,mat)
> 		_animators.append(rig.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer)
> 		rig.hide()
> 		_models.append(rig)
> 	_shade.color = Color("030609")
> 	_image.texture = _stage.get_texture()
> 	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
> 	for control: Control in [_shade,_image]:
> 		layer.add_child(control)
> 		layer.move_child(control,post.get_index())
> 		control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
> 		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
> 		control.hide()
>
> func quality(fast: bool) -> void:
> 	_key.shadow_enabled = not fast
> 	_stage.size = Vector2i(768,432) if fast else Vector2i(1280,720)
>
> func cancel() -> void:
> 	if face < 0:
> 		return
> 	if is_instance_valid(_voice):
> 		_voice.stop()
> 		_voice.queue_free()
> 	_end()
>
> func _end() -> void:
> 	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
> 	_animators[face].stop()
> 	_models[face].hide()
> 	_image.hide()
> 	_shade.hide()
> 	_fx.set_shader_parameter("shock",0.0)
> 	face = -1
> 	impact = false
>
> func tick(dt: float, pos: Vector3, phase: int, camera_feed: bool, danger: float) -> void:
> 	rest = maxf(0.0,rest-dt)
> 	feed_time = feed_time+dt if camera_feed else 0.0
> 	if face >= 0:
> 		# Always hand back vision if an actual attack starts mid-illusion.
> 		if danger > .65 or phase >= Phase.DUEL or (_event=="monitor" and not camera_feed):
> 			cancel()
> 		else:
> 			_animate(dt)
> 		return
> 	if intensity == Intensity.OFF or rest > 0.0 or phase >= Phase.DUEL or danger > .65:
> 		return
> 	if camera_feed:
> 		if feed_time > 1.7:
> 			_trigger("monitor",Face.MIMIC)
> 	elif phase == Phase.PUMP and absf(pos.x)<4 and pos.z>12 and pos.z<22 and absf(pos.y)<1:
> 		_trigger("relay",Face.LISTENER)
> 	elif phase == Phase.OPEN and pos.z>64 and pos.z<74 and absf(pos.x)<4:
> 		_trigger("seal",Face.QUEEN)
> 	elif phase == Phase.HUNT:
> 		if pos.y < -4 and pos.x < -44 and pos.z>36:
> 			_trigger("surge",Face.BRUTE)
> 		elif pos.y < -4 and absf(pos.x)>55:
> 			_trigger("bilge",Face.INSECT)
> 		elif pos.y>4 and pos.z< -34:
> 			_trigger("cables",Face.WATCHER)
> 		elif absf(pos.y)<1 and absf(pos.x)>77:
> 			if pos.x > 0:
> 				_trigger("starboard",Face.BREACHER)
> 			else:
> 				_trigger("port",Face.CRAWLER)
>
> func _trigger(event: String, which: int) -> void:
> 	if fired.has(event):
> 		return
> 	_event = event
> 	fired[event] = true
> 	face = which
> 	age = 0.0
> 	impact = false
> 	rest = 28.0
> 	var shot: Array = SHOTS[face]
> 	_voice = Sound.flat(self,"intake",-5.0 if intensity==Intensity.FULL else -13.0)
> 	_voice.pitch_scale = clampf(.32/float(shot[4]),.72,1.5)
> 	_models[face].show()
> 	var animator := _animators[face]
> 	animator.play("Idle",0.0,1.85)
> 	animator.seek(0.0,true)
> 	_key.light_color = Color(shot[7])
> 	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
> 	_shade.show()
> 	_animate(0.0)
>
> func _animate(dt: float) -> void:
> 	age += dt
> 	var shot: Array = SHOTS[face]
> 	var t := age-float(shot[4])
> 	var hold: float = shot[6]
> 	if t >= hold+.25:
> 		_end()
> 		return
> 	var soft := intensity==Intensity.REDUCED
> 	if t >= 0.0 and not impact:
> 		impact = true
> 		_image.show()
> 		_voice = Sound.flat(self,shot[1],-14.0 if soft else -4.5)
> 	var rush := 1.0-pow(1.0-clampf(t/float(shot[5]),0,1),3)
> 	var fade := 1.0-smoothstep(hold,hold+.25,t)
> 	var aim: Vector2 = shot[2]
> 	var offset: Vector2 = shot[3]*(1.0-rush)
> 	var kick := 0.0 if soft else sin(t*52.0)*.022*fade
> 	var roll := offset.x*.47+kick*2.1
> 	var recoil := .16*(1.0-fade)
> 	match face:
> 		Face.WATCHER:
> 			roll += (1.0-rush)*1.38
> 			offset.y -= .13*rush
> 			_lens.rotation.x = .21
> 		Face.INSECT,Face.CRAWLER:
> 			# The second snap closes the jaws against the lens after the jump.
> 			recoil -= .087*sin(PI*smoothstep(.10,.31,t))
> 			offset.y -= .19*sin(PI*rush)
> 		Face.BREACHER,Face.BRUTE:
> 			offset.y += .056*sin(PI*smoothstep(.17,.41,t))
> 			roll -= .12*rush
> 		Face.QUEEN:
> 			roll += .35*smoothstep(0.0,.52,t)
> 			recoil -= .093*smoothstep(.22,.45,t)
> 		Face.MIMIC:
> 			roll += .32*sin(PI*smoothstep(.09,.35,t))
> 	if face!=Face.WATCHER:
> 		_lens.rotation.x = 0
> 	if soft:
> 		recoil += .52
> 		roll = 0.0
> 	_lens.position = Vector3(offset.x+kick,aim.x+offset.y+kick*.46,-aim.y-1.55*(1.0-rush)-recoil)
> 	_lens.rotation.z = roll
> 	_key.position = Vector3(-.38+.18*rush,aim.x+.21,-aim.y-.16)
> 	_key.light_energy = (.99+kick*10.0)*fade
> 	_image.modulate.a = fade*(.63 if soft else 1.0)
> 	_shade.modulate.a = smoothstep(-float(shot[4]),-.015,t)*(.28 if soft else .85)*fade
> 	_fx.set_shader_parameter("shock",0.0 if soft else rush*fade)
> '@ | Set-Content -Encoding utf8 -LiteralPath 'scripts/startle.gd'`
>
> <details><summary>Explored a file</summary>
>
> - Read `./scripts/shift.gd`
>
> </details>
>
> - Wrote `./scripts/shift.gd` (+1 -1)
>
> <details><summary>Explored a file</summary>
>
> - Read `./tests/encounters.gd`
>
> </details>
>
> - Ran `@'
> extends SceneTree
> ## Reproducible in-engine portraits, using the actual first-person camera and actors.
> ## Freeze navigation for staging. Keep the production lighting, rigs, HUD and post effects.
> const Actor := preload("res://scripts/ai/hunter.gd")
> const Phase := preload("res://scripts/brood.gd").Phase
> var app
> var game
> var dir := "res://evidence/current/"
> var args := OS.get_cmdline_user_args()
> var failed := 0
> const Startle := preload("res://scripts/startle.gd")
> const K := preload("res://ui/kit.gd")
> const NAMES := ["TAKLİTÇİ","KÖR AVCI","GÖZETLEYİCİ","KIRICI","GÖVDE SÜRÜNGENİ","PAS ZALİMİ","SKITTER","MATRIARCH"]
> const FACES := [Startle.Face.MIMIC,Startle.Face.LISTENER,Startle.Face.WATCHER,Startle.Face.BREACHER,
> 	Startle.Face.CRAWLER,Startle.Face.BRUTE,Startle.Face.INSECT,Startle.Face.QUEEN]
> var cut: ColorRect
> var slate: Control
> var title: Label
> var chapter: Label
> var movie := false
> const POSES := [
> 	# Player on deck, distance, height to aim at, camera yaw, creature yaw offset.
> 	[Vector3(-80,0,-28),2.37,1.26,0.0,.26],
> 	[Vector3(104,0,21),2.25,1.06,PI,-.24],
> 	[Vector3(-48,6,-64),1.89,2.57,PI/2,.16],
> 	[Vector3(0,0,-58),2.47,1.35,0.0,-.29],
> 	[Vector3(54,-6,-32),1.95,.84,-PI/2,.32],
> 	[Vector3(-59,-6,48),2.54,1.32,-PI/2,.19],
> 	[Vector3(-104,0,-21),1.48,.43,0.0,-.26],
> 	[Vector3(0,0,85),3.28,1.87,PI,-.17],
> ]
>
> func _initialize() -> void:
> 	call_deferred("_run")
>
> func frames(count: int) -> void:
> 	for i in count:
> 		await RenderingServer.frame_post_draw
>
> func snap(id: String) -> void:
> 	if root.get_texture().get_image().save_png(dir+id+".png")!=OK:
> 		failed += 1
>
> func _run() -> void:
> 	if "--before" in args:
> 		dir += "before/"
> 	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
> 	app = preload("res://scenes/main.tscn").instantiate()
> 	root.add_child(app)
> 	movie = "--reel" in args
> 	if movie:
> 		cut = ColorRect.new()
> 		slate = Control.new()
> 		var film := CanvasLayer.new()
> 		film.layer = 36
> 		root.add_child(film)
> 		film.add_child(slate)
> 		slate.position = Vector2(45,518)
> 		K.box(slate,Rect2(0,0,400,103),Color("060d10e8"))
> 		K.box(slate,Rect2(0,0,5,103),K.AMBER)
> 		chapter = K.label(slate,Rect2(22,7,355,32),"",K.MONO,18,K.AMBER)
> 		title = K.label(slate,Rect2(20,36,370,58),"",K.HEAD,44)
> 		slate.hide()
> 		film.add_child(cut)
> 		cut.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
> 		cut.color = Color.BLACK
> 		AudioServer.set_bus_volume_db(0,linear_to_db(.84))
> 		await frames(3)
> 	elif "--after" in args:
> 		app.menu.settings()
> 		await frames(6)
> 		snap("settings")
> 		app.menu.home()
> 	app.handle("solo")
> 	for i in 240:
> 		await physics_frame
> 		if app.stage=="active":
> 			break
> 	if app.stage!="active":
> 		quit(1)
> 		return
> 	game = app.shift
> 	game.preferences(.0024,true,false)
> 	game.me.grace = 999
> 	game.hunters.set_physics_process(false)
> 	game.set_physics_process(false)
> 	game.brood.record_left = 0.0
> 	game.brood.phase = Phase.HUNT
> 	for actor in game.hunters.actors:
> 		actor.transition(Actor.Mode.DORMANT)
> 	await frames(10)
> 	for i in POSES.size():
> 		await portrait(i)
> 	print("Captured eight rigs, failures=",failed)
> 	await frames(18)
> 	app.handle("leave")
> 	app._ambience.stop()
> 	app._ambience.stream = null
> 	await create_timer(.45).timeout
> 	await frames(10)
> 	quit(1 if failed else 0)
>
> func portrait(kind: int) -> void:
> 	var actor: Actor = game.hunters.actors.filter(func(a): return a.kind==kind)[0]
> 	var row: Array = POSES[kind]
> 	var eye: Vector3 = row[0]
> 	var here := eye+Vector3.FORWARD.rotated(Vector3.UP,row[3])*float(row[1])
> 	game.set_process(true)
> 	if movie:
> 		chapter.text = "USV-04    /    %02d  /  08" % (kind+1)
> 		title.text = NAMES[kind]
> 	game.me.position = eye+Vector3.UP*.01
> 	game.me._aim = Vector2(row[3],atan2(row[2]-1.62,row[1]))
> 	game.me.weapon = 0
> 	game.me.ammo = 12
> 	game.me.lit = true
> 	game.brood.phase = Phase.DUEL if kind==Actor.Kind.MATRIARCH else Phase.HUNT
> 	game._guide()
> 	game.startle.rest = 999
> 	actor.position = here+Vector3.UP*actor.hover
> 	actor.rotation.y = row[3]+PI+row[4]
> 	actor.transition(Actor.Mode.STALK if kind!=Actor.Kind.MIMIC else Actor.Mode.CHASE)
> 	actor.velocity = 0.0
> 	if movie:
> 		await frames(3)
> 		slate.show()
> 		for frame in 13:
> 			cut.color.a = 1.0-smoothstep(0,12,frame)
> 			await frames(1)
> 		await frames(29)
> 	else:
> 		await frames(24)
> 	snap(Actor.FILES[kind])
> 	if "--before" not in args:
> 		# The montage pairs each hunter with its independent hallucination.
> 		# Ignore normal combat/cooldown checks only in this recording harness.
> 		if movie:
> 			await frames(17)
> 			slate.hide()
> 		game.set_process(false)
> 		var s: Startle = game.startle
> 		s._trigger("take_%d"%kind,FACES[kind])
> 		var shot: Array = Startle.SHOTS[FACES[kind]]
> 		var peak := ceili((float(shot[4])+float(shot[5]))*30.0/s._speed)
> 		for frame in 44:
> 			s._animate(1.0/30.0)
> 			await frames(1)
> 			if frame == peak:
> 				snap(Actor.FILES[kind]+"_impact")
> 			if s.face < 0:
> 				break
> 		if s.face!=-1:
> 			failed += 1
> 			s.cancel()
> 		if movie:
> 			for frame in 12:
> 				cut.color.a = smoothstep(0,11,frame)
> 				await frames(1)
> 			await frames(5)
> 	actor.transition(Actor.Mode.DORMANT)
> '@ | Set-Content -Encoding utf8 -LiteralPath 'tests/encounters.gd'`
>
> <details><summary>Explored 3 files</summary>
>
> - Read `./scripts/startle.gd`
> - Read `./scripts/startle.gd`
> - Read `./scripts/startle.gd`
>
> </details>
>
> - Ran `@'
> extends Node
> ## Local hallucinations. No colliders, RPC, input capture or modifications to player aim.
> const Sound := preload("res://scripts/sound.gd")
> const Phase := preload("res://scripts/brood.gd").Phase
> enum Face { LISTENER, INSECT, MIMIC, QUEEN, WATCHER, BREACHER, CRAWLER, BRUTE }
> enum Intensity { FULL, REDUCED, OFF }
> # Each rig has a lens position, attack direction, inhale time, travel and hold.
> const SHOTS := [
> 	[preload("res://assets/models/blind_stalker.glb"),"rupture",Vector2(1.35,1.13),Vector2(.38,.12),.32,.19,.34,"ffcbb9"],
> 	[preload("res://assets/models/skitter.glb"),"rattle",Vector2(.36,1.04),Vector2(.06,.83),.17,.14,.26,"b2e9ff"],
> 	[preload("res://assets/models/mimic_warden.glb"),"split",Vector2(1.84,.72),Vector2(-.79,-.08),.43,.19,.40,"ff975a"],
> 	[preload("res://assets/models/matriarch.glb"),"hive_cry",Vector2(1.84,1.50),Vector2(-.22,.49),.38,.24,.48,"f7b4a1"],
> 	[preload("res://assets/models/ceiling_watcher.glb"),"lens_snap",Vector2(-.45,.98),Vector2(0,-1.12),.22,.17,.33,"97ccff"],
> 	[preload("res://assets/models/breacher.glb"),"iron_bite",Vector2(1.94,.98),Vector2(.69,-.37),.29,.23,.36,"ffab75"],
> 	[preload("res://assets/models/hull_crawler.glb"),"hull_scrape",Vector2(.78,1.15),Vector2(-.52,.78),.18,.15,.29,"a1e8da"],
> 	[preload("res://assets/models/rust_brute.glb"),"boiler",Vector2(1.99,1.12),Vector2(-.28,-.62),.46,.25,.47,"ff804a"],
> ]
> var intensity := Intensity.FULL
> var _event := ""
> var _animators: Array[AnimationPlayer] = []
> var fired := {}
> var rest := 0.0
> var face := -1
> var age := 0.0
> var impact := false
> # Draw without replacement. The bag, timing and audio are local to the player.
> var _rng := RandomNumberGenerator.new()
> var _bag: Array[int] = []
> var _last := -1
> var _anchor := Vector3.INF
> var _travel := 0.0
> var _next_distance := 0.0
> var _on_feed := false
> var _monitor_delay := -1.0
> var _side := 1.0
> var _speed := 1.0
> var _slant := 0.0
> var _pitch := 1.0
> var _stage := SubViewport.new()
> var _lens := Camera3D.new()
> var _key := OmniLight3D.new()
> var _models: Array[Node3D] = []
> var _fx: ShaderMaterial
> var _image := TextureRect.new()
> var _shade := ColorRect.new()
> var _voice: AudioStreamPlayer
>
> func setup(layer: CanvasLayer, post: ColorRect) -> void:
> 	_rng.randomize()
> 	_next_distance = _rng.randf_range(8.0,25.0)
> 	_fx = post.material
> 	_stage.own_world_3d = true
> 	_stage.transparent_bg = true
> 	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
> 	add_child(_stage)
> 	_lens.rotation.y = PI
> 	_lens.fov = 61.0
> 	_lens.near = .025
> 	_stage.add_child(_lens)
> 	_stage.add_child(_key)
> 	_key.omni_range = 2.4
> 	_key.shadow_enabled = true
> 	var rim := OmniLight3D.new()
> 	_stage.add_child(rim)
> 	rim.position = Vector3(.86,1.27,.3)
> 	rim.light_color = Color("42d1da")
> 	rim.light_energy = 3.8
> 	rim.omni_range = 3.0
> 	for shot: Array in SHOTS:
> 		var rig := (shot[0] as PackedScene).instantiate() as Node3D
> 		_stage.add_child(rig)
> 		for mesh: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
> 			for i in mesh.mesh.get_surface_count():
> 				var mat := mesh.get_active_material(i).duplicate() as StandardMaterial3D
> 				preload("res://scripts/ai/hunter.gd").finish_skin(mat)
> 				if mat.emission_enabled:
> 					mat.emission_energy_multiplier = .27
> 					if _models.size() == Face.QUEEN:
> 						mat.emission = Color("f03812")
> 						mat.albedo_color = Color("9f1805")
> 				mesh.set_surface_override_material(i,mat)
> 		_animators.append(rig.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer)
> 		rig.hide()
> 		_models.append(rig)
> 	_shade.color = Color("030609")
> 	_image.texture = _stage.get_texture()
> 	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
> 	for control: Control in [_shade,_image]:
> 		layer.add_child(control)
> 		layer.move_child(control,post.get_index())
> 		control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
> 		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
> 		control.hide()
>
> func quality(fast: bool) -> void:
> 	_key.shadow_enabled = not fast
> 	_stage.size = Vector2i(768,432) if fast else Vector2i(1280,720)
>
> func cancel() -> void:
> 	if face < 0:
> 		return
> 	if is_instance_valid(_voice):
> 		_voice.stop()
> 		_voice.queue_free()
> 	_end()
>
> func _end() -> void:
> 	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
> 	_animators[face].stop()
> 	_models[face].hide()
> 	_image.hide()
> 	_shade.hide()
> 	_fx.set_shader_parameter("shock",0.0)
> 	face = -1
> 	impact = false
>
> func _draw() -> int:
> 	if _bag.is_empty():
> 		for i in SHOTS.size():
> 			_bag.append(i)
> 	var index := _rng.randi_range(0,_bag.size()-1)
> 	if _bag[index] == _last:
> 		index = (index+_rng.randi_range(1,_bag.size()-1)) % _bag.size()
> 	_last = _bag[index]
> 	_bag.remove_at(index)
> 	return _last
>
> func tick(dt: float, pos: Vector3, phase: int, camera_feed: bool, danger: float) -> void:
> 	rest = maxf(0.0,rest-dt)
> 	var distance := pos.distance_to(_anchor) if _anchor.is_finite() else 0.0
> 	_anchor = pos
> 	var safe := intensity != Intensity.OFF and phase < Phase.DUEL and danger <= .65
> 	# One roll on entering CCTV. Switching channels does not reroll the chance.
> 	if camera_feed != _on_feed:
> 		_on_feed = camera_feed
> 		_monitor_delay = -1.0
> 		if camera_feed and safe and rest <= 0.0 and _rng.randf() < .52:
> 			_monitor_delay = _rng.randf_range(1.35,4.8)
> 	if face >= 0:
> 		if not safe or ((_event == "monitor") != camera_feed):
> 			cancel()
> 		else:
> 			_animate(dt)
> 		return
> 	if not safe or rest > 0.0:
> 		_monitor_delay = -1.0
> 		return
> 	if camera_feed:
> 		if _monitor_delay >= 0.0:
> 			_monitor_delay -= dt
> 			if _monitor_delay <= 0.0:
> 				_monitor_delay = -1.0
> 				_trigger("monitor",_draw())
> 		return
> 	# Travel, not frame count, sets the odds. Ignore network corrections and warps.
> 	if phase <= Phase.LOG or distance > 3.0 or distance < .0001:
> 		return
> 	_travel += distance
> 	if _travel >= _next_distance:
> 		_trigger("passage",_draw())
>
> func _trigger(event: String, which: int) -> void:
> 	_event = event
> 	fired[which] = int(fired.get(which,0))+1
> 	face = which
> 	age = 0.0
> 	impact = false
> 	_travel = 0.0
> 	_next_distance = _rng.randf_range(12.0,54.0)
> 	rest = _rng.randf_range(26.0,58.0)
> 	_side = -1.0 if _rng.randi_range(0,1) else 1.0
> 	_speed = _rng.randf_range(.91,1.16)
> 	_slant = _rng.randf_range(-.32,.32)
> 	_pitch = _rng.randf_range(.89,1.12)
> 	var shot: Array = SHOTS[face]
> 	_voice = Sound.flat(self,"intake",-5.0 if intensity==Intensity.FULL else -13.0)
> 	_voice.pitch_scale = clampf(.32*_speed/float(shot[4]),.72,1.5)
> 	_models[face].show()
> 	var animator := _animators[face]
> 	animator.play("Idle",0.0,1.85)
> 	animator.seek(0.0,true)
> 	_key.light_color = Color(shot[7])
> 	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
> 	_shade.show()
> 	_animate(0.0)
>
> func _animate(dt: float) -> void:
> 	age += dt*_speed
> 	var shot: Array = SHOTS[face]
> 	var t := age-float(shot[4])
> 	var hold: float = shot[6]
> 	if t >= hold+.25:
> 		_end()
> 		return
> 	var soft := intensity==Intensity.REDUCED
> 	if t >= 0.0 and not impact:
> 		impact = true
> 		_image.show()
> 		_voice = Sound.flat(self,shot[1],-14.0 if soft else -4.5)
> 		_voice.pitch_scale = _pitch
> 	var rush := 1.0-pow(1.0-clampf(t/float(shot[5]),0,1),3)
> 	var fade := 1.0-smoothstep(hold,hold+.25,t)
> 	var aim: Vector2 = shot[2]
> 	var offset: Vector2 = shot[3]*(1.0-rush)
> 	offset.x = offset.x*_side+_slant*(1.0-rush)
> 	var kick := 0.0 if soft else sin(t*52.0)*.022*fade
> 	var roll := offset.x*.47+kick*2.1+_slant*.24*rush
> 	var recoil := .16*(1.0-fade)
> 	match face:
> 		Face.WATCHER:
> 			roll += (1.0-rush)*1.38
> 			offset.y -= .13*rush
> 			_lens.rotation.x = .21
> 		Face.INSECT,Face.CRAWLER:
> 			# The second snap closes the jaws against the lens after the jump.
> 			recoil -= .087*sin(PI*smoothstep(.10,.31,t))
> 			offset.y -= .19*sin(PI*rush)
> 		Face.BREACHER,Face.BRUTE:
> 			offset.y += .056*sin(PI*smoothstep(.17,.41,t))
> 			roll -= .12*rush
> 		Face.QUEEN:
> 			roll += .35*smoothstep(0.0,.52,t)
> 			recoil -= .093*smoothstep(.22,.45,t)
> 		Face.MIMIC:
> 			roll += .32*sin(PI*smoothstep(.09,.35,t))
> 	if face!=Face.WATCHER:
> 		_lens.rotation.x = 0
> 	if soft:
> 		recoil += .52
> 		roll = 0.0
> 	_lens.position = Vector3(offset.x+kick,aim.x+offset.y+kick*.46,-aim.y-1.55*(1.0-rush)-recoil)
> 	_lens.rotation.z = roll
> 	_key.position = Vector3(-.38+.18*rush,aim.x+.21,-aim.y-.16)
> 	_key.light_energy = (.99+kick*10.0)*fade
> 	_image.modulate.a = fade*(.63 if soft else 1.0)
> 	_shade.modulate.a = smoothstep(-float(shot[4]),-.015,t)*(.28 if soft else .85)*fade
> 	_fx.set_shader_parameter("shock",0.0 if soft else rush*fade)
> '@ | Set-Content -Encoding utf8 -LiteralPath 'scripts/startle.gd'`
>
> - Ran `Get-Date ; Get-Content ui/menu.gd -TotalCount 58; Get-ChildItem assets/sector192*; Get-ChildItem -Name $env:USERPROFILE/.android | Where-Object {$_ -like '*shift*'}; Get-Content scripts/shift.gd | Select-String 'startle.tick' -Context 1,0; Get-ChildItem -Name $env:LOCALAPPDATA/Android/Sdk/build-tools/36.1.0 | Select-String 'apksigner'`
>
> </details>
>
> Jumpscare sistemi artık sekiz yaratığın hepsini göstermeden aynı yaratığı tekrar seçmiyor. Yaklaşma yönü, hızı, ses tonu ve bekleme süresi de değişiyor. Oyuncu gerçek bir saldırıyla karşılaştığında veya bir mekanizmayı kullanırken görüntüyü kapatan efekt kesiliyor. Şimdi bu kuralları test edip Android paketini imzalayacağım.
>
> <details><summary>Ran 6 commands</summary>
>
> - Ran `@'
> param(
>     [string]$Godot = "Godot_v4.7.2-stable_win64_console.exe",
>     [switch]$AndroidOnly,
>     [switch]$WindowsOnly
> )
> $ErrorActionPreference = 'Stop'
> if ($AndroidOnly -and $WindowsOnly) { throw 'Choose one platform or omit both switches.' }
> Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
> $destination = New-Item -ItemType Directory -Force -Path build/DeadCurrent
> $java = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.21.9-hotspot'
> if (-not (Test-Path -LiteralPath $java)) { $java = $env:JAVA_HOME }
> function Export-ShiftPackage([string]$preset, [string]$name) {
>     $path = Join-Path $destination.FullName "ShiftEnd-1.2.0-$name"
>     & $Godot --headless --path . --export-release $preset $path
>     if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $path)) { throw "Failed export $preset" }
>     Get-FileHash -Algorithm SHA256 -LiteralPath $path | Format-List
> }
> if (!$AndroidOnly) { Export-ShiftPackage 'Windows Desktop' 'Windows-x64.exe' }
> if ($WindowsOnly) { return }
>
> # One signing identity per game. Keep key material outside this repository.
> $folder = Join-Path $env:USERPROFILE '.android\ShiftEnd04-release'
> $store = Join-Path $folder 'shiftend.p12'
> $secret = [REDACTED_SECRET] $folder 'signing.dpapi'
> $aliasName = 'shiftend'
> if (!(Test-Path -LiteralPath $folder)) {
>     New-Item -ItemType Directory -Path $folder | Out-Null
>     $sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
>     & icacls.exe $folder /inheritance:r /grant:r ("*" + $sid + ":(OI)(CI)F") | Out-Null
>     if ($LASTEXITCODE) { throw 'Cannot protect the signing directory.' }
>     $random = New-Object byte[] 32
>     $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
>     $rng.GetBytes($random)
>     $rng.Dispose()
>     ConvertTo-SecureString -String ([Convert]::ToBase64String($random)) -AsPlainText -Force |
>         ConvertFrom-SecureString | Set-Content -LiteralPath $secret
>     $newKey = $true
> }
> $credential = [System.Management.Automation.PSCredential]::new($aliasName, (Get-Content -LiteralPath $secret | ConvertTo-SecureString))
> try {
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $credential.GetNetworkCredential().Password
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $store
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $aliasName
>     if ($newKey) {
>         & "$java\bin\keytool.exe" -genkeypair -storetype PKCS12 -keystore $store -alias $aliasName -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Shift End" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -keypass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
>         if ($LASTEXITCODE) { throw 'Failed to create signing key.' }
>     }
>     if (!(Test-Path -LiteralPath $store)) { throw 'Restore the original signing key before releasing an update.' }
>     Export-ShiftPackage 'Android' 'Android.apk'
> } finally {
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $null
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $null
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $null
> }
> '@ | Set-Content -Encoding utf8 -LiteralPath 'tools/release.ps1'`
> - Ran `Test-Path ui/touch.gd; Get-Content scripts/shift.gd | Select-String -SimpleMatch 'and me.progress' ; Get-Content tests/encounters.gd -TotalCount 70; $PSVersionTable.PSVersion.ToString()`
> - Ran `.\tools\release.ps1 -AndroidOnly > build/current-android.log 2>&1; Get-Content build/current-android.log | Select-String 'error|fail|warn' | Select-Object -First 12; Get-Content build/current-android.log -Tail 8`
> - Ran `$emulator = "$env:LOCALAPPDATA/Android/Sdk/emulator/emulator.exe"; $p = Start-Process -FilePath $emulator -ArgumentList '-avd Pixel_6 -no-window -read-only -no-snapshot -no-boot-anim -no-audio -gpu swiftshader -port 5584 -cores 4 -memory 3072 -no-metrics' -RedirectStandardOutput "$PWD/build/avd-out.log" -RedirectStandardError "$PWD/build/avd-err.log" -WindowStyle Hidden -PassThru; $p.Id`
> - Ran `Get-Content build/avd-err.log -Tail 5; Get-Content build/avd-out.log -Tail 6; adb devices; Get-Content build/current-android.log -Tail 6; Get-Content scripts/ai/hunter.gd | Select-String 'finish_skin|normal' -Context 1,2 | Select-Object -First 8; Get-Date`
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --import > build/current-import.log 2>&1; Get-Content build/current-import.log | Select-String 'error|warn' | Select-Object -First 8; Get-Content build/avd-out.log -Tail 3; adb devices`
>
> </details>
>
> <details><summary>Explored a file, ran 8 commands</summary>
>
> <details><summary>Explored 3 files</summary>
>
> - Read `./tests/mist.gd`
> - Read `./tests/mist.gd`
> - Read `./tests/mist.gd`
>
> </details>
>
> - Ran `@'
> extends SceneTree
>
> const Startle := preload("res://scripts/startle.gd")
> const Phase := preload("res://scripts/brood.gd").Phase
> var failures := 0
> var shots := false
>
> func _initialize() -> void:
> 	call_deferred("_run")
>
> func check(ok: bool, label: String) -> void:
> 	if not ok:
> 		failures += 1
> 		push_error(label)
>
> func snap(label: String) -> void:
> 	if not shots:
> 		return
> 	for frame in 4:
> 		await RenderingServer.frame_post_draw
> 	var dir := "res://evidence/current/fast/" if "--performance" in OS.get_cmdline_user_args() else "res://evidence/current/tests/"
> 	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
> 	check(root.get_texture().get_image().save_png(dir+label+".png")==OK,"save "+label)
>
> func _run() -> void:
> 	shots = "--shots" in OS.get_cmdline_user_args()
> 	var app := preload("res://scenes/main.tscn").instantiate()
> 	root.add_child(app)
> 	await snap("menu")
> 	app.handle("solo")
> 	for i in 240:
> 		await physics_frame
> 		if app.stage=="active":
> 			break
> 	if app.stage!="active":
> 		quit(1)
> 		return
> 	var game = app.shift
> 	game.me.grace = 999
> 	game.preferences(.0024,true,"--performance" in OS.get_cmdline_user_args())
> 	for i in 18:
> 		await physics_frame
> 	await snap("bridge")
> 	game.set_process(false)
> 	for i in 6:
> 		var next: int = game._next_fuse()
> 		check(next>=0 and not game.taken.has(next),"reachable fuse %d" % i)
> 		game.taken[next] = true
> 	game.taken.clear()
> 	game._fuse_goal = -1
> 	var s: Startle = game.startle
> 	# Deterministic timing in tests only. Live sessions use a per-player RNG.
> 	s._rng.seed = 2791
> 	s._next_distance = 14.0
> 	s.rest = 0.0
> 	s.fired.clear()
> 	for i in 120:
> 		s.tick(.1,Vector3(i,0,16),Phase.PUMP,false,1.0)
> 	check(s.face==-1 and s.fired.is_empty(),"no hallucinations in combat")
> 	for i in 120:
> 		s.tick(.1,Vector3(i,0,16),Phase.DUEL,false,0)
> 	check(s.face==-1 and s.fired.is_empty(),"boss battle protected")
> 	s.tick(65,Vector3.ZERO,Phase.PUMP,false,0)
> 	s.tick(65,Vector3.ZERO,Phase.PUMP,false,0)
> 	check(s.face==-1,"waiting and teleports don't trigger events")
> 	var order: Array[int] = []
> 	var delays: Array[float] = []
> 	var pos := Vector3.ZERO
> 	for pass_id in 8:
> 		for i in 60:
> 			pos.x += 1.0
> 			s.tick(.2,pos,Phase.HUNT,false,0)
> 			if s.face >= 0:
> 				break
> 		check(s.face >= 0 and s.face not in order,"unique draw %d" % pass_id)
> 		if s.face < 0:
> 			break
> 		order.append(s.face)
> 		check(s.rest >= 26 and s.rest <= 58,"rest range")
> 		delays.append(s.rest)
> 		for i in 24:
> 			s.tick(.033,pos,Phase.HUNT,false,0)
> 			if shots:
> 				await RenderingServer.frame_post_draw
> 			if s.impact:
> 				break
> 		check(s.impact and s._image.visible,"impact")
> 		await snap("impact_%d" % s.face)
> 		for i in 32:
> 			s.tick(.033,pos,Phase.HUNT,false,0)
> 		check(s.face==-1 and not s._image.visible,"clear overlay")
> 		s.tick(5.0,pos,Phase.PUMP,true,0)
> 		check(s.face==-1,"cooldown")
> 		s.tick(60,pos,Phase.HUNT,false,0)
> 	check(s.fired.size()==8,"all eight encounters")
> 	check(delays.max()!=delays.min(),"cooldown varies")
> 	if order.size()==8:
> 		check(s._draw()!=order.back(),"no back-to-back at shuffle boundary")
> 	print("Draw order ",order,", varied rest ",delays)
> 	var monitor_misses := 0
> 	var monitor_hits := 0
> 	for trial in 24:
> 		s.rest = 0
> 		s.tick(.01,pos,Phase.PUMP,true,0)
> 		check(s.face==-1,"no instant CCTV jump")
> 		s.tick(5,pos,Phase.PUMP,true,0)
> 		if s.face >= 0:
> 			monitor_hits += 1
> 		else:
> 			monitor_misses += 1
> 		s.tick(.01,pos,Phase.PUMP,false,0)
> 		check(s.face==-1,"leaving feed cancels")
> 	check(monitor_hits>0 and monitor_misses>0,"CCTV is probabilistic")
> 	s._trigger("passage",Startle.Face.LISTENER)
> 	game.lock(true)
> 	check(s.face==-1,"pause cancels")
> 	game.lock(false)
> 	s.fired.clear()
> 	s.rest = 0
> 	s._next_distance = .5
> 	game.preferences(.0024,true,false,Startle.Intensity.OFF)
> 	s.tick(.1,pos+Vector3.RIGHT,Phase.PUMP,false,.0)
> 	check(s.face==-1 and s.fired.is_empty(),"disabled mode")
> 	game.preferences(.0024,true,false,Startle.Intensity.REDUCED)
> 	s.tick(.1,pos,Phase.PUMP,false,.0)
> 	for i in 20:
> 		s.tick(.033,pos,Phase.PUMP,false,0)
> 		if s.impact:
> 			break
> 	check(s.impact and s._shade.modulate.a<.3 and s._lens.rotation.z==0,"reduced mode")
> 	s.tick(.01,Vector3(0,0,16),Phase.PUMP,false,.92)
> 	check(s.face==-1 and not s._shade.visible,"danger interrupts an active scare")
> 	game.preferences(.0024,true,"--performance" in OS.get_cmdline_user_args())
> 	game.set_process(true)
> 	if shots:
> 		game.me.position = Vector3(-104,.05,-18)
> 		for i in 24:
> 			await physics_frame
> 		await snap("ballast_lane")
> 	app.handle("leave")
> 	app._ambience.stop()
> 	await create_timer(.35).timeout
> 	print("Mist checks completed, failures=",failures)
> 	quit(1 if failures else 0)
> '@ | Set-Content -Encoding utf8 -LiteralPath 'tests/mist.gd'`
>
> - Ran `Get-Process -Name *emulator*,*qemu*,adb -ErrorAction SilentlyContinue | Select-Object Id,Name; Get-Content build/avd-err.log -Tail 8; Get-Content build/avd-out.log -Tail 6; adb devices; Get-Content build/current-import.log -Tail 4; Get-Date; Get-Content scripts/ai/hunter.gd | Select-String 'func finish_skin' -Context 0,26; Get-Content scripts/session.gd | Select-String 'touch'`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> & "$bt/aapt.exe" dump badging $apk | Select-String 'package:|native-code|application-label:|launchable-activity|uses-permission|sdkVersion|orientation' | Select-Object -First 10; Invoke-ShiftAndroid install -r $apk; Invoke-ShiftAndroid shell am start -W -n "$id/com.godot.game.GodotApp"; Invoke-ShiftAndroid shell pidof $id`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 1500 --script res://tests/mist.gd > build/current-mist.log 2>&1; Get-Content build/current-mist.log -Tail 8; Get-Content build/current-mist.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 1800 --script res://tests/controls.gd > build/current-controls.log 2>&1; Get-Content build/current-controls.log -Tail 8; Get-Content build/current-controls.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --script res://tools/environment_check.gd > build/current-nav.log 2>&1; Get-Content build/current-nav.log -Tail 8; Get-Content build/current-nav.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --script res://scripts/ai/verify_hunters.gd > build/current-ai.log 2>&1; Get-Content build/current-ai.log -Tail 8; Get-Content build/current-ai.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `Get-Date; Get-ChildItem build/DeadCurrent | Select-Object Name, Length; Get-Content build/avd-out.log -Tail 5; Get-Process -Name adb -ErrorAction SilentlyContinue | Select-Object Id,CPU,StartTime -First 14; Get-Command adb; Get-ChildItem -Name evidence/current; Get-Content ui/touch.gd -TotalCount 40`
>
> </details>
>
> Sekiz yaratığın yeni modelleri hazır. Çene, göz ve uzuv animasyonlarını yeniledik. Haritadaki 1.049 rota kontrolü, yaratık davranışları ve rastgele jumpscare testleri geçti. İmzalı APK’yı Android emülatöründe açıp menüleri ve dokunmatik kontrolleri deniyorum.
>
> <details><summary>Ran 9 commands</summary>
>
> - Ran `adb -s emulator-5584 shell getprop sys.boot_completed; adb -s emulator-5584 shell pidof com.aicommands79.shiftend04; adb -s emulator-5584 shell pm path com.aicommands79.shiftend04; Get-CimInstance Win32_Process -Filter "Name='adb.exe'" | Select-Object -Property ProcessId,CommandLine; Get-Content build/avd-err.log -Tail 4`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid install --no-incremental -r $apk; if (!$LASTEXITCODE){ Invoke-ShiftAndroid shell am start -W -n "$id/com.godot.game.GodotApp"; Invoke-ShiftAndroid shell pidof $id }`
> - Ran `$argList="--write-movie build/current.avi --no-focus --disable-vsync --fixed-fps 30 --resolution 1280x720 --path . --quit-after 1400 --script res://tests/encounters.gd -- --reel"; $p=Start-Process -FilePath (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source -ArgumentList $argList -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput build/current_movie.log -RedirectStandardError build/current_movie.err; Get-Content build/current_movie.log -Tail 9; Get-Content build/current_movie.err -First 12; $p.ExitCode`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> & "$bt/aapt2.exe" dump badging $apk | Select-String 'package:|native-code|application-label:|launchable-activity|uses-permission|sdkVersion|orientation' | Select-Object -First 10; Get-Content build/current_movie.err -Tail 8; Get-Content tools/check.ps1 | Select-Object -First 70; Get-Content ui/touch.gd | Select-Object -Skip 38 -First 75`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> & "$bt/aapt2.exe" dump xmltree $apk --file AndroidManifest.xml | Select-String 'activity|GodotApp|android.intent|category|screenOri'; Get-Content build/current_movie.log -Tail 5; Get-ChildItem evidence/current -Name; (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory; Get-Content build/avd-err.log -Tail 4; Get-CimInstance Win32_Process -Filter "Name='adb.exe'" | Select-Object -Property ProcessId,CommandLine`
> - Ran `Get-Process -Name *godot*,*qemu* | Select-Object id, ProcessName, @{Name='MB'; Expression = {[int]($_.WorkingSet64/1MB)}}; Get-ChildItem evidence/current -Name; Get-Date; (Get-CimInstance Win32_OperatingSystem) | Select-Object TotalVisibleMemorySize,FreePhysicalMemory,FreeVirtualMemory; Get-Content tests/exercise.gd | Select-String 'fired|relay.+jump|startle'`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell wm size 720x1600; Invoke-ShiftAndroid shell wm density 280; Invoke-ShiftAndroid shell am start -W -n "$id/com.godot.game.GodotAppLauncher"; Start-Sleep -Seconds 8; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-menu.png; ffmpeg -y -loglevel error -i evidence/current/android-menu.png -vf scale=960:-2 build/android-menu.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "Godot|ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `Get-ChildItem evidence/current -Name; Get-ChildItem evidence/current/lanes -Name; Get-Content scripts/shift.gd | Select-String 'preferences\(' -Context 0,18; Get-Content build/current_movie.err -Tail 6; Get-Date -Format T; Get-Content OYNA.txt | Select-Object -Last 10; Select-String -Path ui/menu.gd -Pattern 'NIGHT|WATCH|04|LICENSE|JUMPSCARES'`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid devices; Invoke-ShiftAndroid shell pidof $id; Get-Content build/avd-err.log -Tail 4; Get-Content build/avd-out.log -Tail 5; Get-ChildItem evidence/current -Name; (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory; Get-Date -Format T`
>
> </details>
>
> Viewed 23 images
>
> <details><summary>Ran a command</summary>
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-menu.png; ffmpeg -y -loglevel error -i evidence/current/android-menu.png -vf scale=960:-2 build/android-menu.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> </details>
>
> 550 bölmenin 312’sine altı farklı koridor tasarımı yerleştirildi. Hareket, nişan ve etkileşimi aynı anda kullanan üç parmak testi geçti. Yeni modelleri ve jumpscare’ları oyun kamerasıyla 30 saniyelik bir videoya da kaydettim. Şimdi görüntülerde kadrajı ve aydınlatmayı kontrol ediyorum.
>
> <details><summary>Ran 11 commands</summary>
>
> - Ran `ffmpeg -v error -y -i evidence/current/mimic_warden_impact.png -i evidence/current/blind_stalker_impact.png -i evidence/current/ceiling_watcher_impact.png -i evidence/current/breacher_impact.png -i evidence/current/hull_crawler_impact.png -i evidence/current/rust_brute_impact.png -i evidence/current/skitter_impact.png -i evidence/current/matriarch_impact.png -filter_complex "[0]scale=576:324[a0];[1]scale=576:324[a1];[2]scale=576:324[a2];[3]scale=576:324[a3];[4]scale=576:324[a4];[5]scale=576:324[a5];[6]scale=576:324[a6];[7]scale=576:324[a7];[a0][a1][a2][a3][a4][a5][a6][a7]xstack=inputs=8:layout=0_0|576_0|0_324|576_324|0_648|576_648|0_972|576_972" -frames:v 1 build/check.jpg`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-menu.png; ffmpeg -y -loglevel error -i evidence/current/android-menu.png -vf scale=960:-2 build/android-menu.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell input tap 380 374; Start-Sleep -Seconds 13; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `ffmpeg -v error -y -i evidence/current/mimic_warden.png -i evidence/current/blind_stalker.png -i evidence/current/ceiling_watcher.png -i evidence/current/breacher.png -i evidence/current/hull_crawler.png -i evidence/current/rust_brute.png -i evidence/current/skitter.png -i evidence/current/matriarch.png -filter_complex "[0]scale=576:324[a0];[1]scale=576:324[a1];[2]scale=576:324[a2];[3]scale=576:324[a3];[4]scale=576:324[a4];[5]scale=576:324[a5];[6]scale=576:324[a6];[7]scale=576:324[a7];[a0][a1][a2][a3][a4][a5][a6][a7]xstack=inputs=8:layout=0_0|576_0|0_324|576_324|0_648|576_648|0_972|576_972" -frames:v 1 build/check.jpg`
> - Ran `ffmpeg -v error -y -i evidence/current/lanes/bloom.png -i evidence/current/lanes/hoist.png -i evidence/current/lanes/gantry.png -i evidence/current/lanes/pressure.png -i evidence/current/lanes/condenser.png -i evidence/current/lanes/intake.png -filter_complex "[0]scale=576:324[a0];[1]scale=576:324[a1];[2]scale=576:324[a2];[3]scale=576:324[a3];[4]scale=576:324[a4];[5]scale=576:324[a5];[a0][a1][a2][a3][a4][a5]xstack=inputs=6:layout=0_0|576_0|0_324|576_324|0_648|576_648" -frames:v 1 build/check.jpg`
> - Ran `ffmpeg -loglevel error -y -i build/current.avi -vf "scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p" -c:v libx264 -crf 17 -preset fast -threads 4 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 192k -af "afade=t=out:st=29.3:d=0.7" -movflags +faststart evidence/current/Dead-Current.mp4; ffprobe -v error -show_entries stream=codec_name,duration,width,height -of compact evidence/current/Dead-Current.mp4`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid shell "dumpsys meminfo $id | grep -E 'TOTAL|Graphics'"; Get-Date -Format T; Get-Content ui/menu.gd | Select-Object -Skip 120 -First 40; Get-Content scripts/session.gd | Select-String 'func _ready|func .*solo|func .*shift|loading|func handle' -Context 1,8; Get-Content build/current-android.log | Select-String 'KONUSMA|tests/|SonZil|LICENSE|OFL|.p12|tools/' | Select-Object -First 16`
> - Ran `Get-Content scripts/session.gd | Select-Object -Skip 248 -First 100; Get-Content ui/menu.gd | Select-Object -Skip 70 -First 50; Get-Content scripts/session.gd | Select-Object -First 98; Get-ChildItem -Name build/touch*.png; Get-Date -Format T`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Get-Content ui/menu.gd | Select-String 'func _reset|waiting' -Context 0,6; Get-Content scripts/session.gd | Select-Object -Skip 113 -First 74; Get-ChildItem build -Filter current-*.log | ForEach-Object Name; Get-Date -Format T; $appPid = Invoke-ShiftAndroid shell pidof $id; if ($appPid) { Invoke-ShiftAndroid logcat -d --pid=$appPid -t 200 | Select-Object -Last 5 }; Get-Content build/avd-err.log -Tail 2; Get-Content build/avd-out.log -Tail 4; (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory`
>
> </details>
>
> Android emülatöründe ilk sahne hazırlanırken ana menü ekranda uzun süre kaldı. Bu sırada oyunun çalıştığını göstermek için yükleme ekranı ekliyorum. GitHub için başka bir hedef belirtilmediğinden `ShiftEnd` adlı özel bir depo kullanacağım. Yalnızca APK ve EXE’yi sürüm dosyası olarak yükleyeceğim.
>
> <details><summary>Explored 3 files, ran 14 commands</summary>
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> <details><summary>Explored 4 files</summary>
>
> - Read `./ui/menu.gd`
> - Read `./scripts/session.gd`
> - Read `./project.godot`
> - Read `./ui/menu.gd`
>
> </details>
>
> - Ran `@'
> extends CanvasLayer
>
> const K := preload("res://ui/kit.gd")
> const S := preload("res://scripts/sound.gd")
>
> signal action(command: String)
> var page: String = ""
> var nick: String = "Operator"
> var host_ip: String = "127.0.0.1"
> var port: int = 7777
> var shade: int = 0
> var sensitivity: float = 0.0024
> var effects: bool = true
> var mobile := OS.has_feature("android") or OS.has_feature("ios") or "--touch" in OS.get_cmdline_user_args()
> var performance: bool = mobile
> var scares := 0
> const SCARE_LEVELS := ["FULL","REDUCED","OFF"]
> var volume: float = 0.8
> var roster: Dictionary
> var _screen: Control
> var _error: Label
> var _names: Array[Label] = []
> var _status: Array[Label] = []
> var _bars: Array[ColorRect] = []
> var _paints: Array[Button] = []
> var _ready_btn: Button
> var _launch: Button
> var _cfg := ConfigFile.new()
> var _last_page: String = "home"
>
> func _ready() -> void:
> 	layer = 20
> 	if _cfg.load("user://lobby.cfg") == OK:
> 		nick = str(_cfg.get_value("profile","name",nick)).left(16)
> 		host_ip = str(_cfg.get_value("network","ip",host_ip)).left(80)
> 		port = clampi(int(_cfg.get_value("network","port",port)),1,65535)
> 		shade = clampi(int(_cfg.get_value("profile","shade",0)),0,3)
> 		volume = clampf(float(_cfg.get_value("settings","volume",volume)),0.0,1.0)
> 		sensitivity = clampf(float(_cfg.get_value("settings","look",sensitivity)),.0005,.006)
> 		effects = bool(_cfg.get_value("settings","effects",true))
> 		scares = clampi(int(_cfg.get_value("settings","scares",0)),0,2)
> 		performance = bool(_cfg.get_value("settings","performance",mobile))
> 	if "--touch" in OS.get_cmdline_user_args():
> 		performance = true
> 	if "--performance" in OS.get_cmdline_user_args():
> 		performance = true
> 	_audio()
>
> func save() -> void:
> 	if "--touch" in OS.get_cmdline_user_args():
> 		return
> 	if OS.get_cmdline_user_args().has("--qa") or OS.get_cmdline_user_args().has("--reel") or DisplayServer.get_name()=="headless":
> 		return
> 	_cfg.set_value("profile","name",nick)
> 	_cfg.set_value("profile","shade",shade)
> 	_cfg.set_value("network","ip",host_ip)
> 	_cfg.set_value("network","port",port)
> 	_cfg.set_value("settings","volume",volume)
> 	_cfg.set_value("settings","look",sensitivity)
> 	_cfg.set_value("settings","effects",effects)
> 	_cfg.set_value("settings","performance",performance)
> 	_cfg.set_value("settings","scares",scares)
> 	_cfg.save("user://lobby.cfg")
>
> func _audio() -> void:
> 	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume)))
>
> func _reset(which: String, backdrop: bool = true) -> void:
> 	page = which
> 	if is_instance_valid(_screen):
> 		_screen.visible = false
> 		_screen.queue_free()
> 	_screen = Control.new()
> 	_screen.size = Vector2(1440,810)
> 	add_child(_screen)
> 	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
> 	if backdrop:
> 		var art := TextureRect.new()
> 		art.texture = preload("res://ui/title.png")
> 		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
> 		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
> 		art.size = _screen.size
> 		var fx := ShaderMaterial.new()
> 		fx.shader = preload("res://shaders/title.gdshader")
> 		fx.set_shader_parameter("dim",0.0 if page == "home" else .44)
> 		art.material = fx
> 		_screen.add_child(art)
> 	else:
> 		K.box(_screen,Rect2(0,0,1440,810),Color("080d0fd9"))
> 	_error = K.label(_screen,Rect2(101,749,1220,35),"",K.MONO,18,K.AMBER)
>
> func clear() -> void:
> 	page = ""
> 	_screen.visible = false
> 	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mobile else Input.MOUSE_MODE_CAPTURED
>
> func _process(_dt: float) -> void:
> 	if not mobile or page not in ["address","lobby"]:
> 		return
> 	var field := get_viewport().gui_get_focus_owner() as LineEdit
> 	if field and DisplayServer.virtual_keyboard_get_height()>0:
> 		_screen.position.y = minf(0,105-field.position.y)
> 	else:
> 		_screen.position.y = 0
>
> func _choose(id: String) -> void:
> 	S.flat(self,"flashlight_click",-14)
> 	match id:
> 		"join": address()
> 		"settings": settings()
> 		"licenses": licenses()
> 		"return_settings": settings()
> 		"back":
> 			save()
> 			if _last_page == "pause":
> 				pause_view()
> 			else:
> 				home()
> 		_: action.emit(id)
>
> func _button(x: int, y: int, width: int, caption: String, id: String, primary: bool = false, height: int = 54) -> Button:
> 	if mobile:
> 		height = maxi(height,64)
> 	return K.button(_screen,Rect2(x,y,width,height),caption,_choose.bind(id),primary)
>
> func _section(caption: String, detail: String) -> void:
> 	K.stripes(_screen,102,81)
> 	K.label(_screen,Rect2(157,72,650,32),detail,K.MONO,18,K.AMBER)
> 	K.label(_screen,Rect2(101,104,900,106),caption,K.DISPLAY,72)
>
> func home(message: String = "") -> void:
> 	_reset("home")
> 	_error.text = message
> 	var title := K.label(_screen,Rect2(95,105,640,188),"SHIFT END",K.DISPLAY,144)
> 	var ink := ShaderMaterial.new()
> 	ink.shader = preload("res://shaders/ink.gdshader")
> 	title.material = ink
> 	K.stripes(_screen,104,297)
> 	K.label(_screen,Rect2(157,279,188,49),"S E C T O R   0 4",K.HEAD,26,K.AMBER)
> 	K.box(_screen,Rect2(337,294,2,21),Color("995636"))
> 	K.label(_screen,Rect2(359,279,360,49),"D E A D   C U R R E N T",K.HEAD,26,K.AMBER)
> 	for i: int in 3:
> 		var b := _button(103,388+i*69,407,["SOLO SHIFT","HOST COOP SESSION","JOIN COOP SESSION"][i],["solo","host","join"][i],i==0,58)
> 		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
> 		b.text = "        "+b.text
> 		var icon := TextureRect.new()
> 		icon.texture = load("res://ui/%s.svg" % ["solo","host","join"][i])
> 		icon.position = Vector2(19,16)
> 		icon.modulate = K.INK if i==0 else K.WHITE
> 		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
> 		b.add_child(icon)
> 		K.label(b,Rect2(358,3,38,48),"›",K.HEAD,35,K.INK if i==0 else K.FAINT,HORIZONTAL_ALIGNMENT_CENTER)
> 	_button(103,610,197,"SETTINGS","settings",false,46)
> 	_button(313,610,197,"QUIT","quit",false,46)
> 	K.box(_screen,Rect2(104,750,8,8),K.AMBER)
> 	K.label(_screen,Rect2(126,735,600,38),"1–4 PLAYERS    /    CO-OP SURVIVAL HORROR",K.MONO,16,K.FAINT)
>
> func address(message: String = "") -> void:
> 	_reset("address")
> 	_section("JOIN SESSION","SECTOR 04   /   NETWORK")
> 	_error.text = message
> 	K.label(_screen,Rect2(102,246,430,28),"PLAYER NAME",K.MONO,17,K.FAINT)
> 	var n := K.input(_screen,Rect2(102,284,505,52),nick)
> 	n.text_changed.connect(func(v: String) -> void: nick = v)
> 	K.label(_screen,Rect2(102,364,500,28),"HOST IP OR DOMAIN                      UDP PORT",K.MONO,17,K.FAINT)
> 	var ip := K.input(_screen,Rect2(102,402,370,52),host_ip,80)
> 	var entry := K.input(_screen,Rect2(485,402,122,52),str(port),5)
> 	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
> 	if mobile:
> 		n.size.y = 64
> 		ip.size.y = 64
> 		entry.size.y = 64
> 	K.label(_screen,Rect2(102,467,590,36),"Direct connection over LAN, VPN or UDP tunnel.",K.MONO,18)
> 	var connect_now := func() -> void:
> 		var addr := ip.text.strip_edges()
> 		if addr.count(":") == 1:
> 			entry.text = addr.get_slice(":",1)
> 			addr = addr.get_slice(":",0)
> 		if addr.is_empty() or not entry.text.is_valid_int() or int(entry.text)<1 or int(entry.text)>65535:
> 			_error.text = "Enter an address and a UDP port from 1 to 65535."
> 			return
> 		host_ip = addr
> 		port = int(entry.text)
> 		save()
> 		_choose("connect")
> 	K.button(_screen,Rect2(102,554,322,64 if mobile else 54),"CONNECT",connect_now,true)
> 	_button(438,554,169,"BACK","leave")
> 	entry.text_submitted.connect(func(_s: String) -> void: connect_now.call())
> 	ip.text_submitted.connect(func(_s: String) -> void: connect_now.call())
>
> func loading() -> void:
> 	_reset("loading")
> 	_section("WAKING CREW","USV-04   /   LOADING SECTOR 04")
> 	K.box(_screen,Rect2(104,275,72,4),K.AMBER)
> 	K.label(_screen,Rect2(104,315,810,54),"Follow the amber marker to the bridge recorder.",K.HEAD,32)
> 	var tip := "Left stick to move. Swipe on the right to look." if mobile else "Use WASD to move. Press E to interact."
> 	K.label(_screen,Rect2(104,378,820,45),tip,K.MONO,22,K.FAINT)
>
> func waiting() -> void:
> 	_reset("waiting")
> 	_section("CONNECTING","DIRECT LINK   /   UDP")
> 	K.label(_screen,Rect2(102,256,780,45),"%s:%d" % [host_ip,port],K.MONO,23)
> 	_button(102,380,240,"CANCEL","leave")
>
> func lobby() -> void:
> 	_reset("lobby")
> 	var leader := multiplayer.is_server()
> 	_section("SQUAD LOBBY","HOST   /   UDP 7777" if leader else "JOINED   /   %s:%d" % [host_ip,port])
> 	_names.clear()
> 	_status.clear()
> 	_bars.clear()
> 	_paints.clear()
> 	for i: int in 4:
> 		var y := 231+i*55
> 		K.box(_screen,Rect2(102,y,571,48),Color("12191ae9"))
> 		_bars.append(K.box(_screen,Rect2(102,y,5,48),K.FAINT))
> 		_names.append(K.label(_screen,Rect2(125,y,385,48),"",K.MONO,20))
> 		_status.append(K.label(_screen,Rect2(499,y,154,48),"",K.MONO,18,K.FAINT,HORIZONTAL_ALIGNMENT_RIGHT))
> 	K.label(_screen,Rect2(102,463,300,30),"PLAYER NAME",K.MONO,17,K.FAINT)
> 	var n := K.input(_screen,Rect2(102,497,571,55 if mobile else 46),nick)
> 	n.text_changed.connect(func(v: String) -> void:
> 		nick = v
> 		action.emit("profile"))
> 	for i: int in 4:
> 		var b := K.button(_screen,Rect2(102+i*145,557,136,58 if mobile else 39),K.TAGS[i],_paint.bind(i),false,18)
> 		_paints.append(b)
> 	_ready_btn = _button(102,631,171,"READY","ready")
> 	if leader:
> 		_launch = _button(285,631,210,"START SHIFT","start",true)
> 	else:
> 		K.label(_screen,Rect2(283,631,219,54),"AWAITING HOST",K.MONO,17,K.FAINT,HORIZONTAL_ALIGNMENT_CENTER)
> 	_button(507,631,166,"LEAVE","leave")
> 	refresh(roster)
>
> func _paint(i: int) -> void:
> 	shade = i
> 	action.emit("profile")
> 	refresh(roster)
>
> func refresh(data: Dictionary) -> void:
> 	roster = data
> 	if page != "lobby":
> 		return
> 	var ids: Array = roster.keys()
> 	ids.sort()
> 	var all_ready: bool = not ids.is_empty()
> 	for i: int in 4:
> 		if i >= ids.size():
> 			_bars[i].color = Color("344042")
> 			_names[i].text = "%02d   OPEN SLOT" % (i+1)
> 			_names[i].modulate = Color("738081")
> 			_status[i].text = ""
> 			continue
> 		var info: Dictionary = roster[ids[i]]
> 		_bars[i].color = K.COLORS[info.shade]
> 		_names[i].modulate = K.WHITE
> 		_names[i].text = "%02d   %s%s%s" % [i+1,info.nick,"  / HOST" if ids[i]==1 else "","  / YOU" if ids[i]==multiplayer.get_unique_id() else ""]
> 		_status[i].text = "READY" if info.ready else "STANDBY"
> 		_status[i].modulate = Color("66f8ad") if info.ready else K.FAINT
> 		all_ready = all_ready and info.ready
> 	var me: Dictionary = roster.get(multiplayer.get_unique_id(),{})
> 	_ready_btn.text = "UNREADY" if me.get("ready",false) else "READY"
> 	if multiplayer.is_server():
> 		_launch.disabled = not all_ready
> 		_error.text = "" if all_ready else "All operators, including the host, must ready up."
> 	for i: int in 4:
> 		_paints[i].add_theme_stylebox_override("normal",K.panel(K.COLORS[i] if shade==i else K.INK,K.COLORS[i]))
> 		_paints[i].add_theme_color_override("font_color",K.INK if shade==i else K.COLORS[i])
>
> func pause_view() -> void:
> 	_reset("pause",false)
> 	_section("SHIFT MENU","SOLO   /   PAUSED" if multiplayer.multiplayer_peer is OfflineMultiplayerPeer else "CO-OP   /   SHIFT STILL ACTIVE")
> 	_button(102,272,348,"RESUME","resume",true)
> 	_button(102,340,348,"SETTINGS","settings")
> 	_button(102,408,348,"END SESSION" if multiplayer.is_server() else "DISCONNECT","leave")
> 	K.label(_screen,Rect2(600,189,580,59),"FIELD GUIDE",K.HEAD,33,K.AMBER)
> 	if mobile:
> 		K.label(_screen,Rect2(600,252,770,445),"Drag left to walk. Push past the ring to sprint.\nDrag right to aim. Tap CROUCH for quiet movement.\nHold USE to crank generators and revive allies.\nTap the objective to open the ship log.\nLAMP toggles light. CELL refills it. DROP shares a cell.\nFLASH stuns skitters. SURGE lights all decks once.\nHold FIRE and drag to track a target. Tap your gun to swap.\nCRAFT converts chitin into 4 ECHO rounds.\n\nFind the bridge recorder, pump relay and locker 07.\nCollect three seals from skitters and recover six fuses.\nTurn valve V1, close breaker B1 and run four generators.\nBreak quarantine and kill the Matriarch.\nRegroup at the airlock for eight seconds to escape.",K.MONO,21)
> 		return
> 	K.label(_screen,Rect2(600,261,790,420),"WASD    Move    /    SHIFT    Run    /    CTRL    Crouch\nE    Interact    /    Hold E    Crank or revive\nTAB    Ship log and optional contracts\nF    Lamp    /    R    Load cell    /    Q    Drop cell\nSPACE    Flash to stun skitters    /    V    Light surge\nLMB or G    Flash when unarmed, fire when armed\n1 / 2    Switch weapon    /    C    Craft 4 Echo rounds\nRMB    Fire Echo    /    ESC    Close feed or menu\n\nRecover the bridge log, restart the pump and find locker 07.\nHunt skitters for three seals and chitin. Restore power with\nsix fuses, valve V1, breaker B1 and four generators.\nOpen quarantine and kill the Matriarch to unlock the airlock.\nRegroup for eight seconds to escape.",K.MONO,19)
>
> func settings() -> void:
> 	if page!="licenses":
> 		_last_page = page
> 	_reset("settings",_last_page=="home")
> 	_section("SETTINGS","SECTOR 04   /   PREFERENCES")
> 	K.label(_screen,Rect2(894,587,444,37),"DEAD CURRENT   /   1.2.0",K.MONO,18,K.FAINT,HORIZONTAL_ALIGNMENT_RIGHT)
> 	_button(1038,636,300,"LICENSES","licenses")
> 	for i: int in 2:
> 		var y := 248 + i*90
> 		K.label(_screen,Rect2(102,y,425,32),["MASTER VOLUME","TOUCH SENSITIVITY" if mobile else "MOUSE SENSITIVITY"][i],K.MONO,19)
> 		var s := HSlider.new()
> 		s.position = Vector2(102,y+40)
> 		s.size = Vector2(435,48 if mobile else 24)
> 		s.min_value = 0 if i==0 else 5
> 		s.max_value = 100 if i==0 else 60
> 		s.value = round(volume*100.0 if i==0 else sensitivity*10000.0)
> 		_screen.add_child(s)
> 		var value := K.label(_screen,Rect2(555,y+35,120,30),str(int(s.value)),K.MONO,18,K.AMBER)
> 		s.value_changed.connect(func(v: float) -> void:
> 			value.text = str(int(v))
> 			if i==0:
> 				volume = v/100.0
> 				_audio()
> 			else:
> 				sensitivity = v/10000.0
> 			action.emit("preferences"))
> 	var fx := K.button(_screen,Rect2(102,436,475,48),"FILM EFFECTS    /    "+("ON" if effects else "OFF"),_toggle_fx)
> 	fx.name = "Film"
> 	var speed := K.button(_screen,Rect2(102,496,475,48),"GRAPHICS    /    "+("PERFORMANCE" if performance else "QUALITY"),_toggle_performance)
> 	speed.name = "Graphics"
> 	var fear := K.button(_screen,Rect2(102,556,475,48),"JUMPSCARES    /    "+SCARE_LEVELS[scares],_toggle_scares)
> 	fear.name = "Scares"
> 	fear.tooltip_text = "Reduced lowers sound and keeps your surroundings visible. Off disables hallucinations."
> 	if mobile:
> 		for button in [fx,speed,fear]:
> 			button.size.y = 56
> 		_button(102,636,475,"APPLY & RETURN","back",true)
> 		return
> 	var fs := K.button(_screen,Rect2(102,616,475,48),"TOGGLE FULLSCREEN   /   F11",_choose.bind("fullscreen"))
> 	fs.tooltip_text = "Switch between fullscreen and windowed mode"
> 	_button(102,682,475,"APPLY & RETURN","back",true)
>
> func licenses() -> void:
> 	_reset("licenses",false)
> 	_section("LICENSES","DEAD CURRENT   /   1.2.0")
> 	var scroll := ScrollContainer.new()
> 	scroll.position = Vector2(102,219)
> 	scroll.size = Vector2(1236,425)
> 	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
> 	_screen.add_child(scroll)
> 	var body := Label.new()
> 	body.custom_minimum_size.x = 1180
> 	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
> 	body.add_theme_font_override("font",K.MONO)
> 	body.add_theme_font_size_override("font_size",20)
> 	var sections := PackedStringArray()
> 	for path: String in ["res://ui/fonts/anton-OFL.txt","res://ui/fonts/barlowcondensed-OFL.txt","res://ui/fonts/sharetechmono-OFL.txt","res://assets/Godot-LICENSE.txt"]:
> 		sections.append(path.get_file()+"\n\n"+FileAccess.get_file_as_string(path))
> 	body.text = "\n\n".join(sections)
> 	scroll.add_child(body)
> 	_button(102,676,300,"BACK","return_settings",true)
>
> func _toggle_scares() -> void:
> 	scares = (scares+1)%SCARE_LEVELS.size()
> 	(_screen.get_node("Scares") as Button).text = "JUMPSCARES    /    "+SCARE_LEVELS[scares]
> 	action.emit("preferences")
>
> func _toggle_fx() -> void:
> 	effects = not effects
> 	(_screen.get_node("Film") as Button).text = "FILM EFFECTS    /    "+("ON" if effects else "OFF")
> 	action.emit("preferences")
>
> func _toggle_performance() -> void:
> 	performance = not performance
> 	(_screen.get_node("Graphics") as Button).text = "GRAPHICS    /    "+("PERFORMANCE" if performance else "QUALITY")
> 	action.emit("preferences")
>
> func result(won: bool, report: String) -> void:
> 	_reset("result",false)
> 	_section("SHIFT COMPLETE" if won else "SHIFT TERMINATED","EXTRACTION CONFIRMED" if won else "SQUAD SIGNAL LOST")
> 	K.label(_screen,Rect2(102,253,1000,55),report,K.MONO,24)
> 	if multiplayer.is_server():
> 		_button(102,365,316,"NEXT SHIFT" if won else "RETRY SHIFT","retry",true)
> 	else:
> 		K.label(_screen,Rect2(102,365,500,52),"WAITING FOR HOST",K.MONO,20,K.FAINT)
> 	_button(102,434,316,"MAIN MENU","leave")
> '@ | Set-Content -Encoding utf8 -LiteralPath 'ui/menu.gd'`
>
> <details><summary>Explored a file</summary>
>
> - Read `./scripts/session.gd`
>
> </details>
>
> - Ran `@'
> extends Node
>
> const Menu := preload("res://ui/menu.gd")
> const Touch := preload("res://ui/touch.gd")
> var touch: Touch
> const Operator := preload("res://scripts/operator.gd")
> const OPERATOR := preload("res://scenes/operator.tscn")
> const Shift := preload("res://scripts/shift.gd")
> const Sound := preload("res://scripts/sound.gd")
> const PORT := 7777
> const PAINTS := preload("res://ui/kit.gd").COLORS
> var menu := Menu.new()
> var roster: Dictionary = {}
> var shift: Shift
> var stage: String = "home"
> var _loaded: Dictionary = {}
> var _connected_at: int = 0
> var _ambience: AudioStreamPlayer
> var _round: int = 0
> var _leaving: bool = false
> @onready var squad: Node3D = $Squad
> @onready var spawner: MultiplayerSpawner = $Spawner
>
> func _ready() -> void:
> 	if menu.mobile:
> 		get_tree().quit_on_go_back = false
> 	# Client inputs end at the host. Only the host distributes state and
> 	# membership, so no peer-to-peer ENet relay events are required.
> 	(multiplayer as SceneMultiplayer).server_relay = false
> 	spawner.spawn_function = _operator
> 	add_child(menu)
> 	menu.action.connect(handle)
> 	multiplayer.connected_to_server.connect(_introduce)
> 	multiplayer.connection_failed.connect(_failed)
> 	multiplayer.server_disconnected.connect(_lost)
> 	# Finish polling ENet before despawning. Several clients can close in the
> 	# same poll, leaving invalid packet channels until all events are drained.
> 	multiplayer.peer_disconnected.connect(_departed, CONNECT_DEFERRED)
> 	multiplayer.peer_connected.connect(_arrived)
> 	menu.home()
> 	_ambience = Sound.flat(self,"ambience_loop",-12)
> 	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("--qa"):
> 		var test: Node = (load("res://tests/exercise.gd") as Script).new()
> 		add_child(test)
> 	elif "--solo" in OS.get_cmdline_user_args():
> 		handle.call_deferred("solo")
>
> func _process(_delta: float) -> void:
> 	if stage=="connecting" and Time.get_ticks_msec()-_connected_at>9500:
> 		_failed()
>
> func _input(event: InputEvent) -> void:
> 	if event.is_action_pressed("ui_cancel"):
> 		_back()
> 		get_viewport().set_input_as_handled()
> 	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
> 		handle("fullscreen")
>
> func _notification(what: int) -> void:
> 	if what not in [NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
> 		return
> 	if not is_node_ready() or not is_instance_valid(menu) or not menu.mobile:
> 		return
> 	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
> 		_back()
> 	elif stage=="active" and menu.page=="":
> 		_pause()
>
> func _back() -> void:
> 	match menu.page:
> 		"pause": handle("resume")
> 		"settings": menu._choose("back")
> 		"licenses": menu.settings()
> 		"waiting","lobby","address","result": handle("leave")
> 		"":
> 			if stage=="active":
> 				if touch and touch.log_open:
> 					touch.reset()
> 				elif shift.feed >= 0:
> 					shift.close_feed()
> 				else:
> 					_pause()
>
> func _pause() -> void:
> 	if touch:
> 		touch.reset()
> 	shift.lock(true)
> 	get_tree().paused = multiplayer.multiplayer_peer is OfflineMultiplayerPeer
> 	menu.pause_view()
>
> func handle(id: String) -> void:
> 	match id:
> 		"quit": _quit()
> 		"solo","host": _host(id=="solo")
> 		"connect": _connect_to_host()
> 		"leave": _leave("")
> 		"profile","ready":
> 			if stage=="lobby":
> 				if id=="ready":
> 					menu.save()
> 				if multiplayer.is_server():
> 					_register(1,menu.nick,menu.shade,id=="ready")
> 				else:
> 					_profile.rpc_id(1,menu.nick,menu.shade,id=="ready")
> 		"start","retry":
> 			if multiplayer.is_server() and (stage=="result" or (stage=="lobby" and _can_start())):
> 				menu.save()
> 				_begin()
> 		"preferences":
> 			if shift:
> 				shift.preferences(menu.sensitivity,menu.effects,menu.performance,menu.scares)
> 		"resume":
> 			get_tree().paused = false
> 			menu.clear()
> 			shift.lock(false)
> 		"fullscreen":
> 			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
> 			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
>
> func _host(solo: bool) -> void:
> 	if stage!="home":
> 		return
> 	if not solo:
> 		var peer := ENetMultiplayerPeer.new()
> 		var err := peer.create_server(PORT,3,3)
> 		if err != OK:
> 			menu.home("Could not host on UDP 7777. Check for another active session.")
> 			return
> 		multiplayer.multiplayer_peer = peer
> 	stage = "lobby"
> 	_register(1,menu.nick,menu.shade,solo)
> 	if solo:
> 		_begin()
> 	else:
> 		menu.lobby()
>
> func _quit() -> void:
> 	_ambience.stop()
> 	await get_tree().create_timer(.12).timeout
> 	get_tree().quit()
>
> func _connect_to_host() -> void:
> 	var peer := ENetMultiplayerPeer.new()
> 	var err := peer.create_client(menu.host_ip,menu.port,3)
> 	if err != OK:
> 		menu.address("Could not open this address. Check IP and UDP port.")
> 		return
> 	multiplayer.multiplayer_peer = peer
> 	stage = "connecting"
> 	_connected_at = Time.get_ticks_msec()
> 	menu.waiting()
>
> func _introduce() -> void:
> 	if stage == "connecting":
> 		_profile.rpc_id(1,menu.nick,menu.shade,false)
>
> func _arrived(id: int) -> void:
> 	print("Connected peer ",id)
> 	if multiplayer.is_server() and stage!="lobby":
> 		multiplayer.multiplayer_peer.disconnect_peer(id)
>
> func _failed() -> void:
> 	if stage == "connecting":
> 		_leave("Connection failed. Check the address and whether the lobby is still open.",true)
>
> func _lost() -> void:
> 	if stage!="home":
> 		_leave("Host disconnected. Session closed.")
>
> func _departed(id: int) -> void:
> 	if _leaving or stage=="home" or not multiplayer.is_server():
> 		return
> 	print("Disconnected peer ",id)
> 	var info: Dictionary = roster.get(id,{})
> 	roster.erase(id)
> 	_loaded.erase(id)
> 	var unit := squad.get_node_or_null(str(id))
> 	if unit:
> 		unit.queue_free()
> 	if stage=="loading":
> 		_try_spawn()
> 	if stage=="active" and not info.is_empty():
> 		shift.notify.rpc("%s  /  LINK LOST" % info.nick)
> 	_publish()
>
> func _remove_shift() -> void:
> 	if not shift:
> 		return
> 	# The dummy renderer can invalidate a shared font material during teardown
> 	# after panels have changed text. Release the labels before their holders.
> 	if DisplayServer.get_name()=="headless":
> 		for sign in shift.find_children("*","Label3D",true,false):
> 			sign.free()
> 	shift.free()
> 	shift = null
>
>
> func _leave(message: String, reconnect: bool = false) -> void:
> 	if _leaving:
> 		return
> 	_leaving = true
> 	stage = "home"
> 	get_tree().paused = false
> 	menu.save()
> 	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
> 		multiplayer.multiplayer_peer.close()
> 	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
> 	roster.clear()
> 	_loaded.clear()
> 	_remove_shift()
> 	for unit: Node in squad.get_children():
> 		unit.free()
> 	_ambience.volume_db = -12
> 	if reconnect:
> 		menu.address(message)
> 	else:
> 		menu.home(message)
> 	_leaving = false
>
> @rpc("any_peer","call_remote","reliable")
> func _profile(nick: String, shade: int, toggle: bool) -> void:
> 	if multiplayer.is_server() and stage=="lobby":
> 		_register(multiplayer.get_remote_sender_id(),nick,shade,toggle)
>
> func _register(id: int, nick: String, shade: int, toggle: bool) -> void:
> 	var was: Dictionary = roster.get(id,{})
> 	var display := nick.strip_edges().replace("\n"," ").replace("\r"," ").left(16)
> 	if display.is_empty():
> 		display = "Operator"
> 	roster[id] = {"nick":display,"shade":clampi(shade,0,3),"ready":toggle and not was.get("ready",false)}
> 	_publish()
>
> func _publish() -> void:
> 	menu.refresh(roster)
> 	if multiplayer.get_peers().size()>0:
> 		_members.rpc(roster)
>
> @rpc("authority","call_remote","reliable")
> func _members(data: Dictionary) -> void:
> 	roster = data
> 	menu.refresh(data)
> 	if stage=="connecting" and roster.has(multiplayer.get_unique_id()):
> 		stage = "lobby"
> 		menu.lobby()
>
> func _can_start() -> bool:
> 	if roster.size() != multiplayer.get_peers().size()+1:
> 		return false
> 	for person: Dictionary in roster.values():
> 		if not person.ready:
> 			return false
> 	return true
>
> func _begin() -> void:
> 	multiplayer.multiplayer_peer.refuse_new_connections = true
> 	_loaded.clear()
> 	_round += 1
> 	_prepare.rpc(_round)
>
> @rpc("authority","call_local","reliable")
> func _prepare(number: int) -> void:
> 	stage = "loading"
> 	_round = number
> 	get_tree().paused = false
> 	if DisplayServer.get_name() != "headless":
> 		menu.loading()
> 		# Present the loading panel before building decks and compiling shaders.
> 		await RenderingServer.frame_post_draw
> 		await get_tree().process_frame
> 		if stage != "loading" or _round != number:
> 			return
> 	_remove_shift()
> 	shift = Shift.new()
> 	shift.name = "Shift"
> 	shift.process_mode = Node.PROCESS_MODE_PAUSABLE
> 	add_child(shift)
> 	shift.finished.connect(_result)
> 	shift.build(squad)
> 	_ambience.volume_db = -6
> 	# The host sends spawns only after each peer has its world and RPC paths.
> 	if multiplayer.is_server():
> 		_loaded[1] = true
> 		_try_spawn.call_deferred()
> 	else:
> 		_loaded_world.rpc_id(1,number)
>
> @rpc("any_peer","call_remote","reliable")
> func _loaded_world(number: int) -> void:
> 	if multiplayer.is_server() and stage=="loading" and number==_round:
> 		_loaded[multiplayer.get_remote_sender_id()] = true
> 		_try_spawn()
>
> func _try_spawn() -> void:
> 	if stage!="loading" or not multiplayer.is_server():
> 		return
> 	for id: int in roster:
> 		if not _loaded.has(id):
> 			return
> 	var ids: Array = roster.keys()
> 	ids.sort()
> 	for i: int in ids.size():
> 		var id: int = ids[i]
> 		var info: Dictionary = roster[id]
> 		if not squad.has_node(str(id)):
> 			spawner.spawn({"id":id,"nick":info.nick,"tint":PAINTS[info.shade],"start":shift.world.spawns[i]})
> 	_launch.rpc(ids)
>
> func _operator(data: Variant) -> Node:
> 	var unit := OPERATOR.instantiate() as Operator
> 	unit.configure(data as Dictionary)
> 	return unit
>
> @rpc("authority","call_local","reliable")
> func _launch(ids: Array) -> void:
> 	stage = "active"
> 	menu.clear()
> 	shift.start(ids)
> 	if menu.mobile:
> 		touch = Touch.new()
> 		shift.hud.add_child(touch)
> 		touch.bind(shift)
> 		touch.pause_requested.connect(_pause)
> 	shift.preferences(menu.sensitivity,menu.effects,menu.performance,menu.scares)
> 	shift.lock(false)
> 	print("Shift ",_round," active / ",squad.get_child_count()," operators")
>
> func _result(won: bool, report: String) -> void:
> 	stage = "result"
> 	menu.result(won,report)
> '@ | Set-Content -Encoding utf8 -LiteralPath 'scripts/session.gd'`
>
> <details><summary>Explored a file</summary>
>
> - Read `./project.godot`
>
> </details>
>
> - Ran `@'
> ; Engine configuration file.
> ; It's best edited using the editor UI and not directly,
> ; since the parameters that go here are not all obvious.
> ;
> ; Format:
> ;   [section] ; section goes between []
> ;   param=value ; assign values to parameters
>
> config_version=5
>
> [application]
>
> config/name="SHIFT END: SECTOR 04 — DEAD CURRENT"
> config/version="1.2.0"
> run/main_scene="res://scenes/main.tscn"
> config/use_custom_user_dir=true
> config/custom_user_dir_name="ShiftEnd04"
> config/features=PackedStringArray("4.7", "Forward Plus")
> boot_splash/bg_color=Color(0.019, 0.025, 0.028, 1)
> boot_splash/show_image=true
> boot_splash/image="res://assets/sector192.png"
> boot_splash/fullsize=false
> config/icon="res://ui/sector.svg"
>
> [display]
>
> window/size/viewport_width=1440
> window/size/viewport_height=810
> window/size/window_width_override=1280
> window/size/window_height_override=720
> window/stretch/mode="canvas_items"
> window/stretch/aspect="keep"
> window/handheld/orientation=0
>
> [physics]
>
> 3d/physics_engine="GodotPhysics3D"
>
> [rendering]
>
> renderer/rendering_method.mobile="mobile"
> textures/vram_compression/import_etc2_astc=true
> lights_and_shadows/positional_shadow/atlas_size.mobile=1024
>
> environment/defaults/default_clear_color=Color(0.012, 0.016, 0.018, 1)
> anti_aliasing/quality/screen_space_aa=1
> lights_and_shadows/positional_shadow/atlas_size=2048
> '@ | Set-Content -Encoding utf8 -LiteralPath 'project.godot'`
>
> - Ran `Get-Content scripts/session.gd | Select-String '_prepare\(|menu.loading|menu.clear' -Context 1,5; Get-Date -Format T; Get-Content tools/release.ps1 -TotalCount 5; Get-Content build/avd-out.log -Tail 3`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid emu kill; Get-Date -Format T; Get-ChildItem -Name build/DeadCurrent; Get-ChildItem -Recurse -Filter *.gdignore -Depth 2 | ForEach-Object FullName; Get-Content tools/release.ps1 -Tail 10; Select-String -Path scripts/*.gd -Pattern 'func _aim|_try_spawn'`
>
> - Ran `.\tools\release.ps1 > build/current-export.log 2>&1; Get-Content build/current-export.log | Select-String 'error|failed|warn|Hash ' | Select-Object -First 14; Get-Content build/current-export.log -Tail 7; Get-ChildItem build/DeadCurrent | Select-Object Name,Length; Get-Date -Format T`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 4600 -- --qa --solo --opening > build/current-open.log 2>&1; Get-Content build/current-open.log -Tail 8; Get-Content build/current-open.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 9500 -- --qa --solo > build/current-solo.log 2>&1; Get-Content build/current-solo.log -Tail 8; Get-Content build/current-solo.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 2800 --script res://tests/touch.gd -- --touch > build/current-touch.log 2>&1; Get-Content build/current-touch.log -Tail 8; Get-Content build/current-touch.log | Select-String "ERROR|FAILED" | Select-Object -First 5; exit $LASTEXITCODE`
>
> - Ran `$emulator = "$env:LOCALAPPDATA/Android/Sdk/emulator/emulator.exe"; $p = Start-Process -FilePath $emulator -ArgumentList '-avd Pixel_6 -no-window -read-only -no-snapshot -no-boot-anim -no-audio -gpu host -port 5584 -cores 4 -memory 2560 -no-metrics' -RedirectStandardOutput "$PWD/build/avd-gpu-out.log" -RedirectStandardError "$PWD/build/avd-gpu-err.log" -WindowStyle Hidden -PassThru; $p.Id; Get-Process -Name *qemu*,emulator | Select-Object Id,ProcessName; Get-Date -Format T; Get-Content build/current-export.log -Tail 4; Get-Content tests/touch.gd | Select-String 'stage|await|solo' | Select-Object -First 12`
>
> - Ran `Get-Content build/avd-gpu-out.log -Tail 8; Get-Content build/avd-gpu-err.log -Tail 5; gh repo list aicommands79-debug --json name -L 100 --jq '.[]|select(.name|test("shiftend|shift-end|sector.?04";"i"))|.name'; Get-Date -Format T; Get-Content build/current-touch.log -Tail 5`
>
> - Ran `Get-Content build/current-export.log -Tail 12; Get-Content build/avd-gpu-out.log -Tail 6; Get-Date -Format T; Get-Content build/current-open.log -Tail 4; Get-Content build/current-solo.log -Tail 5; Get-ChildItem build/DeadCurrent -Name; Get-Content tests/encounters.gd | Select-Object -Skip 67 -First 36`
>
> </details>
>
> Windows sürümünü tek EXE olarak paketledim. Android paketini de ARM64, ARMv7 ve x86‑64 için imzaladım. İlk emülatörde yazılımsal çizimle menü açıldı, fakat oyun görüntüsü gelmedi. Sorunun kaynağını ayırmak için şimdi ekran kartı hızlandırmalı emülatörde aynı geçişi deniyorum.
>
> <details><summary>Ran 7 commands</summary>
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; for ($n = 0; $n -lt 45; $n++){if ((Invoke-ShiftAndroid shell getprop sys.boot_completed) -eq '1'){break};Start-Sleep -Seconds 2}; Invoke-ShiftAndroid shell wm size 720x1600; Invoke-ShiftAndroid shell wm density 280; Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid install --no-incremental -r $apk; if (!$LASTEXITCODE){ Invoke-ShiftAndroid shell am start -W -n "$id/com.godot.game.GodotAppLauncher"; Invoke-ShiftAndroid shell pidof $id }`
> - Ran `$p=Start-Process -FilePath "$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe" -WorkingDirectory "$PWD/build/DeadCurrent" -ArgumentList '--audio-driver Dummy --no-focus --resolution 960x540 --quit-after 210 --log-file current-release.log -- --solo' -WindowStyle Hidden -Wait -PassThru; $p.ExitCode; Get-Content build/DeadCurrent/current-release.log -Tail 10`
> - Ran `gh repo create aicommands79-debug/ShiftEnd --private --add-readme --description "Shift End · Sector 04 — Windows ve Android oyun sürümleri" ; if (!$LASTEXITCODE) {gh repo view aicommands79-debug/ShiftEnd --json nameWithOwner,visibility,defaultBranchRef,url}; Get-Content build/avd-gpu-out.log -Tail 3; Get-Content build/current-open.log -Tail 5; Get-ChildItem build/DeadCurrent -Name; Get-Date -Format T`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Get-Content build/avd-gpu-err.log -Tail 6; Get-Content build/avd-gpu-out.log -Tail 6; Invoke-ShiftAndroid devices; (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory; & "$bt/apksigner.bat" verify --verbose --print-certs $apk | Select-Object -First 10; Get-Date -Format T; Get-Content build/current-solo.log -Tail 4`
> - Ran `$godot=(Get-Command Godot_v4.7.2-stable_win64_console.exe).Source; .\tools\check.ps1 -Count 4 -Godot $godot -Regroup > build/current-four.log 2>&1; $ok=$?; Get-Content build/current-four.log | Select-String 'COMPLETED|ERROR|FAIL' | Select-Object -First 16; Get-Content build/current-four.log -Tail 6; if (!$ok) {exit 1}`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> $archive=[IO.Compression.ZipFile]::OpenRead($apk); $paths=$archive.Entries.FullName; $paths | Where-Object {$_ -match 'SonZil|scripts/.+test|KONUSMA|/tests/|/tools/|assets/.+(LICENSE|OFL)|\.p12|\.keystore|\.cfg$|\.json$'} | Select-Object -First 35; $archive.Dispose(); Get-Content build/current-export.log | Select-String -Pattern 'konusma|tests/|\.gdignore|res://[a-zA-Z0-9-]+\.(md|json)|\.cfg|\.txt' | Select-Object -First 16; Get-Date -Format T; Get-Content build/current-solo.log -Tail 5; Get-Content build/run0.log -Tail 4`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> $archive=[IO.Compression.ZipFile]::OpenRead($apk); $archive.Entries.FullName | Where-Object {$_ -like 'assets/*'} | ForEach-Object { $_.Split('/')[1] } | Group-Object | Select-Object Name,Count; $archive.Dispose(); Get-Date -Format T; Get-CimInstance Win32_Process -Filter "Name='adb.exe'" | Select-Object ProcessId,CommandLine; Get-Content build/current-four.log -Tail 3; Get-Content build/current-solo.log -Tail 2; Get-Content build/run0.log -Tail 2; Get-Content .gitignore`
>
> </details>
>
> Yükleme öncesi paket denetiminde Godot’un proje klasöründeki bir konuşma kaydını da dahil ettiğini gördüm. GitHub’a henüz dosya yüklemedim. Kaydı dışarıda bırakacak şekilde iki paketi de yeniden oluşturuyorum ve benzer dosyalar bulunursa derlemeyi durduracak bir kontrol ekliyorum.
>
> <details><summary>Explored a file, ran 12 commands</summary>
>
> - Ran `(Get-Content export_presets.cfg -Raw).Replace('exclude_filter="tests/*,tools/*,scripts/ai/verify_hunters.gd"','exclude_filter="*.json,*.md,*.log,*.ps1,*.p12,*.keystore,*.dpapi,tests/*,tools/*,evidence/*,build/*,SonZil/*,scripts/ai/verify_hunters.gd"') | Set-Content -Encoding utf8 export_presets.cfg
> Add-Content -LiteralPath .gitignore -Value @'
>
> # Local transcripts and signing material
> *_KONUSMA.*
> *.keystore
> *.p12
> *.dpapi
> '@ 
> Get-Date -Format T; Get-CimInstance Win32_Process -Filter "Name='adb.exe'" | ForEach-Object CommandLine; Get-Content build/avd-gpu-out.log -Tail 3; adb devices; adb -s emulator-5584 shell pidof com.aicommands79.shiftend04`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-menu.png; ffmpeg -y -loglevel error -i evidence/current/android-menu.png -vf scale=960:-2 build/android-menu.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> - Ran `Get-Command python,uv -ErrorAction SilentlyContinue | Select-Object Source; $exe=(Get-Item build/DeadCurrent/*.exe).FullName; $f=[IO.File]::OpenRead($exe); $reader=[IO.BinaryReader]::new($f); $f.Position=$f.Length-12; $sz=$reader.ReadUInt64(); $reader.ReadUInt32().ToString('X'); $offset=$f.Length-$sz-12; $offset; $f.Position=$offset; for($n=0;$n -lt 12; $n++){$reader.ReadUInt32().ToString('X')}; $reader.Close(); Get-Date -Format T; Get-Content build/run0.log -Tail 6; Get-Content build/avd-gpu-err.log -Tail 4`
>
> - Ran `$exe=(Get-Item build/DeadCurrent/*.exe).FullName; $f=[IO.File]::OpenRead($exe); $reader=[IO.BinaryReader]::new($f); $f.Position=$f.Length-12; $offset=$f.Length-$reader.ReadUInt64()-12; $f.Position=$offset+32; $f.Position=$offset+$reader.ReadUInt64(); $reader.ReadUInt32(); $reader.ReadUInt32(); [Text.Encoding]::UTF8.GetString($reader.ReadBytes(180)); $reader.Close(); Get-Date -Format T`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-menu.png; ffmpeg -y -loglevel error -i evidence/current/android-menu.png -vf scale=960:-2 build/android-menu.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell input tap 380 374; Start-Sleep -Seconds 2; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-loading.png; ffmpeg -y -loglevel error -i evidence/current/android-loading.png -vf scale=960:-2 build/android-loading.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> - Ran `@'
> param([Parameter(Mandatory)][string]$Path)
> # Read only the file index. Reject anything outside the game's asset roots.
> $ErrorActionPreference = 'Stop'
> if ($Path.EndsWith('.apk')) {
>     Add-Type -AssemblyName System.IO.Compression.FileSystem
>     $zip = [IO.Compression.ZipFile]::OpenRead($Path)
>     try {
>         $files = foreach ($entry in $zip.Entries) {
>             if ($entry.FullName.StartsWith('assets/')) { $entry.FullName.Substring(7) }
>         }
>     } finally { $zip.Dispose() }
> } else {
>     $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Path))
>     try {
>         $stream = $reader.BaseStream
>         $stream.Position = $stream.Length - 12
>         $base = $stream.Length - $reader.ReadUInt64() - 12
>         if ($reader.ReadUInt32() -ne 0x43504447) { throw 'Missing embedded PCK' }
>         $stream.Position = $base
>         if ($reader.ReadUInt32() -ne 0x43504447 -or $reader.ReadUInt32() -ne 4) { throw 'Unsupported PCK format' }
>         $stream.Position = $base + 32
>         $stream.Position = $base + $reader.ReadUInt64()
>         $count = $reader.ReadUInt32()
>         $files = for ($i = 0; $i -lt $count; $i++) {
>             $size = $reader.ReadUInt32()
>             if ($size -gt 4096) { throw 'Invalid PCK entry' }
>             [Text.Encoding]::UTF8.GetString($reader.ReadBytes($size)).TrimEnd([char]0)
>             $stream.Position += 36
>         }
>     } finally { $reader.Dispose() }
> }
> $unexpected = $files | Where-Object {
>     $_ -notmatch '^((assets|ui|shaders|scripts|scenes|\.godot|dexopt)/|project\.binary$|_cl_$|assets\.sparsepck$)' -or
>     $_ -match '(KONUSMA|\.(json|md|log|dpapi|p12|jks|keystore|ps1)$|verify_hunters\.gd|export_credentials)' -or
>     ($_ -like '*.txt' -and $_ -notmatch '^(assets/Godot-LICENSE|ui/fonts/[\w-]+-OFL)\.txt$')
> }
> if ($unexpected) { throw "Unexpected package files: $($unexpected -join ', ')" }
> if ('project.binary' -notin $files -or 'assets/Godot-LICENSE.txt' -notin $files -or ($files | Where-Object { $_ -like 'ui/fonts/*-OFL.txt' }).Count -ne 3) { throw 'Project or license files missing.' }
> Write-Output "$($files.Count) game entries validated for $(Split-Path -Leaf $Path)"
> '@ | Set-Content -Encoding utf8 -LiteralPath 'tools/check_package.ps1'`
>
> <details><summary>Explored 2 files</summary>
>
> - Read `./tools/release.ps1`
> - Read `./tools/release.ps1`
>
> </details>
>
> - Ran `@'
> param(
>     [string]$Godot = "Godot_v4.7.2-stable_win64_console.exe",
>     [switch]$AndroidOnly,
>     [switch]$WindowsOnly
> )
> $ErrorActionPreference = 'Stop'
> if ($AndroidOnly -and $WindowsOnly) { throw 'Choose one platform or omit both switches.' }
> Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
> $destination = New-Item -ItemType Directory -Force -Path build/DeadCurrent
> $java = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.21.9-hotspot'
> if (-not (Test-Path -LiteralPath $java)) { $java = $env:JAVA_HOME }
> function Export-ShiftPackage([string]$preset, [string]$name) {
>     $path = Join-Path $destination.FullName "ShiftEnd-1.2.0-$name"
>     & $Godot --headless --path . --export-release $preset $path
>     if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $path)) { throw "Failed export $preset" }
>     & "$PSScriptRoot/check_package.ps1" -Path $path
>     Get-FileHash -Algorithm SHA256 -LiteralPath $path | Format-List
> }
> if (!$AndroidOnly) { Export-ShiftPackage 'Windows Desktop' 'Windows-x64.exe' }
> if ($WindowsOnly) { return }
>
> # One signing identity per game. Keep key material outside this repository.
> $folder = Join-Path $env:USERPROFILE '.android\ShiftEnd04-release'
> $store = Join-Path $folder 'shiftend.p12'
> $secret = [REDACTED_SECRET] $folder 'signing.dpapi'
> $aliasName = 'shiftend'
> if (!(Test-Path -LiteralPath $folder)) {
>     New-Item -ItemType Directory -Path $folder | Out-Null
>     $sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
>     & icacls.exe $folder /inheritance:r /grant:r ("*" + $sid + ":(OI)(CI)F") | Out-Null
>     if ($LASTEXITCODE) { throw 'Cannot protect the signing directory.' }
>     $random = New-Object byte[] 32
>     $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
>     $rng.GetBytes($random)
>     $rng.Dispose()
>     ConvertTo-SecureString -String ([Convert]::ToBase64String($random)) -AsPlainText -Force |
>         ConvertFrom-SecureString | Set-Content -LiteralPath $secret
>     $newKey = $true
> }
> $credential = [System.Management.Automation.PSCredential]::new($aliasName, (Get-Content -LiteralPath $secret | ConvertTo-SecureString))
> try {
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $credential.GetNetworkCredential().Password
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $store
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $aliasName
>     if ($newKey) {
>         & "$java\bin\keytool.exe" -genkeypair -storetype PKCS12 -keystore $store -alias $aliasName -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Shift End" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -keypass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
>         if ($LASTEXITCODE) { throw 'Failed to create signing key.' }
>     }
>     if (!(Test-Path -LiteralPath $store)) { throw 'Restore the original signing key before releasing an update.' }
>     Export-ShiftPackage 'Android' 'Android.apk'
> } finally {
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $null
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $null
>     $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $null
> }
> '@ | Set-Content -Encoding utf8 -LiteralPath 'tools/release.ps1'`
>
> - Ran `Get-ChildItem build/DeadCurrent/* -Include *.exe,*.apk | ForEach-Object {try { .\tools\check_package.ps1 -Path $_.FullName }catch { $_.Exception.Message.Substring(0,[math]::Min(300,$_.Exception.Message.Length)) }}; Get-Date -Format T; Get-Content build/run0.log -Tail 4`
>
> - Ran `.\tools\release.ps1 > build/current-export.log 2>&1; Get-Content build/current-export.log | Select-String 'error|failed|warn|Hash ' | Select-Object -First 14; Get-Content build/current-export.log -Tail 7; Get-ChildItem build/DeadCurrent | Select-Object Name,Length; Get-Date -Format T`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
>
> - Ran `Get-Content build/current-export.log -Tail 8; Get-Content build/current-export.log | Select-String 'validated|KONUSMA|error' | Select-Object -First 5; Get-Date -Format T; Get-Content ui/touch.gd | Select-Object -Skip 112 -First 64; git status --short | Select-Object -First 24`
>
> </details>
>
> Tek oyunculu görev zinciri ve dört kişilik ekip testi tahliyeye kadar hatasız tamamlandı. Yeni dosya kontrolü eski paketlerdeki konuşma kaydını yakaladı, yeniden oluşturulan EXE ise kontrolden geçti. APK için de aynı denetimi ve imza doğrulamasını yapıyorum.
>
> <details><summary>Ran 10 commands</summary>
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; ; Start-Sleep -Seconds 0; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-spawn.png; ffmpeg -y -loglevel error -i evidence/current/android-spawn.png -vf scale=960:-2 build/android-spawn.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell input swipe 352 538 352 447 1300; Invoke-ShiftAndroid shell input tap 255 161; Start-Sleep -Seconds 3; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png evidence/current/android-walk.png; ffmpeg -y -loglevel error -i evidence/current/android-walk.png -vf scale=960:-2 build/android-walk.png; $appPid=Invoke-ShiftAndroid shell pidof $id; if ($appPid){Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500 | Select-String "I godot |E godot |ERROR|FATAL" | Select-Object -Last 8}`
> - Ran `Get-Content build/current-export.log -Tail 12; Get-Date -Format T; Get-ChildItem build/DeadCurrent -File | ForEach-Object { $_.Name + " "+ $_.Length }; (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory; Get-Content ui/touch.gd | Select-Object -Last 65`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Get-Process -Name *qemu*,emulator -ErrorAction SilentlyContinue | Select-Object Id,ProcessName; Get-Content build/avd-gpu-out.log -Tail 5; Get-Content build/avd-gpu-err.log -Tail 6; adb devices; & "$bt/apksigner.bat" verify --verbose $apk | Select-Object -First 8; Get-Date -Format T`
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell am force-stop $id; Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid install --no-incremental -r $apk; if ($LASTEXITCODE){throw "install failed"}; Invoke-ShiftAndroid shell am start -W -n "$id/com.godot.game.GodotAppLauncher"; $appPid=Invoke-ShiftAndroid shell pidof $id; if (!$appPid){throw "App exited"}; function Save-ShiftScreen([string] $name) {
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png "evidence/current/$name.png"; ffmpeg -y -loglevel error -i "evidence/current/$name.png" -vf scale=864:-2 "build/$name.png"
> }
> for ($iter=0; $iter -lt 18; $iter++){ Start-Sleep -Seconds 2; $logs=Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500; if ($logs -match 'OnGodotMainLoopStarted'){ break } }
> Start-Sleep -Seconds 4; Save-ShiftScreen 'release-menu'; Invoke-ShiftAndroid shell input tap 380 374; Start-Sleep -Seconds 3; Save-ShiftScreen 'release-loading'; 
> for ($iter=0; $iter -lt 22; $iter++){ Start-Sleep -Seconds 3; $logs=Invoke-ShiftAndroid logcat -d --pid=$appPid -t 500; if ($logs -match 'Shift 1 active'){break} }
> Start-Sleep -Seconds 15; Save-ShiftScreen 'release-bridge'; Invoke-ShiftAndroid shell input swipe 352 538 352 435 1550; Invoke-ShiftAndroid shell input tap 250 158; Start-Sleep -Seconds 4; Save-ShiftScreen 'release-walk'; Invoke-ShiftAndroid shell input keyevent 4; Start-Sleep -Seconds 3; Save-ShiftScreen 'release-pause'; Invoke-ShiftAndroid logcat -d --pid=$appPid | Select-String "I godot |E godot |FATAL" | Select-Object -Last 8; Get-Date -Format T`
> - Ran `$p=Start-Process -FilePath "$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe" -WorkingDirectory "$PWD/build/DeadCurrent" -ArgumentList '--audio-driver Dummy --no-focus --resolution 960x540 --quit-after 210 --log-file current-release.log -- --solo' -WindowStyle Hidden -Wait -PassThru; $p.ExitCode; Get-Content build/DeadCurrent/current-release.log -Tail 10`
> - Ran `Get-Date -Format T; Get-ChildItem evidence/current -Name; Get-Content README.md | Select-Object -Skip 33 -First 17; Get-Content tools/check_package.ps1 -Tail 3; git remote -v`
> - Ran `@'
> ## Shift End · Sector 04 — Dead Current
>
> Tek başına veya dört kişiye kadar ekiple üç güverteli USV-04'ten kaç.
>
> **Windows x64** için EXE tek başına çalışır. Ayrı bir PCK gerekmez. Windows paketi Authenticode imzası taşımaz.
>
> **Android** için imzalı APK, ARM64, ARMv7 ve x86-64 içerir. Yatay ekranda sol çubukla yürü, daha ileri iterek koş. Sağ tarafta kaydırarak bak. Sağ üstteki göreve dokunarak kayıtları aç. Performans modu varsayılan olarak açıktır.
>
> ### Yenilikler
>
> - 312 bölmeye dağıtılmış altı koridor tasarımı. Basınç kemerleri, organik istilalar, kırık fanlar, hidrolik taşıyıcılar, yoğuşturucular ve vinç yolları.
> - Sekiz yaratık için yenilenmiş modeller, hareketli çene ve gözler, diş ve yüzey ayrıntıları.
> - Yürüyüş mesafesine ve güvenlik kameralarına bağlı rastgele karşılaşmalar. Bir turda sekiz yaratık da görünmeden aynı yüz tekrarlanmaz.
> - Yeni yükleme ekranı, mobil kontroller ve oyun içi lisanslar.
>
> **Ani görüntü ve ses uyarısı** — SETTINGS → JUMPSCARES bölümünde REDUCED veya OFF seçebilirsin. Gerçek düşmanlar etkin kalır.
>
> SOLO SHIFT çevrimdışı çalışır. Birlikte oynamak için herkes aynı sürümü kullansın. HOST COOP SESSION ile açılan oturuma diğer oyuncular JOIN COOP SESSION üzerinden sunucunun IP adresi ve 7777/UDP ile bağlanabilir.
> '@ | Set-Content -Encoding utf8 -LiteralPath 'build/DeadCurrent/NOTLAR.md'`
> - Ran `$ErrorActionPreference = "Stop"; $repo="aicommands79-debug/ShiftEnd"; $exe="build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe"; $apk="build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; foreach($file in @($exe,$apk)){.\tools\check_package.ps1 -Path (Resolve-Path -LiteralPath $file).Path}; if ((gh repo view $repo --json visibility --jq .visibility) -ne "PRIVATE") {throw 'Check visibility'}; gh release create v1.2.0 $exe $apk --draft --repo $repo --target main --title 'Shift End 1.2.0 — Dead Current' --notes-file build/DeadCurrent/NOTLAR.md; if ($LASTEXITCODE){exit 1}; gh release view v1.2.0 --repo $repo --json isDraft,assets --jq '{draft:.isDraft,files:[.assets[]|{name,size,state,digest}]}'`
> - Ran `Get-Date -Format T; Get-ChildItem build/release*.png -Name; Get-Content tools/passages.py -TotalCount 14; Get-Content build/avd-gpu-err.log -Tail 2; Get-CimInstance Win32_Process -Filter "Name='adb.exe'" | ForEach-Object CommandLine; Get-Content build/avd-gpu-out.log -Tail 3`
>
> </details>
>
> Son EXE bağımsız olarak açıldı ve oyun başladı. APK’nın imzasını ve her iki paketin içeriğini doğruladım. Ekran kartı hızlandırmalı Android emülatöründe köprü sahnesine de ulaştım. Dosyaları özel GitHub deposuna yüklüyorum. Yayımlamadan önce GitHub’daki dosyaların yerel kopyalarla birebir eşleştiğini kontrol edeceğim.
>
> <details><summary>Explored 2 files, ran 4 commands</summary>
>
> <details><summary>Explored 2 files</summary>
>
> - Read `./README.md`
> - Read `./OYNA.txt`
>
> </details>
>
> - Ran ````@'
> # SHIFT END: SECTOR 04 — DEAD CURRENT 1.2.0
>
> Godot 4.7.2 için birinci şahıs hayatta kalma ve korku oyunu. Terk edilmiş retro uzay gemisi (`USV-04`) atmosferinde geçer. Tek oyunculu mod çevrimdışı çalışır. Bir sunucu ve en fazla üç istemci, Godot'un yerleşik ENet bağlantısını kullanır. Oyun arayüzü İngilizcedir. Türkçe görev ve kontrol kılavuzu [OYNA.txt](OYNA.txt) içindedir.
>
> ## Oynama
>
> [Windows x64](build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe) tek EXE olarak çalışır. [Android APK](build/DeadCurrent/ShiftEnd-1.2.0-Android.apk) yatay ekranı, dokunmatik kontrolleri ve ARM64, ARMv7, x86-64 mimarilerini destekler. [GitHub sürümü](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.2.0) özel depodadır. Kaynak projeyi çalıştırmak için Godot 4.7.2 proje yöneticisinde `project.godot` dosyasını içe aktar ve F5'e bas.
>
> `SOLO SHIFT` ile köprüde silahsız uyanırsın. Çok oyunculu oturumda önce `HOST COOP SESSION` ile sunucu oluştur. Diğer oyuncular `JOIN COOP SESSION` ile erişilebilir IP adresini ve UDP bağlantı noktasını girer. Varsayılan port 7777'dir. Aynı cihazda adres olarak `127.0.0.1` kullan. Tüm oyuncular READY seçince sunucu START SHIFT ile oyunu başlatır. Vardiya sırasında yeni oyuncu alınmaz. Bir istemcinin çıkışı vardiyayı sonlandırmaz. Sunucu çıktığında diğerleri ana menüye döner.
>
> `SETTINGS` menüsünden ses, hassasiyet, film efektleri, grafik kalitesi ve tam ekran ayarlanabilir. Performans modu 3B görüntüyü yarı boyutlarda çizer. Arayüz tam çözünürlüktedir. Android’de performans modu ilk açılışta etkindir.
>
> ## Karantina görev akışı
>
> - Köprü kaydını aç, pompa rölesini çalıştır ve kargodaki 07 numaralı dolaba ulaş. Sol tık, silahı bulana kadar flaş işlevi görür. Boşluk ile her zaman flaş kullanabilirsin.
> - Altı sigorta, V1, B1 ve dört jeneratör görevlerini yaparken Skitter avla. Son vuruşu yapan kişi kitin kazanır. `C` ile dört Echo mermisi üret, sağ tıkla ateşle. Üç nadir mühür parçası ekibe aittir.
> - Karantina kapısında anahtarı birleştir. Matriarch'ın zırhını kır, onu röleye çek ve vericiyi savun. Yaratık ölünce hayatta kalanlarla hava kilidinde sekiz saniye bekle.
> - Sarı işaret bir sonraki yol ayrımını gösterir. `Tab` ile o ana kadar açılan kayıtları ve isteğe bağlı dört görevi görürsün.
>
> ## Proje düzeni
>
> - `scenes/main.tscn` sunucu oturumunu, ekip düğümünü ve MultiplayerSpawner'ı barındırır. `scripts/session.gd` lobi, profil, yükleme, yeniden başlatma ve kopmaları yönetir.
> - `scenes/operator.tscn` ve `scripts/operator.gd` oyuncu denetimi ve MultiplayerSynchronizer durumunu içerir. İstemci hareketi yerel olarak tahmin eder. Sunucu gelen girdiyi işler ve konumu düzeltir.
> - `scenes/bunker.tscn`, `scripts/bunker.gd` ve `scripts/deck_layout.gd` 550 bölmeli gemiyi oluşturur. Üstte 138 kablo galerisi ve labirent bölmesi, ortada köprü, kargo, motor, balast ve karantina için 250 bölme, altta pompalar, sintine, Aft Armory ve Surge Bay için 162 bölme bulunur. `scenes/gallery_navigation.res`, `scenes/bunker_navigation.res` ve `scenes/drains_navigation.res` aynı çarpışma geometrisinden üretilmiştir. Katlar iki yönlü rampalar ve tek yönlü iniş kapaklarıyla bağlanır.
> - `scripts/brood.gd` hikâye kayıtlarını, Skitter dalgalarını, flaşı, kitini, Echo üretimini ve Matriarch evrelerini yönetir. Ortak parça şansı %12'den başlar. Sunucu parça çıkmayan her avda şansı 6,5 yüzde puan artırır. Üst sınır %90'dır. Bir parça düştüğünde olasılık başlangıca döner.
> - `scripts/shift.gd` sigortalar, piller, jeneratörler, V1 vanası, B1 şalteri, G4 kilidi, gözlem kameraları, silahlı çatışma (`Rivet Gun`, `Arc Cutter`, cephane kutuları), 4 yan görev kontratı, tek kullanımlık 14 saniyelik acil ışık dalgası (`V`), canlandırma ve tahliyeyi yönetir. Ortak sigortalar ve görev ilerlemesi sunucuda tutulur. Bir oyuncu ayrılsa da toplanan ilerleme kaybolmaz.
> - `scripts/bunker.gd` yakın bölgeleri etkinleştirir, uzak katları gizler ve üç katta seyrek dağıtılmış, titreyip cızırdayan loş retro tavan lambalarını (acil ışık dalgası sırasında tümünü 14 saniye boyunca tam güçte) yönetir.
> - `scripts/atmosphere.gd` bölgeye göre aydınlatma, hacimsel sis, buhar, toz ve su dalgası tepkilerini yerel olarak işler.
> - `scripts/hunters.gd` ve `scripts/ai/hunter.gd` algı, takip, rota, ses, silah isabet/hasar/ölüm ve uzaklığa göre güncelleme sıklığını yönetir. Sekiz yaratık türü aynı ağ güncelleme sistemini kullanır. Skitter ve Matriarch hareketlerine evreye göre `scripts/brood.gd` karar verir.
> - `ui/`, `shaders/`, `assets/models/` ve `assets/audio/` arayüzü, malzemeleri, 50 GLB modeli ve 33 WAV kaydını içerir.
> - `tools/passages.py` ile üretilen altı koridor tasarımı 312 bölmeye dağılır. Basınç kemerleri, organik yuvalar, hasarlı fanlar, hidrolik taşıyıcılar, yoğuşturucular ve vinçler katlara kimlik verir.
> - `scripts/startle.gd` her oyuncu için bağımsız bir sıra üretir. Sekiz yaratık tükenmeden sıra yenilenmez. Sonuncusu yeni sıranın başına gelmez. Yürüyüş mesafesi, bekleme süresi (26–58 saniye), yön, hız ve ses perdesi değişir. Kamera ekranına girişte de olasılığa bağlı bir karşılaşma yaşanabilir. Yakın tehlike, etkileşim ve son çatışma sırasında efektler iptal edilir. SETTINGS → JUMPSCARES ile şiddeti azaltabilir veya kapatabilirsin.
> - `ui/touch.gd` parmakları birbirinden bağımsız izler. Android'de otomatik etkinleşir. Masaüstünde denemek için `-- --touch` kullan.
> - `user://lobby.cfg` Windows'ta `%APPDATA%\ShiftEnd04\lobby.cfg` konumundadır.
>
> ## Üretim ve doğrulama
>
> [Dead Current galerisi ve oyun kaydı](evidence/current/index.html) ile [test raporu](evidence/current/TESTLER.md) bu sürüme aittir. [Night Watch](evidence/nightwatch/index.html) önceki sürümdür.
>
> Aşağıda `godot` Godot 4.7.2 konsol çalıştırıcısını, `blender` Blender çalıştırıcısını temsil eder. Depoda üretilmiş dosyalar bulunur. Oynamak için Python, uv ve Blender gerekmez. Yalnızca ilgili varlıkları yeniden oluşturacaksan varlık üretim komutlarını çalıştır.
>
> ```powershell
> blender --background --factory-startup --python tools/characters.py
> blender --background --factory-startup --python tools/brood.py
> uv run --with numpy tools/environment.py
> uv run --with numpy tools/passages.py
> uv run --offline --with numpy tools/deck_models.py
> uv run --offline --with numpy tools/vertical.py
> uv run --offline --with numpy tools/gear.py
> uv run --with numpy tools/torch.py
> python tools/sound.py
> godot --headless --path . --import
> godot --headless --path . --script res://tools/environment_check.gd -- --bake
> godot --headless --path . --script res://tests/touch.gd -- --touch
> godot --headless --path . --quit
> godot --headless --path . --script res://tests/mist.gd
> godot --fixed-fps 30 --resolution 1280x720 --write-movie build/nightwatch.avi --path . --script res://tests/encounters.gd -- --reel
> godot --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/mist.gd -- --shots
> godot --headless --path . --script res://scripts/ai/verify_hunters.gd
> godot --headless --path . --max-fps 60 --script res://tests/controls.gd
> godot --headless --path . --max-fps 60 -- --qa --solo --opening
> .\tools\check.ps1 -Count 1 -Godot godot
> .\tools\check.ps1 -Count 4 -Godot godot
> .\tools\check.ps1 -Count 2 -Godot godot -Regroup
> .\tools\check.ps1 -Count 4 -Godot godot -Regroup
> ```
>
> `--bake` kullanılmazsa mevcut üç katın navigasyon ağı denetlenir. `--bake` üç navigasyon dosyasını yeniden üretir. Dört kişilik sınama üç istemcinin çıkışından sonra oyunun devamını denetler. `-Regroup` tahliyeyi tüm oyuncular bağlıyken sınar. Otomatik test oyuncuları etkileşim noktalarına taşır ve görev aşamasında yakalanmaya karşı geçici koruma verir. Girdi sınaması başlangıçtan batıdaki ilk sigortaya yürür. `--opening` sınaması ise doğal dalgalar ve hasar açıkken yön işaretlerini izleyerek kurtarma dolabına yürür. Yaratık davranışları ayrı bir testte sınanır. Test kodu sürüm paketine dahil edilmez.
>
> ## Windows ve Android derlemesi
>
> Godot 4.7.2 konsol çalıştırıcısı, Windows ve Android şablonları, Android SDK ile JDK 17 gerekir. PowerShell 7'de proje kökünden çalıştır.
>
> ```powershell
> .\tools\release.ps1
> ```
>
> İstersen `-WindowsOnly` veya `-AndroidOnly` ekle. Windows dosyası oyun verilerini içerir. Her iki paketin dosya dizini `tools/check_package.ps1` ile denetlenir. Android imza anahtarı kullanıcı profilindeki `.android\ShiftEnd04-release` klasöründe tutulur. Bu klasörü özel tut. Gelecek güncellemeler aynı imza anahtarıyla üretilmeli. Şifre Windows kullanıcı hesabına bağlı DPAPI korumasındadır.
>
> ## Varlıklar ve lisanslar
>
> Bu sürümde harici CC0 paketi kullanılmadı. Model, ses ve doku üretim kodu `tools/` altında yer alır. Başlık görseli bu oyun için ImageGen ile üretildi. Arayüz yazı tipleri Anton, Barlow Condensed ve Share Tech Mono'dur. SIL Open Font License metinleri `ui/fonts/` altındadır. Godot'un ve yazı tiplerinin lisanslarını iki pakette de SETTINGS → LICENSES altında okuyabilirsin.
> '@ | Set-Content -Encoding utf8 -LiteralPath 'README.md'
> @'
> SHIFT END — SECTOR 04    /    DEAD CURRENT 1.2.0
> Windows x64 ve Android   /   Tek oyuncu veya 2–4 kişilik ekip
>
> BAŞLATMA
> Windows'ta ShiftEnd-1.2.0-Windows-x64.exe tek başına çalışır.
> Android'de ShiftEnd-1.2.0-Android.apk paketini kullan. Oyun yatay ekranda açılır.
> SOLO SHIFT ile başla. Ekip kurmak için aşağıdaki adımlara bak.
> SETTINGS menüsünde görüntü kalitesi, film efekti, ses ve bakış hassasiyetini ayarlayabilirsin.
>
> DOKUNMATİK KONTROLLER
> Sol çubuğu sürükleyerek yürü, daha ileri iterek koş. Sağda kaydırarak bak.
> USE ile etkileşime gir. Mekanizmalar ve ekip arkadaşını kaldırmak için basılı tut.
> LAMP feneri açıp kapatır, CELL yedek pili takar. CROUCH ile eğil, STAND ile doğrul.
> Silahsızken FLASH kullan. Silah alınca FIRE, ECHO, CRAFT +4 ve ayrı FLASH düğmeleri görünür.
> İki silahın varsa silah adına dokunarak değiştir. Sağ üstteki görev kutusu kayıtları açar.
> Kamera ekranında PREV ve NEXT ile geçiş yap. Geri tuşu kameradan çıkar veya menüyü açar.
>
> SİSLİ LABİRENT
> Üç güvertede toplam 550 bölme var. PORT BALLAST ve STARBOARD BALLAST orta kattaki dış koridorlardır.
> CABLE MAZE üst güvertedeki kablo labirenti, BILGE LINES alt güvertedeki sintine hatlarıdır.
> Sarı işaret erişilebilir rotayı izler. Ekip bir sigorta aldığında sıradaki hedefi yürüme mesafesine göre seçer.
> Dış hatlarda yedek pil ve cephane bulabilirsin. Kırmızı ışıklar iskele, turkuaz ışıklar sancak tarafını işaretler.
> Sekiz yaratığın her biri farklı bir yakın plan ve sesle karşına çıkabilir. Bu olaylar tek başına hasar vermez.
> Sıra, zaman, geliş yönü ve ses perdesi değişkendir. Sekiz yaratığı da görmeden aynı yüz tekrarlanmaz.
> SETTINGS menüsündeki JUMPSCARES düğmesiyle FULL, REDUCED ve OFF arasında geçiş yapabilirsin.
> REDUCED sesi kısar, kamerayı geri çeker ve sarsıntıyı kapatır. OFF sadece bu ani görüntüleri ve seslerini kapatır.
> Gerçek yaratıklar her ayarda saldırabilir. Her oyuncu kendi ayarını kullanır.
>
> İLK DAKİKA
> USV-04'te mahsur kaldın. Amacın gemiden sağ çıkmak. Ekrandaki sarı baklava en yakın dönemece,
> sağ üstteki yazı ise asıl hedefine işaret eder. Tab tuşunu basılı tutarak kayıtları tekrar oku.
> 1. Karşındaki köprü terminaline yaklaş. E ile ilk kaydı aç. İkinci kez E'ye basarsan kameralara geçersin.
> 2. Orta güvertedeki pompa rölesini E ile çalıştır. Önüne çıkan Skitter'lara dönüp Boşluk veya sol tık ile flaş patlat.
>    Flaş 14 metre içindeki ve görüşündeki küçük yaratıkları 2,8 saniye sersemletir. Dört saniyede yenilenir.
> 3. Kargo bölümündeki 07 numaralı kurtarma dolabını aç. Tüm ekip 12'şer mermi ve birer Rivet Gun alır.
>
> AV VE ANAHTAR
> Küçük, hızlı Skitter'lar farklı güvertelerde, aralıklarla ortaya çıkar. Ayak hizasına nişan al.
> Her avda son vuruşu yapan oyuncu 1 kitin (Chitin) kazanır. C ile 1 kitinden 4 Echo mermisi üret.
> Sağ tıkla Echo ateşle. En fazla 16 tane taşırsın. Normal mühimmat 6'nın altına düşerse yavaşça yenilenir.
> Bazı Skitter'lar ayrıca nadir mühür parçası bırakır. Ekip üç parçayı paylaşır. Bir arkadaşın ayrılırsa parçalar kalır.
> Başlangıç şansı %12. Her sonuçsuz avda 6,5 yüzde puan artar, en fazla %90'a çıkar. Parça düşünce %12'ye döner.
>
> GEMİYE GÜÇ VER
> Üç güvertedeki altı turuncu sigortayı E ile al. Sigortaları ekip paylaşır. Mavi noktalar yedek pildir.
> Alt güvertede V1 basınç vanasını aç. Ardından üst doğu güvertesindeki B1 şalterini kapat.
> İki yönlü rampalar katları bağlar. Kapaklar tek yönlü iniş sağlar. V1 ile batıdaki, B1 ile merkezdeki kapak açılır.
> Doğu salonunda G1 ve G3 ikişer, G2 ve G4 birer sigorta ister. G4 için B1 gerekir.
> Her sigorta için E'ye bas. Ardından E'yi 3,2 saniye basılı tutarak jeneratörü çalıştır.
>
> KARANTİNA VE TAHLİYE
> Dört jeneratör ve üç mühür parçası hazırken orta güvertede pompa koridorunun sonundaki karantina kapısına git.
> E ile anahtarı birleştirip kapıyı aç. İçeri girmeden Echo mermilerini hazırla.
> • Matriarch kırmızıya dönünce yana kaç. Zırhını Echo deler. Mavi ışıkta normal mermiler de hasar verir.
> • Dış zırh kırılınca pompa rölesine koş. Havalandırmadan çıkacağı yeri kükremesi ele verir.
>   Dönüp Echo ile vurursan zaman kazanırsın. Matriarch röleye 24 metreden yakınken E ile vericiyi çalıştır.
> • Altı metrelik çemberde kal. Cihazın yanındaki Skitter'ları vur veya flaşla durdur. JAMMED yazarsa dolum durur.
>   Toplam 16 saniye dolumdan sonra son saldırıya geç. Matriarch ölünce tahliye kilidi açılır.
> • Merkezdeki AIRLOCK EXIT kapısında hayatta kalan herkes sekiz saniye birlikte beklemeli.
>
> YAN GÖREVLER
> Alt doğudaki Aft Armory'de iki Hull Crawler'ı öldür, cephane kutularını ve Arc Cutter'ı al.
> Alt batıdaki Surge Bay'de Rust Brute'u yen. Kapasitörü alıp V ile 14 saniye boyunca tüm ışıkları aç.
> Bu özelliği vardiya başına bir kez kullanabilirsin. Dört yan görevin durumunu Tab ekranında görürsün.
>
> TUŞLAR
> WASD          Hareket                 Fare         Bakış
> Shift         Koş                     Ctrl         Eğil
> Sol tık / G   Silahsızken flaş, silahlıyken normal atış
> Boşluk        Flaş                    Sağ tık      Echo atışı
> C             4 Echo üret             1 / 2        Silah seç
> Tekerlek      Silah değiştir          V            Acil ışık dalgası
> F             Fener                   R            Yedek pil tak
> Q             Pil bırak               E            Etkileşim
> E basılı      Kolu çevir veya yakındaki ekip arkadaşını kaldır
> Tab basılı    Kayıtlar ve yan görevler             Esc    Menü veya kameradan çık
> A / D         CCTV değiştir           F11          Tam ekran
>
> HAYATTA KALMA
> Feneri kapatınca acil durum pili %12'ye kadar kendini doldurur. Flaş için en az %2 gerekir.
> Skitter veya Matriarch ilk isabette seni yaralar. Dokuz saniye yeniden darbe almadan uzaklaşırsan iyileşirsin.
> Yere düşen bir arkadaşını 25 saniye içinde yanına giderek E'yi basılı tutup kaldır. Herkes düşerse RETRY SHIFT'i seç.
> Silah sesi avcıları çeker. Kamera kullanırken bedenin açıkta kalır.
> Taklitçi ekip rengini taklit eder. Işığı üzerinde tutarsan saldırır.
> Kör Avcı koşu ve jeneratör seslerine yönelir. Feneri kapatıp eğilerek uzaklaş.
> Gözetleyici tavanda dolaşır. Işık tutulursa diğer avcıları uyarır.
> Kırıcı üçüncü jeneratörle uyanır. İki feneri birlikte tutarak sersemlet. Tek kişi kaldığında bir fener yeterli.
>
> BİRLİKTE OYNAMA
> Sunucu HOST COOP SESSION seçer. En fazla üç arkadaş JOIN COOP SESSION ile sunucunun ulaşılabilir IP adresini girer.
> Varsayılan bağlantı noktası 7777/UDP. Aynı bilgisayarda 127.0.0.1 kullanılabilir.
> Yerel ağ, mevcut bir sanal LAN veya UDP tüneli desteklenir. Dış bağlantı adresini ilgili ağ belirler.
> Herkes adını ve rengini seçip READY düğmesine basar. Sunucu da hazır olunca START SHIFT etkinleşir.
> Vardiya başladıktan sonra yeni katılım kapanır. Bir istemci ayrılırsa diğerleri devam eder.
> Sunucu ayrılırsa oturum kapanır. Çevrimiçi menü oyunu durdurmaz.
> Windows'ta ayarlar ve son bağlantı bilgileri %APPDATA%\ShiftEnd04\lobby.cfg içinde saklanır.
> '@ | Set-Content -Encoding utf8 -LiteralPath 'OYNA.txt'````
>
> - Ran `Get-Date -Format T; Get-ChildItem assets/models/*.glb | Measure-Object | ForEach-Object Count; Get-Content README.md -TotalCount 9; Get-Content build/current-four.log | Select-String 'COMPLETED failures'`
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; $appPid=Invoke-ShiftAndroid shell pidof $id; function Save-ShiftScreen([string] $name) {
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid shell screencap -p /sdcard/shift.png; Invoke-ShiftAndroid pull /sdcard/shift.png "evidence/current/$name.png"; ffmpeg -y -loglevel error -i "evidence/current/$name.png" -vf scale=864:-2 "build/$name.png"
> }
> Invoke-ShiftAndroid shell input tap 380 374; Start-Sleep -Seconds 3; Save-ShiftScreen 'release-bridge'; Invoke-ShiftAndroid shell input swipe 352 538 352 431 1250; Invoke-ShiftAndroid shell input tap 250 158; Start-Sleep -Milliseconds 600; Save-ShiftScreen 'release-walk'; Invoke-ShiftAndroid shell input keyevent 4; Start-Sleep -Seconds 1; Save-ShiftScreen 'release-pause'; Invoke-ShiftAndroid logcat -d --pid=$appPid | Select-String "I godot |E godot |FATAL" | Select-Object -Last 6; Get-Date -Format T`
>
> - Ran `gh api repos/aicommands79-debug/ShiftEnd/releases --jq '.[]|{tag:.tag_name, draft:.draft, files:[.assets[]|{name,state,size}]}' ; Get-Date -Format T; Get-ChildItem -File build/DeadCurrent -Name; Get-Content build/current-solo.log | Select-String 'PASS' | Measure-Object | ForEach-Object Count`
>
> </details>
>
> Son APK’da dokunmatik çubukla yürüdüm, feneri kapattım ve Android’in geri tuşuyla duraklatma menüsünü açtım. Ekran görüntülerini kaydettim. Bu test emülatörde yapıldı. Fiziksel bir telefonda kare hızı ve pil tüketimi henüz ölçülmedi.
>
> <details><summary>Ran 3 commands</summary>
>
> - Ran `$apk="$PWD/build/DeadCurrent/ShiftEnd-1.2.0-Android.apk"; $id="com.aicommands79.shiftend04"; $bt="$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0"; function Invoke-ShiftAndroid { & "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -s emulator-5584 @args };
> Invoke-ShiftAndroid wait-for-device; Invoke-ShiftAndroid emu kill; Get-Date -Format T; Get-Process -Name gh -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,CPU,StartTime; Get-Content build/current-controls.log -Tail 4; Get-Content build/current-mist.log -Tail 2; Get-ChildItem -Name evidence/current/lanes; (Get-ChildItem assets/audio/*.wav).Count`
> - Ran `@'
> <!doctype html>
> <html lang="tr"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Shift End · Dead Current</title>
> <style>
> *{box-sizing:border-box}body{margin:0;background:#090e10;color:#eeeae1;font:16px/1.6 system-ui,sans-serif}main,header,footer{width:min(1160px,92%);margin:auto}header{padding:6vh 0 2rem}h1,h2,h3,p,figure{margin:0}h1{line-height:1.05;font-size:clamp(42px,7.4vw,96px);letter-spacing:-.055em;text-transform:uppercase;margin:.2em 0}p{color:#afbfbe;max-width:70ch}small,span,figcaption,nav{font:600 13px/1.5 ui-monospace,Consolas,monospace;letter-spacing:.08em;text-transform:uppercase}small,span,a:hover{color:#ff8848}nav{display:flex;gap:18px;flex-wrap:wrap;margin:24px 0 0}a{color:#abe4da;text-underline-offset:.32em}section{margin:4rem 0 0;border-top:1px solid #324345;padding-top:1.6rem}h2{font-size:clamp(24px,4vw,40px);line-height:1.15;letter-spacing:-.04em;margin:8px 0 14px}h3{font-size:1.3rem;display:flex;align-items:center;gap:12px;margin:2rem 0 .65rem}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}figure{position:relative}img,video{display:block;background:#010203;width:100%;height:auto;border:1px solid #263437}img{transition:border-color .15s ease}a:hover img{border-color:#ff8848}figcaption{color:#bacacb;margin:8px 0 12px;font-size:12px}footer{padding:48px 0 72px;font-size:14px}video{aspect-ratio:16/9}details{margin:16px 0}summary{color:#ffae78;cursor:pointer;padding:12px 0}summary:hover{color:#fff}summary::marker{color:#ff7842}strong{color:#efe8dc}#mobile .grid{margin-top:20px}@media(max-width:650px){.grid{grid-template-columns:1fr;gap:6px}section{margin-top:34px}small,span,nav{font-size:11px}}
> </style>
> <header><small>USV-04 &nbsp;/&nbsp; Sector 04 &nbsp;+&nbsp; 1.2.0</small><h1>Dead Current</h1>
> <p>Shift End'in yeni sürümünden oyun içi kayıtlar. Tam boy görmek için görüntüye dokun.</p>
> <nav><a href="#mobile">Android</a><a href="#lanes">Koridorlar</a><a href="#creatures">Yaratıklar</a><a href="#reel">Video</a></nav></header>
> <main>
> <section id="mobile"><span>01 &nbsp; / &nbsp; Android</span><h2>Köprüde uyanış</h2>
> <p>İmzalı APK, Pixel 6 emülatörü. Sol çubukla köprü kayıt cihazına yaklaşıp feneri kapattık. Geri tuşuyla vardiyayı duraklattık.</p>
> <div class="grid"><figure><a href="release-menu.png"><img src="release-menu.png" loading="lazy" alt="Ana menü"></a><figcaption>Ana menü</figcaption></figure><figure><a href="release-bridge.png"><img src="release-bridge.png" loading="lazy" alt="Köprü · 5 metre"></a><figcaption>Köprü · 5 metre</figcaption></figure><figure><a href="release-walk.png"><img src="release-walk.png" loading="lazy" alt="Fener kapalı · 2 metre"></a><figcaption>Fener kapalı · 2 metre</figcaption></figure><figure><a href="release-pause.png"><img src="release-pause.png" loading="lazy" alt="Duraklatma ve kontroller"></a><figcaption>Duraklatma ve kontroller</figcaption></figure></div></section>
> <section id="lanes"><span>02 &nbsp; / &nbsp; Geminin içi</span><h2>Altı yeni koridor tasarımı</h2>
> <div class="grid"><figure><a href="lanes/bloom.png"><img src="lanes/bloom.png" loading="lazy" alt="Organik istila"></a><figcaption>Organik istila</figcaption></figure><figure><a href="lanes/intake.png"><img src="lanes/intake.png" loading="lazy" alt="Kırık hava girişi"></a><figcaption>Kırık hava girişi</figcaption></figure><figure><a href="lanes/condenser.png"><img src="lanes/condenser.png" loading="lazy" alt="Yoğuşturucu"></a><figcaption>Yoğuşturucu</figcaption></figure><figure><a href="lanes/hoist.png"><img src="lanes/hoist.png" loading="lazy" alt="Vinç yolu"></a><figcaption>Vinç yolu</figcaption></figure><figure><a href="lanes/gantry.png"><img src="lanes/gantry.png" loading="lazy" alt="Hidrolik taşıyıcılar"></a><figcaption>Hidrolik taşıyıcılar</figcaption></figure><figure><a href="lanes/pressure.png"><img src="lanes/pressure.png" loading="lazy" alt="Basınç kemeri"></a><figcaption>Basınç kemeri</figcaption></figure></div></section>
> <section id="creatures"><span>03 &nbsp; / &nbsp; Sekiz karşılaşma</span><h2>Yaratıklar ve yakın planlar</h2>
> <p>Yaratıkları yakından görebilmen için konumlarını oyun motorunda ayarladık. Normal oynanışta sıraları ve ortaya çıkış zamanları değişiyor.</p>
> <h3><span>01</span> Taklitçi</h3><div class="grid"><figure><a href="mimic_warden.png"><img src="mimic_warden.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="mimic_warden_impact.png"><img src="mimic_warden_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>02</span> Kör Avcı</h3><div class="grid"><figure><a href="blind_stalker.png"><img src="blind_stalker.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="blind_stalker_impact.png"><img src="blind_stalker_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>03</span> Gözetleyici</h3><div class="grid"><figure><a href="ceiling_watcher.png"><img src="ceiling_watcher.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="ceiling_watcher_impact.png"><img src="ceiling_watcher_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>04</span> Kırıcı</h3><div class="grid"><figure><a href="breacher.png"><img src="breacher.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="breacher_impact.png"><img src="breacher_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>05</span> Gövde Sürüngeni</h3><div class="grid"><figure><a href="hull_crawler.png"><img src="hull_crawler.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="hull_crawler_impact.png"><img src="hull_crawler_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>06</span> Pas Zalimi</h3><div class="grid"><figure><a href="rust_brute.png"><img src="rust_brute.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="rust_brute_impact.png"><img src="rust_brute_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>07</span> Skitter</h3><div class="grid"><figure><a href="skitter.png"><img src="skitter.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="skitter_impact.png"><img src="skitter_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div><h3><span>08</span> Matriarch</h3><div class="grid"><figure><a href="matriarch.png"><img src="matriarch.png" loading="lazy" alt="Oyun kamerası"></a><figcaption>Oyun kamerası</figcaption></figure><figure><a href="matriarch_impact.png"><img src="matriarch_impact.png" loading="lazy" alt="Jumpscare"></a><figcaption>Jumpscare</figcaption></figure></div></section>
> <section id="reel"><span>04 &nbsp; / &nbsp; 720p · 30 sn</span><h2>Oyun içinden görüntüler</h2>
> <p><strong>Ani görüntüler ve sesler içerir.</strong> Video sen başlatınca oynar.</p>
> <details><summary>Videoyu göster</summary><video src="Dead-Current.mp4" preload="none" poster="lanes/condenser.png" playsinline controls></video></details>
> </section></main><footer><a href="TESTLER.md">Test raporu</a> &nbsp; / &nbsp; <a href="../../OYNA.txt">Türkçe rehber</a> &nbsp; / &nbsp; <a href="#">Başa dön</a></footer></html>
> '@ | Set-Content -Encoding utf8 -LiteralPath 'evidence/current/index.html'`
> - Ran `$ErrorActionPreference='Stop'; $repo="aicommands79-debug/ShiftEnd"; $release=gh release view v1.2.0 --repo $repo --json assets,isDraft,tagName | ConvertFrom-Json; if ($release.assets.Count -ne 2 -or $release.tagName -ne 'v1.2.0'){throw "Wrong release artifacts"}; foreach($name in 'ShiftEnd-1.2.0-Android.apk','ShiftEnd-1.2.0-Windows-x64.exe') {
> $f=Get-Item -LiteralPath "build/DeadCurrent/$name"; $item=$release.assets | Where-Object name -eq $name; $hash='sha256:'+(Get-FileHash -LiteralPath $f.FullName).Hash.ToLowerInvariant(); if ($item.digest -ne $hash -or $item.state -ne 'uploaded' -or $item.size -ne $f.Length){throw 'Check upload'}; Write-Output "SHA-256 match $name" }
> if ($release.isDraft) {gh release edit v1.2.0 --repo $repo --draft=false --latest; if ($LASTEXITCODE){throw 'Publish failed'}}; gh release view v1.2.0 --repo $repo --json assets,isDraft,url,tagName,publishedAt --jq '{url,isDraft,tagName,publishedAt,files:[.assets[]|{name,size,state,url}]}'; Get-Date -Format T`
>
> </details>
>
> [Dead Current 1.2.0 GitHub’da yayımlandı](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.2.0). APK ve EXE’nin SHA‑256 değerleri yerel dosyalarla eşleşiyor. Depo özel olduğu için indirme bağlantıları erişimi olan hesaplarda açılır. Son olarak oyun içi galeriyi ve Türkçe rehberin bağlantılarını kontrol ediyorum.
>
> <details><summary>Ran 2 commands</summary>
>
> - Ran ``@'
> # Shift End 1.2.0 — Dead Current
>
> [GitHub sürümü](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.2.0) · [Oyun içi galeri](index.html) · [Türkçe kılavuz](../../OYNA.txt)
>
> ## Sonuçlar
>
> | Sınama | Gözlem |
> | --- | --- |
> | Harita | Üç katta 550 bölme, 1.049 navigasyon kontrolü, sıfır hata. Altı tasarım 312 bölmede kullanılıyor. |
> | Yaratıklar | Sekiz modelde 24 animasyon. Davranış sınamasında 560 karar, iki yakalama ve iki uyarı, sıfır hata. |
> | Jumpscare | Sabit tohumlu testte sekiz farklı yüz, değişken süreler, yeni döngü sınırı, hareketsiz bekleme, kamera olasılığı, tehlike, son çatışma, duraklatma, azaltılmış ve kapalı ayar kontrolleri geçti. |
> | Görüntüler | Sekiz model ve sekiz yakın plan oyun kamerasıyla kaydedildi. Çekim sahnelerinde karakterler konumlandırıldı ve gerçek saldırılar durduruldu. Video 902 kare, 1280×720, 30 fps. |
> | Tek oyuncu | Açılışta işareti izleyerek silaha hasar açıkken ulaşıldı. Ayrı görev sınamasında 88 kontrol, yeniden deneme, tahliye ve menü dönüşü geçti. |
> | Çok oyuncu | Aynı bilgisayarda bir sunucu ve üç istemciyle eş zamanlı tahliye sınaması geçti. Dört işlem de sıfır hata bildirdi. |
> | Dokunmatik kontrol | Üç bağımsız dokunuş, hareket, kamera, etkileşim, silah değiştirme, izleyici, canlandırma, dokunmayı iptal etme ve duraklatma testleri geçti. |
> | Windows | Oyun verisi gömülü EXE bağımsız çalıştı ve tek oyunculu vardiya başladı. Vulkan Forward+ ile çıkış kodu sıfır. Authenticode imzası yok. |
> | Android | İmzalı APK, Pixel 6 x86-64 emülatöründe kuruldu. Hızlandırılmış Vulkan ile ana menü, oyun, dokunmatik yürüyüş, lamba düğmesi ve Android geri tuşu denendi. İmza v2 ve v3 doğrulandı. |
> | Dağıtım | EXE içindeki 246 ve APK içindeki 250 oyun girdisi izin verilen dosyalarla karşılaştırıldı. Özel konuşma kayıtları paketlerin dışında. GitHub'a yüklenen iki dosyanın boyutu ve SHA-256 özeti yerel kopyalarla eşleşti. |
>
> Görev sınamaları test oyuncularını belirli konumlara taşır ve bazı bölümlerde geçici koruma sağlar. Fiziksel telefonlarda performans, farklı cihazlar arasında çevrimiçi oyun ve tüm vardiyanın dokunmatik kontrollerle elle bitirilmesi sınanmadı. Yazılımsal Vulkan emülatörü ilk denemede oyun sahnesini zamanında gösteremedi. Android ekran görüntüleri, donanım hızlandırmalı emülatörde son APK'dan alındı.
>
> ## Dağıtım dosyaları
>
> - [ShiftEnd-1.2.0-Windows-x64.exe](../../build/DeadCurrent/ShiftEnd-1.2.0-Windows-x64.exe) · 121.069.032 bayt · SHA-256 `7dafefc82a8054f2a79e26765420b407e6198976f8668ff07f07274da6e44d14`
> - [ShiftEnd-1.2.0-Android.apk](../../build/DeadCurrent/ShiftEnd-1.2.0-Android.apk) · 90.008.918 bayt · SHA-256 `2648bc0a9ea1d85b4f061ab956eaa613f0ebb5a643d67d71caa6b17548f4001f`
> '@ | Set-Content -Encoding utf8 -LiteralPath 'evidence/current/TESTLER.md'``
> - Ran `$gallery=Get-Content evidence/current/index.html -Raw; $links=[regex]::Matches($gallery,'(?:src|href|poster)="([^"#][^"]*)"'); $bad=0; foreach ($link in $links){$p=Join-Path 'evidence/current' $link.Groups[1].Value; if (!(Test-Path -LiteralPath $p -PathType Leaf)){$p; $bad++}}; "Gallery links checked $($links.Count), missing $bad"; Get-ChildItem -LiteralPath build/DeadCurrent -File | Select-Object Name,Length; Get-Content build/current-export.log | Select-String 'validated|ERROR|KONUSMA' | Select-Object -First 10; git status --short | Select-Object -First 16; Get-Date -Format T`
>
> </details>
</details>

# 🎮 SHIFT END — DEAD CURRENT v1.2.0

Yeni sürüm hazır ve **GitHub’a yüklendi!**

| Platform | İndir |
|---|---|
| Windows x64 | [EXE — 121 MB](https://github.com/aicommands79-debug/ShiftEnd/releases/download/v1.2.0/ShiftEnd-1.2.0-Windows-x64.exe) |
| Android | [APK — 90 MB](https://github.com/aicommands79-debug/ShiftEnd/releases/download/v1.2.0/ShiftEnd-1.2.0-Android.apk) |

[GitHub sürüm sayfası](https://github.com/aicommands79-debug/ShiftEnd/releases/tag/v1.2.0) — Depoyu özel oluşturdum. İndirmek için GitHub hesabına giriş yapmalısın.

## Yenilikler

- Sekiz yaratığın modelleri ve 24 animasyonu yenilendi.
- Rastgele jumpscare zamanlaması, saldırı yönü ve ses değişimleri eklendi.
- 312 bölmeye altı farklı koridor tasarımı yerleştirildi.
- Mobil joystick, dokunmatik nişan alma ve ateş etme eklendi.
- Android performans modu ve yükleme ekranı hazırlandı.

## Oyun içi görüntüler

**Yeni yaratık**

![Kör Avcı](<./evidence/current/blind_stalker.png>)

**Jumpscare**

![Kırıcı jumpscare](<./evidence/current/breacher_impact.png>)

**Yeni koridor**

![Koridor](<./evidence/current/lanes/condenser.png>)

**Android sürümü**

![Mobil oynanış](<./evidence/current/release-bridge.png>)

[🎬 30 saniyelik yaratık ve jumpscare videosu](<./evidence/current/Dead-Current.mp4>) · [Tüm görüntüler](<./evidence/current/index.html>)

## Değerlendirmem

**8,7/10.** Tek oyunculu görevler, dört kişilik tahliye, yaratık davranışları ve 1.049 navigasyon kontrolü başarıyla tamamlandı.

Yaratıklar hâlâ stilize görünüyor. Android sürümünü emülatörde doğruladım, fiziksel telefonda performansını ölçmedim. Bu nedenle henüz 10/10 demem doğru olmaz.

[Detaylı test raporu](<./evidence/current/TESTLER.md>)

Model changed

gpt-6.3-astra -> gpt-5.6-luna

Reasoning effort changed

Ultra -> Light

> oyunu nasıl açcam

Windows’ta:

1. [EXE’yi indir](https://github.com/aicommands79-debug/ShiftEnd/releases/download/v1.2.0/ShiftEnd-1.2.0-Windows-x64.exe)
2. İndirdiğin `ShiftEnd-1.2.0-Windows-x64.exe` dosyasına çift tıkla.
3. Windows uyarısı çıkarsa **Daha fazla bilgi → Yine de çalıştır** seç.

Android’de:

1. [APK’yı indir](https://github.com/aicommands79-debug/ShiftEnd/releases/download/v1.2.0/ShiftEnd-1.2.0-Android.apk)
2. APK’yı açıp kuruluma izin ver.
3. Uygulamalar menüsünden **Shift End**’i başlat.

Windows sürümü tek EXE’dir, yanında PCK dosyası gerektirmez.

Reasoning effort changed

Light -> High

> haritayı biraz yenile ışıkları ve aydınlığı azalt harita normal bir uzay üssünden çok terkedilmiş olsun her yer pis olsun ve çalışan çok az şey olsun ,bu tarz oyun tarzını cyberpunk modern görünümünü yok et bu sanki uzun zaman önce terkedilmiş bir uzay istasyonu gibi olsun ve tozların altındaki makineler de o kadar modern olmasın onlar da eski tarz makineler olsun renk kullanımını azalt her şey "Sahnedeki tüm renklerin doygunluğunu (satürasyonunu) ciddi oranda azaltabilir misin? Çok daha soluk, mat, desatüre bir tonlama istiyorum. ve envanter sistemi ekle 4 slotlu atynıanda elimize bir eşya, araç alabilelim aynanda elimizde hem fener hem silah tutamayalım başka araçlar da ekle el aletleri olabilir teknolojik şeyler olabilir yaratıksal büyülü şeyler de olabilir sen karar ver dolaplara saklanabilme ekle dolaplara saklanmamızı gerektirecek asla bir şey yapamadığımız sadece kaçmasını bekliceğimiz bir yaratık ekle ve dolaplarda bulunup düşük ihtimalle bize jumpscare atıp oyunu bitirebilecek yaratık ekle [$caveman](~//.agents/skills/caveman/SKILL.md) [$find-skills](~//.agents/skills/find-skills/SKILL.md)

<details><summary>16 previous messages</summary>

> `caveman` ile kısa yazacağım. `find-skills` ile uygun Godot araçlarını kontrol edip ışık, envanter ve saklanma sistemlerini birlikte yenileyeceğim.
>
> <details><summary>Ran 6 commands, searched the web</summary>
>
> Searched the web for `https://skills.sh/`
>
> - Ran `Get-Location
> rg --files -g 'AGENTS.md' -g '!SonZil/**'
> Get-ChildItem scripts,ui,shaders | Select-Object Name,Length
> Get-Command Godot_v4.7.2-stable_win64_console.exe`
>
> Searched the web for `https://skills.sh/`
>
> - Ran `npx --yes skills find godot survival horror
> rg -n '^func |^const ' scripts/shift.gd scripts/bunker.gd
> Get-Content scripts/operator.gd`
>
> - Ran `Get-Content scripts/operator.gd -First 69
> Get-Content scripts/shift.gd | Select-Object -Skip 304 -First 54
> Get-Content scripts/shift.gd | Select-Object -Skip 465 -First 271
> rg -n 'weapon|hp_state|\.lit|grace|func ' scripts/brood.gd scripts/hunters.gd
> Get-Content shaders/aged_steel.gdshader,shaders/horror_post.gdshader`
>
> - Ran `$b=Get-Content scripts/bunker.gd
> $b[103..132]+$b[245..294]+$b[338..380]+$b[403..439]+$b[540..615]+$b[654..696]+$b[947..1031]
> Get-Content scripts/shift.gd | Select-Object -Skip 74 -First 93
> rg -n 'energy|color|dust|fog|density' scripts/atmosphere.gd
> rg -n 'weapon|flash|lit|charge|prompt|guide|func |touch' ui/hud.gd
> rg -n 'config|prop' scripts/operator.gd`
>
> - Ran `Get-Content tools/environment.py -First 154
> Get-Content scripts/bunker.gd | Select-Object -Skip 385 -First 19
> Get-Content scripts/shift.gd | Select-Object -Skip 377 -First 90
> Get-Content scripts/shift.gd -Tail 23
> Get-Content scripts/brood.gd | Select-Object -Skip 105 -First 75
> rg -n 'weapon|flash|grace|\.lit|_act\(' tests/exercise.gd tests/touch.gd
> Get-Content ui/hud.gd | Select-Object -Skip 148 -First 47
> Get-Content scripts/atmosphere.gd | Select-Object -Skip 152 -First 18
> Get-Content ui/kit.gd -First 24
> Get-Content shaders/title.gdshader`
>
> - Ran `Get-Content scripts/shift.gd | Select-Object -Skip 420 -First 43
> Get-Content scripts/shift.gd -Tail 27
> Get-Content scripts/brood.gd | Select-Object -Skip 108 -First 26
> Get-Content scripts/brood.gd | Select-Object -Skip 302 -First 17
> Get-Content scripts/bunker.gd | Select-Object -Skip 775 -First 18
> Get-Content scripts/bunker.gd | Select-Object -Skip 293 -First 34
> Get-Content tools/environment_check.gd | Select-String 'bake|obstacle|items|solid|navmesh' 
> Get-Content ui/hud.gd -First 68
> Get-Content scripts/atmosphere.gd -First 18
> rg -n 'func |lamp|env' scripts/bunker.gd | Select-String 'energy|emission'
> rg -n 'lamp|light|weapon|cutter|Swap|1 /|FLASH|FLASHLIGHT' ui/menu.gd
> Get-Content shaders/worklight.gdshader
> Get-Content scripts/sound.gd`
>
> </details>
>
> Dört yuva için fener, İngiliz anahtarı, perçin tabancası ve kesiciyi seçtim. Anahtar yakın dövüşte ve jeneratörleri hızla çalıştırmada kullanılacak. Yeni eklenti kurmaya gerek kalmadı.
>
> <details><summary>Created a file, ran 2 commands</summary>
>
> - Ran `Get-Content tools/environment.py | Select-Object -Skip 153 -First 22
> Get-Content scripts/hunters.gd | Select-Object -Skip 412 -First 30
> Get-Content scripts/bunker.gd | Select-Object -Skip 440 -First 32
> Get-Content scripts/bunker.gd | Select-Object -Skip 704 -First 19
> Get-Content scripts/shift.gd | Select-Object -Skip 189 -First 44
> Get-Content scripts/brood.gd | Select-Object -Skip 360 -First 32`
> - Wrote `./tools/relics.py` (+148 -0)
> - Ran `uv run --offline --with numpy tools/relics.py`
>
> </details>
>
> Makaralı kayıt masası, ibreli göstergeler, havalandırmalı dolaplar ve iki yeni yaratığın modelleri hazır. Şimdi kir, toz ve arızalı ışıkları yerleştiriyorum.
>
> <details><summary>Edited 11 files, explored 11 files, ran 6 commands</summary>
>
> <details><summary>Explored 6 files</summary>
>
> - Read `./shaders/title.gdshader`
> - Read `./ui/kit.gd`
> - Read `./scripts/bunker.gd`
> - Read `./shaders/aged_steel.gdshader`
> - Read `./shaders/horror_post.gdshader`
> - Read `./scripts/atmosphere.gd`
>
> </details>
>
> - Wrote `./ui/kit.gd` (+1 -1)
>
> - Wrote `./shaders/title.gdshader` (+1 -0)
>
> - Wrote `./shaders/aged_steel.gdshader` (+12 -3)
>
> - Wrote `./scripts/bunker.gd` (+57 -12)
>
> - Wrote `./shaders/horror_post.gdshader` (+3 -1)
>
> - Wrote `./scripts/atmosphere.gd` (+2 -2)
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --import *> build/ash-import.log
> Select-String 'ERROR|WARNING' build/ash-import.log | Select-Object -First 5
> Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 1200 --script res://tools/environment_check.gd -- --bake *> build/ash-bake.log
> Get-Content build/ash-bake.log -First 12`
>
> - Ran `Get-Content scripts/hunters.gd | Select-Object -Skip 335 -First 66
> Get-Content tests/touch.gd | Select-Object -Skip 135 -First 39
> Get-Content scripts/shift.gd | Select-Object -Skip 242 -First 43
> Get-Content tests/exercise.gd | Select-Object -Skip 520 -First 37
> Get-Content scripts/brood.gd | Select-Object -Skip 434 -First 16
> Get-Content scripts/shift.gd | Select-Object -Skip 727 -First 18
> Get-Content build/ash-bake.log -First 8`
>
> <details><summary>Explored 3 files</summary>
>
> - Read `./scripts/brood.gd`
> - Read `./scripts/hunters.gd`
> - Read `./scripts/operator.gd`
>
> </details>
>
> - Wrote `./scripts/brood.gd` (+5 -4)
>
> - Wrote `./scripts/operator.gd` (+55 -9)
>
> - Wrote `./scripts/hunters.gd` (+2 -2)
>
> - Ran `Get-Content build/ash-import.log -Tail 7
> Get-Content build/ash-bake.log -First 15
> Get-Date -Format T`
>
> - Ran `Get-Content scripts/bunker.gd | Select-Object -Skip 129 -First 55
> Get-Content scripts/deck_layout.gd -First 40
> Get-Content tools/environment_check.gd | Select-Object -First 111
> Get-Content scripts/shift.gd | Select-Object -Skip 765 -First 17
> Get-Content scripts/brood.gd | Select-Object -Skip 155 -First 11
> Get-Content scripts/startle.gd | Select-String 'Face|_animators|_models|_trigger|SHOTS'`
>
> - Ran `Get-Content tools/environment_check.gd | Select-Object -Skip 144 -First 69
> Get-Content scripts/bunker.gd | Select-Object -Skip 959 -First 50
> Get-Content scripts/shift.gd | Select-Object -Skip 232 -First 16
> Get-Content scripts/hunters.gd | Select-Object -Skip 100 -First 35
> Get-Content scripts/brood.gd | Select-Object -Skip 188 -First 23
> Get-Content tests/exercise.gd | Select-Object -Skip 628 -First 26`
>
> <details><summary>Explored a file</summary>
>
> - Read `./tools/environment_check.gd`
>
> </details>
>
> - Wrote `./tools/environment_check.gd` (+6 -0)
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 240 --script res://tools/environment_check.gd`
>
> <details><summary>Explored a file</summary>
>
> - Read `./scripts/shift.gd`
>
> </details>
>
> - Wrote `./scripts/shift.gd` (+66 -17)
>
> </details>
>
> Üç güverteye 195 saklanma dolabı yerleştirdim. Tüm dolaplara ulaşılabiliyor. 1.245 rota kontrolü geçti. Fener ve silah artık aynı anda elde görünmüyor.
>
> <details><summary>Created 2 files, edited 7 files, explored 7 files, ran 10 commands</summary>
>
> - Wrote `./scripts/haunt.gd` (+197 -0)
>
> - Ran `Get-Content scripts/shift.gd | Select-String 'func _drop|func _guide|doomed|_last|func command' -Context 0,4
> Get-Content scripts/startle.gd | Select-Object -Skip 71 -First 22
> Get-Content ui/touch.gd | Select-Object -Skip 45 -First 50
> Get-Content tests/controls.gd | Select-String 'light|flash|E |use'
> Get-Date -Format T`
>
> <details><summary>Explored 7 files</summary>
>
> - Read `./scripts/startle.gd`
> - Read `./tests/exercise.gd`
> - Read `./ui/touch.gd`
> - Read `./scripts/haunt.gd`
> - Read `./ui/hud.gd`
> - Read `./scripts/shift.gd`
> - Read `./tests/touch.gd`
>
> </details>
>
> - Wrote `./tests/exercise.gd` (+2 -0)
>
> - Wrote `./scripts/startle.gd` (+17 -6)
>
> - Wrote `./ui/touch.gd` (+22 -14)
>
> - Wrote `./scripts/shift.gd` (+2 -2)
>
> - Wrote `./scripts/haunt.gd` (+1 -2)
>
> - Wrote `./tests/touch.gd` (+2 -1)
>
> - Wrote `./ui/hud.gd` (+42 -7)
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 220 --script res://tests/touch.gd -- --touch`
>
> <details><summary>Explored a file</summary>
>
> - Read `./tests/touch.gd`
>
> </details>
>
> - Wrote `./tests/touch.gd` (+1 -1)
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 260 --script res://tests/touch.gd -- --touch
> Get-Date -Format T`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 9400 --script res://tests/controls.gd *> build/ash-controls.log
> Get-Content build/ash-controls.log -Tail 5
> Select-String -Path build/ash-controls.log -Pattern "ERROR|FAIL" -CaseSensitive | Select-Object -First 6`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 9400 -- --qa --solo *> build/ash-solo.log
> Get-Content build/ash-solo.log -Tail 5
> Select-String -Path build/ash-solo.log -Pattern "ERROR|FAIL" -CaseSensitive | Select-Object -First 6`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 9400 --script res://tests/mist.gd *> build/ash-mist.log
> Get-Content build/ash-mist.log -Tail 5
> Select-String -Path build/ash-mist.log -Pattern "ERROR|FAIL" -CaseSensitive | Select-Object -First 6`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --max-fps 60 --quit-after 9400 -- --qa --solo --opening *> build/ash-opening.log
> Get-Content build/ash-opening.log -Tail 5
> Select-String -Path build/ash-opening.log -Pattern "ERROR|FAIL" -CaseSensitive | Select-Object -First 6`
>
> - Ran `Get-Content tests/touch.gd -First 89
> Get-Content scripts/shift.gd | Select-String 'items.size|for .*items|.door|target==TERMINAL'
> Get-Content tools/release.ps1 -First 25
> Get-Content scripts/hunters.gd | Select-String 'hp_state|caught'
> rg -n 'DEAD CURRENT|D E A D|1.2.0|DeadCurrent|10200|1.2.0.0' project.godot export_presets.cfg ui/menu.gd
> Get-Content build/ash-mist.log -Tail 5
> Get-Content build/ash-solo.log -Tail 6`
>
> - Wrote `./tests/ash.gd` (+144 -0)
>
> - Ran `Get-Content build/ash-solo.log -Tail 10
> Get-Content build/ash-opening.log -Tail 4
> Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 1300 --script res://tests/ash.gd`
>
> - Ran `$p = Start-Process -FilePath (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source -ArgumentList '--audio-driver Dummy --no-focus --resolution 1280x720 --disable-vsync --fixed-fps 60 --path . --quit-after 1100 --script res://tests/ash.gd -- --shots ' -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput build/ash-shot.log -RedirectStandardError build/ash-shot.err
> Get-Content build/ash-shot.log -Tail 12
> Get-Content build/ash-shot.err -First 10
> $p.ExitCode`
>
> </details>
>
> Saklanma testleri geçti. Yasçı geldiğinde silah işe yaramıyor. Dolaba girip uzaklaşmasını beklemek gerekiyor. İlk kez açılan her dolapta Pusu’nun çıkma ihtimali %3,5. Tek oyuncuda bu saldırı vardiyayı bitiriyor.
>
> <details><summary>Edited 9 files, explored 9 files, ran 7 commands</summary>
>
> - Ran `$godot=(Get-Command Godot_v4.7.2-stable_win64_console.exe).Source
> .\tools\check.ps1 -Count 4 -Godot $godot -Regroup *> build/ash-four.log
> Get-Content build/ash-four.log | Select-String 'COMPLETED|ERROR|FAIL' | Select-Object -First 14
> Get-Content build/ash-four.log -Tail 4`
>
> <details><summary>Explored 4 files</summary>
>
> - Read `./export_presets.cfg`
> - Read `./ui/menu.gd`
> - Read `./project.godot`
> - Read `./tools/release.ps1`
>
> </details>
>
> - Wrote `./export_presets.cfg` (+8 -8)
>
> - Wrote `./ui/menu.gd` (+5 -5)
>
> - Wrote `./project.godot` (+2 -2)
>
> - Wrote `./tools/release.ps1` (+2 -2)
>
> - Ran `Get-Content build/ash-shot.err -First 14
> Get-Content build/ash-shot.log -Tail 12
> Get-ChildItem evidence/ash -Name
> Get-Content build/ash-solo.log -Tail 7
> Get-Date -Format T`
>
> - Ran `Get-ChildItem evidence/ash -Name
> Get-Content build/ash-shot.log -Tail 14
> Get-Content build/ash-shot.err -First 5
> Get-Content build/run0.log -Tail 4
> Get-Content build/run0.err -First 8
> Get-Date -Format T`
>
> - Ran `ffmpeg -v error -y -i evidence/ash/warning.png -i evidence/ash/weapon.png -i evidence/ash/wrench.png -i evidence/ash/locker.png -i evidence/ash/inside.png -i evidence/ash/maw.png -i evidence/ash/mourner.png -i evidence/ash/bridge.png -filter_complex "[0]scale=512:288[a0];[1]scale=512:288[a1];[2]scale=512:288[a2];[3]scale=512:288[a3];[4]scale=512:288[a4];[5]scale=512:288[a5];[6]scale=512:288[a6];[7]scale=512:288[a7];[a0][a1][a2][a3][a4][a5][a6][a7]xstack=inputs=8:layout=0_0|512_0|0_288|512_288|0_576|512_576|0_864|512_864" -frames:v 1 build/ash-pics.jpg`
>
> - Ran `Get-Content scripts/ai/hunter.gd | Select-String 'func finish_skin' -Context 0,35
> Get-Content scripts/shift.gd | Select-String 'func _next_fuse' -Context 0,20
> Get-Content scripts/bunker.gd | Select-Object -Skip 480 -First 62
> Get-Content build/run0.log -Tail 4
> Get-Content scripts/brood.gd | Select-String "FLASH|SWAP|LAMP|1 / 2"`
>
> - Ran `Get-Date -Format T
> Get-Content build/run0.log -Tail 6
> Get-Content ui/hud.gd | Select-Object -Skip 80 -First 44
> Get-Content scripts/bunker.gd | Select-Object -Skip 410 -First 30
> Get-Content scripts/shift.gd | Select-String 'weapon_1|\.weapon = |has_cutter|marker' -Context 1,1
> Get-Content scripts/operator.gd | Select-Object -First 70`
>
> <details><summary>Explored 5 files</summary>
>
> - Read `./shaders/worklight.gdshader`
> - Read `./scripts/bunker.gd`
> - Read `./ui/hud.gd`
> - Read `./scripts/startle.gd`
> - Read `./scripts/haunt.gd`
>
> </details>
>
> - Wrote `./ui/hud.gd` (+4 -2)
>
> - Wrote `./scripts/startle.gd` (+7 -1)
>
> - Wrote `./scripts/bunker.gd` (+5 -0)
>
> - Wrote `./shaders/worklight.gdshader` (+1 -1)
>
> - Wrote `./scripts/haunt.gd` (+16 -5)
>
> - Ran `Get-Content build/run0.log -Tail 8
> Get-Content build/ash-four.log -Tail 5
> Get-Date -Format T`
>
> </details>
>
> Viewed 2 images
>
> Tek oyunculu ve dört kişilik görev testleri geçti. Görüntü kontrolünde yeni yaratıkların yüzeyleri fazla beyaz çıktı. Kaplamaları düzelttim. Dördüncü yuvaya dolabı açmadan içerideki sesi dinleyen bir cihaz ekliyorum.
>
> <details><summary>Edited 7 files, explored 7 files, ran 7 commands</summary>
>
> <details><summary>Explored a file</summary>
>
> - Read `./tools/relics.py`
>
> </details>
>
> - Wrote `./tools/relics.py` (+13 -0)
>
> - Ran `uv run --offline --with numpy tools/relics.py
> Get-Content scripts/operator.gd | Select-String 'Slot.CUTTER|Slot.RIVETER|_wrench|_gun_finish'
> Get-Content scripts/shift.gd | Select-String 'weapon < 0|Operator.Slot|if event in'`
>
> - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --path . --import *> build/ash-import2.log
> Get-Content build/ash-import2.log | Select-String 'ERROR|WARNING' | Select-Object -First 9`
>
> <details><summary>Explored 6 files</summary>
>
> - Read `./scripts/haunt.gd`
> - Read `./scripts/operator.gd`
> - Read `./ui/touch.gd`
> - Read `./ui/hud.gd`
> - Read `./scripts/shift.gd`
> - Read `./tests/ash.gd`
>
> </details>
>
> - Wrote `./scripts/haunt.gd` (+25 -6)
>
> - Wrote `./ui/hud.gd` (+5 -1)
>
> - Wrote `./scripts/operator.gd` (+16 -3)
>
> - Wrote `./ui/touch.gd` (+7 -4)
>
> - Wrote `./tests/ash.gd` (+13 -2)
>
> - Wrote `./scripts/shift.gd` (+17 -1)
>
> - Ran `$p = Start-Process -FilePath (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source -ArgumentList '--audio-driver Dummy --no-focus --resolution 1280x720 --disable-vsync --fixed-fps 60 --path . --quit-after 1100 --script res://tests/ash.gd -- --shots ' -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput build/ash-shot.log -RedirectStandardError build/ash-shot.err
> Get-Content build/ash-shot.log -Tail 12
> Get-Content build/ash-shot.err -First 10
> $p.ExitCode`
>
> - Ran `$p = Start-Process -FilePath (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source -ArgumentList '--audio-driver Dummy --no-focus --resolution 1280x720 --disable-vsync --fixed-fps 60 --path . --quit-after 1100 --script res://tests/touch.gd -- --shots --touch' -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput build/touch-shot.log -RedirectStandardError build/touch-shot.err
> Get-Content build/touch-shot.log -Tail 12
> Get-Content build/touch-shot.err -First 10
> $p.ExitCode`
>
> - Ran `Get-Date -Format T
> Get-Content build/ash-shot.err -First 10
> Get-Content build/touch-shot.err -First 6
> Get-Content build/ash-shot.log -Tail 10
> Get-Content scripts/shift.gd | Select-Object -Skip 600 -First 75
> Get-Content ui/touch.gd | Select-Object -Skip 132 -First 28
> Get-Content scripts/haunt.gd | Select-Object -Skip 85 -First 106`
>
> - Ran `Get-Content build/ash-shot.log -Tail 16
> Get-Content build/ash-shot.err -First 15
> Get-Content build/touch-shot.log -Tail 6
> Get-Content build/touch-shot.err -First 8
> Get-Date -Format T`
>
> - Ran `Get-Content build/ash-shot.log -Tail 17
> Get-Content build/ash-shot.err -First 12
> Get-Content build/touch-shot.log -Tail 6
> Get-Content build/touch-shot.err -First 12
> Get-Content scripts/shift.gd | Select-String 'var items|var world|var me|func _process|func lock|if me.hp_state' -Context 0,3
> Get-Content scripts/brood.gd | Select-Object -Skip 79 -First 29
> Get-Date -Format T`
>
> </details>
>
> Dinleme cihazı dolabı kontrol ediyor. Nefes sesi duyarsan başka dolap seçebilirsin. Kesiciyi aldığında dinleme işlevi korunuyor. Şimdi bu davranışı ve mobil yuva düğmelerini sınayacağım.
>
> <details><summary>Ran a command</summary>
>
> - Ran `Get-Content build/ash-shot.log -Tail 14
> Get-Content build/ash-shot.err -First 6
> Get-Content build/touch-shot.log -Tail 6
> Get-Content build/touch-shot.err -First 6
> Get-ChildItem evidence/ash -Name
> Get-Date -Format T`
>
> </details>
>
> System error
>
> You’ve hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit https://chatgpt.com/settings/usage to purchase more credits or try again at 6:41 PM.
</details>
