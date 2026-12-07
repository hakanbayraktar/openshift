# M00 — Challenge Çözümleri

Bu dosya, M00 lablarındaki challenge görevlerinin örnek çözümlerini ve değerlendirmede bakılacak noktaları içerir. Öğrencilerle paylaşılmaz; önce lablardaki ipuçlarını kullanmalarını isteyin.

Bütün çıktılar **örnek çıktıdır**; gerçek bir çalıştırmadan alınmamıştır (durum: DOCUMENTED).

---

## LAB-00-01 — Boş (kullanılabilir) bellek

**Beklenen sonuç:** Makine kartında "Şu anki boş/kullanılabilir bellek (GB)" satırı, kullanılan komut ve iki sorunun yanıtı.

### Windows

```powershell
[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)
```

`FreePhysicalMemory` değeri **kilobayt** cinsindendir; `1MB` (1.048.576) ile bölmek KB'yi GB'a çevirir. Görev Yöneticisi → Performans → Bellek → "Kullanılabilir" değeri de kabul edilir.

### macOS

```bash
top -l 1 | grep PhysMem
```

`top -l 1` tek seferlik çıktı üretir; `PhysMem` satırı kullanılan ve kullanılmayan (`unused`) belleği gösterir. macOS belleği önbellek ve sıkıştırma için agresif kullandığı için `unused` değeri gerçekte kullanılabilecek belleği olduğundan düşük gösterir. Etkinlik İzleyicisi → Bellek sekmesindeki "Bellek baskısı" (memory pressure) grafiği de kabul edilir. Öğrencinin bu ayrımı fark etmesi artı puandır.

### Linux

```bash
free -h
```

`available` sütunu, yeni programlar için kullanılabilecek tahmini belleği verir (geri alınabilir önbellek dahil). `free` sütunu ise hiç kullanılmayan belleği gösterir ve genellikle daha küçüktür. Doğru yanıt `available`'dır.

### Soruların yanıtı

1. Yanıt öğrencinin makinesine bağlıdır. Doğru akıl yürütme: "OpenShift ön ayarı 10,5 GB **boş** bellek ister; benim kullanılabilir belleğim X GB, dolayısıyla karşılıyorum / karşılamıyorum." 16 GB toplam RAM'li bir bilgisayarda tarayıcı ve editör açıkken bu eşiğin altına düşülmesi olasıdır; öğrencinin bunu gözlemlemesi değerlidir.
2. Fark işletim sisteminin kendisinden, açık uygulamalardan (tarayıcı, editör) ve dosya önbelleğinden gelir.

**Sık yanlış:** Toplam RAM'i "boş bellek" diye yazmak.

---

## LAB-00-02 — Ayarın hangi dosyada durduğu

```shell
git config --show-origin user.email
git config --show-origin --list
```

`--show-origin`, her ayarın hangi dosyadan okunduğunu satırın başında gösterir. Alternatif olarak `git config --show-scope --list` kapsamı (`system`, `global`, `local`) gösterir.

**Örnek çıktı (macOS):**

```text
file:/Users/kullanici/.gitconfig    eposta@ornek.com
file:/Library/Developer/CommandLineTools/usr/share/git-core/gitconfig    credential.helper=osxkeychain
file:/Users/kullanici/.gitconfig    user.name=Adınız Soyadınız
...
```

### Soruların yanıtı

1. `user.email`, `--global` ile yazıldığı için ev klasöründeki `.gitconfig` dosyasındadır: macOS'ta `/Users/<kullanıcı>/.gitconfig`, Linux'ta `/home/<kullanıcı>/.gitconfig`, Windows'ta `C:/Users/<kullanıcı>/.gitconfig`.
2. Beklenen örnekler:
   - **macOS (Apple Git):** `credential.helper=osxkeychain`, kaynak `/Library/Developer/CommandLineTools/usr/share/git-core/gitconfig` (Xcode Komut Satırı Araçlarıyla kurulduysa).
   - **Windows (Git for Windows):** Kurulum dizinindeki sistem yapılandırma dosyasında kimlik bilgisi yardımcısı (GCM) ve diğer kurulum ayarları; dosya yolu ve değer adı Git for Windows sürümüne göre değişebilir (doğrulanmalı).
   - **Linux:** Çoğu dağıtımda sistem düzeyinde ayar yoktur; Adım 4'te `credential.helper` ayarladıysa o `~/.gitconfig`'te görünür.

**Değerlendirme:** Öğrencinin "global" ile "system" kapsamını ayırt etmesi yeterlidir.

---

## LAB-00-03 — Dal, pull request ve birleştirme

```shell
cd ~/openshift-calisma/openshift-notlarim
git switch -c readme-update
```

`git switch -c <ad>` yeni bir dal oluşturur ve ona geçer.

`README.md` dosyasına "Bu repo OpenShift kursu notlarımı içerir." cümlesini editörle ekleyin, kaydedin.

```shell
git add README.md
git commit -m "Describe repository purpose"
git push -u origin readme-update
```

