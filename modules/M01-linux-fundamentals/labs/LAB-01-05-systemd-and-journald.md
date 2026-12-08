# LAB-01-05 — `systemd` Servisleri ve `journalctl`

Bu labda bir web sunucusu servisini `systemctl` ile başlatır, durdurur ve açılışta etkinleştirir; birim dosyasını okur ve servisin loglarını `journalctl` ile süzersiniz.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol; gerçek `systemd` gerekir) · `linux-lab` container'ı yalnızca systemd'li image ile ve doğrulandıktan sonra |
| **Gerekli yetki** | `sudo` yetkili normal kullanıcı (servis yönetimi ve sistem logları root yetkisi ister) |
| **Öğrenci başına ortam** | Kendi lab makinesi. Paylaşımlı makinede yapılmaz (80 numaralı portu ve sistem servisini kullanır). |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07; isteğe bağlı yeniden başlatma denenmedi) |

## Amaç

Bu lab sonunda:

- `systemctl status` çıktısını **yorumlayabileceksiniz** (Loaded, Active, son log satırları).
- Bir servisi **başlatabilecek, durdurabilecek, yeniden başlatabilecek** ve açılışta **etkinleştirebileceksiniz**; `start` ile `enable` farkını **açıklayabileceksiniz**.
- Bir birim dosyasındaki `ExecStart` ve `WantedBy` satırlarını **okuyabileceksiniz**.
- `journalctl` ile bir servisin loglarını birime, zamana ve önem düzeyine göre **süzebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 28 dk · **Temizlik:** 4 dk + challenge (isteğe bağlı) 10 dk
- İsteğe bağlı yeniden başlatma adımı (Adım 6) 1–3 dk ekler.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-04` tamamlandı; ders notunun 5.8 ve 5.9 bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
ps -p 1 -o comm=
rpm -q httpd && echo "httpd zaten kurulu" || sudo dnf install -y httpd
sudo ss -tlnp | grep -E ':80\s' || echo "80 numarali port bos"
```

**Açıklama:** İlk komut PID 1'in adını yazar; `systemd` olmalıdır. İkinci komut önce `rpm -q httpd` ile paketin kurulu olup olmadığına bakar: kuruluysa `&&` sayesinde "httpd zaten kurulu" yazar; kurulu değilse `||` sayesinde paketi kurar. **Sonucu not edin:** Temizlikte `httpd`'yi kaldırıp kaldırmayacağınız buna bağlıdır. `httpd`'yi LAB-01-04'te siz kurduysanız ya da bu komut kurduysa labın paketi sayılır; makinede başka bir amaçla zaten kuruluysa (ör. sınıf VM'inde önceden kurulmuşsa) temizlikte kaldırmayacaksınız. Emin değilseniz `sudo dnf history list httpd` paketi hangi işlemde ve ne zaman kurduğunuzu gösterir. Üçüncü komut 80 numaralı portu dinleyen bir süreç olup olmadığını kontrol eder; `\s` boşluk karakteri demektir (`:8080` gibi portları yanlışlıkla eşleştirmemek için).

Beklenen: `systemd`; `httpd` sürümü (veya kurulum çıktısı); `80 numarali port bos`.

> **Dikkat:** 80 numaralı portu başka bir süreç dinliyorsa (çıktıda `LISTEN ... :80` satırı varsa) devam etmeyin. GCP VM'inizde OpenShift Local çalışıyorsa önce `crc stop` ile durdurun. Başka bir web sunucusu (`nginx` vb.) varsa eğitmeninize danışın.

> **`linux-lab` container'ında:** `ps -p 1 -o comm=` `systemd` yazmıyorsa bu lab container'da yapılamaz; RHEL lab makinesi kullanın. `systemd` yazıyorsa deneyebilirsiniz, ancak bu yol doğrulanmamıştır.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-07) | Yok |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | Log mesajlarının metni sürüme göre biraz farklı olabilir |
| WSL2 (RHEL) | DOCUMENTED (koşullu) | `systemd` etkin olmalı (`ps -p 1 -o comm=` → `systemd`); doğrulanmalı |
| Ubuntu / Debian | DOCUMENTED (kısmen) | Paket ve servis adı `apache2`; test sayfası ve log yolları farklı (`/var/www/html`, `/var/log/apache2`) |
| `linux-lab` container'ı | Doğrulanmadı | Yalnızca systemd'li image ile; `journald` ve `enable` davranışı doğrulanmalı. Adım 6 (yeniden başlatma) uygulanmaz. |

