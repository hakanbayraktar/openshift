# LAB-02-05 — Challenge: "Siteye Erişemiyorum"

Bu challenge'da lab makinenizde çalışan küçük bir web sitesi kasıtlı olarak bozulur; siz de rehber adımlar olmadan, yalnızca katmanlı teşhis yöntemini kullanarak sorunun hangi katmanda olduğunu bulur, düzeltir ve kök nedeni yazarsınız.

| | |
|---|---|
| **Modül** | M02 — Ağ Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~15 dk (seviye 1); seviye 2 için +10 dk |
| **Uyumlu ortamlar** | RHEL 10 makinesi (GCP VM / yerel VM / WSL2); yedek: `linux-lab` container |
| **Gerekli yetki** | `sudo` (`/etc/hosts` düzenleme) |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08; elle ve betikle) |

> **Not:** Bu bir **challenge** labıdır. Adım adım çözüm verilmez; yalnızca yöntem, araçlar ve kademeli ipuçları verilir.

## Amaç

Bu lab sonunda:

- "Siteye erişemiyorum" sorununu IP → route → DNS → port → HTTP sırasıyla **teşhis edebileceksiniz**.
- Bir belirtinin (ör. `Connection refused`) her zaman göründüğü katmanda olmadığını, kök nedenin daha aşağıda olabileceğini **ayırt edebileceksiniz**.
- Bulduğunuz sorunu "beklenen doğru durum" tanımına göre **düzeltebilecek** ve kök nedeni tek cümleyle **yazabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** challenge
- **Hazırlık:** 3 dk · **Teşhis ve düzeltme:** 10 dk · **Rapor:** 2 dk · **Temizlik:** 1 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-02-01` … `LAB-02-04` tamamlandı.
- [ ] M02 ders notunun 11. bölümünü (Sık Karşılaşılan Sorunlar ve Sorun Giderme) okudunuz.
- [ ] `/etc/hosts`'ta önceki lablardan kalan satır yok ve 8080 portu boş:

```bash
grep -c 'M02-LAB' /etc/hosts
ss -tln | grep ':8080\b' || echo "8080 boş"
```

Beklenen: `0` ve `8080 boş`.

- [ ] Arıza oluşturma yolu (ikisinden biri):
  - **Eşli çalışma (sınıfta):** Bir partneriniz veya eğitmeniniz, sizin bakmadığınız bir anda sitenizi bozar.
  - **Betikle (kendi başınıza):** Kurs reposundaki `scripts/m02/site-challenge.sh` betiği. Alt komutları: `setup` (sağlıklı kurulum), `break [1|2]` (bir veya iki gizli arıza), `check` (runbook kontrolü), `status` (ipucu vermeden durum), `reveal` (uygulanan arızaları gösterir, challenge'ı bitirir), `reset [--yes]` (her şeyi geri alır). Betik **normal kullanıcınızla** çalıştırılır, `sudo` ile değil; yalnızca `/etc/hosts` için kendisi `sudo` ister. Betik RHEL 10.3 GCP VM'de bütün alt komutları ve sekiz arızasıyla prova edildi (2026-12-08).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (yerel VM / GCP VM) | DOCUMENTED · GCP VM provası: geçti (2026-12-08) | — |
| WSL2 içinde RHEL | DOCUMENTED | — |
| `linux-lab` container | DOCUMENTED | `/etc/hosts` değişiklikleri container yeniden başlatılınca kaybolur; challenge sırasında container'ı yeniden başlatmayın. Betiğin container'da çalışması doğrulanmalı. |

## Senaryo

Küçük bir e-ticaret ekibinin test sitesi `http://shop.m02.test:8080/` dün akşama kadar çalışıyordu. Sabah bir geliştirici şunu yazıyor: **"Siteye erişemiyorum, uygulama çöktü herhalde."** Uygulamanın gerçekten çöküp çökmediğini bilmiyorsunuz. Göreviniz yolculuğu baştan izleyip sorunun nerede olduğunu bulmak, düzeltmek ve ekibe tek cümlelik bir kök neden yazmaktır.

### Beklenen doğru durum ("runbook")

