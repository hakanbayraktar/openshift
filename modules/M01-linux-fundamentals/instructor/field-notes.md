# M01 — Öğrenirken Notlarım

Bu dosya, M01'i öğrenci gözüyle çalışırken aldığım notlar içindir: takıldığım yerler, beklenmedik çıktılar, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir.

> **Not:** Gerçek komut çıktılarını buraya değil, kişisel bilgilerden (kullanıcı adı, makine adı, IP adresi, parola, anahtar parmak izi) arındırarak `evidence/LAB-01-NN/` altına koyun; burada yalnızca bağlantısını verin. Özel anahtar içeriği ve parola hiçbir zaman ne buraya ne `evidence/`'a yazılır.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Çalıştığım ortam | (ör. GCP RHEL 10 VM / yerel VM / WSL2 / `linux-lab`) |
| İşletim sistemi sürümü ve mimari | (`cat /etc/os-release`, `uname -m`) |
| `systemd` sürümü | (`systemctl --version \| head -n 1`) |
| `httpd` sürümü | (`rpm -q httpd`) |
| OpenSSH sürümü | (`ssh -V`) |
| SELinux durumu | (`getenforce`) |
| Varsayılan `umask` (normal kullanıcı) | (`umask`) |
| `linux-lab` kullandıysam `LINUX_LAB_IMAGE` değeri | |

## Ölçtüğüm süreler

| Lab | Planlanan | Ölçülen | Bekleme (indirme vb.) | Not |
|---|---|---|---|---|
| LAB-01-01 | 35 dk | | | |
| LAB-01-02 | 40 dk | | | |
| LAB-01-03 | 25 dk | | | |
| LAB-01-04 | 30 dk | | | |
| LAB-01-05 | 35 dk | | | |
| LAB-01-06 | 35 dk | | | |
| LAB-01-07 | 25 dk | | | |
| LAB-01-08 | 15 dk | | | |
| Demo provası | 12 dk | | | |
| Mini proje | — | | | |

## Takıldığım yerler

| # | Lab / adım | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Komut | Beklenen ("Örnek çıktı") | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## RHCSA hazırlığı için notlarım

M01'de karşılaştığım ve EX200 hedefleriyle örtüşen konular (README 2.1 tablosu); sınavda işime yarayacak kısa yollar, hatırlamakta zorlandığım seçenekler.

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Çalıştırırken kontrol edilecek "doğrulanmalı" maddeleri

Materyalde "doğrulanmalı" diye işaretlenen ve gerçek bir çalıştırmada kolayca gözlemlenebilecek maddeler. Gözleminizi sağ sütuna yazın; materyal buna göre güncellenir.