## Senaryo

Bir ekip, iç ağda basit bir durum sayfası yayımlamak istiyor. Siz web sunucusunu çalıştıracak, sunucu yeniden başladığında da kendiliğinden gelmesini sağlayacak ve bir sorun olduğunda nereye bakılacağını öğreneceksiniz. Bu lab, LAB-01-08'deki "başlamayan servis" challenge'ının hazırlığıdır.

Oluşturulacaklar: `/var/www/html/index.html` test sayfası; `httpd` servisinin çalışır ve etkin durumu. Temizlikte servis durdurulup devre dışı bırakılır, paket ve dosyalar kaldırılır.

```mermaid
flowchart LR
    SC[systemctl] -->|start / stop / enable| SD["systemd (PID 1)"]
    SD -->|başlatır| H["httpd<br/>port 80"]
    C["curl http://localhost"] --> H
    H -->|başlatma/durdurma mesajları| J[journald]
    H -->|erişim ve hata kayıtları| L["/var/log/httpd/"]
    JC[journalctl -u httpd] --> J
```

## Adımlar

### Adım 1 — `systemd`'yi tanıyın

```bash
systemctl --version | head -n 1
systemctl list-units --type=service --state=running | head -n 10
systemctl --failed
```

**Açıklama:**

- `systemctl --version` `systemd` sürümünü yazar.
- `list-units --type=service --state=running` şu anda çalışan servisleri listeler. Sütunlar: `UNIT` (birim adı), `LOAD` (birim dosyası okundu mu), `ACTIVE`/`SUB` (genel ve ayrıntılı durum), `DESCRIPTION`.
- `systemctl --failed` başarısız birimleri gösterir; sağlıklı bir sistemde "0 loaded units listed" yazar.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; ilk iki komut):**

```text
systemd 257 (257-33.el10-g990eeb4)
  UNIT                                LOAD   ACTIVE SUB     DESCRIPTION
  auditd.service                      loaded active running Security Audit Logging Service
  chronyd.service                     loaded active running NTP client/server
  crond.service                       loaded active running Command Scheduler
  dbus-broker.service                 loaded active running D-Bus System Message Bus
  firewalld.service                   loaded active running firewalld - dynamic firewall daemon
  getty@tty1.service                  loaded active running Getty on tty1
  google-guest-agent-manager.service  loaded active running Google Compute Engine Guest Agent Plugin Manager
  google-guest-compat-manager.service loaded active running Google Compute Engine Guest Compat Manager
  google-osconfig-agent.service       loaded active running Google OSConfig Agent
```

Liste alfabetiktir; `NetworkManager.service` ve `sshd.service` ilk 10 satırdan sonra gelir. `google-*` servisleri yalnızca GCP VM'lerinde bulunur.

### Adım 2 — `httpd`'nin başlangıç durumu

```bash
systemctl status httpd
systemctl is-active httpd
echo "is-active cikis kodu: $?"
systemctl is-enabled httpd
```

**Açıklama:** `status` ayrıntılı durumu gösterir; çıktı sayfalanırsa `q` ile çıkın. `is-active` ve `is-enabled` tek kelime yazar ve betiklerde kullanılmak üzere çıkış kodu döndürür (`active` ise `0`, değilse sıfırdan farklı).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
○ httpd.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/httpd.service; disabled; preset: disabled)
     Active: inactive (dead)
       Docs: man:httpd.service(8)