Sitenin sağlıklı halinin tanımı aşağıdadır. Düzeltirken bu tanıma dönmeniz gerekir; tanım dışında bir değişiklik (ör. siteyi başka bir porta taşımak) "çözüm" sayılmaz.

| Bileşen | Doğru durum |
|---|---|
| Ad çözümleme | `/etc/hosts` içinde tam olarak şu satır: `127.0.0.1 shop.m02.test # M02-LAB` |
| İçerik | `~/m02-site/index.html` dosyası var, sahibi sizsiniz, sizin tarafınızdan okunabilir; içinde `M02 Shop` yazıyor. |
| Servis | `python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-site` komutu arka planda çalışıyor; kayıtları `~/m02-site.log` dosyasında. |
| Sağlık kontrolü | `curl -s -o /dev/null -w '%{http_code}\n' http://shop.m02.test:8080/` → `200` |

Servisi elle başlatmanız gerekirse kullanacağınız komut:

```bash
nohup python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-site > ~/m02-site.log 2>&1 &
```

**Açıklama:** `nohup`, SSH oturumunuz kapansa bile sürecin çalışmaya devam etmesini sağlar. Geri kalanı LAB-02-04 Adım 2'deki komutla aynıdır.

## Adımlar

### Adım 1 — Siteyi kurun

#### Elle (eşli çalışma)

```bash
mkdir -p ~/m02-site
echo '<h1>M02 Shop</h1>' > ~/m02-site/index.html
echo "127.0.0.1 shop.m02.test # M02-LAB" | sudo tee -a /etc/hosts
nohup python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-site > ~/m02-site.log 2>&1 &
```

**Açıklama:** Komutların her biri önceki lablardan tanıdıktır: klasör ve sayfa oluşturma, `/etc/hosts`'a işaretli satır ekleme (LAB-02-03), servisi arka planda başlatma (LAB-02-04).

#### Betikle (kendi başınıza)

Elle kurulumu yaptıysanız bu bölümü atlayın. Kurs reposunun lab makinenizde klonlu olduğu yolu bir değişkene yazın (aşağıdaki yolu kendi klonunuza göre değiştirin) ve kurulumu çalıştırın:

```bash
REPO=~/openshift
bash "$REPO/scripts/m02/site-challenge.sh" setup
```

**Açıklama:** `setup`, "beklenen doğru durum" tablosundaki her şeyi kurar ve sonunda `check`'i çalıştırır; dört satırın hepsi `OK` olmalıdır. Betik dosyası çalıştırılabilir izinle gelmeyebileceği için `bash DOSYA` biçiminde çağrılır. Komutun başına `sudo` koymayın; betik bunu reddeder ve yalnızca `/etc/hosts` için kendisi parola ister. Lab makinesinde repo yoksa M00'daki gibi `git clone` ile klonlayın (`git` yoksa `sudo dnf install -y git`).

> **Betik hakkında:** Betik kurs reposundandır ve yalnızca şunlara dokunur: `/etc/hosts` içindeki `# M02-LAB` ile biten satırlar, `~/m02-site/`, `~/m02-site.log`, `~/m02-site.pid`, `~/.m02-site-challenge.state` dosyaları, elle temizlikte kullanılan geçici `/etc/hosts.m02.tmp` dosyası ve sizin kullanıcınıza ait, `~/m02-site`'ı sunan `http.server` süreçleri. Normalde bir betiği çalıştırmadan önce okumanız gerekir; bu labda betiğin **arıza üreten kısmını** okumak challenge'ı bozar. Kapsamı yukarıdaki listeyle sınırlıdır ve `reset` her şeyi geri alır. Challenge bittikten sonra betiği mutlaka okuyun.

### Adım 2 — Sağlıklı hali görün

Bozulmadan önce sitenin çalıştığını kendi gözünüzle görün ve "sağlıklı" çıktıları hatırlayın:

```bash
sleep 1
curl -s -o /dev/null -w '%{http_code}\n' http://shop.m02.test:8080/
```

Beklenen: `200`.