| # | Madde | Nerede | Gözlemim |
|---|---|---|---|
| 1 | Normal kullanıcının varsayılan `umask` değeri (RHEL 10, GCP image) | README 5.4; `LAB-01-02` Adım 11 | |
| 2 | `man`, `tree`, `less`, `nano` kurulu mu? `man -k` için `mandb` gerekiyor mu? | README 5.1; `LAB-01-01` Adım 3; `LAB-01-02` ön kontrol | |
| 3 | GCP VM'de kullanıcının `sudo` yetkisinin kaynağı (`wheel` / `google-sudoers` / `/etc/sudoers.d/`) | `LAB-01-03` Adım 1 | |
| 4 | `sudo` ret mesajının tam metni (`ogrenci1 is not in the sudoers file`) | `LAB-01-03` Adım 4 | |
| 5 | `sudo dnf repolist` çıktısındaki depo kimlikleri (GCP RHEL 10 PAYG image; RHUI depoları, `subscription-manager` kaydı yapılmaz) | `LAB-01-04` ön kontrol; `notes.md` 6.3 | |
| 6 | `httpd` kurulumunda gelen bağımlılıklar; `httpd.conf`'un `httpd-core` paketinde olması (`rpm -qc httpd-core`) | `LAB-01-04` Adım 7–8 | |
| 7 | `ss` komutunun yolu ve paketi (`rpm -qf "$(command -v ss)"`) | `LAB-01-04` challenge | |
| 8 | `systemctl status httpd` içindeki `Status:` satırı ve journal'daki `httpd` başlatma mesajının metni | `LAB-01-05` Adım 5, 7 | |
| 9 | Journal kalıcı mı? (`journalctl --list-boots`, `/var/log/journal` var mı?) | README 5.9; `LAB-01-05` Adım 9 | |
| 10 | `sshd` birim dosyasındaki `ExecStart` satırı | `LAB-01-05` challenge | |
| 11 | `sshd` journal süreç adı (`sshd` / `sshd-session`) ve "Accepted publickey" satırının metni | `LAB-01-07` Adım 10 | |
| 12 | `sudo mkdir` ile oluşturulan `/home/uzak1/.ssh` için `restorecon` bir şey değiştiriyor mu? | `LAB-01-07` Adım 6 | |
| 13 | `authorized_keys` `660` iken journal'daki "bad ownership or modes" satırı | `LAB-01-07` challenge | |
| 14 | `PermitRootLogin` varsayılanı (`sudo sshd -T \| grep -i permitrootlogin`) | README 7 | |
| 15 | `LAB-01-06` sayıları: 37 satır ve lab metnindeki diğer sayılar; challenge sonuçları (saatler 17/14/6; en çok `404` → `192.0.2.8` (3); `/api/` ortalaması `167.286`) | `LAB-01-06`; `challenge-solutions.md` 6 | |
| 16 | Demo: kapanmamış `<Directory>` mesajı ve `403` durumundaki `error_log` satırı | `demo-script.md` | |
| 17 | `LAB-01-08` F1: `Invalid command 'DirectoryIndx'` mesajı | `challenge-solutions.md` 8.1 | |
| 18 | `LAB-01-08` F2: `/var/log/httpd` yokken `AH02291` mesajı; `httpd -t` bu durumu yakalıyor mu? `restorecon` olmadan yeniden oluşturulan dizinde `httpd` başlıyor mu? Paketin kurduğu dizinin sahibi ve izni | `challenge-solutions.md` 8.1 | |
| 19 | `LAB-01-08` F3: `127.0.0.1:80`'i tutan süreç varken `httpd` gerçekten başlamıyor mu? `make_sock` satırları; `systemd-run` + `DynamicUser` ile `python3 -m http.server` çalışıyor mu? `python3` varsayılan kurulu mu? | `challenge-solutions.md` 8.1 | |
| 20 | `LAB-01-08` F4: `admin_home_t` etiketli `conf.d` dosyası `httpd`'yi durduruyor mu? Journal mesajı; `httpd -t` sonucu | `challenge-solutions.md` 8.1 | |
| 21 | `LAB-01-08` temizliği sonrası `/etc/httpd` altında dosya kalıyor mu? | `LAB-01-08` Temizlik | |
| 21a | `scripts/m01/broken-service.sh`: `setup` iki kez üst üste hatasız mı; `break` ve `break 2` her seferinde servisi durduruyor mu (`sudo cat /var/lib/m01-lab-08/state` ile hangi arıza olduğunu görün); her arıza düzeltilince `check` bütün satırlarda `OK` mi; `reset` arıza uygulanmışken ve uygulanmamışken hatasız mı; `linux-lab` içinde `NOT SUPPORTED` ile çıkıyor mu? | `LAB-01-08`; `challenge-solutions.md` 9 | |
| 22 | WSL2 (RHEL) içinde `systemd` ve `sshd` (WSL2 kullandıysam) | README 3.1; `LAB-01-05`, `LAB-01-07` | |
| 23 | `linux-lab` container'ında `ps`, `ip`, `ss`, `useradd`, `passwd`, `runuser`, `nobody` var mı? `httpd` depoda var mı? (kullandıysam) | README 3.1; `LAB-01-01`..`04` | |