inactive
is-active cikis kodu: 3
disabled
```

`Loaded:` satırı birim dosyasının yerini (`/usr/lib/systemd/system/httpd.service`) ve servisin açılışta **etkin olmadığını** (`disabled`) söyler. `Active: inactive (dead)` şu anda çalışmadığını gösterir.

### Adım 3 — Birim dosyasını okuyun

```bash
systemctl cat httpd
```

**Açıklama:** `systemctl cat` birim dosyasını (ve varsa ek ayar dosyalarını) yolu ile birlikte gösterir. Şu satırları bulun ve anlamlarını ders notunun 5.8 bölümündeki tabloyla eşleştirin:

| Satır | Ne söylüyor? |
|---|---|
| `Description=` | `status` çıktısında görünen açıklama |
| `After=network.target ...` | Ağ hazır olduktan **sonra** başlar |
| `ExecStart=/usr/sbin/httpd $OPTIONS -DFOREGROUND` | Servisi başlatan komut; `-DFOREGROUND` sürecin ön planda kalmasını sağlar, `systemd` onu böyle izler |
| `ExecReload=` | `systemctl reload httpd` çalıştırıldığında ne yapılacağı |
| `WantedBy=multi-user.target` | `enable` edilince normal açılış hedefine bağlanır |

> **Not:** Bu dosyayı düzenlemeyin. Paketle gelen birim dosyaları `/usr/lib/systemd/system/` altındadır ve paket güncellendiğinde üzerine yazılır. Değişikliklerin doğru yeri M11'de anlatılır.

### Adım 4 — Test sayfasını oluşturun

```bash
echo "M01 LAB-01-05 calisiyor" | sudo tee /var/www/html/index.html
ls -l /var/www/html/index.html
```

**Açıklama:** `/var/www/html` `httpd`'nin varsayılan belge dizinidir (DocumentRoot); bu dizine yalnızca root yazabilir. `sudo echo ... > dosya` çalışmazdı, çünkü `>` yönlendirmesini `sudo` değil normal kullanıcı olan shell'iniz yapar. `echo ... | sudo tee DOSYA` ise metni root olarak çalışan `tee`'ye aktarır; `tee` hem dosyaya yazar hem ekrana basar.

**Örnek çıktı:**

```text
M01 LAB-01-05 calisiyor
-rw-r--r--. 1 root root 24 Dec  7 12:01 /var/www/html/index.html
```

Dosya herkes tarafından okunabilir (`r--` diğerleri); bu önemlidir, çünkü `httpd`'nin istekleri işleyen süreçleri root olarak değil `apache` kullanıcısıyla çalışır.

### Adım 5 — Servisi başlatın

```bash
sudo systemctl start httpd
systemctl status httpd --no-pager
systemctl is-active httpd
curl -s http://localhost
sudo ss -tlnp | grep httpd
ps -ef | grep '[h]ttpd'
```

**Açıklama:**

- `start` servisi **şimdi** başlatır; başarılıysa hiçbir şey yazmaz (Linux'ta "sessizlik başarıdır").
- `--no-pager` çıktıyı sayfalamadan basar.
- `curl -s URL` adresi ister ve yanıtın gövdesini yazar; `-s` (silent) ilerleme çubuğunu gizler.
- `ss -tlnp` dinlenen TCP portlarını ve süreçleri gösterir; `httpd`'nin `:80`'i dinlediğini görürsünüz.
- `grep '[h]ttpd'` kalıbı `grep`'in kendi satırını sonuçtan dışlamanın bir yoludur: `[h]ttpd` düzenli ifadesi "httpd" ile eşleşir, ama `grep`'in kendi komut satırında yazan metin `[h]ttpd` olduğu için kendisiyle eşleşmez. Kalıbı tek tırnak içine alıyoruz; tırnaksız yazılırsa shell `[h]ttpd`'yi bir joker karakter kalıbı olarak görür ve bulunduğunuz dizinde `httpd` adında bir dosya varsa kalıbın yerine o dosya adını koyar. Bir ana süreç (root) ve istekleri işleyen birkaç `apache` süreci görürsünüz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; kısaltılmış, makine adı `lab01` olarak değiştirildi):**

```text
● httpd.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/httpd.service; disabled; preset: disabled)
     Active: active (running) since Mon 2026-12-07 20:44:08 UTC; 14ms ago
 Invocation: 311ad517179e4b8b9daeff8ee0e85caf
       Docs: man:httpd.service(8)
   Main PID: 4339 (httpd)
     Status: "Started, listening on: port 80"