> **İpucu:** Sağlıklı haldeyken `getent ahosts shop.m02.test`, `ss -tlnp | grep 8080` ve `curl -v http://shop.m02.test:8080/` çıktılarını bir kez çalıştırıp not edin. Arızadan sonra karşılaştırma yapmak çok kolaylaşır; sahada da "normalde nasıl görünüyordu?" sorusu en değerli bilgidir.

### Adım 3 — Arızayı oluşturun

#### Eşli çalışma

Arkanızı dönün; partneriniz veya eğitmeniniz terminalinizde arızayı oluşturup ekranı temizlesin (`clear`). Partner, arıza listesini eğitmenden alır.

#### Betikle

```bash
bash "$REPO/scripts/m02/site-challenge.sh" break
```

**Açıklama:** `break` (`break 1` ile aynı), olası arızalardan birini rastgele seçip uygular ve hangisini seçtiğini **söylemez**. Yalnızca site sağlıklıyken çalışır (önce `setup`). Parola isteminin ipucu vermemesi için her seferinde `sudo` parolası sorar, arızanın `/etc/hosts`'a dokunup dokunmadığından bağımsız olarak. Sonunda ekranı temizlemenizi (`clear`) önerir.

Arızadan sonra sağlık kontrolünü çalıştırın:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://shop.m02.test:8080/
```

`200` dışında bir şey (veya bir hata) görmelisiniz. Saat tutmaya başlayın.

### Adım 4 — Teşhis edin

Yöntem: README bölüm 11'deki akış şemasını yukarıdan aşağıya izleyin. Her katmanda bir komut çalıştırın, gözleminizi **Teşhis kaydına** yazın ve o katmanın "sağlam" mı "bozuk" mu olduğuna karar verin. Bozuk bir katman bulduğunuzda durmayın, nedenini kanıtlayın.

**Kullanabileceğiniz araçlar:** `ip`, `ping`, `getent`, `dig`, `cat`, `grep`, `ss`, `ps`, `curl`, `ls`, `tail` ve önceki lablarda öğrendiğiniz her salt-okunur komut.

**Kurallar:**

- Teşhis bitmeden `setup`, `reset`, `break` veya `reveal` çalıştırmayın; betiği veya `~/.m02-site-challenge.state` dosyasını okumayın. `status` ipucu vermez, kullanabilirsiniz. `reveal` uygulanan arızaları gösterir ve challenge'ı bitirir; yalnızca vazgeçtiğinizde veya kök neden cümlenizi yazdıktan sonra karşılaştırma için kullanın.
- Rastgele değişiklik yapmayın: önce kanıt, sonra düzeltme.

**Teşhis kaydı** (kopyalayıp doldurun):

```text
TEŞHİS KAYDI — LAB-02-05
Başlangıç saati    :
Belirti (tam hata) :

Katman            Komut                         Gözlem                       Sağlam / Bozuk
1 Adres/arayüz  :
2 Ad çözümleme  :
3 Yol (route)   :
4 Port/servis   :
5 HTTP          :

Bozuk katman      :
Kök neden (1 cümle):
Düzeltme komutu   :
Bitiş saati       :
```

**Kademeli ipuçları** (yalnızca takıldığınızda, sırayla açın):

<details>
<summary>İpucu 1 — Hata mesajını okuyun</summary>

`curl -v http://shop.m02.test:8080/` çıktısının son satırlarına bakın. Hata kodu `(6)`, `(7)`, `(28)` veya bir HTTP durum kodu mu? README 11'deki sorun tablosunda bu belirtinin karşısında hangi katmanlar yazıyor?

</details>

<details>
<summary>İpucu 2 — Belirtinin katmanı ile kök nedenin katmanı aynı olmayabilir</summary>

`Connection refused` bir port belirtisidir, ama `curl` **doğru adrese** mi bağlanmaya çalıştı? `curl -v` çıktısındaki `Trying …` satırındaki adresi "beklenen doğru durum" tablosuyla karşılaştırın. Ad çözümlemeyi kontrol etmeden port katmanına geçmeyin.

</details>

<details>
<summary>İpucu 3 — Sunucu tarafından bakın</summary>

