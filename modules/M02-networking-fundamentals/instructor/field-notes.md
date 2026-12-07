# M02 — Öğrenirken Notlarım

Bu dosya, M02'yi öğrenci gözüyle RHEL 10 lab makinemde çalışırken aldığım notlar içindir: takıldığım yerler, beklenmedik çıktılar, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir.

> **Not:** Gerçek komut çıktılarını buraya değil, `evidence/LAB-02-NN/` altına koyun; burada yalnızca bağlantısını verin. Bu modülde çıktılar kolayca kişisel bilgi taşır. Kaydetmeden önce şunları yer tutucuyla değiştirin:
>
> - Genel IP adresleri (GCP harici IP, ev modemi adresi; `dig … myip.opendns.com`, `ss -tn`, metadata `external-ip` çıktıları) → `<GENEL_IP>`
> - GCP proje kimliği (`/etc/resolv.conf` `search` satırı, iç DNS adları) → `<PROJE_ID>`
> - VM ve makine adları, kullanıcı adı → `<VM_ADI>`, `<KULLANICI>`
> - MAC adresleri (isteğe bağlı) → `<MAC>`
>
> Özel adresler (`10.x`, `172.16–31.x`, `192.168.x`) kalabilir. Özel anahtar (`key.pem`) hiçbir zaman kaydedilmez.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Lab makinesi | (ör. GCP VM, bölge, makine türü / yerel VM / WSL2) |
| İşletim sistemi | `cat /etc/redhat-release`: |
| Abonelik / depolar | `sudo dnf repolist` sonucu (depo adları): |
| Araç sürümleri | `dig -v`: · `curl --version \| head -1`: · `openssl version`: · `python3 --version`: · `podman --version`: · `ipcalc --version`: |
| Kendi bilgisayarım (LAB-02-01 Adım 5) | (Windows / macOS / Linux, dil) |
| Ağ ortamı | (ev / ofis / kurumsal proxy var mı / GCP) |

## Ölçtüğüm süreler

| Lab | Planlanan | Ölçülen | Bekleme (indirme, `dnf`) | Not |
|---|---|---|---|---|
| README okuma (5.1–5.10) | 120 dk (teori) | | | |
| LAB-02-01 | 30 dk | | | |
| LAB-02-02 | 25 dk | | UBI indirme: · container içi `dnf`: | |
| LAB-02-03 | 25 dk | | | |
| LAB-02-04 | 25 dk | | | |
| LAB-02-05 (seviye 1) | 15 dk | | | Arıza: (çözdükten sonra yazın) |
| LAB-02-05 (seviye 2) | +10 dk | | | |
| Mini proje | — | | | |
| Demo A provası | ~10 dk | | | |

## Takıldığım yerler

| # | Lab / adım | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Komut | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Labları çalıştırdıktan sonra aşağıdaki "Örnek çıktı" bloklarının yerine (arındırılmış) gerçek çıktı konabilir. Kanıt dosyasının yolunu sağ sütuna yazın; materyal güncellenirken blok başlığı "Örnek çıktı"dan "Gerçek çıktı (RHEL 10, tarih)" biçimine çevrilir.

| # | Yer | Blok | Kanıt dosyası |
|---|---|---|---|
| 1 | README 5.4 | `dig example.com` | |
| 2 | README 5.7 | `curl -v -o /dev/null https://example.com/` | |
| 3 | LAB-02-01 Adım 2, 4, 6 | `ip addr show`, `nmcli -f DHCP4`, `ipcalc` | |
| 4 | LAB-02-02 Adım 1–4 | `ip route`, `ip route get`, `ip neigh`, `tracepath` | |
| 5 | LAB-02-02 Adım 6b, 6e, 6g, 6h, 6i | `podman network inspect`, container içi `ip`, köprü, `nft`, `tcpdump` | |
| 6 | LAB-02-03 Adım 2–7 | `dig` sorguları, `NXDOMAIN`, TTL, `+trace`, `getent` | |
| 7 | LAB-02-04 Adım 1–7 | `ss`, `curl -v`, refused/timeout, `openssl` | |
| 8 | `challenge-solutions.md` bölüm 6 | F1–F8 belirtileri | |

---

## Çalıştırırken kontrol edilecek "doğrulanmalı" maddeleri

Materyalde "doğrulanmalı" diye işaretlenen ve gerçek bir çalıştırmada kolayca gözlemlenebilecek maddeler. Gözleminizi sağ sütuna yazın; materyal buna göre güncellenir.