...
Dec 07 20:44:08 lab01 systemd[1]: Starting httpd.service - The Apache HTTP Server...
Dec 07 20:44:08 lab01 (httpd)[4339]: httpd.service: Referenced but unset environment variable evaluates to an empty string: OPTIONS
Dec 07 20:44:08 lab01 httpd[4339]: Server configured, listening on: port 80
Dec 07 20:44:08 lab01 systemd[1]: Started httpd.service - The Apache HTTP Server.
active
M01 LAB-01-05 calisiyor
LISTEN 0      511                *:80              *:*    users:(("httpd",pid=4343,fd=4),("httpd",pid=4342,fd=4),("httpd",pid=4341,fd=4),("httpd",pid=4339,fd=4))
root        4339       1 42 20:44 ?        00:00:00 /usr/sbin/httpd -DFOREGROUND
apache      4340    4339  0 20:44 ?        00:00:00 /usr/sbin/httpd -DFOREGROUND
...
```

`Referenced but unset environment variable ... OPTIONS` satırı bir **bilgi notudur, hata değildir**: birim dosyasındaki `ExecStart` satırı `$OPTIONS` değişkenini kullanır ama bu değişken tanımlanmamıştır, boş kabul edilir. `Invocation:` satırı `systemd` 257 ile gelen, her başlatmaya verilen kimliktir.

`Loaded` satırında hâlâ `disabled` yazdığına dikkat edin: servis **çalışıyor** ama açılışta **başlamayacak**.

### Adım 6 — `enable`: açılışta başlatma

```bash
systemctl is-enabled httpd
sudo systemctl enable httpd
systemctl is-enabled httpd
ls -l /etc/systemd/system/multi-user.target.wants/httpd.service
```

**Açıklama:** `enable`, birim dosyasındaki `WantedBy=multi-user.target` satırına bakarak `/etc/systemd/system/multi-user.target.wants/` dizininde birim dosyasına bir **sembolik bağ** oluşturur. Açılışta `systemd` bu dizindeki her birimi başlatır. `enable` servisi şimdi başlatmaz; `disable` bağı siler ama servisi durdurmaz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
disabled
Created symlink '/etc/systemd/system/multi-user.target.wants/httpd.service' → '/usr/lib/systemd/system/httpd.service'.
enabled
lrwxrwxrwx. 1 root root 37 Dec  7 12:04 /etc/systemd/system/multi-user.target.wants/httpd.service -> /usr/lib/systemd/system/httpd.service
```

> **İpucu:** `sudo systemctl enable --now httpd` iki işi birden yapar: etkinleştirir ve hemen başlatır. Günlük işte en çok kullanılan biçim budur.

**İsteğe bağlı — yeniden açılışla kanıtlayın:**

> **Uyarı:** Yeniden başlatma, makinedeki bütün oturumları ve çalışan işleri sonlandırır. Yalnızca kendi lab makinenizde ve başka bir iş yürümüyorsa yapın. GCP VM'de bağlantınız kopar; 1–2 dakika sonra aynı komutla yeniden bağlanın. VM'de OpenShift Local varsa yeniden açılıştan sonra cluster kendiliğinden başlamaz; bu beklenen davranıştır. `linux-lab` container'ında bu adımı atlayın.