`ss -tlnp | grep python3` servisin hangi adres ve portta dinlediğini, `ps -ef | grep '[h]ttp.server'` hangi komutla çalıştığını, `tail ~/m02-site.log` sunucunun isteklere ne yanıt verdiğini gösterir. Bir `404` görüyorsanız sunucu çalışıyordur; sorun içerikte veya içeriğe erişimdedir (M01'deki izinleri hatırlayın).

</details>

### Adım 5 — Düzeltin ve doğrulayın

Bulduğunuz sorunu "beklenen doğru durum" tablosuna göre **en küçük değişiklikle** düzeltin. Ardından:

#### Betiksiz

```bash
curl -s -w '\n%{http_code}\n' http://shop.m02.test:8080/
grep -c '^127.0.0.1 shop.m02.test # M02-LAB$' /etc/hosts
ss -tln | grep '127.0.0.1:8080'
```

Beklenen: Sayfa içeriği (`<h1>M02 Shop</h1>`) ve `200`; `1`; bir `LISTEN` satırı.

#### Betikle

```bash
bash "$REPO/scripts/m02/site-challenge.sh" check
```

**Açıklama:** `check`, "beklenen doğru durum" tablosunun dört satırını (`Name resolution`, `Content`, `Service`, `Health check`) denetler ve her biri için `OK` veya `FAIL` yazar; `FAIL` satırının altında beklenen durumu (`expected: …`) gösterir. Bütün satırlar `OK` ise çıkış kodu `0`'dır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
OK    Name resolution
OK    Content
OK    Service
OK    Health check

All 4 checks OK.
```

Bir satır `FAIL` ise altında beklenen durum yazar, ör.:

```text
FAIL  Name resolution
      expected: /etc/hosts has exactly one line: 127.0.0.1 shop.m02.test # M02-LAB
```

### Adım 6 — Kök nedeni yazın

Teşhis kaydınızın son satırlarını doldurun. Kök neden cümlesi **neyin, nerede, neden** bozulduğunu söylemelidir. Örnek biçim (başka bir arızadan): "Uygulama sunucusunun yapılandırma dosyasında port 8080 yerine 8008 yazılmış; istemci 8080'e bağlandığı için bağlantı reddediliyordu."

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] `curl -s -o /dev/null -w '%{http_code}\n' http://shop.m02.test:8080/` → `200` ve Adım 5'teki betiksiz kontrolün üç beklentisi tutuyor (betikle: `check` dört satırda da `OK`).
- [ ] Teşhis kaydınızda en az üç katman için komut ve gözlem yazılı.
- [ ] Bozuk katmanı ve kök nedeni tek cümleyle yazdınız; düzeltmeniz "beklenen doğru durum" tablosuna uyuyor.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Hemen uygulamayı yeniden başlattım, düzelmedi | Sorun uygulamada değildi; teşhis atlandı | Akış şemasına dönün; ad çözümlemeden başlayın. |
| `dig shop.m02.test` hiçbir şey döndürmüyor, "DNS bozuk" sandım | `dig` `/etc/hosts`'a bakmaz; bu ad DNS'te hiçbir zaman yoktu | `getent ahosts shop.m02.test` kullanın (LAB-02-03). |
| `ping shop.m02.test` çalışıyor, "her şey sağlam" sandım | `ping` yalnızca IP katmanını sınar; port ve HTTP'yi sınamaz | Port ve HTTP katmanlarını `ss` ve `curl -v` ile ayrıca kontrol edin. |
| Servisi yeniden başlattım ama `Address already in use` | Eski süreç hâlâ çalışıyor (belki başka portta veya adreste) | `ps -ef \| grep '[h]ttp.server'` ile bulun, `kill PID` ile sonlandırın, sonra doğru komutla başlatın. |
| `/etc/hosts`'u düzelttim ama hâlâ eski adres geliyor (veya `curl` iki farklı adresi deniyor) | Aynı ad için iki satır var. Hangi satırın, ya da ikisinin birden döneceği glibc ayarına bağlıdır. RHEL 10.3'te `/etc/host.conf` içinde `multi on` satırı vardır; provada (2026-12-08) `getent ahosts` iki adresi de dosyadaki sırayla döndürdü ve `curl` önce ilkini denedi (ilk satır doğruysa site çalışıyor görünür, `check` ise `FAIL` verir) | `grep -n 'shop.m02.test' /etc/hosts` ve `getent ahosts shop.m02.test` ile kontrol edin; fazla satırı silin (LAB-02-03 Adım 7c yöntemi). Runbook'a göre bu ad için tam olarak **bir** satır olmalıdır. |
| `check` `Service` satırında `FAIL` veriyor ama `curl` `200` dönüyor | Servisi `0.0.0.0` veya farklı bir adreste başlattınız, ya da çıktıyı `~/m02-site.log` dışına yönlendirdiniz | Dinleme adresini "beklenen doğru durum"a getirin: `--bind 127.0.0.1`. |
| `bash: …/site-challenge.sh: No such file or directory` | `REPO` yolu yanlış veya reponuz güncel değil | `ls "$REPO/scripts/m02/"`; gerekirse reponuzu `git pull` ile güncelleyin; olmuyorsa eşli çalışma yolunu kullanın. |
| `ERROR: Do not run this script with sudo.` | Betiği `sudo bash …` ile çalıştırdınız | `sudo`'yu kaldırıp normal kullanıcınızla çalıştırın; betik gerektiğinde kendisi parola sorar. |
| `ERROR: The site is not healthy yet.` (`break` sırasında) | Önceki bir arıza düzeltilmedi veya `setup` yapılmadı | `check` ile durumu görün; `setup` ile sağlıklı hale getirip `break`'i tekrarlayın. |

## Temizlik

#### Betiksiz

```bash
pkill -CONT -f 'http.server.*m02-site'
pkill -f 'http.server.*m02-site'
grep -v '# M02-LAB$' /etc/hosts | sudo tee /etc/hosts.m02.tmp >/dev/null
sudo cp /etc/hosts.m02.tmp /etc/hosts
sudo rm -f /etc/hosts.m02.tmp
rm -rf ~/m02-site ~/m02-site.log ~/m02-site.pid
```

**Açıklama:**

- `pkill -f DESEN` komut satırı desene uyan süreçlere sinyal gönderir. Desen `http.server.*m02-site` port numarasına değil site klasörünün adına bakar; böylece bir arıza servisi başka bir porta taşımış olsa bile süreç bulunur.
- İlk satırdaki `-CONT`, dondurulmuş (durdurulmuş) bir süreci önce devam ettirir; durdurulmuş bir süreç, devam ettirilene kadar normal sonlandırma sinyalini işlemez. Süreç zaten çalışıyorsa bu satırın etkisi yoktur.
- İkinci satır süreci sonlandırır (varsayılan `SIGTERM`).
- Sonraki üç satır `/etc/hosts`'taki işaretli satırları LAB-02-03 Adım 7c'deki yöntemle siler; son satır site dosyalarını kaldırır.

#### Betikle

```bash
REPO=~/openshift
bash "$REPO/scripts/m02/site-challenge.sh" reset
```

**Açıklama:** `REPO` değişkeni yeni bir terminalde tanımsız olacağı için burada yeniden tanımlanır (yolu kendi klonunuza göre değiştirin). `reset`, sunucu sürecini durdurur (dondurulmuş süreci önce devam ettirir), `/etc/hosts`'taki `# M02-LAB` satırlarını ve varsa `/etc/hosts.m02.tmp`'yi siler, `~/m02-site/`, `~/m02-site.log`, `~/m02-site.pid` ve `~/.m02-site-challenge.state` dosyalarını kaldırır. `~/m02-site/` içinde labın oluşturmadığı dosyalar varsa silmeden önce sorar; sormadan silmesi için `reset --yes` kullanılır.

> **Uyarı (yıkıcı işlem):** `rm -rf` geri alınamaz; yalnızca yukarıdaki yollarla çalıştırın.

**Temizliği doğrulama:**

```bash
grep -c 'M02-LAB' /etc/hosts
ss -tln | grep ':8080\b' || echo "8080 boş"
ls -d ~/m02-site 2>/dev/null | wc -l
```

Beklenen: `0`, `8080 boş`, `0`.

## Challenge

**Seviye 2 — İki katmanda iki arıza.** Siteyi Adım 1'deki gibi yeniden kurun ve bu kez iki arızayı aynı anda oluşturun. Eşli çalışmada partneriniz eğitmen listesinden farklı katmanlarda iki arıza seçer. Betikle:

```bash
bash "$REPO/scripts/m02/site-challenge.sh" setup
bash "$REPO/scripts/m02/site-challenge.sh" break 2
```

İki arıza farklı katmanlardadır. Birincisini düzelttiğinizde belirti **değişir**; bu, doğru yolda olduğunuzun işaretidir. Teşhis kaydını iki arıza için ayrı ayrı doldurun ve belirtinin nasıl değiştiğini yazın.

**İpucu:** Akış şemasında yukarıdan aşağı ilerleyin. Bir katmanı düzelttikten sonra sağlık kontrolünü yeniden çalıştırın ve **yeni** hata mesajını İpucu 1'deki gibi okuyun.

(Arıza listesi, beklenen belirtiler ve çözümler: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** Seviye 1 için 15 dk; ilk 10 dakikada çözemeyenlere İpucu 1'i, 12. dakikada İpucu 2'yi açtırın.
- **Eşli çalışma düzeni:** Öğrencileri ikişer eşleyin; her öğrenci partnerinin makinesinde arıza oluşturur. Arıza komutları `instructor/challenge-solutions.md` → "Arıza kataloğu" bölümündedir. Partnerlere kâğıt üzerinde tek arıza verin; aynı sırayı bütün sınıfa vermeyin.
- **En öğretici arızalar:** Belirtisi bir katmanda, kök nedeni başka bir katmanda olanlar (katalogda F2 ve F3). Sınıfta en az birkaç öğrencinin bunlardan birini almasını sağlayın; tartışmada "belirti ≠ kök neden" mesajını bu öğrencilerin kayıtları üzerinden verin.
- **Kapanış (5 dk):** İki-üç öğrenciden teşhis kaydını sesli okumasını isteyin. Kök neden cümlelerini "neyin, nerede, neden" ölçütüne göre birlikte düzeltin.
- **Betik durumu:** `scripts/m02/site-challenge.sh` RHEL 10.3 GCP VM'de prova edildi (2026-12-08; `evidence/LAB-02-05.md`): `setup`, `break --fault F1`…`F8`, `break`, `break 2`, `check`, `status`, `reveal`, `reset`, `reset --yes`, `sudo` ile çalıştırma reddi ve grup kuralı. Provada `status` alt komutunun `Tagged hosts` satırı F6'yı ele veriyordu; betik, arıza etkinken bu sayıyı gizleyecek biçimde düzeltildi. Dersten önce akışı kendi sınıf makinenizde bir kez çalıştırın; eşli çalışma yolunu yine de yedek tutun.
- **`check` ipucu verebilir:** F4 veya F5 etkinken `check`, 8080'de dinlemeyen ikinci bir lab sunucusu için `WARNING: Other m02-site web server process(es) still running` uyarısı yazar. Öğrencilere `check`'i teşhis için değil, düzeltmeden sonra doğrulama için kullanmalarını söyleyin.
- **Paylaşımlı makine yok:** Her öğrenci kendi makinesinde çalışır; sınıflar arası sıfırlama gerekmez, ama ders sonunda herkese temizlik doğrulamasını çalıştırtın.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3, GCP VM: elle kurulum ve temizlik; betikle bütün alt komutlar, F1–F8 tek tek, `break 2`, seviye 1 rastgele arıza. Yerel VM, WSL2 ve `linux-lab` yolları çalıştırılmadı. |
| Ürün sürümleri | Python 3.12.16, `curl-8.12.1` |
| Kanıt | `evidence/LAB-02-05.md` (VM provası; sahibin kendi çalıştırması değildir) |

## Kaynaklar

- Python `http.server` modülü — <https://docs.python.org/3/library/http.server.html> (2026-12-07)
- curl hata kodları (`(6)`, `(7)`, `(28)`, `(60)`) — <https://curl.se/libcurl/c/libcurl-errors.html> (2026-12-07)
- Ayrılmış `.test` üst düzey alanı — RFC 6761: <https://www.rfc-editor.org/rfc/rfc6761> (2026-12-07)