Yeni dal ilk kez gönderilirken `-u origin readme-update` gerekir; yalnızca `git push` yazan öğrenci Git'in hata mesajında bu komutu görür (ipucu 2).

GitHub web arayüzünde:

1. Reponun sayfasında beliren **Compare & pull request** düğmesine tıklayın (veya **Pull requests → New pull request**, `base: main` ← `compare: readme-update`).
2. **Create pull request**.
3. **Merge pull request → Confirm merge**.
4. İsteğe bağlı: **Delete branch** düğmesiyle uzak dalı silin.

Yerelde:

```shell
git switch main
git pull
git log --oneline -3
git branch -d readme-update
git push origin --delete readme-update
git fetch --prune
```

- `git pull`, GitHub'daki birleştirme commit'ini yerel `main`'e getirir (ipucu 3).
- `git branch -d` birleştirilmiş yerel dalı siler. Pull request "Squash and merge" ile birleştirildiyse Git dalı birleştirilmemiş sayar ve `-d` reddeder; bu durumda `git branch -D readme-update` gerekir. Öğrenciye neden farklı olduğunu sorun.
- `git push origin --delete readme-update` uzak dalı siler; web arayüzünde zaten sildiyse "remote ref does not exist" hatası verir, bu zararsızdır.
- `git fetch --prune` silinmiş uzak dalların yerel izlerini temizler.

**Doğrulama:** `git log --oneline -3` en üstte birleştirme commit'ini (veya squash commit'ini) gösterir; `git branch -a` çıktısında `readme-update` yoktur; README GitHub'da yeni cümleyi içerir.

---

## LAB-00-04 — Sandbox'ı keşif

1. **OpenShift sürümü:** Web Console'un üst çubuğundaki yardım (`?`) menüsü → **About** (Hakkında). Açılan pencerede OpenShift sürümü yazar. Menünün yeri Web Console sürümüne göre değişebilir (doğrulanmalı).
2. **Giriş komutunun yeri:** Sağ üstteki kullanıcı menüsü → **Copy login command**. Yeni bir sekmede kimlik doğrulama sonrası **Display Token** bağlantısı çıkar; orada `oc login --token=... --server=...` komutu gösterilir. Öğrencinin yalnızca **yeri bulması** beklenir; komutun veya token'ın herhangi bir yere kopyalanması challenge'ı geçersiz kılar (sır kuralı). Bu adımı sınıfta projeksiyonda göstermeyin.
3. **Çalışan Pod:** Yeni bir hesapta öğrencinin projesinde genellikle çalışan Pod beklenmez. Kontrol yolu: sol menüde **Workloads → Pods** (veya Topology görünümü). Sandbox'ın yeni hesaplara örnek kaynak oluşturup oluşturmadığı doğrulanmalı.

**Değerlendirme:** Üç yanıt notlara yazılmış; notlarda token veya `oc login` satırı yok.

---

## LAB-00-05 — Durdurma ve sıfırlama farkı

```shell
podman start linux-lab
podman exec -it linux-lab bash
```

`linux-lab` içinde:

```bash
echo "Adınız Soyadınız" > /root/adim.txt
cat /root/adim.txt
exit
```

Durdur ve yeniden başlat:

```shell
podman stop linux-lab
podman start linux-lab
podman exec linux-lab cat /root/adim.txt
```

**Örnek çıktı:**

```text
Adınız Soyadınız
```

Dosya korunmuştur. (`podman exec` `-it` olmadan da tek bir komut çalıştırabilir; etkileşimli shell gerekmediği için burada kullanılmadı.)

Sıfırla (sil ve yeniden oluştur):

```shell
podman rm -f linux-lab
podman run -d --name linux-lab --hostname linux-lab "$LINUX_LAB_IMAGE"
podman exec linux-lab cat /root/adim.txt
```

**Örnek çıktı:**

```text
cat: /root/adim.txt: No such file or directory
```

**Beklenen cümle:** "Durdurmak container'ı ve içindeki dosyaları korur; sıfırlamak container'ı sildiği için `linux-lab` image'daki temiz haline döner ve sonradan oluşturduğum dosyalar kaybolur."

**Açıklama (M03'te öğrenciye verilecek, şimdi söylemeyin):** Container, image'ın salt-okunur katmanlarının üstüne eklenen yazılabilir bir katmanda çalışır. `stop` bu katmanı korur; `rm` siler. Yeni container image'dan temiz bir yazılabilir katmanla başlar. Kalıcı veri için volume kullanılır.

**Kontrol:** Challenge sonunda `podman ps -a --filter name=linux-lab` bir satır göstermelidir (çalışıyor veya `Exited`). Öğrenci `linux-lab`'i silip yeniden oluşturmadıysa M01'e başlayamaz; mutlaka kontrol edin.

**Sık yanlış:** `LINUX_LAB_IMAGE` değişkeninin yeni terminalde tanımsız olması → `podman run` boş image adı nedeniyle hata verir (mesajın tam metni doğrulanmalı). Çözüm: değişkeni yeniden tanımlamak (`LAB-00-05` Adım 6a).
