# M02 — Eğitmen Notları

Bu dosya, M02'yi (Ağ Temelleri) sınıfta anlatacak eğitmen için zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını, ders öncesi hazırlığı ve ders sonrası sıfırlamayı içerir. Öğrencilere dağıtılmaz.

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryosu
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ek: README – plan – slayt eşlemesi

---

## 1. Bölüm bazında zaman planı

M02'nin planlanan süresi teori ~120 dk + lab 120 dk'dır. Lablar her öğrencinin kendi RHEL 10 makinesinde yapılır; paylaşımlı küme yoktur. İki model uygulanabilir. **Önerilen model A'dır** (iki oturum): LAB-02-02'deki image indirmesi ve LAB-02-05'in eşli çalışması, tek uzun oturumda dikkat dağıtır.

### Model A (önerilen): iki oturum

#### Oturum 1 — Adres, alt ağ, DHCP, routing, NAT (~2 sa 20 dk)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: "Tarayıcıya `https://example.com` yazınca ne olur?" sorusu; yanıtları tahtaya yazın (README 1) | S1 | Yanıtları silmeyin; modül sonunda bu listeye dönülecek. |
| 0:10 | 15 dk | TCP/IP modeli, OSI eşlemesi, kapsülleme, yedi durak (5.1) | S1 | Yedi durak tablosunu modülün haritası olarak duvara/tahtaya asın. |
| 0:25 | 20 dk | IP adresleme ve subnetting (5.2): blok yöntemi, Örnek 1 ve 2 tahtada | S2 | **Atlanamaz.** IPv6 paragrafını bir cümleyle geçin. |
| 0:45 | 8 dk | DHCP (5.5): DORA, kira, verilen bilgiler, statik/rezervasyon | S2 | |
| 0:53 | 30 dk | `LAB-02-01` | S2 | Adım 7 (çalışma kâğıdı) zaman daralırsa ödeve; Adım 6 sınıfta yapılmalı. |
| 1:23 | 10 dk | Mola | | Molada LAB-02-02 için `sudo podman pull …ubi10/ubi` başlatılmamışsa başlatın. |
| 1:33 | 15 dk | Routing ve NAT (5.3) + GCP VPC notu (5.9) | S3 | `ip route` satırını parça parça okuyun; `/32` maskeyi burada açıklayın. |
| 1:48 | 25 dk | `LAB-02-02` | S3 | Container yolundaki öğrenciler için Demo B'yi lab sonunda yapın (`demo-script.md`). |
| 2:13 | 7 dk | Oturum özeti; LAB-02-02 temizlik kontrolü | S3 | `sudo podman ps -a --filter name=m02-` herkeste boş mu? |

#### Oturum 2 — DNS, port, HTTP/TLS, katmanlı teşhis (~2 sa 25 dk)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Tekrar: yedi durak, 1–4. duraklar tamam | S1 | |
| 0:05 | 15 dk | DNS (5.4): hiyerarşi, kayıt türleri, joker kayıt, TTL, `/etc/hosts`, `dig` çıktısı | S4 | **Atlanamaz:** kayıt türleri, joker kayıt, `dig` ile `getent` farkı. |
| 0:20 | 25 dk | `LAB-02-03` | S4 | Adım 6 (`+trace`) atlanabilir. Lab sonunda herkese `grep -c 'M02-LAB' /etc/hosts`. |
| 0:45 | 10 dk | Mola | | |
| 0:55 | 15 dk | Portlar ve protokoller (5.6), HTTP/HTTPS ve TLS (5.7) | S5 | **Atlanamaz:** refused/timeout, `Host` başlığı. |
| 1:10 | 10 dk | **Demo A** (`demo-script.md`) | S5 | |
| 1:20 | 25 dk | `LAB-02-04` | S5 | |
| 1:45 | 10 dk | Gözlem araçları (5.8), katmanlı teşhis (11), gerçek hayat senaryosu (12) | S6 | Akış şemasını yansıtın; LAB-02-05 boyunca ekranda kalsın. |
| 1:55 | 15 dk | `LAB-02-05` (eşli çalışma veya betik) | S6 | Arıza kartlarını dağıtın (bölüm 6.2). |
| 2:10 | 5 dk | LAB-02-05 kapanışı: 2–3 teşhis kaydını sesli okutma | S6 | "Belirti ≠ kök neden" mesajı. |
| 2:15 | 10 dk | Açılıştaki listeye dönüş, RHCSA bağlantısı (5.10), mini proje ve quiz tanıtımı, `field-notes.md` hatırlatması | S6 | |

