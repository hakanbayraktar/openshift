# M16 — Öğrenirken Notlarım

Bu dosya, M16'yı öğrenci gözüyle çalışırken aldığım notlar içindir:

- `crc-host` üzerinde gördüğüm gerçek çıktılar;
- ölçtüğüm süreler (`crc start`, sürüm geçişi, indirmeler);
- takıldığım yerler;
- materyalde düzeltilmesi gerekenler.

Dosyayı ben doldururum. Her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notunda, mimari belgelerde ve lablarda "doğrulanmalı" diye işaretlenmiş her maddeyi tek yerde toplar. İlk provada bu liste kapatılır.

> **Uyarı — Bu modülde sır riski çok yüksektir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-16-NN/` altına koyun; burada yalnızca bağlantısını verin. Aşağıdakiler **hiçbir zaman** kaydedilmez:
>
> - pull secret içeriği;
> - `kubeadmin` ve `developer` parolaları ile `crc console --credentials` çıktısı;
> - `oc login --token=…` satırları;
> - `~/.kube/config` ve `~/.crc/machines/crc/` altındaki dört sır dosyası (`kubeconfig`, `kubeadmin-password`, `developer-password`, `id_ed25519`);
> - bundle dizinindeki `id_ecdsa_crc` SSH özel anahtarı;
> - `.openshift_install_state.json`, `auth/` ve `*.ign` içerikleri (LAB-16-02 Challenge 2);
> - SSH özel anahtarları.
>
> Kaydetmeden önce şunları yer tutucuyla değiştirin:
>
> - GCP proje kimliği → `<PROJE_ID>`;
> - VM adı → `<VM_ADI>`;
> - harici IP → `<GENEL_IP>`;
> - kullanıcı adı (`/home/<KULLANICI>/…`) → `<KULLANICI>`;
> - e-posta → `<E_POSTA>`.
>
> OpenShift Local'ın iç adları (`api.crc.testing`, `*.apps-crc.testing`), iç IP'leri (`192.168.126.11`, `127.0.0.1`), Pod adları ve release image digest'leri kalabilir. `crc.log` alıntılarında parola, token veya pull secret parçası olmadığını satır satır kontrol edin.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Lab makinesi | `crc-host` (GCP; bölge, makine türü, vCPU/RAM) / yerel |
| Host işletim sistemi | `cat /etc/redhat-release`: · `uname -r`: |
| İç içe sanallaştırma | `grep -cwE 'vmx\|svm' /proc/cpuinfo`: |
| Etkin OpenShift Local | `crc version`: (2.65.0 / 5.0.0 veya 2.64.0 / 4.22.14) |
| Kurulu `crc` sürümleri | `ls ~/.local/bin/crc-*`: |
| `crc config` | `cpus`: · `memory`: · `disk-size`: · `preset`: · `network-mode`: · `enable-cluster-monitoring`: |
| Kurulum programları (LAB-16-02) | 4.22.24 `version` ilk satırı: · 5.0.3 `version` ilk satırı: |
| `oc` | `oc version` (istemci / sunucu / Kubernetes): |
| Pull secret yerleştirildi mi? | evet / hayır (içeriği yazmayın; yalnızca mod: `stat -c %a ~/pull-secret.txt`) |
| Son yeniden doğrulama | `notes.md` bölüm 6.1 tablosunun doldurulduğu tarih: |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme | Not |
|---|---|---|---|---|
| README okuma (1–5.7) + `installation-overview.md` | ~90 dk (oturum 1–2) | | — | |
| README okuma (5.8–5.14, 6–14) | ~60 dk (oturum 3–5) | | — | |
| LAB-16-01 | 60 dk | | — | |
| LAB-16-02 | 40 dk | | İndirmeler (~1 GB): | |
| LAB-16-03 (Adım 1–4) | ~30 dk | | — | |
| `crc start` ilk açılış (LAB-16-03 Adım 5; `time` çıktısı) | ~25 dk (tahmin) | | | |
| `crc start` sonraki açılış (mevcut instance) | birkaç dakika (tahmin) | | | |
| LAB-16-03 Adım 7 sürüm geçişi (5.0 → 4.22) | ~30 dk (tahmin) | | `crc setup` bundle indirmesi: | |
| LAB-16-03 Adım 7 sürüm geçişi (4.22 → 5.0) | ~30 dk (tahmin) | | | |
| LAB-16-04 | 50 dk | | | |
| LAB-16-05 | 45 dk | | İlk `oc debug node` image çekme: | |
| LAB-16-06 | 50 dk | | Kart 3 geri alma (`crc stop` + `crc start`): | |
| Mini proje | — | | — | |
| Demo A / B / C provası | ~10 / ~8 / ~10 dk | | | |
| Demo D kaydı | ~5 dk izletme | | | |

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

| # | Madde | Nerede | Nasıl doğrulanır | Sonuç | İşlendi |
|---|---|---|---|---|---|
| D-01 | RHCOS 10.2 için x86 mimari düzeyi (`x86-64-v2` mi, `x86-64-v3` mü) | `installation-overview.md` 7 | 5.0 sürüm notları / belge; `crc-host` CPU bayrakları | | |
| D-02 | 5.0 `installation-machine-requirements.adoc` içindeki eski ifadeler (RHEL 9.8, RHEL 8.6) | `installation-overview.md` 7 | Belgenin güncel hâli | | |
| D-03 | Assisted Installer SaaS'ın 5.0 desteği | README 7; `installation-overview.md` 7 | Hybrid Cloud Console'da sürüm listesi (hesap bilgisi kaydetmeden) | | |
| D-04 | Hosted Control Planes'in 5.0 platform listesi | README 5.5, 7; `architecture.md` 5 | 5.0 HCP belgesi | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-05 | Assisted Installer'da bootstrap rolünü üstlenen host'un davranışı | `architecture.md` 4; `installation-overview.md` | Assisted belgesi | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-06 | SNO'ya day-2 worker ekleme | `architecture.md` T3 | 5.0 belgesi | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-07 | Agent-based / Assisted'da CSR'ların otomatik onayı (`agent-installer-csr-approver`) | `installation-overview.md` T1 | Agent-based belgesi | | |
| D-08 | Agent-based'de sonradan worker ekleme: `oc adm node-image create` | `installation-overview.md` T1 | `oc adm node-image --help` (5.0.3 `oc`) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-09 | OpenShift Local'da `crc daemon` port yönlendirmesinin ayrıntısı | `architecture.md` D4 | LAB-16-04 Adım 4 (`ss -tlnp`) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-10 | `ClusterVersion` `spec.overrides` listesinin içeriği | README 5.13 | LAB-16-05 Adım 4 | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-11 | OpenShift Local'da `platformStatus.type` = `None` | README 5.13 | LAB-16-05 Adım 5 | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| D-12 | Mac'ten Route adresine erişim (ENV-01 Faz I yöntemi) | README 11 | LAB-16-04 Challenge 3 | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |

### LAB-16-02

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L2-01 | `openshift-install version` çıktı biçimi (commit satırı, `release architecture`) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L2-02 | `oc version --client` çıktısı | | |
| L2-03 | Arşivden çıkan dosya boyutları | | |
| L2-04 | `coreos print-stream-json` JSON yolları (`.stream`, `.architectures.x86_64.artifacts.metal.release`) ve akış adları | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L2-05 | 4.22.24 programının varsayılan RHCOS sürüm dizgisi (9.8 bekleniyor) | | |
| L2-06 | `explain` çıktı biçimi ve platform listesi | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L2-07 | RHEL 10'da önerilen `oc` varyantı (genel / `rhel9`) | | |
| L2-08 | Challenge 2: sahte pull secret ve internetsiz `create manifests`; üretilen dosya sayısı | | |
| L2-09 | Challenge 1 tahminleri: `kube-vip`, `karpenter-operator`, `driver-toolkit-10`, `agentic-skills`, `haproxy-router-haproxy28/32`, `cluster-update-console-plugin` ne işe yarar; `oc-mirror` 5.0.3 payload'unda neden yok | | |

### LAB-16-03

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L3-01 | `crc status` iletisi (instance yokken) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L3-02 | `crc config set memory 8192` ve `crc config set cpus 2` hata metinleri | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L3-03 | `crc start` süresi | | |
| L3-04 | Node adı `crc`, node yaşı, Kubernetes sürümü | | |
| L3-05 | `oc whoami` → `kube:admin` | | |
| L3-06 | Var olan instance'ta `disk-size` değişikliğinin davranışı | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L3-07 | Sürüm geçişi süresi ve `crc setup`'ın bundle indirip indirmediği | | |
| L3-08 | RHEL 10.3 host'ta `crc start`'ın başarısı (ENV-01'in açık sorusu) | | |
| L3-09 | Challenge 2: `memory 20480` ile `RAM Usage` ve açılış | | |

### LAB-16-04

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L4-01 | Bundle dizininin içeriği ve `crc-bundle-info.json` değerleri (`baseDomain`, `internalIP`, `buildInfo`) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-02 | Instance diskinin yolu ve backing file'ı (`qemu-img info -U`) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-03 | `virsh net-list --all` çıktısı (user-mode'da `crc` ağı var mı) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-04 | `/etc/hosts` satırları (adlar ve sıra) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-05 | 6443/443/80/2222 dinleyicisinin süreç adı | | |
| L4-06 | `/readyz`'nin kimlik doğrulamasız `ok` dönmesi | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-07 | `apiServerInternalURI` değeri | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-08 | kubeconfig bağlam adları | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L4-09 | `virsh` paket adı (RHEL 10) | | |
| L4-10 | Challenge 1: `crc.log` açılış satırları (sertifika yenileme, pull secret yerleştirme) | | |
| L4-11 | Challenge 2: iki bundle'da `openshiftInstallerVersion`, `clusterName`, `appsDomain` | | |
| L4-12 | Challenge 3: yeni Route adının `/etc/hosts`'a eklenip eklenmediği ve ekleyen süreç | | |

### LAB-16-05

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L5-01 | Node adı ve lekeler (taint) | | |
| L5-02 | `/etc/kubernetes/manifests` dosya adları | | |
| L5-03 | etcd Pod etiketi (`k8s-app=etcd`) ve `etcdctl` container adı | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L5-04 | Override listesi | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L5-05 | `monitoring` ClusterOperator'ının durumu | | |
| L5-06 | `oc adm upgrade` çıktısı | | |
| L5-07 | `platformStatus.type` ve topoloji değerleri | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L5-08 | Machine API nesnelerinin yokluğu | | |
| L5-09 | Node `os-release` (5.0.0 → RHCOS 10.2? 4.22.14 → RHCOS 9.8?) | | |
| L5-10 | L2'de (CRC VM içinde) `vmx` bayrağı | | |
| L5-11 | `oc debug` geçici namespace adı | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L5-12 | Challenge 2: en son `Available` olan Operator | | |
| L5-13 | Challenge 3: iki sürümde Kubernetes ara sürümü ve ClusterOperator sayısı | | |

### LAB-16-06

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L6-01 | Senaryo 1a hata metinleri | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L6-02 | Senaryo 2, 3, 4'ün gerçek belirtileri (lab ve `challenge-solutions.md` güncellenecek) | | |
| L6-03 | Kart 2: `crc start`'ın `/etc/hosts` satırlarını yeniden yazıp yazmadığı | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L6-04 | Kart 3: soket ve servisi başlatmanın yetip yetmediği | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L6-05 | Kart 4: `crc status` iletisi; `crc daemon` biriminin hangi programı çalıştırdığı (`systemctl --user cat crc-daemon.service`) | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L6-06 | `crc cleanup` sonrası `/etc/hosts` ve kullanıcı birimi kalıntıları | Kaynak koddan doğrulandı (2026-12-08); VM provasında gözlenecek | |
| L6-07 | 4.22 bundle'ı taşıyan daha yeni bir `crc` sürümü var mı (Senaryo 6) | | |

## Örnek çıktıların kanıtla değiştirilmesi

Her lab "Örnek çıktı" blokları taşır. Gerçek çıktı `evidence/` altına (sırsız) kaydedilince ilgili blok "Gerçek çıktı (`evidence/…`, tarih)" olarak güncellenir.

| Lab / adım | Örnek çıktı bloğu | `evidence/` dosyası | Tarih | Güncellendi mi? |
|---|---|---|---|---|
| LAB-16-02 Adım 4 | `openshift-install version` (iki sürüm) | `evidence/LAB-16-02/` | | |
| LAB-16-02 Adım 5 | `release.txt` karşılaştırması | | | |
| LAB-16-02 Adım 6 | `print-stream-json` | | | |
| LAB-16-03 Adım 3 | `crc config set` hataları | `evidence/LAB-16-03/` | | |
| LAB-16-03 Adım 4 | `crc setup --check-only` | | | |
| LAB-16-03 Adım 5 | `time crc start` | | | |
| LAB-16-03 Adım 6 | `clusterversion`, `nodes`, `co` | | | |
| LAB-16-04 Adım 1–2 | `~/.crc` ağacı, `crc-bundle-info.json` | `evidence/LAB-16-04/` | | |
| LAB-16-04 Adım 3 | `virsh` çıktıları | | | |
| LAB-16-04 Adım 4 | `dig` / `getent` / `ss` / `/readyz` | | | |
| LAB-16-05 Adım 1–7 | nodes, manifests, etcd, overrides, infrastructure, os-release, kanıt tablosu | `evidence/LAB-16-05/` | | |
| LAB-16-06 Senaryo 1a–4 | Teşhis notları (sırsız) | `evidence/LAB-16-06/` | | |

## Durum değişikliği

Bir lab baştan sona çalıştırılıp kanıtı `evidence/` altına kaydedildiğinde lab dosyasının "Doğrulama Durumu" bölümünü ben güncellerim (`DOCUMENTED` → `FUNCTIONALLY_VERIFIED`).

| Lab | Tarih | Ortam | Sonuç | Kanıt |
|---|---|---|---|---|
| LAB-16-01 | | — (kâğıt) | | |
| LAB-16-02 | | | | |
| LAB-16-03 | | | | |
| LAB-16-04 | | | | |
| LAB-16-05 | | | | |
| LAB-16-06 | | | | |