```bash
sudo systemctl reboot
```

Yeniden bağlandıktan sonra:

```bash
systemctl is-active httpd
curl -s http://localhost
```

Beklenen: `active` ve test sayfasının metni. `enable` yapılmasaydı burada `inactive` görürdünüz.

### Adım 7 — Durdurma, yeniden başlatma ve journal

```bash
sudo systemctl stop httpd
systemctl is-active httpd
curl -s http://localhost || echo "curl baglanamadi (servis durdu)"
sudo systemctl start httpd
sudo systemctl restart httpd
sudo systemctl reload httpd
```

**Açıklama:** `stop` servisi durdurur (ana sürece `SIGTERM` gönderilir; LAB-01-04'ü hatırlayın). `restart` durdurup yeniden başlatır: süreçler yenilenir, ana PID değişir. `reload` süreci durdurmadan yapılandırmayı yeniden okutur (birim dosyasındaki `ExecReload`); her servis desteklemez.

Şimdi bu işlemlerin journal'daki izine bakın:

```bash
sudo journalctl -u httpd -n 20 --no-pager
```

**Açıklama:** `-u BİRİM` yalnızca o birimin kayıtlarını, `-n 20` son 20 satırı gösterir. `sudo` ile bütün sistem kayıtlarını okursunuz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; kısaltılmış, `OPTIONS` bilgi satırları çıkarıldı, makine adı `lab01`):**

```text
Dec 07 20:44:08 lab01 systemd[1]: Stopping httpd.service - The Apache HTTP Server...
Dec 07 20:44:09 lab01 systemd[1]: httpd.service: Deactivated successfully.
Dec 07 20:44:09 lab01 systemd[1]: Stopped httpd.service - The Apache HTTP Server.
Dec 07 20:44:09 lab01 systemd[1]: Starting httpd.service - The Apache HTTP Server...
Dec 07 20:44:09 lab01 httpd[4649]: Server configured, listening on: port 80
Dec 07 20:44:09 lab01 systemd[1]: Started httpd.service - The Apache HTTP Server.
Dec 07 20:44:09 lab01 systemd[1]: Stopping httpd.service - The Apache HTTP Server...
Dec 07 20:44:10 lab01 systemd[1]: httpd.service: Deactivated successfully.
Dec 07 20:44:10 lab01 systemd[1]: Stopped httpd.service - The Apache HTTP Server.
Dec 07 20:44:10 lab01 systemd[1]: Starting httpd.service - The Apache HTTP Server...
Dec 07 20:44:10 lab01 httpd[4835]: Server configured, listening on: port 80
Dec 07 20:44:10 lab01 systemd[1]: Started httpd.service - The Apache HTTP Server.
Dec 07 20:44:10 lab01 systemd[1]: Reloading httpd.service - The Apache HTTP Server...
Dec 07 20:44:10 lab01 systemd[1]: Reloaded httpd.service - The Apache HTTP Server.
```

`start` + `restart` olduğu için iki "Started" görürsünüz; `restart` sonrası ana PID değişmiştir (`4649` → `4835`), `reload` ise PID'yi korur.

Zamana ve önem düzeyine göre süzün:

```bash
sudo journalctl -u httpd --since "15 min ago" --no-pager
sudo journalctl -u httpd --since today --no-pager | grep -c Started
sudo journalctl -p err -b --no-pager | tail -n 10
```

**Açıklama:** `--since "15 min ago"` son 15 dakikayı, `--since today` bugünü gösterir. `grep -c Started` "Started" geçen satırları sayar. `-p err` yalnızca hata ve daha ciddi düzeydeki kayıtları, `-b` yalnızca bu açılıştan bu yana olanları gösterir; bu komut tüm sistemi kapsar.