Toplam: ~4 sa 45 dk. Dağılım: teori ve demo ~145 dk (açılış, özet ve kapanış dahil; planın 120 dk'lık teori tahmininden ~25 dk fazla), lab 120 dk, mola 20 dk.

### Model B: tek oturum

Model A'daki iki tabloyu art arda uygulayın; Oturum 1'in özetini (7 dk) ve Oturum 2'nin tekrarını (5 dk) kaldırıp yerine 15 dk'lık ikinci bir mola koyun. Toplam ~4 sa 50 dk. Tek oturumda LAB-02-02'den önce UBI image'ının herkeste indirilmiş olması **zorunludur**; aksi halde sınıf ağı darboğaz olur.

### Profil bazlı hız

- **P3 (ağ yöneticisi) profili** 5.1–5.5'i hızlı geçer. Bu öğrencilere LAB-02-01 Adım 7 yerine README 5.2 alıştırma setinin 9. ve 10. sorularını, LAB-02-03'te challenge'ı, LAB-02-05'te doğrudan seviye 2'yi verin.
- **Tamamen yeni başlayanlar** en çok 5.2'de (subnetting) ve LAB-02-02 Adım 6'da (container ağı) yavaşlar. 5.2'de ikilik düzen yerine blok yöntemini kullanın; Adım 6'da "container'ı kendi ağ arayüzü olan hafif bir Linux ortamı" diye tanımlamanın yeterli olduğunu, ayrıntının M03'te geleceğini söyleyin.

### Zaman daralırsa

- **Atlanamaz:** CIDR ve blok yöntemi; DNS kayıt türleri ve joker kayıt; `dig` ile `getent` farkı (LAB-02-03 Adım 7); refused/timeout farkı (LAB-02-04 Adım 5); `Host` başlığı ve `--resolve` (LAB-02-04 Adım 4); katmanlı teşhis sırası.
- **Kısaltılabilir veya atlanabilir:** IPv6 paragrafı; OSI eşleme tablosu (yalnızca "L4/L7" ifadesi); `dig +trace` (LAB-02-03 Adım 6); LAB-02-04 Adım 6'nın `openssl x509` kısmı (demo olarak gösterin); README 5.9'un ileriye bakış kutusu.
- **Ödeve kaydırılabilir:** LAB-02-01 Adım 7 (çalışma kâğıdı); README 5.2 alıştırma seti; bütün lab challenge'ları; LAB-02-05 seviye 2; mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| `dnf install` (README 3, eksik paketler) | ağa bağlı | Yedi durak tablosu |
| LAB-02-02 Adım 6c: UBI image indirmesi | ağa bağlı (ölçülmedi) | 5.3 "Linux bir yönlendirici olabilir" paragrafı |
| LAB-02-02 Adım 6d: container içinde `dnf install iproute iputils` | 1–3 dk (ölçülmedi) | 5.9 GCP VPC notu, özellikle bire bir NAT |
| LAB-02-03 Adım 6: `dig +trace` | birkaç saniye | Kök sunucuların sayısı ve dağıtık yapı |

Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryosu

Ayrıntılı, adım adım senaryo: [`demo-script.md`](demo-script.md).

**Demo A — özet (~10 dk, S5):** `curl -v -o /dev/null https://example.com/` çıktısını satır satır yedi durağa ayırma → `dig` ile `getent`'in aynı yanıtı verdiğini gösterme → `/etc/hosts`'a `203.0.113.10 example.com` yazıp zaman aşımını gösterme ("belirti 5. durakta, kök neden 2. durakta") → aynı adı `127.0.0.1`'e yönlendirip anında gelen "refused"u gösterme → geri alma ve `--resolve` ile tek komutluk eşleme.

**Demonun amacı:** Planın "eğitmen notu odağı"ndaki demo fikrini uygular. Öğrenciler LAB-02-03'te `/etc/hosts` tuzağını, LAB-02-04'te refused/timeout farkını kendileri yaşar; demo bu ikisini tek bir hikâyede birleştirir ve LAB-02-05'in teşhis yöntemini önceden gösterir.

**Demo B — isteğe bağlı (~7 dk, S3 sonrası):** Root Podman ağıyla köprü, `ip_forward`, `nft` maskeleme kuralı ve `tcpdump` ile kaynak adres değişimi. LAB-02-02 Adım 6g–6i'yi yapamayan öğrenciler (container yolu, macOS/Windows, WSL2) için.

**Yedek plan:** Sınıf ağında HTTPS çıkışı yoksa Demo A'yı yerel `openssl s_server` ile yapın (`demo-script.md` yedek plan tablosu). Projeksiyon yoksa README 5.7'deki açıklamalı `curl -v` çıktısını basılı dağıtın.

---

## 3. Vurgulanacak noktalar

1. **Yedi durak bir haritadır ve sıra önemlidir.** Bir durak başarısızsa sonrakilerin hiçbiri gerçekleşmez. Sorun giderirken de aynı sırayla gidilir (README 11). Modül boyunca her yeni konuyu "bu hangi durak?" sorusuyla bağlayın.
2. **Belirti ile kök neden aynı katmanda olmak zorunda değildir.** `Connection refused` bir port belirtisidir ama kök neden yanlış `/etc/hosts` satırı olabilir. `curl -v` çıktısındaki `Trying` satırını okumak, bu modülün kazandırdığı en değerli alışkanlıktır.
3. **`dig` `/etc/hosts`'a bakmaz.** Uygulamanın gerçekte ne gördüğünü `getent ahosts` söyler. "DNS doğru ama uygulama yanlış yere gidiyor" şikâyetinde ilk bakılacak yer burasıdır.
4. **Refused hızlı gelir, timeout bekletir.** Refused: makineye ulaşıldı, portta kimse yok → servise bak. Timeout: yanıt hiç gelmedi → adrese, rotaya, güvenlik duvarına bak.
5. **`Host` başlığı ve SNI, aynı IP'de çok sayıda siteyi mümkün kılar.** OpenShift `Route`'u ve joker `*.apps` kaydı bu fikre dayanır (M07).
6. **`ping` çalışmıyor diye hedef kapalı değildir.** ICMP sıkça engellenir; bir üst katmanla (`curl`) deneyin.
7. **`-k` bir çözüm değildir.** Güven sorunu CA'yı göstererek (`--cacert`, güven deposu) veya sertifikayı düzelterek çözülür. Güvenlik duvarını veya SELinux'u "sorunu çözmek için" kapatmak da aynı kategoridedir (kurs kuralı).
8. **Bulut ağı farklıdır.** GCP'de `/32` maske, metadata çözümleyici ve bire bir NAT normaldir; "hata" sanılmamalıdır (5.9). M12 ve M20'de bunun sonuçları görülecek.

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Tarayıcıya `https://example.com` yazınca ne olur?" | Açılış (S1) | Serbest yanıtlar; tahtada kalsın. Sonda yedi durakla karşılaştırılır. |
| "Bir yönlendirici paketin içindeki HTTP isteğini okur mu?" | 5.1 kapsülleme (S1) | Hayır; yalnızca Ethernet ve IP başlıklarına bakar. (L7 bileşenler istisnadır: OpenShift router'ı.) |
| "`10.1.1.5/28` ile `10.1.1.20` doğrudan konuşabilir mi?" | 5.2 (S2) | Hayır; farklı alt ağlar (0–15 ve 16–31 blokları), arada yönlendirici gerekir. |
| "Evinizdeki `192.168.1.25` adresini dünyada kaç cihaz aynı anda kullanıyor olabilir? Bu nasıl mümkün?" | 5.2 özel adresler (S2) | Milyonlarca; özel adresler internette yönlendirilmez, NAT ile dışarı çıkılır. |
| "Sunucularda neden DHCP'nin dinamik adresi yerine statik adres veya rezervasyon kullanılır?" | 5.5 (S2) | Başka sistemler sunucuya sabit adres ve DNS kaydıyla bağlanır; adres değişirse bağlantılar kopar. OpenShift node'larında da öyle (M18). |
| "GCP VM'inizin arayüzünde `/32` görüyorsunuz. Maskeniz yanlış mı?" | 5.3/5.9 (S3) | Hayır; GCP Linux VM'lere `/32` verir, gerçek alt ağ maskesi metadata'dadır. |
| "Container bu makinenin kendi adresine `ping` atsa, makine paketi hangi kaynak adresle görür?" | LAB-02-02 sonu (S3) | Container adresiyle; NAT yalnızca dışarı çıkarken uygulanır. (Challenge; yanıtı labdan sonra verin.) |
| "DNS kaydını değiştirdim, neden herkes hâlâ eski adresi görüyor?" | 5.4 TTL (S4) | Önbellekteki yanıtın TTL'si dolmadı; değişiklikten önce TTL düşürülür. Olumsuz yanıtlar da önbelleğe alınır. |
| "OpenShift neden her uygulama için ayrı DNS kaydı yerine `*.apps` joker kaydı kullanıyor?" | 5.4 (S4) | Her yeni `Route` için DNS değişikliği gerekmesin; bütün adlar router'a gider, router `Host` başlığıyla ayırır. |
| "Aynı IP'de onlarca site nasıl barınır?" | LAB-02-04 Adım 4'ten önce / Demo A (S5) | `Host` başlığı (HTTPS'te SNI). OpenShift'teki karşılığı `Route`. |
| "Bağlantı hatası 30 saniye sonra geldi. Önce nereye bakarsınız? Anında gelseydi?" | 5.6 (S5) | Gecikmeli: yol, güvenlik duvarı, adres. Anında: servis, port, dinleme adresi. |
| "`curl -k` ile hata gitti. Sorun çözüldü mü?" | 5.7 / LAB-02-04 7d (S5) | Hayır; doğrulama kapatıldı. CA'yı göster veya sertifikayı düzelt. |
| "Bir özel anahtar repoya girerse ne olur?" | LAB-02-04 7a (S5) | Anahtar ele geçmiş sayılır; sertifika iptal edilip yenisi üretilir (M00 sır kuralı). |
| "`ping` çalışıyor ama site açılmıyor. Hangi katmanlar sağlam, hangileri şüpheli?" | 11 (S6) | IP katmanı sağlam; port, HTTP, TLS şüpheli. Sıradaki komut `curl -v`. |

---

## 5. Sık yapılan öğrenci hataları

Öğrenciye doğrudan çözümü söylemek yerine önce ipucu verin; hata mesajını **okumayı** alışkanlık haline getirmek, bu modülün LAB-02-05'te ölçülen asıl hedefidir.

| Belirti | Neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| Subnet hesabında donup kalmak, ikilik dönüşümle uğraşmak | İkilik düzen korkusu | Blok yöntemine yönlendirin: "Maskenin 255 olmayan ilk okteti hangisi? 256'dan çıkarın." İkilik doğrulamayı yalnızca meraklılara bırakın. |
| `/20` gibi ön eklerde 4. okteti ilginç oktet seçmek | Her zaman son oktete bakma alışkanlığı | "`/17`–`/24` arası ön eklerde ilginç oktet hangisi?" README 5.2 Örnek 2'ye döndürün. |
| `10.x` veya `192.168.x` adresini "internetteki adresim" sanmak | Özel/genel adres karışıklığı | "Bu adres hangi aralıkta? RFC 1918 tablosuna bakın." Ardından LAB-02-02 Adım 5'teki dışarıdan görünen adresle karşılaştırtın. |
| "DNS çalışmıyor = internet yok" demek | DNS ile ağ bağlantısını aynı şey sanmak | "`ping 8.8.8.8` çalışıyor mu? `dig example.com` çalışıyor mu?" İkisini ayrı ayrı denetleyip katmanları ayırmasını sağlayın. |
| `ping` yanıt vermeyince "sunucu kapalı" demek | ICMP'nin engellenebileceğini bilmemek | "Aynı hedefe `curl` ile denediniz mi?" README 11'deki nota yönlendirin. |
| `/etc/hosts`'a satır ekleyip `dig` ile kontrol etmek, "çalışmıyor" demek | `dig`'in `/etc/hosts`'a bakmadığını bilmemek | "Uygulamalar adı hangi yolla çözer? `getent ahosts` deneyin." (LAB-02-03 Adım 7a.) |
| `sudo echo … >> /etc/hosts` → `Permission denied` | Yönlendirmeyi `sudo`'nun değil shell'in yaptığını bilmemek | "Dosyaya kim yazıyor: `echo` mu, shell mi?" → `| sudo tee -a`. M01 yönlendirme konusunu pekiştirin. |
| LAB-02-03 sonunda `/etc/hosts`'ta `example.com` satırı kalması, LAB-02-04 Adım 6'da garip zaman aşımı | Temizlik atlandı | Her lab sonunda `grep -c 'M02-LAB' /etc/hosts` çalıştırtın. |
| Yeni SSH oturumunda `$IFACE`, `$GW`, `$BR` boş; `nmcli`/`ip` "Device not found" | Shell değişkenlerinin oturuma özel olduğunu unutmak | "Bu değişkeni bu oturumda tanımladınız mı?" İlgili adımdaki atama satırını yeniden çalıştırtın. |
| "`localhost`" ile container içini ve ana makineyi karıştırmak; LAB-02-02'de container'dan `127.0.0.1`'e erişmeye çalışmak | Her ağ ad alanının kendi geri döngüsü olduğunu bilmemek | "`m02-a`'nın içindeki `127.0.0.1` kimin?" README 5.6 uyarısına yönlendirin; M03'te ayrıntılanacağını söyleyin. |
| HTTP ile HTTPS portlarını karıştırmak (`https://…:80`, `http://…:443`) | 80/443 ve protokol eşleşmesini bilmemek | Hata mesajını okutun (`wrong version number` gibi TLS hataları veya anlamsız yanıt). İyi bilinen portlar tablosuna döndürün. |
| LAB-02-02 6i'de `tcpdump` hiçbir şey yakalamıyor | İsteği `https://` ile göndermek veya yakalamayı istekten sonra başlatmak | "Filtreniz hangi portu bekliyor? Hangi oturumda ne zaman başlattınız?" |
| LAB-02-02 6i'de ikinci SSH oturumu açamamak (WSL2, tarayıcı SSH) | Ortam kısıtı | Labdaki "tek oturum" kutusunu gösterin (`timeout … &` + `wait`). |
| `curl -k` ile hatayı "çözmek" | Kolay yol refleksi | LAB-02-04 7d uyarısını yüksek sesle okutun; `--cacert` ile `200` alana kadar devam ettirin. |
| LAB-02-04 Challenge 2'de yeni sertifika üretip sunucuyu yeniden başlatmamak | `s_server`'ın sertifikayı yalnızca başlarken okuduğunu bilmemek | "Çalışan sunucu hangi dosyayı ne zaman okudu?" |
| LAB-02-05'te ilk iş olarak servisi yeniden başlatmak | Teşhis yerine "kapat-aç" refleksi | Teşhis kaydını doldurmadan düzeltme yapılmayacağını hatırlatın; akış şemasını gösterin. |
| LAB-02-05'te `127.0.0.2`'ye yönlendirilmiş ad için servisi `127.0.0.2`'de başlatmak (F2'de) | Belirtiyi düzeltmek | "Beklenen doğru durum tablosu ne diyor? Kök nedeni mi, belirtiyi mi düzelttiniz?" |
| Teşhis kaydında genel IP'yi paylaşmak (`ss -tn`, OpenDNS sorgusu) | Gizlilik farkındalığı yok | Paylaşımdan önce kontrol edin; `<GENEL_IP>` yer tutucusunu öğretin (mini proje kuralı). |

