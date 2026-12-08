# M17 — Öğrenirken Notlarım

Bu dosya, M17'yi öğrenci gözüyle çalışırken aldığım notlar içindir:

- gerçek AWS hesabında (onaylı bütçeyle) ve iş istasyonunda gördüğüm gerçek çıktılar;
- ölçtüğüm süreler (kurulum, bootstrap, yeni worker, imha);
- gerçekleşen maliyetin tahminle karşılaştırması (tutarlar yalnızca burada değil, kendi özel notumda);
- takıldığım yerler;
- materyalde düzeltilmesi gerekenler.

Dosyayı ben doldururum. Her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notunda, mimari belgelerde ve lablarda "doğrulanmalı" diye işaretlenmiş maddeleri tek yerde toplar. İlk onaylı provada bu liste kapatılır.

> **Uyarı — Bu modülde sır ve maliyet riski en yüksek düzeydedir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-17-NN/` altına (temizlenmiş halde) koyun; burada yalnızca bağlantısını verin. Aşağıdakiler **hiçbir zaman** kaydedilmez:
>
> - AWS gizli erişim anahtarı ve erişim anahtarı kimliği (`AKIA…`), `~/.aws/credentials` içeriği;
> - pull secret; `install-config.yaml`'ın doldurulmuş hali (pull secret içerir) ve yedeği;
> - `auth/kubeconfig`, `auth/kubeadmin-password`, `kubeadmin` parolası, `oc login --token=…` satırları;
> - `.openshift_install.log`'un ham hali (kurulum sonunda `kubeadmin` parolasını içerir);
> - `log-bundle-*.tar.gz` içeriği (sertifikalar, iç adresler);
> - `ccoctl` çıktısındaki özel anahtar (`serviceaccount-signer.private`);
> - `.clusterapi_output/` içeriği, `metadata.json` dışındaki küme varlıkları, Terraform state ve plan dosyaları;
> - SSH özel anahtarları;
> - tutar içeren fatura ekran görüntüleri.
>
> Kaydetmeden önce şunları yer tutucuyla değiştirin:
>
> - 12 haneli AWS hesap kimliği → `************`;
> - gerçek alan adı → `<BASE_DOMAIN>` (`aws.example.com` biçimi kabul);
> - public ve özel IP adresleri → `<GENEL_IP>`, `<OZEL_IP>`; node adlarındaki IP (`ip-10-0-…`) → `ip-<OZEL_IP>`;
> - e-posta → `<E_POSTA>`;
> - kullanıcı adı (`/home/<KULLANICI>/…`) → `<KULLANICI>`;
> - GCP proje kimliği ve numarası (LAB-17-01) → `<PROJE_ID>`, `<PROJE_NO>`.
>
> `infraID`, `clusterID`, bölge, AZ adları, instance tipleri, kaynak türleri ve sayıları kalabilir. Instance ve birim kimlikleri (`i-…`, `vol-…`) sır değildir ama gereksizse kısaltın.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Onay kaydı (`ENV-10 (AWS IPI)` Faz 0) | var / yok · onaylanan süre: · (tutar burada değil) |
| İş istasyonu | `crc-host` (GCP; bölge, makine türü) / yerel · `cat /etc/redhat-release`: |
| AWS bölgesi ve AZ sayısı | |
| `install-config` varyantı | default / small / sts / (existing-vpc, private: yalnızca okuma) |
| `openshift-install version` (ilk iki satır) | |
| `oc version` (istemci / sunucu / Kubernetes) | |
| `ccoctl` sürümü (STS ise) | |
| AWS CLI | `aws --version`: |
| Terraform / Ansible (LAB-17-11) | `terraform version`: · `ansible --version` ilk satır: · paket kaynağı (`dnf info ansible-core`): |
| `infraID` | (sır değil) |
| Son yeniden doğrulama | `notes.md` bölüm 6.1 tablosunun doldurulduğu tarih: |

## Zaman çizelgesi (`~/ocp-install/aws-timeline.txt`'ten)

| Olay | UTC zaman | Not |
|---|---|---|
| `start` (`create cluster`) | | |
| İlk instance'ların görünmesi (bootstrap, master) | | |
| `API … up` | | |
| `bootstrap-complete` / bootstrap'ın silinmesi | | |
| İlk worker'ın `Running` olması | | |
| `installed` (`Install complete!`) | | |
| LAB-17-07 ölçekleme: `+1` → `Running` | | `ORIG_REPLICAS` = |
| LAB-17-07 ölçekleme: geri indirme → `terminated` | | |
| `destroy-start` | | |
| `destroy-end` (`Uninstallation complete!`) | | |
| Son tarama temiz | | |
| Anahtar `Inactive` | | |
| **Toplam açık kalma süresi** (`start` → `destroy-end`) | | Onay kaydındaki süreyle fark: |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme | Not |
|---|---|---|---|---|
| README okuma (1–5.7) + `architecture.md` | ~3 sa (oturum 1–3) | | — | |
| README okuma (5.8–5.15, 6–14) | ~2 sa (oturum 3–5) | | — | |
| LAB-17-01 | 45 dk | | — | |
| LAB-17-02 | 45 dk | | AWS CLI indirme: | |
| LAB-17-03 | 30 dk + yayılma | | NS yayılması: | |
| LAB-17-04 | 45 dk | | `aws-preflight.sh` çalışma süresi: | |
| LAB-17-05 | 60 dk | | `create manifests`: | |
| LAB-17-06 `create cluster` | ~45 dk bekleme (README); belge örneği 36m22s | | | |
| LAB-17-07 | 45 dk | | Yeni worker `Running`: | |
| LAB-17-08 `destroy cluster` | ≥30 dk (tahmin) | | | |
| LAB-17-08 tamamı | 45 dk | | | |
| LAB-17-09 | 45 dk | | — | |
| LAB-17-10 | 45 dk | | — | |
| LAB-17-11 | 40 dk | | `terraform init` (AWS sağlayıcısı): | |
| Mini proje | — | | — | |
| Demo A / C / E / F provası | ~10 / ~25 / ~8 / ~10 dk | | | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir. Ölçülen süreler buraya yazıldıktan sonra o iki yer ve README 5.8 güncellenir.

## Maliyet: tahmin ↔ gerçekleşen

Tutarları buraya **yazmayın**. Kendi özel notunuzda tutun; burada yalnızca oranı ve nedeni yazın.

| Tarih | Bölge / varyant | Açık kalma süresi | Gerçekleşen / tahmin (oran, ör. "~1,3×") | Farkın nedeni (süre, ek kaynak, unutulan kalem) | Ertesi gün artan kalem var mı? |
|---|---|---|---|---|---|
| | | | | | |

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

Her maddeyi ilk onaylı provada kapatın. "Sonuç" sütununa gözlemi (sırsız), "İşlendi" sütununa materyalde güncellenen yeri yazın.

### Ortak / ders notu / mimari

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| C-01 | Kursun kurulum süresi (README 5.8; belge örneği 36m22s yalnızca örnek) | | |
| C-02 | İmha süresi | | |
| C-03 | Küçük varyantta (`aws-small`, tek AZ) tek NAT gateway / tek EIP oluşması (README 5.7). Installer kaynak kodundan çıkarıldı (`pkg/asset/manifests/aws/zones.go`: subnet/NAT yalnızca havuzların AZ birleşimi için); gözlemle teyit edin | | |
| C-04 | Tek AZ'de tek NAT'ın image çekmede darboğaz olup olmadığı (README 9) | | |
| C-05 | Bootstrap makinesinin yerleşimi. Kaynak koddan: `publish: External` iken public subnet + public IP, control plane tipi, makine adı `<infraID>-bootstrap-0` (`pkg/asset/machines/aws/awsmachines.go`); gözlemle teyit edin | | |
| C-06 | 5.0 dual-stack durumu ve `lbType` varsayılanı (README 5.7, 7) | | |
| C-07 | Belge (`m6i.large` worker) ↔ installer (`m6i.xlarge`) varsayılan instance tipi çelişkisinin güncel durumu | | |
| C-08 | `create cluster` log satırlarının birebir metni ("Started local control plane with envtest", "Destroying the bootstrap resources", "… to initialize") — `demo-script.md` Demo B tablosu | | |
| C-09 | Installer'ın `metadata.json`'ı hangi anda yazdığı: D aşamasında (kota/zone/izin kontrolü) duran bir kurulumda dosya var mı? (LAB-17-09 Kart 1–4) | | |
| C-10 | "Üç kereye kadar destroy" ifadesi: resmî `installation-uninstall-clouds.adoc`'ta bu not yalnızca IBM Power Virtual Server bölümünde geçer. Kapatıldı: modül (README 5.12, `architecture.md` D8, LAB-17-06 Temizlik) ve `ENV-10 (AWS IPI)` rehberi (I.2 notu, Faz J tablosu) "aynı sürüm installer ve aynı dizinle yeniden çalıştırın" diyor (belge karşılaştırması; prova gerektirmez) | | Modül + ENV-10, 2026-12-08 |
| C-11 | `scripts/m17/aws-orphan-scan.sh` IAM bölümü: mint kullanıcı adları `infraID`'nin ilk 20 karakteriyle başlar. Betik düzeltildi: önek `${INFRA_ID:0:20}` ve IAM kullanıcı etiketi (`kubernetes.io/cluster/<infraID>`, `openshiftClusterID`) kontrolü. Gerçek hesapta, 20 karakterden uzun `infraID`'li bir cluster'da mint kullanıcılarının yakalandığını gözleyin | | Betik, 2026-12-08 |
| C-12 | Varsayılan AWS kümesinde çalışma zamanında bir `MachineHealthCheck` bulunup bulunmadığı (`oc get machinehealthchecks -n openshift-machine-api`; README 5.10 İpucu). Installer manifest'leri MHC üretmez | | |
| C-13 | `create cluster --skip-password-print` ile kurulumda `.openshift_install.log` dosyasında parola satırı olup olmadığı (kaynak koda göre olmamalı; `wait-for install-complete` ile bitişte olur). Parolayı ekrana basmadan sayın: `grep -c 'and password:' "$INSTALL_DIR/.openshift_install.log"` | | |
| C-14 | Installer kota hatasındaki sayının bootstrap hariç olduğu (varsayılan dosyada 24; LAB-17-09 Kart 1; `pkg/asset/quota/aws/aws.go`). Yalnızca kota zaten düşükse gözlemlenir; bunun için kota düşürülmez | | |

### LAB-17-01

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L1-01 | Basic Viewer rolünün proje IAM politikasını okumaya yetip yetmediği | | |
| L1-02 | Örnek çıktıların (`networks list`, `firewall-rules list`, `instances describe`, `resource-policies describe`) gerçek biçimi | | |
| L1-03 | `gcloud compute instances add-labels` komutunun tam sözdizimi (Challenge 1) | | |

### LAB-17-02

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L2-01 | AWS CLI v2'nin RHEL 10'da çalışması | | |
| L2-02 | Console menü adları (IAM, Budgets, hesap ayarları) | | |
| L2-03 | IAM kullanıcılarının faturalandırma erişimi menü adı | | |
| L2-04 | `simulate-principal-policy` çıktısının biçimi (Challenge 1) | | |

### LAB-17-03

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L3-01 | NS delegasyonunun yayılma süresi (`aws-timeline.txt`'ten) | | |
| L3-02 | Aynı adda public ve private zone varken `aws-preflight.sh`'ın ilk eşleşmeye bakması (bilinen sınırlama) | | |
| L3-03 | `dig +short NS`, `dig +trace` örnek çıktılarının gerçek biçimi | | |
| L3-04 | Challenge 1: `TXT` değişikliğinde `PENDING` → `INSYNC` süresi | | |

### LAB-17-04

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L4-01 | `aws-small` için tek NAT ve tek EIP oluşması (C-03 ile aynı gözlem) | | |
| L4-02 | Pricing Calculator menü adları ve servis seçenekleri | | |
| L4-03 | Service Quotas örnek çıktılarının gerçek biçimi; yeni hesabın vCPU kotası | | |
| L4-04 | Bir kurulumun gerçek public IPv4 adresi sayısı (çalışma sayfası satır 6) | | |

### LAB-17-05

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L5-01 | `python3-pyyaml` paket adı ve RHEL 10'da varsayılan olarak bulunup bulunmadığı | | |
| L5-02 | Kursun dosyaları artık `expires: "<EXPIRY_DATE>"` biçiminde tırnaklı (README 5.7, LAB-17-05 Adım 5). İsteğe bağlı gözlem: tırnaksız tarihin installer tarafından nasıl ele alındığı (hata mı, metin mi) | | Dosyalar ve README, 2026-12-08 |
| L5-03 | `create manifests` çıktısındaki "Manifests created in" satırı ve `cluster-api/` dizininin AWS'de oluşup oluşmadığı | | |
| L5-04 | Hangi manifest dosyalarının `userTags` etiketlerini taşıdığı | | |
| L5-05 | Challenge 1: `oc adm release extract --credentials-requests` için pull secret (`-a`) gerekip gerekmediği; çıkan `CredentialsRequest` dosya adları | | |
| L5-06 | Challenge 2: iki AZ'li varyantta worker replica dağılımı (2 + 1) ve dosya adları | | |

### LAB-17-06

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L6-01 | Instance ad örüntüleri (`<infraID>-bootstrap-0`, `-master-N`, `-worker-<AZ>-…`); EC2 `Name` etiketinin makine nesnesi adıyla aynı olduğu | | |
| L6-02 | Küçük dosyada NAT gateway ve EIP sayısının 1 olması | | |
| L6-03 | İş istasyonundan bootstrap makinesine SSH erişimi (`gather bootstrap` için; installer kendi bootstrap anahtarını da kullanır, kendi anahtarınızın `ssh-agent`'ta olmasının farkı) | | |
| L6-06 | `scripts/m17/install-watch.sh --phases --until-done` çıktısı: aşama satırlarının süzülmesi, parola satırının `[masked]` olması, `Install complete!` sonrası kendiliğinden çıkış | | |
| L6-04 | Aşama iletilerinin ve zaman aşımlarının gerçek metni (Adım 5 tablosu) | | |
| L6-05 | `.openshift_install.log` satır biçimi (`time="…" level=… msg="…"`) — `challenge-solutions.md` LAB-17-06 Challenge 1'deki `sed` buna dayanır | | |

### LAB-17-07

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L7-01 | `oc get machines … -o wide` sütunları (`PROVIDERID`, `STATE`) ve örnek çıktının biçimi | | |
| L7-02 | Router CLB'sinin etiket sorgusuyla bulunması (`kubernetes.io/service-name=openshift-ingress/router-default`) | | |
| L7-03 | `DNSRecord` adı `default-wildcard` ve public/private zone'a yazılan kayıtlar | | |
| L7-04 | Registry bucket adı biçimi ve `spec.storage.s3` alanları | | |
| L7-05 | Ölçeklemede sonlanan instance'ın kök EBS biriminin kendiliğinden silinmesi (`describe-volumes --filters attachment.instance-id` boş mu?) | | |
| L7-06 | Yeni worker'ın `Running` olma süresi ve CSR'ların makine onaylayıcısınca onaylanması | | |
| L7-07 | Adım 8 düşünce deneyi yanıtları (`challenge-solutions.md`): NLB silinince kimin yeniden oluşturduğu; `*.apps` kaydının yeniden yazılıp yazılmadığı (bunlar **denenmez**; yalnızca belge/kaynak kodla netleştirilir) | | |
| L7-08 | Challenge 1: kopyalanan `MachineSet`'in `--dry-run=server` ile kabul edilmesi; hangi alanların silinmesi gerektiği | | |

### LAB-17-08

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L8-01 | `aws-orphan-scan.sh` gerçek hesapta ilk çalıştırma: ön tarama (çıkış `1`) ve son tarama (çıkış `0`) çıktı biçimi | | |
| L8-02 | Tagging API'nin silinen kaynakları gösterme gecikmesi (yanlış pozitif süresi) | | |
| L8-03 | `metadata.json` kopyasını kurulum dizinine geri koyup `destroy cluster`'ı yeniden çalıştırmanın işe yarayıp yaramadığı | | |
| L8-04 | Mint IAM kullanıcı adlarının gerçek biçimi (`<infraID ilk 20>-<credreq adı>-<5 rastgele>`) ve etiketleri | | |
| L8-05 | Tagging API'nin IAM kullanıcılarını kapsayıp kapsamadığı | | |
| L8-06 | İmhadan sonra public zone'da yalnızca `NS` + `SOA` kalması | | |
| L8-07 | Anahtar `Inactive` iken `get-caller-identity` hata metni | | |
| L8-08 | Ertesi gün Cost Explorer'da kalemlerin görünme gecikmesi | | |

### LAB-17-09

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L9-01 | Kart 1–5 iletilerinin gerçek çalıştırmadaki tam satır biçimi (metinler kaynak koddan; `Credentials loaded …` sağlayıcı dizesi örnek) | | |
| L9-02 | `aws-preflight.sh --compute-replicas 40` ile vCPU `FAIL` ve `vCPUs needed` satırı | | |
| L9-03 | `openshift-install analyze` çıktı biçimi (log paketi varsa) | | |
| L9-04 | Challenge 1: instance tipi AZ'de sunulmadığında installer iletisi ve aşaması | | |

### LAB-17-10

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L10-01 | AWS'de OpenShift Virtualization için desteklenen `*.metal` ailelerinin tam listesi | | |
| L10-02 | GCP kontrol listesi: belge modül adları (`installation-gcp-*`) ve gerekli API listesi | | |
| L10-03 | Challenge 3: GCP ön kontrol için `gcloud` komut adları | | |

### LAB-17-11

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L11-01 | `ansible-core`'un RHEL 10 AppStream'deki paket adı ve sürümü | | |
| L11-02 | `aws_route53_zone`, `aws_budgets_budget` (`notification` bloğu) şemasının `terraform validate` ile kabulü | | |
| L11-03 | Challenge 1: `aws_route53_zone.name` değişikliğinin "forces replacement" olması | | |
| L11-04 | `terraform plan` (AWS) için gereken salt okunur izinler ve çıktı biçimi | | |

## Örnek çıktıların kanıtla değiştirilmesi

Her lab "Örnek çıktı" blokları taşır. Gerçek çıktı `evidence/` altına (sırsız, maskeli) kaydedilince ilgili blok "Gerçek çıktı (`evidence/…`, tarih)" olarak güncellenir.

| Lab / adım | Örnek çıktı bloğu | `evidence/` dosyası | Tarih | Güncellendi mi? |
|---|---|---|---|---|
| LAB-17-01 Adım 1–7 | `gcloud` okuma çıktıları | `evidence/LAB-17-01/` | | |
| LAB-17-02 B | `get-caller-identity` (maskeli) | `evidence/LAB-17-02/` | | |
| LAB-17-03 | `dig +short NS`, `dig +trace` (alan adı maskeli) | `evidence/LAB-17-03/` | | |
| LAB-17-04 | `aws-preflight.sh` | `evidence/LAB-17-04/` | | |
| LAB-17-05 | `create manifests` sonrası dosya listesi | `evidence/LAB-17-05/` | | |
| LAB-17-06 | `create cluster` aşama satırları (parola satırları **çıkarılmış**), `clusterversion`, `nodes`, `co` | `evidence/LAB-17-06/` | | |
| LAB-17-07 Adım 1–7 | Machine/MachineSet, `providerSpec`, NLB/CLB, `DNSRecord`, ölçekleme `-w` | `evidence/LAB-17-07/` | | |
| LAB-17-08 Adım 2–9 | `scan-before`, `destroy` son satırları, `scan-after`, IAM, `count`, anahtar | `evidence/LAB-17-08/` | | |
| LAB-17-09 B | `aws-preflight.sh` B.1–B.3 | `evidence/LAB-17-09/` | | |
| LAB-17-11 | `terraform plan` (Bölüm 2), `ansible-playbook --check --diff` | `evidence/LAB-17-11/` | | |

## Durum değişikliği

Bir lab baştan sona çalıştırılıp kanıtı `evidence/` altına kaydedildiğinde lab dosyasının "Doğrulama Durumu" bölümünü ben güncellerim (`DOCUMENTED` / `BLOCKED` → `FUNCTIONALLY_VERIFIED`).

| Lab | Tarih | Ortam | Sonuç | Kanıt |
|---|---|---|---|---|
| LAB-17-01 | | `ENV-06` (salt okunur) | | |
| LAB-17-02 | | `ENV-10 (AWS IPI)` | | |
| LAB-17-03 | | `ENV-10 (AWS IPI)` | | |
| LAB-17-04 | | `ENV-10 (AWS IPI)` | | |
| LAB-17-05 | | İş istasyonu + AWS kimliği | | |
| LAB-17-06 | | `ENV-10 (AWS IPI)` | | |
| LAB-17-07 | | `ENV-10 (AWS IPI)` | | |
| LAB-17-08 | | `ENV-10 (AWS IPI)` | | |
| LAB-17-09 | | Kâğıt + salt okunur ön kontrol | | |
| LAB-17-10 | | — (kâğıt) | | |
| LAB-17-11 | | İş istasyonu | | |