Canlı izleme için **ikinci bir terminal** açın (aynı lab makinesine ikinci bir SSH oturumu veya yeni bir sekme) ve şunu çalıştırın:

```bash
sudo journalctl -u httpd -f
```

Birinci terminalde `sudo systemctl restart httpd` çalıştırın; ikinci terminalde yeni satırların anında belirdiğini görün. İkinci terminalde `Ctrl+C` ile izlemeyi bitirin.

### Adım 8 — Journal ile uygulama logu farkı

Birkaç istek gönderin ve kayıtlarının nerede olduğuna bakın:

```bash
for i in 1 2 3; do curl -s -o /dev/null http://localhost; done
sudo journalctl -u httpd -n 3 --no-pager
sudo tail -n 3 /var/log/httpd/access_log
sudo tail -n 3 /var/log/httpd/error_log
```

**Açıklama:** `curl -o /dev/null` yanıt gövdesini atar. `httpd`, isteklerin kaydını journal'a değil kendi `access_log` dosyasına yazar; journal'da yalnızca `systemd`'nin başlatma/durdurma mesajları ve `httpd`'nin standart çıktıya yazdığı birkaç satır bulunur. Kural: önce `journalctl -u SERVİS`, sonra uygulamanın kendi log dizini.

**Gerçek çıktı (`access_log`; RHEL 10.3, GCP VM, 2026-12-07):**

```text
::1 - - [07/Dec/2026:20:44:10 +0000] "GET / HTTP/1.1" 200 24 "-" "curl/8.12.1"
::1 - - [07/Dec/2026:20:44:10 +0000] "GET / HTTP/1.1" 200 24 "-" "curl/8.12.1"
::1 - - [07/Dec/2026:20:44:10 +0000] "GET / HTTP/1.1" 200 24 "-" "curl/8.12.1"
```

`::1`, IPv6'da makinenin kendisi (`localhost`) demektir. Bu satır biçimini LAB-01-06'da işleyeceksiniz.

### Adım 9 — Journal kalıcı mı?

```bash
journalctl --list-boots --no-pager | tail -n 3
ls -ld /var/log/journal 2>/dev/null || echo "/var/log/journal yok"
```

**Açıklama:** `--list-boots` journal'da kaydı bulunan açılışları listeler. `/var/log/journal` dizini varsa journal kalıcıdır; yoksa kayıtlar bellekte (`/run/log/journal`) tutulur ve yeniden açılışta kaybolur. Red Hat'in bilgi bankasına göre RHEL'de varsayılan kalıcı değildir. GCP'deki RHEL 10.3 image'ında da kalıcı değildir (2026-12-07 provası: `/var/log/journal yok`, `--list-boots` tek açılış gösterdi, kayıtlar `/run/log/journal` altında). Gördüğünüzü notlarınıza yazın. Kalıcılığı yapılandırmak M11'in konusudur.

## Doğrulama

```bash
systemctl is-active httpd
systemctl is-enabled httpd
curl -s http://localhost
sudo journalctl -u httpd --no-pager | grep -c 'Started httpd'
```

Beklenen:

| Kontrol | Beklenen |
|---|---|
| `is-active` | `active` |
| `is-enabled` | `enabled` |
| `curl` | `M01 LAB-01-05 calisiyor` |
| `journalctl` sayımı | `1` veya daha büyük bir sayı (başlatma kayıtları var) |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Failed to start httpd.service: Unit httpd.service not found.` | `httpd` kurulu değil | `sudo dnf install -y httpd` |
| `Job for httpd.service failed because the control process exited with error code.` | Servis başlarken hata verdi | `systemctl status httpd` ve `sudo journalctl -u httpd -n 30 --no-pager`; ders notu bölüm 11 |
| Journal'da `(98)Address already in use` | 80 numaralı portu başka süreç kullanıyor | `sudo ss -tlnp \| grep -E ':80\s'`; diğer süreci durdurun (OpenShift Local ise `crc stop`) |
| `curl: (7) Failed to connect to localhost port 80` | Servis çalışmıyor | `systemctl is-active httpd`; `sudo systemctl start httpd` |
| `curl` test sayfası yerine uzun bir HTML "Test Page" döndürüyor | `index.html` oluşturulmadı veya yanlış dizinde | Adım 4'ü tekrarlayın; `ls -l /var/www/html/` |
| `bash: /var/www/html/index.html: Permission denied` | `sudo echo ... >` kullanıldı | `echo ... \| sudo tee DOSYA` |
| `journalctl` "No journal files were found" veya çok az kayıt | `sudo` olmadan çalıştırıldı | `sudo journalctl ...` (GCP VM'de kullanıcınız `adm` grubunda olduğu için `sudo`suz da sistem kayıtlarını görebilirsiniz) |
| Yeniden açılıştan sonra servis gelmedi | `enable` yapılmadı | `sudo systemctl enable httpd` |
| `systemctl` "System has not been booted with systemd as init system" | Container veya `systemd`'siz WSL | RHEL lab makinesine geçin |

## Temizlik

> **Not:** **LAB-01-08'e hemen geçecekseniz** bu temizliği yapmayın; LAB-01-08 aynı `httpd` kurulumunu kullanır ve kendi temizliğinde bu adımları içerir.

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar servisi durdurur, `httpd` paketini kaldırır ve web sunucusunun log dizinini siler.

Önce servisi durdurun ve test sayfasını silin (her durumda):

```bash
sudo systemctl disable --now httpd
sudo rm -f /var/www/html/index.html
```

**Açıklama:** `disable --now` servisi açılıştan çıkarır ve hemen durdurur. `index.html` paketin dosyası olmadığı için `dnf` onu silmez; elle sileriz.

Ardından **yalnızca `httpd`'yi LAB-01-04'te veya bu labın ön kontrolünde siz kurduysanız** paketi ve log dizinini kaldırın. Ön kontrolde "httpd zaten kurulu" gördüyseniz ve paketi kursun dışında biri kurduysa (ör. sınıf VM'inde önceden kurulu geldiyse) bu iki komutu **atlayın**:

```bash
sudo dnf remove -y httpd
sudo rm -rf /var/log/httpd
```

**Açıklama:** `dnf remove -y` paketi ve onunla gelen, başka paketin kullanmadığı bağımlılıkları onay sormadan kaldırır. Log dosyaları paketin parçası olmadığı için kalabilir; dizini elle sileriz.

> **Not — `apache` kullanıcısı kalır:** `httpd` kurulurken `httpd-filesystem` paketi sistemde `apache` adında bir sistem kullanıcısı (ve grubu) oluşturur. `dnf remove` bu kullanıcıyı **silmez**; RHEL'de paketler kaldırılırken oluşturdukları sistem kullanıcıları bilerek yerinde bırakılır, çünkü diskte hâlâ o kullanıcıya ait dosyalar olabilir. `getent passwd apache` ile görebilirsiniz. Bu kullanıcının oturum açma shell'i yoktur ve zararsızdır; silmenize gerek yoktur.

**Temizliği doğrulama:**

```bash
rpm -q httpd
systemctl is-enabled httpd 2>&1
ls /etc/systemd/system/multi-user.target.wants/ | grep httpd || echo "etkinlestirme bagi yok"
ls -d /var/www/html/index.html /var/log/httpd 2>&1
```

Beklenen: `package httpd is not installed`; `is-enabled` "not-found" veya "No such file" benzeri bir yanıt; `etkinlestirme bagi yok`; `ls` her iki yol için "No such file or directory". `httpd`'yi kaldırmadıysanız (zaten kuruluydu) `rpm -q httpd` sürüm gösterir, `is-enabled` `disabled` yazar ve `/var/log/httpd` durur; bu durumda bu da beklenen sonuçtur.

## Challenge

Temizlikten **önce** yapın.

1. `sshd` servisinin birim dosyasında hangi komutla başlatıldığını ve açılışta etkin olup olmadığını bulun. Hangi `systemctl` komutlarını kullandınız?
2. Son bir saatte yapılan **bütün** `sudo` kullanımlarını journal'dan listeleyin ve kaç tane olduğunu sayın.
3. `httpd` servisini, yanlışlıkla bile başlatılamayacak şekilde kilitleyin; `start` denemesinin ne dediğini görün; sonra kilidi kaldırıp servisi tekrar çalışır hale getirin. `is-enabled` çıktısı kilitliyken ne yazıyor?

**İpucu 1:** Adım 2 ve 3'teki komutlar `httpd` yerine `sshd` ile.
**İpucu 2:** LAB-01-03 Adım 8'de `_COMM=` alanıyla süzdünüz; bu labda `--since` öğrendiniz. Saymak için `wc -l`.
**İpucu 3:** `man systemctl` içinde `mask` kelimesini arayın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~8 dk, Adım 4–6 ~10 dk (yeniden başlatma hariç), Adım 7–9 ~10 dk. Yeniden başlatmayı sınıfta herkese yaptırmak yerine bir kez kendi makinenizde gösterebilirsiniz.
- **Vurgu (atlanamaz):** `start` ile `enable` farkı. Sınıfa sorun: "Bir servis neden yeniden başlatınca düzelir ama yeniden açılışta gelmez?" (cevap: `enable` yok). Adım 6'daki sembolik bağı LAB-01-02'deki `ln -s` ile bağlayın.
- **Demo bağlantısı:** Bu labdan hemen önce `demo-script.md`'deki "bozuk servis" demosunu yapın; öğrenciler `status` → `journalctl -u` akışını bir kez sizinle görmüş olsun. LAB-01-08 bu akışı rehbersiz ister.
- **Takılma noktaları:** `sudo echo >` yönlendirmesi; `status` çıktısının sayfalayıcıda takılması (`q` veya `--no-pager`); ikinci terminal açmayı bilmeme (GCP'de ikinci Cloud Shell sekmesi + aynı `gcloud compute ssh` komutu).
- **Port 80 çakışması:** Aynı GCP VM'de OpenShift Local çalışan öğrenciler için ön kontrol önemlidir. `crc stop` yapmadan önce öğrencinin cluster'da kaydedilmemiş bir işi olmadığından emin olun.
- **Paylaşımlı makine:** Bu lab paylaşımlı makinede yapılamaz (tek port 80, tek `httpd`).
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3; systemd 257; `httpd-2.4.63-13.el10_2.8`; curl 8.12.1 |
| Kanıt | `evidence/LAB-01-05.md` (VM provası) |
| Açık engeller | `httpd` journal mesajları ve GCP image'ında journal kalıcılığı (kalıcı değil) provada doğrulandı. Adım 6'daki isteğe bağlı yeniden başlatma denenmedi; `linux-lab` (systemd'li image) davranışı — doğrulanmalı |

## Kaynaklar

- `systemctl(1)`, `systemd.unit(5)`, `systemd.service(5)`, `journalctl(1)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/man1/systemctl.1.html>, <https://man7.org/linux/man-pages/man1/journalctl.1.html> (2026-12-07)
- `journald.conf(5)` (`Storage=auto` davranışı): <https://man7.org/linux/man-pages/man5/journald.conf.5.html> (2026-12-07)
- Red Hat bilgi bankası, "How to enable persistent logging for the systemd journal" (RHEL 7–10 varsayılanı): <https://access.redhat.com/solutions/696893> (2026-12-07; başlık ve özet arama sonucundan)
- RHEL 10 belgeleri ana sayfası (systemd ile servis yönetimi başlıkları): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10> (2026-12-07)
- `httpd(8)`, `tee(1)`, `curl(1)`, `ss(8)`: lab makinesinde `man KOMUT`