---

## 6. Ders öncesi ortam hazırlığı

### 6.1 Bir hafta önce

- [ ] Öğrencilere duyuru gönderin: M02 lab makinesi bir **RHEL 10** makinesidir (yerel VM, WSL2 içinde RHEL veya kendi GCP VM'i; AlmaLinux / Rocky Linux / CentOS Stream 10 da olur). `linux-lab` container yalnızca yedek yoldur ve LAB-02-02'nin bir kısmı orada yapılamaz.
- [ ] RHEL kullanan öğrencilerin sistemi aboneliğe kayıtlı olmalı; aksi halde `dnf` paket kuramaz (M00). Duyuruya şu ön kontrolü ekleyin:

```bash
sudo dnf repolist
sudo dnf install -y bind-utils traceroute ipcalc iputils iproute curl openssl python3 podman tcpdump
for c in ip ss ping tracepath dig host curl openssl ipcalc python3 podman tcpdump; do command -v "$c" >/dev/null && echo "OK   $c" || echo "EKSİK $c"; done
sudo podman pull registry.access.redhat.com/ubi10/ubi
```

  **Açıklama:** `dnf repolist` etkin depoları listeler; boş liste paket kurulamayacağını gösterir. Kurulum satırı README bölüm 3'teki listeye LAB-02-02'nin `podman` ve `tcpdump` paketlerini ekler. Son satır LAB-02-02'deki UBI image'ını önceden indirir. `curl` kurulumunda çakışma hatası alan öğrenci `curl`'ü listeden çıkarsın (README 3).

- [ ] GCP VM kullanan öğrencilere M00'daki maliyet kurallarını hatırlatın: VM yalnızca ders sırasında çalışsın, sonra durdurulsun. Bu modül yeni bulut kaynağı oluşturmaz.
- [ ] Öğrencilerden kendi bilgisayarlarının işletim sistemini öğrenin (LAB-02-01 Adım 5: Windows / macOS / Linux). Türkçe Windows'lu bir öğrenci varsa `ipconfig /all` etiketlerini birlikte not etmek üzere planlayın (doğrulanmalı madde).

### 6.2 Bir gün önce

- [ ] Kendi RHEL 10 makinenizde beş labı baştan sona yapın. Örnek çıktılardan sapmaları ve "doğrulanmalı" maddelerini `field-notes.md`'ye yazın; özellikle:
  - GCP ağ geçidinin `ping`'e yanıt verip vermediği ve `tracepath`'teki `no reply` sayısı (LAB-02-02 Adım 3–4). VM provasında (2026-12-08) ağ geçidi yanıt vermedi ve 15 atlamanın hepsi `no reply` oldu; materyale işlendi.
  - `nft list ruleset` çıktısındaki maskeleme kuralının biçimi (LAB-02-02 Adım 6h). VM provasında netavark 2.1.0'ın ağ başına zincir biçimi görüldü; materyale işlendi.
  - GCP konuk ortamının `/etc/hosts`'a eklediği satır (LAB-02-03). VM provasında iki `# Added by Google` satırı görüldü; materyale işlendi.
  - LAB-02-05 arıza kataloğundaki sekiz arızanın belirtileri (`challenge-solutions.md` bölüm 6). VM provasında sekizi de gözlendi; katalog gerçek çıktılarla güncellendi.
- [ ] **LAB-02-05 arıza kartları:** `scripts/m02/site-challenge.sh` RHEL 10.3 GCP VM'de prova edildi (2026-12-08); betiği kullanamayan sınıflar için eşli çalışma arıza kartları hazırlayın. Her karta `challenge-solutions.md` bölüm 6'daki bir arızanın **yalnızca partner komutunu** yazın (kod ve ad: ör. "F2"); belirti ve çözümü yazmayın. Önerilen dağılım: sınıfın yarısına F1/F4/F6 (kolay), yarısına F2/F3/F5 (orta); F7/F8'i hızlı çiftlere yedek tutun. Seviye 2 için `challenge-solutions.md`'deki bileşim tablosundan kart çiftleri hazırlayın.
- [ ] README 5.2 alıştırma setini ve LAB-02-01 çalışma kâğıdını (S1–S4) basılı olarak çoğaltın; subnetting kâğıt üzerinde daha rahat çalışılır.
- [ ] Demo makinenizi hazırlayın: `demo-script.md` → "Demodan önce" listesi.

### 6.3 Ders günü, başlamadan önce

- [ ] **Sınıf ağından dış erişimi deneyin.** Engelli olanlar için ilgili lab adımlarını demoya çevirin:

```bash
dig +short example.com
dig +short @8.8.8.8 example.com
dig +trace example.com | tail -2
ping -c 2 8.8.8.8
tracepath -n -m 5 8.8.8.8
curl -sI https://example.com | head -1
curl -sI http://example.com | head -1
curl -sI https://registry.access.redhat.com | head -1
curl -sI https://cdn-ubi.redhat.com | head -1
```

  **Açıklama:** Sırasıyla: varsayılan çözümleyici, dış çözümleyiciye doğrudan sorgu (LAB-02-03 Adım 5), kök sunuculara doğrudan sorgu (LAB-02-03 Adım 6), dışarıya ICMP (LAB-02-02), yol izleme, HTTPS ve HTTP çıkışı (LAB-02-02 6i, LAB-02-04 Adım 6), UBI image deposu ve paket deposu (LAB-02-02 Adım 6c–6d). Her satır bir yanıt (adres, `HTTP/…` satırı veya `ping` yanıtı) vermelidir.

  > **Uyarı:** LAB-02-02 Adım 5'teki `myip.opendns.com` sorgusunu projeksiyonda çalıştırmayın; sınıf ağının genel adresini gösterir.

- [ ] `sudo podman images | grep ubi10` ile UBI image'ının sizde de indirilmiş olduğunu kontrol edin (Demo B).
- [ ] Projeksiyonda genel IP, GCP proje kimliği (`/etc/resolv.conf` `search` satırı) ve harici IP görünmeyeceğinden emin olun.
- [ ] Yedek ortam: RHEL 10 makinesi hazır olmayan öğrenciler için eşleşme (pair) planı.

---

## 7. Ders sonrası sıfırlama

Lablar her öğrencinin kendi makinesinde yapılır; paylaşımlı bir küme veya namespace yoktur ve sınıflar arası sıfırlama gerekmez. Ama M02 lablarının bıraktığı kalıntılar (özellikle `/etc/hosts` satırları ve arka plan süreçleri) sonraki modüllerde şaşırtıcı hatalara yol açar.

**Öğrenci makinelerinde (ders sonunda herkese çalıştırtın):**

```bash
echo "hosts satırları: $(grep -c 'M02-' /etc/hosts)"
sudo podman ps -a --filter name=m02 --format '{{.Names}}'
sudo podman network ls --format '{{.Name}}' | grep -E '^m02'
ss -tlnp | grep -E ':(8008|8080|8443)\b'
ps -o pid,stat,cmd -C python3 | grep 'http.server'
ls -d ~/m02-* ~/.m02-site-challenge.state /etc/hosts.m02* 2>/dev/null
```

**Açıklama:** Sırasıyla: `M02-LAB`/`M02-DEMO` işaretli `/etc/hosts` satırları; LAB-02-02 container'ları ve ağı; LAB-02-04 ve LAB-02-05'in portları (8008, F4 arızasından kalabilir); dondurulmuş veya unutulmuş `http.server` süreçleri (F8); labların ev klasörüne ve `/etc`'ye bıraktığı dosyalar.

**Beklenen:** `hosts satırları: 0` ve diğer beş komuttan hiçbir çıktı. Bir şey çıkarsa ilgili labın **Temizlik** bölümünü uygulatın. Durdurulmuş bir süreç (`STAT` sütununda `T`) varsa önce `kill -CONT PID`, sonra `kill PID`.

**Kalmasında sakınca olmayanlar:** Kurulan paketler (`bind-utils`, `ipcalc`, `podman`, `tcpdump` vb.) ve UBI image'ı; M03'te kullanılacak.

**Eğitmen tarafı:**

- [ ] Demo makinenizde `demo-script.md` → "Demodan sonra temizlik" adımlarını uygulayın ve yukarıdaki kontrol bloğunu kendinizde de çalıştırın.
- [ ] GCP VM'inizi durdurun (M00 maliyet kuralları).
- [ ] LAB-02-05 arıza kartlarını toplayın; sonraki sınıfta aynı kartın aynı öğrenci çiftine gitmemesi için karıştırın.
- [ ] Toplanan teşhis kayıtlarında (paylaşıldıysa) genel IP adresi varsa kayıtları saklamayın.
- [ ] Sınıfta gözlemlediğiniz yeni hataları, süre sapmalarını ve "doğrulanmalı" maddelerinin sonuçlarını `field-notes.md`'ye yazın.

---

## 8. Ek: README – plan – slayt eşlemesi

Modül planı konu başlıklarını 1–12 olarak numaralandırır; README ise şablon gereği konu başlıklarını 5. bölümün altında toplar ve mimari ile sorun gidermeyi ayrı bölümlerde verir. Slayt taslağı (`slides/outline.md`) henüz yazılmadı; aşağıdaki slayt sütunu plandaki S1–S6 bölümlemesidir.

| Plan bölümü | README bölümü | Slayt | Ardından gelen lab |
|---|---|---|---|
| 1 Genel bakış | 1 | S1 | — (sınıf sorusu) |
| 2 TCP/IP modeli | 5.1 | S1 | — |
| 3 IP adresleme ve subnetting | 5.2 | S2 | `LAB-02-01` |
| 6 DHCP | 5.5 | S2 | `LAB-02-01` |
| 4 Routing ve NAT | 5.3 | S3 | `LAB-02-02` |
| — (planda yok) GCP VPC notu | 5.9 | S3 | `LAB-02-01`, `LAB-02-02` |
| 5 DNS | 5.4 | S4 | `LAB-02-03` |
| 7 Portlar ve protokoller | 5.6 | S5 | `LAB-02-04` |
| 8 HTTP/HTTPS ve TLS'e giriş | 5.7 (+ Demo A) | S5 | `LAB-02-04` |
| 9 Gözlem araçları | 5.8 | S6 | `LAB-02-05` |
| 10 Mimari | 6 | S1 (sıra diyagramı), S6 | — |
| 11 Sorun giderme | 11 | S6 | `LAB-02-05` |
| 12 Gerçek hayat senaryosu | 12 | S6 | Mini proje |
| — (planda yok) RHCSA bağlantısı | 5.10 | S6 | — |