| # | Madde | Nerede | Gözlemim |
|---|---|---|---|
| 1 | README 3'teki paketlerin RHEL 10 depolarındaki adları (`bind-utils`, `traceroute`, `ipcalc`, `iputils`, `iproute`, `curl`/`curl-minimal`, `openssl`, `python3`); `curl` satırı çakışma veriyor mu? | README 3 | |
| 2 | `dhcp-client` paketinin RHEL 10'da gerçekten olmadığı (`dnf info dhcp-client`, `command -v dhclient`) | README 5.5, 7 | |
| 3 | `nmcli -f DHCP4 device show` çıktısının seçenek adları ve GCP'deki kira süresi | LAB-02-01 Adım 4 | |
| 4 | GCP metadata: `ip`, `subnetmask`, `gateway` değerleri ve `/32` maske gözlemi | LAB-02-01 Adım 2, 4 | |
| 5 | RHEL 10'daki `ipcalc` çıktı biçimi (`Address:`, `Netmask:`, `HostMin:` vb.) ve `-n -b` çıktısı | LAB-02-01 Adım 6 | |
| 6 | Türkçe Windows'ta `ipconfig /all` etiketlerinin tam metni; macOS'ta `ipconfig getpacket` çıktısı | LAB-02-01 Adım 5 | |
| 7 | WSL2 içinde RHEL'de NetworkManager çalışıyor mu (`nmcli` adımları) | LAB-02-01, README 7 | |
| 8 | `linux-lab` container'ında `/etc/resolv.conf` `nameserver` değeri ve rootless `pasta` ile adres/rota görünümü | LAB-02-01 Adım 3, LAB-02-02 | |
| 9 | GCP ağ geçidi `ping`'e yanıt veriyor mu? `ip neigh` durumu | LAB-02-02 Adım 3 | |
| 10 | GCP'den `tracepath -n 8.8.8.8`: ilk atlama ağ geçidi mi, kaç `no reply`, `pmtu` değeri | LAB-02-02 Adım 4 | |
| 11 | `podman network inspect m02net` alanları ve atanan alt ağ (`10.89.0.0/24`?) | LAB-02-02 Adım 6b | |
| 12 | UBI 10 image'ında `curl` hazır mı; container içinde `dnf install iproute iputils` süresi | LAB-02-02 Adım 6d, 6i | |
| 13 | `nft list ruleset \| grep -i masquerade` çıktısının biçimi (netavark kuralı `saddr` içeriyor mu?) | LAB-02-02 Adım 6h | |
| 14 | `tcpdump -i any` çıktısında container tarafı arayüz adı (`veth0`?) ve üç satırın (veth, köprü, `eth0`) görünmesi | LAB-02-02 Adım 6i | |
| 15 | LAB-02-02 challenge: container'dan ana makine adresine `ping`'de kaynak adres `10.89.0.x` mi; `eth0` satırı yok mu | `challenge-solutions.md` bölüm 3 | |
| 16 | Root Podman adımlarının WSL2'de çalışıp çalışmadığı | LAB-02-02 Adım 6 | |
| 17 | GCP konuk ortamının `/etc/hosts`'a eklediği satırın biçimi ve dosyayı yeniden yazıp yazmadığı | LAB-02-03 | |
| 18 | Metadata çözümleyicide (`169.254.169.254`) TTL'nin ikinci sorguda azalıp azalmadığı; `dig +trace` GCP'den çalışıyor mu | LAB-02-03 Adım 5–6 | |
| 19 | `getent ahosts` çıktı biçimi (`STREAM`/`DGRAM`/`RAW` satırları) | LAB-02-03 Adım 7 | |
| 20 | LAB-02-03 Adım 7b ve LAB-02-04 Adım 5'te dokümantasyon adreslerine (`203.0.113.10`, `192.0.2.1`) bağlantı: zaman aşımı mı, `No route to host` mu | LAB-02-03, LAB-02-04 | |
| 21 | RHEL 10 `curl` refused mesajının tam metni (`Could not connect to server`?) | LAB-02-04 Adım 5 | |
| 22 | `openssl s_client -brief` çıktısı; `openssl req -noenc` kabul ediliyor mu | LAB-02-04 Adım 6–7 | |
| 23 | `curl https://localhost:8443/` önce `[::1]`'i deneyip `refused` alıyor mu | LAB-02-04 Adım 7c | |
| 24 | `linux-lab` image'ında `python3` ve `openssl` var mı | LAB-02-04 | |
| 25 | `/etc/hosts`'ta aynı ad için iki satır varken `getent ahosts` hangi adresleri döndürüyor (yalnızca ilki mi, ikisi de mi)? `/etc/host.conf` içeriği | LAB-02-05 Sık Karşılaşılan Hatalar | |
| 26 | Arıza kataloğu F1–F8'in belirtileri; özellikle F7'de zaman sınırı olmadan bekleme süresi ve hata kodu, F8'de `ss -tln` `Recv-Q` değeri ve `ps` `STAT` sütunu | `challenge-solutions.md` bölüm 6 | |
| 27 | `scripts/m02/site-challenge.sh` yayımlandıktan sonra `setup`/`break`/`check`/`reset` davranışı | LAB-02-05 | |
