# M18 — Öğrenirken Notlarım

Bu dosya, M18'i öğrenci gözüyle çalışırken aldığım notlar içindir:

- helper'da (`crc-host`) ve kurulum ortamlarında gördüğüm gerçek çıktılar;
- ölçtüğüm süreler (ISO üretimi, `bootstrap-complete`, `install-complete`, node katılımı, aynalama);
- takıldığım yerler;
- materyalde düzeltilmesi gerekenler.

Dosyayı ben doldururum. Her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notunda, mimari belgede ve lablarda "doğrulanmalı" diye işaretlenmiş maddeleri tek yerde toplar. İlk provada bu liste kapatılır.

> **Uyarı — Bu modülde sır riski çok yüksektir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-18-NN/` altına koyun; burada yalnızca bağlantısını verin. Aşağıdakiler **hiçbir zaman** kaydedilmez:
>
> - pull secret içeriği ve doldurulmuş `install-config.yaml` (yedeği dahil);
> - `auth/kubeconfig`, `auth/kubeadmin-password`, `install-complete` çıktısındaki parola satırı ve `.openshift_install.log` (aynı parola satırını içerir; gerekirse yalnızca maskelenmiş kopya, README 5.12);
> - agent ISO'su, node ISO'su, PXE dosyaları (`boot-artifacts/`), discovery ISO bağlantısı;
> - `*.ign` dosyaları ve içerikleri (LAB-18-14);
> - mirror registry yönetici parolası ve `auth.json` (LAB-18-15);
> - `agent-gather` ve `must-gather` arşivleri (yalnızca temizlenmiş dosya **listesi** kaydedilebilir);
> - SSH özel anahtarları, BMC parolaları.
>
> Kaydetmeden önce şunları yer tutucuyla değiştirin:
>
> - GCP proje kimliği → `<PROJE_ID>`; VM adı → `<VM_ADI>`; harici IP → `<GENEL_IP>`;
> - VM'in iç alan adı (`*.internal`) → `<IC_AD>`;
> - kullanıcı adı (`/home/<KULLANICI>/…`) → `<KULLANICI>`; e-posta → `<E_POSTA>`;
> - ENV-08'de gerçek kurum IP'leri, alan adları, MAC ve seri numaraları → kursun örnek planı (`192.168.100.0/24`, `lab.example.com`, `52:54:00:00:64:xx`).
>
> Kursun örnek planındaki adlar ve adresler (`api.ocp.lab.example.com`, `192.168.100.x`), Pod adları ve release image digest'leri kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Helper | `crc-host` (GCP; bölge, makine türü, vCPU/RAM) / ENV-07 helper VM'i / ENV-08 helper |
| Helper işletim sistemi | `cat /etc/redhat-release`: · `uname -r`: · `getenforce`: |
| Paket sürümleri | `rpm -q bind chrony httpd haproxy dnsmasq`: |
| Kurulum ortamı | ENV-04 (SNO) / ENV-07 (tek host) / ENV-08 / yok |
| ENV-07 host | vCPU / RAM / disk; `grep -cwE 'vmx\|svm' /proc/cpuinfo`: |
| ENV-08 | Sunucu sayısı, model, BMC türü (adlar maskelenmiş) |
| `openshift-install` | 5.0.3 `version` ilk satırı: · 4.22.24 `version` ilk satırı: |
| `oc` | `oc version --client`: |
| `oc-mirror` / `mirror-registry` | sürüm (LAB-18-15): |
| Pull secret yerleştirildi mi? | evet / hayır (içeriği yazmayın; yalnızca mod: `stat -c %a ~/pull-secret.txt`) |
| Son yeniden doğrulama | `notes.md` bölüm 6.1 tablosunun doldurulduğu tarih: |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme | Not |
|---|---|---|---|---|
| README okuma (1–5.6) | ~90 dk | | — | |
| README okuma (5.7–5.12, 6–14) | ~90 dk | | — | |
| LAB-18-01 | 45 dk | | — | |
| LAB-18-02 | 60 dk | | — | |
| LAB-18-03 | 40 dk | | — | |
| LAB-18-04 | 50 dk | | — | |
| LAB-18-05 | 45 dk | | — | |
| LAB-18-06 | 30 dk | | — | |
| LAB-18-07 toplam | 120 dk | | Kurulum (~60 dk tahmin): | |
| LAB-18-07 `agent create image` | — | | | |
| LAB-18-08 toplam | 180 dk | | | |
| LAB-18-08 `agent create image` | — | | | |
| LAB-18-08 açılış → `bootstrap-complete` | ~30–45 dk (tahmin) | | | |
| LAB-18-08 `bootstrap-complete` → `install-complete` | ~30–45 dk (tahmin) | | | |
| LAB-18-09 toplam | 120 dk | | | |
| LAB-18-10 toplam | 150 dk | | Kurulum: | |
| LAB-18-11 | 45 dk | | `wait-for-stable-cluster`: | |
| LAB-18-12 toplam | 60 dk | | `node-image create`: · katılım: | |
| LAB-18-13 | 60 dk | | — | Kart başına teşhis süresi: |
| LAB-18-14 Adım 1–6 | ~35 dk | | — | |
| LAB-18-15 | 60 dk | | Alt küme indirmesi: · release kuru çalıştırma: | |
| Demo A / B / E / F provası | ~20 / ~15 / ~10 / ~10 dk | | | |
| Demo C / G / H | 180 / ~30 / ~30 dk | | | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir. Ölçülen süreler buraya yazıldıktan sonra o iki yer güncellenir.

## Takıldığım yerler

| # | Lab / adım | Ne oldu (birebir hata iletisi, sırsız) | Nasıl çözdüm | Materyale işlenecek mi? → hedef |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |

## Beklenmeyen çıktılar

Materyaldeki "Örnek çıktı" ile gerçek çıktının farklı olduğu yerler.

| # | Lab / adım | Materyalde yazan | Gerçekte gördüğüm (sırsız, kısa) | `evidence/` bağlantısı |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Materyal düzeltmeleri

| # | Dosya / bölüm | Sorun (yazım, yanlış bilgi, eksik açıklama, akış) | Önerilen düzeltme | Durum (açık / işlendi → hedef) |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Doğrulanmalı listesi

Her maddeyi ilk provada kapatın. "Sonuç" sütununa gözlemi (sırsız), "İşlendi" sütununa materyalde güncellenen yeri yazın.

### Ortak / ders notu / mimari

| # | Madde | Kaynak | Sonuç | İşlendi |
|---|---|---|---|---|
| 1 | Agent ISO'sunun kullanım penceresi (sertifika geçerliliği) hedef sürümde | README 5.4, LAB-18-07, 08 | | |
| 2 | Kurulumdan sonraki "ilk 24 saat kapatmayın" kuralının 5.0'daki ifadesi | LAB-18-08, 11 | | |
| 3 | BMC'nin ABI yolunda isteğe bağlı olduğu | README 5.7 | | |
| 4 | Assisted konsolundaki "kullanıcı yönetimli ağ" seçeneğinin `platform: none` karşılığı | README 5.9, architecture T6 | | |
| 5 | Assisted SaaS'ın 5.0 desteği ve topoloji listesi | README 5.9, architecture | | |
| 6 | KVM üzerinde `platform: none` destek durumu (ENV-07) | README 7, LAB-18-08 | Kapatıldı (teknik inceleme 2026-12-08): ABI belgesindeki "untested platforms" notu; "lab amaçlı, desteklenmiyor" etiketi | README 7, LAB-18-08 |
| 7 | `scripts/m18` betik ileti metinleri (örnek çıktılar kaynak koddan alındı) | LAB-18-06, 08..14 | | |

### LAB-18-01..06 (helper)

| # | Madde | Lab | Sonuç | İşlendi |
|---|---|---|---|---|
| 1 | `.gitignore`'da `cluster.env` kuralı (`git check-ignore`) | 01 | | |
| 2 | RHEL 10.3 `bind` paketi, varsayılan `named.conf` farkları, `named-checkzone` çıktısı, `rndc.key` üretimi | 02 | VM provası 2026-12-08: `bind 9.18.33`; denetimler temiz; `verify-dns.sh` ha 17/0/0. `rndc.key` gözlenmedi | LAB-18-02 |
| 3 | `crc-host`'ta meta veri sunucusuna `forward only` ile DNSSEC; `nmcli … ignore-auto-dns` yan etkisi | 02, 03 | | |
| 4 | `virbr-ocp`'nin `libvirt` bölgesinde olması; `ausearch` çıktı biçimi; `verify-ntp.sh --zone` çıktısı | 03 | VM provası 2026-12-08: `verify-ntp.sh --zone` çıktısı ve AVC biçimi alındı; varsayılan bölge `trusted` olabilir. `libvirt` bölgesi denenmedi (prova `public` bölgesindeydi) | LAB-18-03 |
| 5 | `crc stop` sonrası 80/443/6443'ün boşalması; `crc` daemon portları | 04 | | |
| 6 | Ağ ad alanı + veth + `/32` rota düzeninin `crc-host`'ta çalışması; ad alanında başlatılan Python sunucusunun SELinux alanı | 04 | VM provası 2026-12-08: `fake-backend.sh` çalıştı; sunucular `unconfined_t`, AVC yok. Gerçek `virbr-ocp` köprüsünde denenmedi | LAB-18-04 |
| 7 | `ipxe-bootimgs-x86` paket/dosya adları; `/var/lib/tftpboot` SELinux türü; `virt-install --pxe` firmware'i; seçenek 175; `--osinfo` değeri | 05 | VM provası 2026-12-08: paket ve dosya adları (depo sorgusu), `tftpdir_rw_t`, seçenek 175 → HTTP adresi doğrulandı. `virt-install --pxe` ve `--osinfo` denenmedi | LAB-18-05 |
| 8 | Betiklerin gerçek PASS/WARN/FAIL sayıları; Hata A'da LB denetimi; `chcon` sonrası 403 | 06 | VM provası 2026-12-08: sağlıklı helper 18/3/0, `api-int` FAIL, Ignition yaşı eşikleri. Hata A'daki LB zinciri ve `chcon` adımı ayrıca denenmedi | LAB-18-06 |

### LAB-18-07 (SNO köprü)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | 6 vCPU / 24 GiB seçeneğinin ön doğrulamayı geçmesi ve süre | | |
| 2 | `agent create image` / `wait-for` iletileri; ISO adı, boyutu, önbellek yolu | | |
| 3 | Canlı ortam birimlerinin durumları; NIC adı `enp1s0`; `--osinfo` değeri | | |
| 4 | `install-complete` çıktısının parolayı yazıp yazmadığı | Kapatıldı (teknik inceleme 2026-12-08): her zaman açık metin yazar ve `.openshift_install.log`'a da kaydeder (`openshift/installer` `waitfor.go`, `log.go`). Provada yalnızca log dosyasının izni gözlenecek | LAB-18-07, 08, 09, 14; README 5.10, 5.12, 9 |
| 5 | macOS'ta `agent create image` durumu | | |

### LAB-18-08 (3 + 2 ABI)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | `agent create image` `INFO` satırları ve kurulum dizinindeki dosya listesi | | |
| 2 | `cluster-manifests/` dosya ve alan adları (`controlPlaneAgents`, `workerAgents`, `userManagedNetworking`…) | | |
| 3 | Makinelerin açılış sırasının zorunlu olup olmadığı | | |
| 4 | Rendezvous host'taki birim adları (`assisted-service`, `start-cluster-installation`, `agent`) ve `systemctl list-units` çıktısı | | |
| 5 | `virsh change-media … sda --eject --live --config` hedef aygıt adı; çalışan VM'de `--live` ile ISO'nun bırakıldığı | | |
| 6 | `isohybrid` paketinin RHEL 10'da adı | | |
| 7 | `virsh undefine --nvram` davranışı (UEFI'siz VM) | | |
| 8 | Gerçek süreler | | |

### LAB-18-09 (compact)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | ISO üretim çıktısındaki replika satırı | | |
| 2 | Fazladan makine açıldığındaki davranış | | |
| 3 | Router replika sayısı ve yerleşimi; worker eklenince yeniden yerleşim | | |
| 4 | HAProxy `sed` desenlerinin RHEL 10 helper'da çalışması | | |

### LAB-18-10 (Assisted)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | Bütün ekran, düğme, alan adları ve menü yolu | | |
| 2 | Statik ağ form/YAML görünümü; çok node'da kullanıcı yönetimli ağın sunulması | | |
| 3 | Makinelerin erişmesi gereken uç noktalar; discovery ISO içeriği | | |
| 4 | Yetersiz bellek doğrulama iletisinin metni (Challenge 1) | | |
| 5 | Cluster tanımını silme/arşivleme menüsü; ücret durumu | | |

### LAB-18-11 (doğrulama ve devir)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | `wait-for-stable-cluster` başarı iletisi | | |
| 2 | `oc adm upgrade` çıktı biçimi | | |
| 3 | OpenShift Local'da Image Registry durumu ve `cluster-validate.sh` FAIL listesi | | |
| 4 | `signerName` değerlerinin gerçek cluster'da gözlenmesi | | |

### LAB-18-12 (day-2 worker)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | `node-image create` ve `monitor` çıktı metinleri | | |
| 2 | Komutun cluster'da geçici kaynak oluşturup oluşturmadığı | | |
| 3 | `--ip-addresses` çoklu adres biçimi | | |
| 4 | DNS/HAProxy `sed` desenlerinin çalışması; gerçek süreler | | |

### LAB-18-13 (bozuk helper)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | Her kartın gerçek belirtisi (ileti metinleri) | | |
| 2 | Kart 2A'da helper'dan kendi IP'sine yapılan kontrolün `PASS` vermesi | | |
| 3 | Kart 2B'nin HAProxy'yi gerçekten başlatmadığı ve ileti | | |
| 4 | Kart 3B'de aynı host'tan `chronyd -Q` davranışı | | |
| 5 | Bölüm B günlük satırlarının gerçek biçimi; `agent-gather` arşivinin içeriği (pull secret var mı?) | | |

### LAB-18-14 (UPI turu)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | `platform: none` ile `openshift/` altında Machine/MachineSet manifest'lerinin üretilmediği | | |
| 2 | `create manifests` / `create ignition-configs` çıktılarının tam metni | | |
| 3 | Ignition şema sürümü, dosya/birim sayıları, dosya boyutları | | |
| 4 | Sahte pull secret ile ve ağ erişimi olmadan dosya üretiminin çalışması | | |
| 5 | `wait-for bootstrap-complete` örneğindeki sürüm satırı | | |

### LAB-18-15 (bağlantısız alt küme)

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| 1 | Bütün komutların gerçek çalıştırması (ENV-12) | | |
| 2 | mirror registry 3.0 indirme yeri ve sürümü; `image-archive.tar` adı; `quay.service` birim yolu | | |
| 3 | 5.0 için `oc-mirror` derlemesinin indirme yeri; RHEL 10 derlemesi | | |
| 4 | Kuru çalıştırma dosyalarının konumu (`mapping.txt`, `missing.txt`) | | |
| 5 | Alt kümede yalnızca ITMS üretildiği ve ayna yolu | | |
| 6 | Release kuru çalıştırmasının indirdiği miktar ve `mapping.txt` satır sayısı | | |
| 7 | Mirror registry 3.0'da salt okunur kullanıcı | | |
| 8 | IDMS/ITMS uygulamasının node yeniden başlatması gerektirip gerektirmediği | | |
| 9 | Disk ihtiyacı (alt küme ~20 GB tahmini) | | |

## Örnek çıktıların kanıtla değiştirilmesi

Gerçek çalıştırmadan gelen ve temizlenmiş çıktılar `evidence/LAB-18-NN/` altına konduktan sonra, ilgili "Örnek çıktı" blokları kanıta bağlanır veya düzeltilir.

| Lab / adım | Örnek çıktı bloğu | Kanıt dosyası | Değiştirildi mi? |
|---|---|---|---|
| LAB-18-06 Adım 2 | Temiz rapor | | |
| LAB-18-07 Adım 4–7 | ISO üretimi, `wait-for` | | |
| LAB-18-08 Adım 5, 8, 9 | ISO üretimi, `bootstrap-complete`, `install-complete` | | |
| LAB-18-11 Adım 1–8 | Doğrulama komutları | | |
| LAB-18-12 Adım 5–9 | `node-image`, CSR | | |
| LAB-18-13 Bölüm A, B | Belirtiler, günlük parçaları | | |
| LAB-18-14 Adım 3–6 | Manifest/Ignition üretimi | | |
| LAB-18-15 Bölüm B–D | Registry, aynalama | | |

## Durum değişikliği

Bir lab gerçekten çalıştırılıp temizlenmiş çıktısı `evidence/` altına konunca durumu `FUNCTIONALLY_VERIFIED` olur. Bu durumu yalnızca ben veririm.

| Lab | Önceki durum | Yeni durum | Tarih | Kanıt |
|---|---|---|---|---|
| | `DOCUMENTED` | | | |
