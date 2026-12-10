# M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme

Bu ders notu, M07'de OpenShift'e dağıttığınız `notes-api` uygulamasını "üretime yakın" hale getirir: yapılandırmayı image'ın dışına taşır, veritabanını kalıcı bir diske bağlar, sağlık kontrolleri ve kaynak sınırları ekler, uygulamayı ölçekler, aynı kurulumu Helm ve Kustomize ile tekrarlanabilir kılar ve bir şey bozulduğunda kök nedeni sırayla nasıl bulacağınızı öğretir. Modülün sonunda `notes-app`'in üç bileşeni (ön yüz, API, PostgreSQL) projenizde çalışır ve bitirme projesi CAP-01'in iskeleti hazır olur.

> **Seviye:** Seviye 1 — Başlangıç · **Süre:** ~7 saat (teori 185 dk + lab 240 dk; build ve HPA beklemeleri hariç) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** ENV-00 Developer Sandbox · ENV-01 OpenShift Local (kursun ana varyantı: GCP'deki RHEL 10.3 VM; kendi bilgisayarınızdaki yerel kurulum ikincil yoldur) · **Gerekli yetki:** developer (yalnızca kendi projeniz). ENV-01'de iki isteğe bağlı adım ayrıca işaretlenmiştir: LAB-08-03'teki kota nesnesini `kubeadmin` (cluster-admin) oluşturur; LAB-08-04 için izleme yığını VM'de `crc config` ile açılır.
> **Ön koşul modüller:** M04 (ConfigMap, Secret, probe, istek/limit, PVC kavramları), M06 (`oc`, projeler, Sandbox kotaları), M07 (`notes-api`'nin Git'ten build'i, Route, rollout)

> **Not — Doğrulama durumu:** Bu ders notundaki `oc` komutları ve bayrakları `openshift/oc` reposunun `release-4.22` ve `release-5.0` dallarındaki kaynak koddan; OpenShift belge içerikleri `openshift/openshift-docs` reposunun `enterprise-4.22` dalından; OpenShift Local'ın depolama ve izleme varsayılanları `crc-org/snc` ve `crc-org/docs` kaynaklarından; Developer Sandbox kota şablonu `codeready-toolchain/host-operator` reposundan **2026-12-08** tarihinde doğrulanmıştır. Hiçbir lab henüz gerçek bir cluster'da çalıştırılmadı; bütün çıktılar **örnek çıktıdır**. Ayrıntı bölüm 15'te.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar ve Ortamınız](#3-ön-koşullar-ve-ortamınız)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 ConfigMap · 5.2 Secret · 5.3 PVC ile kalıcı veri · 5.4 Probe'lar · 5.5 İstek, limit, LimitRange ve kota · 5.6 Elle ölçekleme ve HPA · 5.7 Helm · 5.8 Kustomize · 5.9 İlk teşhis yöntemi · 5.10 `CrashLoopBackOff` · 5.11 `ImagePullBackOff`
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma](#8-uygulamalı-çalışma)
9. [Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme](#9-günlük-operasyon-güvenlik-performans-yüksek-erişilebilirlik-yedekleme)
10. [Otomasyon](#10-otomasyon)
11. [Sık Karşılaşılan Sorunlar ve Sorun Giderme](#11-sık-karşılaşılan-sorunlar-ve-sorun-giderme)
12. [Gerçek Hayat Senaryosu](#12-gerçek-hayat-senaryosu)
13. [Mini Proje](#13-mini-proje)
14. [Değerlendirme](#14-değerlendirme)
15. [Kaynaklar](#15-kaynaklar)
16. [Kabul Kriterleri ve Doğrulama Durumu](#16-kabul-kriterleri-ve-doğrulama-durumu)
17. [Resmî Doküman Eşlemesi](#17-resmî-doküman-eşlemesi)

---

## 1. Genel Bakış

M07'nin sonunda elinizde Git'ten build edilmiş, edge TLS'li bir Route ile yayımlanan, rollout ve rollback yapabildiğiniz bir `notes-api` vardı. Ama bu uygulama henüz üretime hazır değildir:

- **Yapılandırması image'ın içinde.** Ortam adı, log düzeyi, not uzunluğu sınırı koddaki varsayılanlardan geliyor. Test ve canlı ortam için ayrı image build etmek zorunda kalırsınız.
- **Verisi geçici.** Notlar Pod'un belleğinde duruyor; Pod yeniden başlayınca hepsi kayboluyor ve her kopyanın notları farklı.
- **Sağlığı denetlenmiyor.** OpenShift, süreç çalıştığı sürece Pod'u "hazır" sayıyor; uygulama yanıt veremese bile trafik gönderiyor.
- **Kaynakları sınırsız (veya rastgele).** Ne kadar CPU ve bellek istediği belli değil; Sandbox'ta değerleri projenin varsayılanları belirliyor.
- **Elle kuruluyor.** Aynı kurulumu başka bir projede tekrarlamak için komutları tek tek yeniden yazmanız gerekiyor.
- **Bozulduğunda ne yapacağınız belirsiz.** `CrashLoopBackOff` veya `ImagePullBackOff` gördüğünüzde nereden başlayacağınızı henüz sistemli olarak öğrenmediniz.

Bu modül bu altı eksiği sırayla kapatır. Her konu önce elle (`oc create`, `oc set …`), sonra bildirimsel olarak (YAML, Helm, Kustomize) işlenir. Son iki labda kasıtlı olarak bozulmuş uygulamaları teşhis edip onarırsınız; bu labların dayandığı iki arıza el kitabı (runbook) `RB-018` (`CrashLoopBackOff`) ve `RB-019` (`ImagePullBackOff`) ilk kez bu modülle birlikte yazılmıştır.

> **Not — Kapsam sınırı:** Burada **geliştirici (kullanıcı) bakışı** vardır. StorageClass, CSI sürücüleri ve snapshot gibi depolama yönetimi M15'te; autoscaling'in derinliği (özel metrikler, VPA, cluster autoscaler) M32'de; Helm ve Kustomize'ın GitOps ile kullanımı M29'da; ileri sorun giderme M36'da; node düzeyinde `oc debug node/…` M10'da işlenir. Gizli bilgi yönetiminin ileri yolları (harici sır depoları, şifreleme) M33'tedir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — ConfigMap ve Secret'ı ortam değişkeni ve volume olarak bir uygulamaya **bağlayabilir**; bir yapılandırma değişikliğinin Pod'a ne zaman yansıdığını **açıklayabilir** ve değişikliği yeniden dağıtımla **uygulayabilir**.
- **H2** — Bir PVC oluşturup bir iş yüküne **bağlayabilir**, Pod yeniden oluşturulduğunda verinin kaldığını **doğrulayabilir** ve kalıcı depolamanın yedek olmadığını **açıklayabilir**.
- **H3** — Liveness, readiness ve startup probe ile istek ve limitleri **yapılandırabilir**; yanlış ayarın belirtilerini (trafik almayan Pod, yeniden başlatma döngüsü, `OOMKilled`, kota hatası) **ayırt edebilir**.
- **H4** — Bir iş yükünü elle **ölçekleyebilir** ve CPU tabanlı bir HorizontalPodAutoscaler **tanımlayabilir**; HPA'nın çalışması için gerekenleri **sayabilir**.
- **H5** — Bir Helm chart'ını **kurabilir**, yükseltip geri alabilir ve Kustomize ile ortam bazlı farkları (overlay) **uygulayabilir**; hangisinin ne zaman seçileceğini **gerekçelendirebilir**.
- **H6** — Event, log ve `oc debug` kullanarak `CrashLoopBackOff` ve `ImagePullBackOff` durumlarının kök nedenini **teşhis edebilir** ve **giderebilir**.
- **H7** — Bir arızada teşhis sırasını (durum → event → log → içeri bakma → `oc debug`) **uygulayabilir**, her adımda hangi bilgiyi aradığını **açıklayabilir** ve "önce oku, sonra değiştir" ilkesine uyabilir.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Quiz | Mini proje |
|---|---|---|---|---|
| H1 | 5.1, 5.2 | LAB-08-01 | Bağlama yolu seçimi; değişiklik ne zaman yansır | Yapılandırmanın dışsallığı |
| H2 | 5.3, 9 | LAB-08-02 | Pending PVC nedeni; RWO + rolling senaryosu | Kalıcılık kanıtı |
| H3 | 5.4, 5.5 | LAB-08-03 | Belirtiden probe türünü bulma; `OOMKilled`; kota hatası | Her bileşende probe ve istek/limit |
| H4 | 5.6 | LAB-08-04 | HPA'nın çalışması için ne gerekir | — |
| H5 | 5.7, 5.8, 10 | LAB-08-05 | Helm/Kustomize kavram eşleştirme; hangisi ne zaman | `dev` ve `test` overlay'leri |
| H6 | 5.10, 5.11, 6 | LAB-08-06, LAB-08-07 | Verilen `describe`/event çıktısından kök neden (×3) | Teşhis notu |
| H7 | 5.9, 6 | LAB-08-06, LAB-08-07 | Teşhis komutlarını sıralama | Teşhis notu |

## 3. Ön Koşullar ve Ortamınız

- **Bilgi:** M03'teki container dosya sisteminin geçiciliği ve rastgele UID; M04'teki ConfigMap/Secret (5.12), probe (5.13), istek ve limit (5.14), PV/PVC/StorageClass (5.16) kavramları; M06'daki `oc get/describe/logs/rsh`, kota ve `LimitRange` okuma; M07'deki `oc new-app` ile S2I build, Route, `oc rollout` ve RollingUpdate/Recreate stratejileri.
- **Hesap:** Etkin bir Developer Sandbox (ENV-00) ve/veya ENV-01 kılavuzuna göre kurulmuş OpenShift Local ([`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md), Faz F–H).
- **Araç:** `oc`, `curl`, `git`. LAB-08-05 için **Helm CLI** (labda kurulur; dersten önce ödev olarak kurmanız önerilir). Kustomize ayrıca kurulmaz, `oc` içinde gelir (`oc kustomize`, `oc apply -k`).
- **Kurs reposu:** `notes-app`'in YAML dosyaları, Helm chart'ı ve Kustomize dizini kurs reposundadır. Lablar reponun `~/openshift` dizinine klonlandığını varsayar (ENV-01 VM'inde kılavuzun Faz C'sinde zaten klonladınız):

```bash
git clone https://github.com/hakanbayraktar/openshift.git ~/openshift
```

Repo zaten varsa güncelleyin: `git -C ~/openshift pull`.

> **Uyarı — Maliyet:** Developer Sandbox ve OpenShift Local ücretsizdir. Kursun GCP VM'i **ücretlidir**. ENV-01 kullanıyorsanız her oturumun sonunda `crc stop` ve VM durdurma (ENV-01 kılavuzu, Faz H.2) zorunludur. Bu ders notu fiyat vermez.

### 3.1 Ortamınız: ENV-00 mı, ENV-01 mi?

| | ENV-00 — Developer Sandbox | ENV-01 — OpenShift Local (GCP VM) |
|---|---|---|
| Lab projesi | Size verilen tek proje: `<KULLANICI>-dev` | `lab08-notes` (LAB-08-01'de açılır) |
| Varsayılan StorageClass ve bağlama modu | Doğrulanmalı (`oc get storageclass`) | `crc-csi-hostpath-provisioner`; `WaitForFirstConsumer`; `reclaimPolicy: Retain` |
| PVC kotası | En fazla 10 PVC, toplam 80 GiB istek (Sandbox şablonundan doğrulandı; canlı projede `oc describe quota storage` ile görün) | Kota yok; VM diskiyle sınırlı |
| `LimitRange` varsayılanı | Container başına istek 10m CPU / 64Mi, limit 1000m CPU / 1000Mi (Sandbox şablonundan doğrulandı; canlı projede `oc describe limitrange` ile görün) | Yok; `resources` yazmazsanız Pod'un isteği ve limiti olmaz |
| `ResourceQuota` | Var: `compute-deploy` (istek toplamı 3 CPU, 30 GiB), `compute-build`, `storage` (şablona göre) | Yok; LAB-08-03'te isteğe bağlı olarak `kubeadmin` ekler |
| Metrikler (`oc adm top`, HPA) | Bulunması beklenir (doğrulanmalı) | İzleme varsayılan olarak kapalıdır; LAB-08-04 için açılması gerekir (sonradan kapatılamaz) |
| Helm | Kendi bilgisayarınızdan, kendi projenize release kurarsınız | VM'de Helm CLI ile |
| Route erişimi | İnternetten herkese açık | VM'in içinden `curl` (gerekirse `--resolve`) veya SOCKS tünelli Mac tarayıcısından |

**Bu modüldeki labların ortam farkları (özet):**

| Lab | ENV-00 | ENV-01 |
|---|---|---|
| LAB-08-01 ConfigMap ve Secret | Tam | Tam |
| LAB-08-02 PVC ile veritabanı | Tam (StorageClass adı ve bağlama modu doğrulanmalı) | Tam |
| LAB-08-03 Probe, istek, limit | Tam; kota hatası gerçek kotayla | Tam; kota adımı için `kubeadmin` gerekir (isteğe bağlı) |
| LAB-08-04 Ölçekleme ve HPA | HPA izni ve metrikler doğrulanmalı | İzleme açık olmalı (ön koşul) |
| LAB-08-05 Helm ve Kustomize | Tam | Tam |
| LAB-08-06 İlk teşhis | Tam | Tam |
| LAB-08-07 Challenge | Tam | Tam |

> **Not — ENV-01'de Route'a erişim:** M07'deki düzen aynen geçerlidir: `curl` komutlarını VM'in içinde çalıştırırsınız ve Route adını `CURL_OPTS` dizisindeki `--resolve` ile `127.0.0.1`'e gönderirsiniz (M07 LAB-07-02, Adım 2). Kendinden imzalı router sertifikası için `-k` gerekir.

### 3.2 Sürümler

| Bileşen | Sürüm (`versions.yaml`, 2026-12-07; kaynak kod 2026-12-08) | Not |
|---|---|---|
| OpenShift 4.22 (hedef) | 4.22.24; Kubernetes 1.35 | ENV-01: OpenShift Local 2.64.0 → OpenShift 4.22.14 |
| OpenShift 5.0 | 5.0.3; Kubernetes 1.36 | ENV-01: OpenShift Local 2.65.0 → OpenShift 5.0.0 |
| `oc` 4.22 içindeki `kubectl` / Kustomize | `k8s.io/kubectl` v0.35.9 / Kustomize v5.7.1 | `oc` 5.0: v0.36.5 / v5.8.1 |
| Helm CLI | Red Hat aynasında 3.x (en yenisi 3.22.1-95; ama aynadaki `latest` bağlantısı 2026-12-08 itibarıyla daha eski 3.20.2.4-81'i gösterir) ve 4.x (en yenisi 4.3.0). Bu modül **3.22.1-95**'e sabitlenmiştir | OpenShift 4.22 belgeleri: Helm v3 veya v4 kullanılabilir; 5.0'da v3 hâlâ çalışır ama sonraki sürüme geçmeden v4'e geçilmelidir. Upstream sürüm uyumu tablosuna göre Helm 3.22.x Kubernetes 1.34–1.37'yi (4.22 ve 5.0), 3.20.x ise yalnızca 1.32–1.35'i kapsar. Red Hat Knowledgebase'deki uyumluluk matrisi **doğrulanamadı** (erişim yok) |
| PostgreSQL image'ı | `registry.redhat.io/rhel9/postgresql-16:9.9` | Kümenin pull secret'ıyla çekilir (`notes-app` README bölüm 1) |
| Test istemcisi | `registry.k8s.io/e2e-test-images/agnhost:2.68.0` | M04 ve M07'den; içinde `sh` ve `curl` var |

### 3.3 Örnek uygulama ve başlangıç durumu

Bu modül kurs reposundaki [`applications/notes-app`](../../applications/notes-app/README.md) uygulamasıyla ilerler:

| Bileşen | Bu modülde ne olur |
|---|---|
| `notes-api` | M07'den gelir. LAB-08-01'de ConfigMap ve Secret, LAB-08-02'de veritabanı bağlantısı, LAB-08-03'te probe ve kaynak tanımı, LAB-08-04'te HPA eklenir |
| `notes-db` | LAB-08-02'de eklenir: PostgreSQL, PVC, `Recreate` stratejisi |
| `notes-frontend` | LAB-08-05'te Helm ve Kustomize ile gelir |

API'nin bu modülde kullanılan özellikleri: `/healthz` (canlılık; veritabanına bakmaz), `/readyz` (hazır olma; veritabanı yapılandırılmışsa `SELECT 1` dener), `/api/version` (sürüm, `APP_ENV`, Pod adı, depolama türü: `memory` veya `postgresql`), `/api/notes`. Ortam değişkenlerinin tam listesi `notes-app` README bölüm 4'tedir. Hata anahtarları: `FAULT_MODE=readiness|errors|crash` ve `STARTUP_DELAY_SECONDS`.

**Varsayılan başlangıç durumu (M07 sonu):** Projenizde `oc new-app` ile S2I'dan build edilmiş, `app=notes-api` etiketli bir `notes-api` (Deployment, Service, BuildConfig, ImageStream) ve `notes-api` adlı edge TLS'li bir Route vardır; ConfigMap, Secret ve kaynak tanımı yoktur (M07 LAB-07-05'ten bir readiness probe'u kalmış olabilir; LAB-08-03 onu değiştirir); API notları bellekte tutar. M07 lablarının Temizlik bölümlerini uyguladıysanız bu nesneler silinmiştir; LAB-08-01'deki hızlı kurulum onları birkaç komutla yeniden oluşturur. M07'yi yapmadıysanız veya projenizde M07'den kalan kanarya nesneleri (ikinci sürüm Deployment'ı, ağırlıklı Route) varsa LAB-08-01'in "Başlangıç durumu" bölümü sizi bu duruma birkaç komutla getirir.

## 4. Terimler

Bu tablodaki yeni terimler `docs/glossary.md` sözlüğüne de eklenmiştir. M04'te tanıştığınız terimler (probe türleri, `OOMKilled`, `CrashLoopBackOff`, PVC, `StorageClass`, erişim modu, `reclaimPolicy`) burada tekrarlanmaz.

| Terim | Açıklama |
|---|---|
| `ConfigMap` | Gizli olmayan yapılandırmayı anahtar–değer çiftleri olarak tutan nesne. Pod'a ortam değişkeni veya dosya (volume) olarak verilir. |
| `Secret` | Parola, token, sertifika gibi hassas veriyi tutan nesne. Değerleri base64 ile **kodlanır, şifrelenmez**. |
| `envFrom` | Bir ConfigMap'in veya Secret'ın **bütün** anahtarlarını Pod başlarken ortam değişkeni olarak yükleyen alan. |
| `valueFrom` (`configMapKeyRef`, `secretKeyRef`) | Tek bir ortam değişkeninin değerini bir ConfigMap veya Secret anahtarından alan alan; değişken adı anahtar adından farklı olabilir. |
| değişmez ConfigMap (immutable ConfigMap) | `immutable: true` ile işaretlenmiş, verisi değiştirilemeyen ConfigMap. Değiştirmek için silinip yeniden oluşturulur. |
| image çekme secret'ı (image pull secret) | Kimlik isteyen bir registry'den image çekmek için kullanılan `kubernetes.io/dockerconfigjson` türünde Secret. Bir servis hesabına (ServiceAccount) bağlanır. |
| servis hesabı (`ServiceAccount`) | Pod'ların API'ye ve registry'lere karşı kullandığı kimlik. Her projede `default` adlı bir servis hesabı vardır. |
| bağlama modu (`volumeBindingMode`) | StorageClass'ın PV'yi ne zaman bağlayacağı: `Immediate` (PVC oluşur oluşmaz) veya `WaitForFirstConsumer` (PVC'yi kullanan ilk Pod zamanlanınca). |
| `ReadWriteOncePod` | Volume'ün tek bir **Pod** tarafından okunup yazılabildiği erişim modu. `ReadWriteOnce` ise tek bir **node** sınırıdır. |
| `StatefulSet` | Her kopyaya kalıcı ad ve kendi PVC'sini veren iş yükü nesnesi; kümelenen veritabanları için kullanılır. |
| `HorizontalPodAutoscaler` (HPA) | Bir Deployment'ın kopya sayısını ölçülen kaynak kullanımına (CPU, bellek) göre otomatik artırıp azaltan nesne. |
| metrik API'si (`metrics.k8s.io`) | Pod ve node'ların anlık CPU ve bellek kullanımını sunan API. HPA ve `oc adm top` buradan okur; OpenShift'te izleme yığınının parçasıdır. |
| Helm, chart, release, values | Helm: Kubernetes uygulamaları için paket yöneticisi. Chart: şablonlu manifest paketi. Release: bir chart'ın bir projeye kurulmuş, revizyon numaralı örneği. Values: şablona verilen ayarlar. |
| Kustomize, base, overlay, patch | Kustomize: şablonsuz yamalama aracı (`oc` içinde gelir). Base: ortak manifest'ler. Overlay: bir ortama özgü farklar. Patch: base'deki bir nesnenin yalnızca belirli alanlarını değiştiren parça. |
| `ErrImagePull` | Kubelet'in image'ı çekmeyi denediği ve başaramadığı ilk durum; tekrarlayınca `ImagePullBackOff`'a döner. |
| geri çekilme süresi (back-off) | Kubelet'in başarısız bir işlemi (container başlatma, image çekme) her denemede artan aralıklarla yeniden denemesi. |
| `oc debug` | Bir Pod'un veya iş yükünün kopyasını, komutu kabukla değiştirilmiş ve probe'ları kaldırılmış olarak başlatan teşhis komutu. |
| `oc adm must-gather` | Cluster genelinde teşhis verisi toplayan yönetici komutu (cluster-admin gerekir; ayrıntı Seviye 2). |
| arıza el kitabı (runbook) | Belirli bir olay için belirti, teşhis komutları, çözüm ve geri alma adımlarını sıralayan belge (`RB-NNN`). |

## 5. Konu Anlatımı

### 5.1 ConfigMap kullanımı

**Ne:** `ConfigMap`, gizli olmayan yapılandırmayı (ortam adı, log düzeyi, bir dosyanın içeriği) image'tan ayrı tutan nesnedir. Aynı image, farklı ConfigMap'lerle `dev`, `test` ve canlı ortamda çalışır.

**Neden:** Yapılandırmayı image'a gömmek, her ortam için ayrı build demektir. "On iki faktörlü uygulama" (twelve-factor app) yaklaşımının üçüncü ilkesi bunu söyler: yapılandırma ortamda tutulur. M04'te kavramı `kind` üzerinde gördünüz; burada OpenShift'in kolaylaştırıcı komutlarıyla gerçek bir uygulamaya bağlıyorsunuz.

#### 5.1.1 Oluşturma yolları

```bash
oc create configmap notes-api --from-literal=APP_ENV=dev --from-literal=LOG_LEVEL=INFO --from-literal=MAX_NOTE_LENGTH=200
oc create configmap notes-api-files --from-file=motd.txt
oc get configmap notes-api -o yaml
```

**Açıklama:**

- `--from-literal=ANAHTAR=DEĞER`: Komut satırından anahtar–değer verir. Birden çok kez yazılabilir.
- `--from-file=motd.txt`: Dosyanın adı anahtar, içeriği değer olur. `--from-file=anahtar=dosya` ile anahtar adını kendiniz verirsiniz; bir dizin verirseniz her dosya bir anahtar olur.
- `oc get … -o yaml`: Değerler `data` altında düz metin olarak görünür. ConfigMap gizli değildir; projede `view` rolü olan herkes okuyabilir.

YAML ile aynı nesne:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: notes-api
data:
  APP_ENV: dev
  LOG_LEVEL: INFO
  MAX_NOTE_LENGTH: "200"
```

> **Uyarı:** YAML'da sayı gibi görünen değerleri (`"200"`, `"5432"`) tırnak içine alın. ConfigMap değerleri metin (string) olmak zorundadır; tırnaksız `200` yazarsanız API sunucusu nesneyi reddeder.

Var olan bir ConfigMap'i değiştirmenin iki kolay yolu:

```bash
oc set data configmap/notes-api APP_ENV=test
oc create configmap notes-api-files --from-file=motd.txt --dry-run=client -o yaml | oc apply -f -
```

**Açıklama:** `oc set data` OpenShift'e özgüdür; tek anahtarı ekler, değiştirir (`ANAHTAR=DEĞER`) veya siler (`ANAHTAR-`). İkinci satır yaygın bir kalıptır: `oc create … --dry-run=client -o yaml` nesneyi kümeye göndermeden YAML olarak üretir, `oc apply -f -` bu YAML'ı uygular. Böylece "zaten var" hatası almadan bir dosyadan ConfigMap'i güncellersiniz.

#### 5.1.2 Pod'a bağlama: ortam değişkeni ve volume

| Yol | Nasıl | Ne zaman |
|---|---|---|
| Tek değişken (`valueFrom.configMapKeyRef`) | Değişkenin adı ve hangi anahtardan geleceği tek tek yazılır | Anahtar adı ile değişken adı farklıysa, yalnızca birkaç anahtar gerekiyorsa |
| Bütün anahtarlar (`envFrom.configMapRef`) | ConfigMap'in her anahtarı aynı adla değişken olur | Uygulama ayarlarını ortam değişkeninden okuyorsa (`notes-api` böyle) |
| Volume | Her anahtar, bağlama dizininde bir dosya olur | Uygulama bir yapılandırma **dosyası** okuyorsa (nginx.conf, application.properties) |

OpenShift'te bunu YAML yazmadan yapan iki komut vardır:

```bash
oc set env deployment/notes-api --from=configmap/notes-api
oc set volume deployment/notes-api --add --name=motd --type=configmap --configmap-name=notes-api-files --mount-path=/etc/notes-api
```

**Açıklama:**

- `oc set env --from=configmap/AD`: ConfigMap'in **o anki** anahtarlarının her biri için Deployment'a ayrı bir `valueFrom.configMapKeyRef` girdisi ekler. Değişken adı anahtardan türetilir: büyük harfe çevrilir, harf/rakam/alt çizgi dışındaki karakterler (`-`, `.`) `_` olur (`database-user` → `DATABASE_USER`). `--prefix=ÖNEK_` her adın başına önek koyar. **Dikkat:** Bu, `envFrom` değildir. ConfigMap'e sonradan eklenen bir anahtar, komutu yeniden çalıştırmadıkça Pod'a gelmez.
- `oc set volume --add`: Pod şablonuna bir volume ve container'a bir bağlama noktası ekler. `--type` değerleri: `emptyDir` (varsayılan), `configmap`, `secret`, `persistentVolumeClaim` (kısaca `pvc`), `hostPath`. `--name` volume'ün adıdır; sonradan `--remove --name=…` ile kaldırırken veya `--overwrite` ile değiştirirken bu adı kullanırsınız. `--mount-path` (`-m`) container içindeki dizindir.
- İki komut da Pod şablonunu değiştirdiği için yeni bir **rollout** başlatır (M07 bölüm 5.9).
- `oc set env deployment/notes-api --list` değişkenleri ve kaynaklarını gösterir (yalnızca `env` listesini; `envFrom` ile toplu gelenleri göstermez, onlar için `oc describe pod` → `Environment Variables from:`); `ANAHTAR-` biçimi bir değişkeni siler (`oc set env deployment/notes-api FAULT_MODE-`).

Console karşılığı: Deployment sayfasında **Environment** sekmesi → **Add from ConfigMap or Secret**; volume için Deployment → **Actions → Add storage** (menü adları doğrulanmalı).

#### 5.1.3 Değişiklik Pod'a ne zaman yansır?

Bu, ConfigMap ile ilgili en sık yanlış anlaşılan konudur:

| Bağlama yolu | ConfigMap değişince çalışan Pod | Ne yapmalısınız |
|---|---|---|
| Ortam değişkeni (`env`, `envFrom`) | **Çalışan süreçte değişmez.** Kubelet değişkenleri her container başlatılışında yeniden üretir; container yeniden başlarsa (liveness, `OOMKilled`, çökme — aynı Pod içinde bile) yeni değeri okur. Bu yüzden bazı kopyalar yeni, bazıları eski değerle çalışabilir. | Bütün kopyalarda tutarlı sonuç için `oc rollout restart deployment/AD` ile yeni Pod'lar başlatın |
| Volume | Dosya **bir süre sonra** kendiliğinden güncellenir. Gecikme, kubelet'in eşitleme aralığı ile önbellek süresinin toplamı kadar olabilir (genellikle bir dakika civarı). | Uygulama dosyayı yeniden okumuyorsa yine yeniden başlatma gerekir |
| Volume, `subPath` ile tek dosya | **Hiç güncellenmez** | Yeniden başlatma |

```bash
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api
```

**Açıklama:** `oc rollout restart` Pod şablonuna o anın zaman damgasını taşıyan bir annotation ekler; şablon değiştiği için Deployment yeni bir ReplicaSet açar ve Pod'ları stratejisine göre (RollingUpdate) yeniler. Image değişmez; yalnızca Pod'lar yeniden yaratılır ve ortam değişkenlerini yeniden okur.

> **İpucu:** Helm chart'ları bu sorunu çoğu zaman Pod şablonuna ConfigMap içeriğinin özetini (checksum) koyarak çözer: ConfigMap değişince özet değişir, şablon değişir, rollout kendiliğinden başlar. `notes-app` chart'ındaki `checksum/config` annotation'ı bunun örneğidir (bölüm 5.7). Kustomize'ın ConfigMap üreteci aynı işi ada özet eki koyarak yapar (bölüm 5.8).

#### 5.1.4 Değişmez ConfigMap

`immutable: true` alanı olan bir ConfigMap'in verisi değiştirilemez; değişiklik denemesi reddedilir ve bu işaret geri alınamaz. Kazancı: kubelet bu ConfigMap'i izlemeyi bırakır (çok sayıda ConfigMap olan büyük cluster'larda API sunucusunun yükü azalır) ve yanlışlıkla yapılan bir değişiklik canlı uygulamayı bozamaz. Değiştirmek için yeni adla yeni bir ConfigMap oluşturup Deployment'ı ona yönlendirirsiniz. Bu modülde kullanılmaz; kavramı bilmeniz yeterlidir.

### 5.2 Secret kullanımı

**Ne:** `Secret`, ConfigMap'in hassas veri için olan kardeşidir. Bağlama yolları aynıdır (`secretKeyRef`, `envFrom.secretRef`, volume). Farklar: rol tabanlı erişimde ayrı tutulur (`view` rolü Secret okuyamaz), Console'da değerler gizli gösterilir, volume olarak bağlandığında node'da diske değil bellekte (tmpfs) tutulur.

#### 5.2.1 Türler

| Tür (`type`) | `oc` komutu | Kullanım |
|---|---|---|
| `Opaque` | `oc create secret generic AD --from-literal=… --from-file=…` | Uygulama parolaları, API anahtarları (`notes-db` böyle) |
| `kubernetes.io/tls` | `oc create secret tls AD --cert=sertifika.crt --key=anahtar.key` | TLS sertifikası ve özel anahtarı |
| `kubernetes.io/dockerconfigjson` | `oc create secret docker-registry AD --docker-server=… --docker-username=… --docker-password=…` | Kimlik isteyen registry'den image çekmek (5.2.4) |
| `kubernetes.io/basic-auth`, `kubernetes.io/ssh-auth` | `oc create secret generic … --type=…` | Git kaynağına erişim gibi build kimlikleri (M28) |

```bash
oc create secret generic notes-db \
  --from-literal=database-user=notes \
  --from-literal=database-password="$(openssl rand -base64 18)" \
  --from-literal=database-name=notes
```

**Açıklama:** Bu, `notes-app`'in beklediği Secret'tır. Üç anahtar adı (`database-user`, `database-password`, `database-name`) OpenShift'in `postgresql-persistent` şablonuyla aynıdır; aynı Secret hem API'yi hem veritabanını besler. `openssl rand -base64 18` 18 rastgele baytı base64 olarak yazar (24 karakterlik güçlü bir parola). Parola hiçbir dosyaya, ekrana veya kabuk geçmişinde düz metin olarak geçmez: `$(…)` komutun çıktısını yerinde kullanır.

YAML ile yazmanız gerekirse `data` (base64) yerine `stringData` (düz metin) alanını kullanın; API sunucusu kaydederken base64'e kendisi çevirir:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: notes-db
type: Opaque
stringData:
  database-user: notes
  database-password: <güçlü-rastgele-parola>
  database-name: notes
```

Bu dosyanın yer tutuculu örneği reponun [`deploy/examples/notes-db-secret.example.yaml`](../../applications/notes-app/deploy/examples/notes-db-secret.example.yaml) dosyasıdır. Gerçek değerli kopyayı **repo dışında** tutun.

#### 5.2.2 Base64 şifreleme değildir

M04'te gördünüz, burada OpenShift'te bir kez daha kanıtlayın:

```bash
oc get secret notes-db -o jsonpath='{.data.database-user}' | base64 -d; echo
oc extract secret/notes-db --keys=database-user --to=-
```

**Açıklama:** İlk satır base64 değeri okuyup çözer; ikinci satır OpenShift'e özgü `oc extract` ile aynı işi yapar (`--to=-` ekrana yazar). Secret'ı okuma yetkisi olan herkes değeri görür. Secret'ın korunması, **erişim denetimine** (RBAC) ve cluster yöneticisinin etcd şifrelemesine bağlıdır; base64 yalnızca ikili veriyi metin olarak taşımanın bir yoludur. Bu modülde yalnızca kullanıcı adını çözersiniz; parolayı ekrana yazdırmayın.

> **Uyarı:** Secret değerini elle base64'lerken `echo` kullanmayın: `echo parola | base64` satır sonu karakterini (`\n`) de kodlar ve uygulama "yanlış parola" der. Gerekiyorsa `printf '%s' 'değer' | base64` kullanın. En iyisi hiç elle base64'lememek: `--from-literal` veya `stringData`.

#### 5.2.3 Bağlama ve izinler

Secret'ı volume olarak bağlarken dosya izinlerini `--default-mode` ile daraltabilirsiniz:

```bash
oc set volume deployment/notes-api --add --name=db-secret --type=secret --secret-name=notes-db --mount-path=/etc/notes-db --default-mode=0400
```

**Açıklama:** Her anahtar `/etc/notes-db/` altında bir dosya olur (`database-user`, `database-password`, `database-name`). `--default-mode` dosyaların izin bitlerini belirler; verilmezse `oc set volume` `0644` yazar. OpenShift Pod'ları rastgele bir UID ve projenin aralığından bir `fsGroup` ile çalıştırdığı için kubelet dosyaların grubunu `fsGroup` yapar ve gruba okuma izni ekler; bu yüzden `0400` istediğinizde dosyaları `-r--r-----` olarak görmeniz beklenir (kaynak kodla uyumlu; canlı kümede doğrulanmadı). Böylece rastgele UID'li süreç dosyayı grup üyeliğiyle okuyabilir, başka kullanıcılar okuyamaz.

Ortam değişkeni mi, dosya mı? Dosya genellikle daha güvenlidir: ortam değişkenleri hata ayıklama çıktılarına, çökme raporlarına ve alt süreçlere kolayca sızar; dosya güncellenebilir (volume yayılımı, 5.1.3). Ancak birçok hazır image (PostgreSQL dahil) kimliği ortam değişkeninden bekler; `notes-app` de bu yüzden değişken kullanır.

`oc set env --from=secret/notes-db` anahtar adlarını `DATABASE_USER` gibi değişkenlere çevirir; PostgreSQL image'ı ise `POSTGRESQL_USER` bekler. Ad farklıysa YAML'da `valueFrom.secretKeyRef` yazarsınız:

```yaml
env:
  - name: POSTGRESQL_USER
    valueFrom:
      secretKeyRef:
        name: notes-db
        key: database-user
```

LAB-08-02 bu bağlamayı bir yama (patch) dosyasıyla yapar.

#### 5.2.4 Image çekme secret'ı ve servis hesabı

Kimlik isteyen bir registry'den (ör. quay.io'daki özel bir depo, şirketinizin registry'si) image çekmek için Pod'un o registry'nin kimliğine ihtiyacı vardır. Adımlar:

```bash
oc create secret docker-registry my-registry \
  --docker-server=quay.io \
  --docker-username=<kullanıcı> \
  --docker-password=<token>
oc secrets link default my-registry --for=pull
oc get serviceaccount default -o yaml
```

**Açıklama:**

- `oc create secret docker-registry`: `kubernetes.io/dockerconfigjson` türünde bir Secret oluşturur. Parola yerine registry'nin verdiği **robot hesap token'ını** kullanın. Gerçek bir token'ı kabuk geçmişine yazmamak için M06'daki `read -rs` yöntemini kullanın.
- `oc secrets link default my-registry --for=pull`: Secret'ı projedeki `default` servis hesabının `imagePullSecrets` listesine ekler. Pod'lar varsayılan olarak bu hesapla çalıştığı için kubelet image'ı çekerken bu kimliği kullanır. (`--for=mount` build'lerde kaynak kimliği içindir.)
- Alternatif: Deployment'ın Pod şablonuna doğrudan `imagePullSecrets` yazmak (`spec.template.spec.imagePullSecrets`).

Kimlik eksikse belirti `ImagePullBackOff`'tur ve event'te `unauthorized` veya `authentication required` gibi bir ifade görürsünüz (bölüm 5.11, `RB-019`). OpenShift, Red Hat registry'leri (`registry.redhat.io`) için cluster genelindeki **global pull secret**'ı kullanır; `notes-db` image'ı bu yüzden sizin bir şey yapmanıza gerek kalmadan çekilir.

> **Not:** Secret'ları Git'e koymayın. Yapılandırmayı (ConfigMap, Deployment, Helm values) Git'te tutmak doğru bir alışkanlıktır; Secret ise ayrı yönetilir. `notes-app`'in Helm chart'ı ve Kustomize dizini bu yüzden Secret içermez. Sırları Git'te güvenle tutmanın yolları (Sealed Secrets, External Secrets Operator, Vault) M33'te işlenir.

### 5.3 PVC ile kalıcı veri (kullanıcı bakışı)

**Neden:** M03'te gördünüz: container'ın yazılabilir katmanı geçicidir. Pod silindiğinde, yeniden zamanlandığında veya yeni bir rollout'ta yeni bir container doğar ve eski dosyalar gider. `notes-api` şu an notları bellekte tuttuğu için durum daha da kötüdür: süreç yeniden başlayınca notlar kaybolur ve iki kopyanın notları birbirinden farklıdır. Veriyi kalıcı tutmanın OpenShift'teki yolu bir **kalıcı birim talebi (PersistentVolumeClaim, PVC)** açıp Pod'a bağlamaktır.

**Nasıl çalışır (geliştirici gözüyle):** Siz yalnızca "1 GiB, tek node'dan yazılabilir disk istiyorum" dersiniz. Varsayılan `StorageClass`'ın sağlayıcısı (provisioner) bu talebi karşılayan bir `PersistentVolume` (PV) üretir ve PVC'ye bağlar (`Bound`). Diskin nerede, hangi teknolojiyle tutulduğunu yönetici seçer (M15).

#### 5.3.1 PVC isteme

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: notes-db
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
```

**Açıklama:** Bu, reponun [`deploy/manifests/notes-db-pvc.yaml`](../../applications/notes-app/deploy/manifests/notes-db-pvc.yaml) dosyasının özüdür. `storageClassName` yazılmadığı için cluster'ın varsayılan StorageClass'ı kullanılır; geliştirici olarak çoğu zaman doğru seçim budur. `ReadWriteOnce` (RWO) volume'ün aynı anda tek bir node'a bağlanabileceğini söyler; veritabanları için yeterlidir. `storage: 1Gi` istenen boyuttur; sağlayıcı daha büyüğünü verebilir.

Aynı işi `oc set volume` PVC'yi kendisi oluşturarak da yapar:

```bash
oc set volume deployment/notes-db --add --name=data --type=pvc --claim-name=notes-db --claim-size=1Gi --claim-mode=rwo --mount-path=/var/lib/pgsql/data
```

**Açıklama:** `--claim-size` verilirse komut önce bu adla ve boyutta bir PVC oluşturur, sonra Deployment'a bağlar. `--claim-mode` erişim modudur (`rwo`, `rwm`, `rom`); `--claim-class` verilmezse PVC'ye StorageClass yazılmaz ve varsayılan kullanılır. PVC zaten varsa yalnızca `--claim-name` yeterlidir. Bu modülün labında PVC'yi YAML dosyasından oluşturacaksınız; `oc set volume` yolu LAB-08-02'nin challenge'ındadır.

```bash
oc get pvc
oc describe pvc notes-db
oc get storageclass
```

**Açıklama:** `oc get pvc` sütunları: `STATUS` (`Pending`/`Bound`), `VOLUME` (bağlandığı PV'nin adı), `CAPACITY` (PV'nin boyutu; OpenShift Local'ın hostpath sağlayıcısı boyut sınırı uygulamadığı için burada istenen `1Gi` değil, diskin toplam boyutu görünür, ör. `79Gi`; VM provası, 2026-12-10), `ACCESS MODES`, `STORAGECLASS`. `oc get storageclass` cluster genelindeki sınıfları listeler; varsayılanın yanında `(default)` yazar ve `VOLUMEBINDINGMODE` ile `RECLAIMPOLICY` sütunları önemlidir. Normal kullanıcı StorageClass'ları okuyabilir ama değiştiremez (Sandbox'ta okuma izni doğrulanmalı).

#### 5.3.2 PVC neden `Pending` kalır?

| Neden | `oc describe pvc` event'inde | Ne yapılır |
|---|---|---|
| `WaitForFirstConsumer` bağlama modu | `waiting for first consumer to be created before binding` | **Normaldir.** PVC'yi kullanan Pod zamanlanınca bağlanır. OpenShift Local'ın varsayılan sınıfı böyledir |
| Varsayılan StorageClass yok | `no persistent volumes available for this claim and no storage class is set` | `storageClassName` ile bir sınıf seçin veya yöneticiye bildirin |
| Kota doldu | PVC oluşturulurken `exceeded quota: storage` | Kullanmadığınız PVC'leri silin (Sandbox: en fazla 10 PVC) |
| İstenen erişim modu desteklenmiyor | Sağlayıcı hatası (ör. RWX desteklenmez) | Destekleneni seçin; ayrıntı M15 |
| Sağlayıcı arızası | `ProvisioningFailed` | Yöneticiye eskale edin (`RB-020`, `RB-021`; planlandı) |

> **Not:** PVC'si `Pending` olan bir Pod da `Pending` kalır. Pod'un event'inde `pod has unbound immediate PersistentVolumeClaims` veya `persistentvolumeclaim "…" not found` görürsünüz. Önce PVC'ye, sonra Pod'a bakın.

#### 5.3.3 RWO volume, birden çok kopya ve rollout stratejisi

Bir veritabanı Deployment'ında iki tuzak vardır:

1. **RollingUpdate ile çakışma.** RollingUpdate önce yeni Pod'u açar, o hazır olunca eskisini kapatır (M07 bölüm 5.10). Yeni Pod başka bir node'a düşerse RWO volume eski Pod'un node'unda bağlı olduğu için yeni Pod `ContainerCreating`'de takılır (`Multi-Attach error`); eski Pod da yeni Pod hazır olmadan kapanmaz. Rollout kilitlenir. Çözüm: `strategy.type: Recreate` — önce eski Pod kapanır, volume serbest kalır, sonra yeni Pod açılır. Bedeli kısa bir kesintidir. `notes-db` Deployment'ı bu yüzden `Recreate` kullanır.
2. **Aynı node'da iki kopya.** RWO bir **node** sınırıdır, Pod sınırı değildir. Tek node'lu OpenShift Local'da iki PostgreSQL Pod'u aynı volume'ü bağlayıp aynı veri dizinine yazabilir ve veritabanını bozar. Tek yazar şartını Kubernetes'e zorlatmak isterseniz `ReadWriteOncePod` erişim modunu kullanırsınız (sürücü desteğine bağlı; M15). Bir veritabanı Deployment'ını **asla** birden fazla kopyaya ölçeklemeyin.

Kümelenen veritabanları için doğru nesne `StatefulSet`'tir: her kopyaya sabit bir ad (`db-0`, `db-1`) ve `volumeClaimTemplates` ile kendi PVC'sini verir, kopyaları sırayla açıp kapatır. Ancak StatefulSet tek başına bir veritabanını "kümelenmiş" yapmaz; çoğaltmayı (replication) veritabanının kendisi veya bir Operator yönetir. Seviye 1'de tek kopyalı `Deployment` + `Recreate` + PVC yeterlidir.

#### 5.3.4 PVC silmek

> **Uyarı (yıkıcı işlem):** `oc delete pvc` geri alınamaz. StorageClass'ın `reclaimPolicy` değeri `Delete` ise (bulut sağlayıcılarının çoğunda varsayılan) PV ve altındaki disk de silinir; **veri kalıcı olarak gider**. OpenShift Local'ın sınıfı `Retain` kullanır: PV `Released` durumunda kalır ve veri diskte durur, ama yeni bir PVC ona kendiliğinden bağlanmaz ve normal kullanıcı PV'leri göremez; geri almak yönetici işidir. Bir Pod PVC'yi kullanırken silme isteği `Terminating` durumunda bekler (`kubernetes.io/pvc-protection` sonlandırıcısı); Pod gidince silme tamamlanır.

`oc delete -k` ve `oc delete -f` manifest dizinindeki PVC'yi de siler. Helm ise `notes-app` chart'ındaki PVC'yi `helm.sh/resource-policy: keep` annotation'ı sayesinde `helm uninstall` sırasında bırakır (bölüm 5.7).

> **Uyarı — Kalıcı depolama yedek değildir:** PVC, Pod yeniden başladığında verinin kalmasını sağlar; **yedeklemez**. Aynı PVC'deki bir `DROP TABLE`, uygulama hatasıyla bozulan veri, yanlışlıkla silinen PVC veya depolama arızası veriyi PVC ile birlikte götürür. Yedek, verinin **başka bir yerde** ve **zamanda geriye dönülebilir** bir kopyasıdır: veritabanı dökümü (`pg_dump`), volume snapshot'ı, OADP/Velero yedeği (M35). Bu modülde yedek almıyorsunuz; LAB-08-05'te PVC'yi silmeden önce notlarınızı bir JSON dosyasına alarak farkı yaşayacaksınız.

### 5.4 Probe'lar

M04'te üç probe türünü öğrendiniz. Kısa tekrar ve OpenShift pratiği:

| Probe | Sorusu | Başarısız olursa | `notes-api`'de |
|---|---|---|---|
| startup | "Açılış bitti mi?" | Süre dolana kadar diğer probe'lar çalışmaz; süre dolarsa container yeniden başlatılır | `/healthz`, 2 sn arayla en fazla 30 deneme (60 sn) |
| liveness | "Süreç takıldı mı?" | Container **yeniden başlatılır** | `/healthz` (veritabanına bakmaz) |
| readiness | "Trafik alabilir mi?" | Pod'un uç noktası "hazır değil" (`ready: false`) işaretlenir, **trafik almaz**; yeniden başlatılmaz | `/readyz` (veritabanını dener) |

#### 5.4.1 `oc set probe`

```bash
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz --period-seconds=5 --timeout-seconds=5 --failure-threshold=3
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=10 --timeout-seconds=2 --failure-threshold=3
oc set probe deployment/notes-api --startup --get-url=http://:8080/healthz --period-seconds=2 --failure-threshold=30
```

**Açıklama:**

- `--readiness`, `--liveness`, `--startup`: Hangi probe'un ayarlanacağı. Aynı komutta birden fazlası verilebilir.
- `--get-url=http://:8080/readyz`: HTTP GET probe'u. Host boş bırakılır (Pod IP'si kullanılır); port ve yol verilir. 200–399 arası yanıt başarıdır. Diğer türler: `--open-tcp=8080` (TCP bağlantısı açılabiliyor mu?) ve `-- komut` (container içinde komut çalıştırır, çıkış kodu 0 başarıdır; `notes-db` bunu kullanır).
- Zamanlama alanları: `--initial-delay-seconds` (ilk denemeden önce bekleme), `--period-seconds` (deneme aralığı), `--timeout-seconds` (yanıt için bekleme), `--failure-threshold` (kaç ardışık başarısızlıktan sonra "başarısız" sayılacağı), `--success-threshold`.
- `--remove`: Belirtilen probe'u kaldırır (`oc set probe deployment/notes-api --remove --liveness`).

Bir startup probe'un açılışa tanıdığı en uzun süre `failureThreshold × periodSeconds`'tır (burada 30 × 2 = 60 sn). Yavaş açılan uygulamada liveness'a büyük `initialDelaySeconds` vermek yerine startup probe kullanın: liveness açılış bitince hemen devreye girer ve takılmayı geç fark etmez.

#### 5.4.2 Readiness: "çalışıyor ama trafik almıyor"

Readiness başarısız olan Pod `Running` görünür ama `READY` sütununda `0/1` yazar. Pod, Service'in `EndpointSlice`'ında **kalır** ama uç noktası `conditions.ready: false` olarak işaretlenir; Service ve router ona trafik göndermez. (`oc get endpointslice` çıktısındaki `ENDPOINTS` sütunu hazır olsun olmasın bütün adresleri gösterir; hazır olma durumunu `oc describe endpointslice` → `Conditions: Ready` satırında görürsünüz.) Projedeki **bütün** Pod'lar hazır değilse Route'un gönderecek yeri kalmaz ve router M07'den tanıdığınız `503 Application is not available` sayfasını döndürür. `notes-api`'de bunu gerçek bir nedenle görürsünüz: veritabanı kapanınca `/readyz` `503` döner, API trafik almaz ama **yeniden başlatılmaz** (çünkü liveness `/healthz`'e bakar). Veritabanı geri gelince API kendiliğinden trafiğe döner.

Readiness bir rollout'u da korur: yeni Pod hazır olmazsa RollingUpdate eski Pod'u kapatmaz ve rollout takılır (`oc rollout status` bekler). Hatalı sürüm kullanıcıya ulaşmaz.

#### 5.4.3 Liveness: yeniden başlatma döngüsü

Yanlış bir liveness probe (yanlış yol, yanlış port, çok kısa zaman aşımı) sağlıklı bir uygulamayı sürekli öldürür. Belirtiler: `RESTARTS` sayacı artar; event'lerde `Liveness probe failed: HTTP probe failed with statuscode: 404` ve `Container notes-api failed liveness probe, will be restarted` görürsünüz; yeniden başlatmalar arttıkça Pod `CrashLoopBackOff`'a düşebilir.

> **Not:** OpenShift 5.0'da (Kubernetes 1.36) kubelet event mesajlarının başına hangi container'a ait olduklarını ekler: `spec.containers{notes-api}: Liveness probe failed: HTTP probe failed with statuscode: 404`. Bu ders notundaki ve runbook'lardaki örneklerde önek yazılmamıştır; aradığınız ifade önekten sonra gelir. `grep 'probe failed'` gibi aramalar iki biçimde de çalışır. (OpenShift Local 5.0.0'da gözlendi; 4.22'deki biçim doğrulanmalı.)

> **Uyarı:** Readiness ve liveness'ı aynı ağır uç noktaya (ör. veritabanını deneyen `/readyz`) bağlamayın. Veritabanı yavaşladığında bütün API Pod'ları aynı anda yeniden başlar ve sorun büyür. Kural: liveness yalnızca "süreç yanıt veriyor mu?" sorusunu sorar; bağımlılıkları readiness dener.

### 5.5 İstek, limit, LimitRange ve kota

M04 bölüm 5.14'te istek (request) ve limitin ne olduğunu öğrendiniz: istek zamanlama garantisidir, limit tavandır. CPU limitini aşan container kısılır (CPU throttling), bellek limitini aşan container çekirdek tarafından öldürülür (`OOMKilled`, çıkış kodu 137).

```bash
oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
```

**Açıklama:** `oc set resources` istek ve limitleri `cpu=…,memory=…` biçiminde yazar; `-c` ile belirli bir container seçilir. Şablon değiştiği için rollout başlar. `50m` = 0,05 CPU çekirdeği; `128Mi` = 128 mebibayt. `notes-api` için bu değerler reponun manifest'leriyle aynıdır.

#### 5.5.1 `LimitRange`: siz yazmazsanız kim yazar?

Projede bir `LimitRange` varsa ve manifest'te `resources` yoksa, kabul denetimi (admission) container'a varsayılan istek ve limiti yazar. Developer Sandbox şablonunda bu değerler istek 10m CPU / 64Mi, limit 1000m CPU / 1000Mi'dir (şablona göre; kendi projenizde `oc describe limitrange` ile doğrulayın). M07'de `oc new-app` ile kurduğunuz `notes-api`'nin Pod'unda `resources` alanının dolu olmasının nedeni budur:

```bash
oc describe limitrange
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].spec.containers[0].resources}{"\n"}'
```

OpenShift Local'da varsayılan bir `LimitRange` yoktur; `resources` yazmazsanız Pod'un isteği ve limiti olmaz (`BestEffort` QoS sınıfı; node sıkışınca ilk feda edilenlerdendir).

#### 5.5.2 Kota hatasını okumak

Bir projede `ResourceQuota` varsa, yeni bir Pod kotayı aşacaksa API sunucusu Pod'u **oluşturmaz**. Bu hata Pod'da değil, Pod'u oluşturmaya çalışan **ReplicaSet**'in event'lerinde görünür; `oc get pods` çıktısında yeni Pod hiç belirmez. Bu yüzden kota sorunları "sessiz" görünür:

```bash
oc get deployment notes-api
oc get rs -l deployment=notes-api
oc describe rs <yeni-replicaset-adı>
oc describe quota
```

**Örnek çıktı** (`oc describe rs`, Events bölümü; değerler örnektir):

```text
Warning  FailedCreate  12s  replicaset-controller  Error creating: pods "notes-api-6d9f8b7c5-x7k2q" is forbidden: exceeded quota: compute-deploy, requested: requests.cpu=4, used: requests.cpu=230m, limited: requests.cpu=3
```

**Okuma:** Hangi kota (`compute-deploy`), hangi kalem (`requests.cpu`), ne istendi (`4`), şu an ne kullanılıyor (`230m`), sınır ne (`3`). Mesajdaki Pod adı hiç oluşmamış bir Pod'a aittir: ReplicaSet her denemede rastgele ekli yeni bir ad üretir ve her reddedilen deneme ayrı bir event olur; birkaç denemeden sonra event'ler `(combined from similar events)` ile birleştirilir (OpenShift Local 5.0.0'da gözlendi). Çözüm: isteği küçültmek, kullanılmayan iş yüklerini silmek veya (yetkiniz yoksa) yöneticiden kota artışı istemek. Kotada `requests.cpu` gibi bir kalem varsa, `resources.requests` yazılmamış Pod'lar da (LimitRange varsayılan atamıyorsa) `must specify requests.cpu` hatasıyla reddedilir.

#### 5.5.3 Gözlem

```bash
oc adm top pods
oc describe pod <pod-adı>
```

**Açıklama:** `oc adm top pods` Pod'ların anlık CPU ve bellek kullanımını gösterir. Metrik API'sine (`metrics.k8s.io`) dayanır: OpenShift'te bu API'yi izleme yığını (`openshift-monitoring` projesindeki `metrics-server`) sunar. Sandbox'ta çalışması beklenir (doğrulanmalı); OpenShift Local'da izleme kapalıyken çalışmaz, izleme açıkken `developer` kendi projesinde çalıştırabilir (OpenShift Local 5.0.0'da gözlendi). `oc describe pod` çıktısındaki `Last State: Terminated` ve `Reason: OOMKilled` satırları bellek limitinin aşıldığını kesin olarak söyler; uygulama logunda çoğu zaman hiçbir hata görünmez çünkü süreç bir anda öldürülür.

| Belirti | Olası neden |
|---|---|
| `RESTARTS` artıyor, `Last State: OOMKilled`, çıkış kodu 137 | Bellek limiti düşük (veya bellek sızıntısı) |
| Uygulama yavaş, yanıt süreleri uzun, yeniden başlatma yok | CPU limiti düşük (kısılma) |
| Yeni Pod hiç oluşmuyor, ReplicaSet event'inde `exceeded quota` | Kota |
| Pod `Pending`, event'te `Insufficient cpu`/`Insufficient memory` | İstek, hiçbir node'a sığmıyor (`RB-017`, planlandı) |

### 5.6 Elle ölçekleme ve HPA'ya giriş

```bash
oc scale deployment/notes-api --replicas=3
oc get pods -l deployment=notes-api
```

**Açıklama:** `oc scale` Deployment'ın `spec.replicas` alanını değiştirir; Pod şablonu değişmediği için rollout başlamaz, yalnızca Pod sayısı değişir. Veritabanına bağlandıktan sonra (LAB-08-02) üç kopya aynı notları görür; bellek içi depoda görmezdi.

**HorizontalPodAutoscaler (HPA)** bu sayıyı sizin yerinize ayarlar. Mantığı:

```text
istenen kopya = tavan( şimdiki kopya × şimdiki kullanım / hedef kullanım )
```

Hedef kullanım, **isteğin yüzdesi** olarak verilir: CPU isteği 50m olan bir Pod için `%50` hedef, ortalama 25m kullanım demektir. Bu yüzden HPA'nın çalışması için üç şart vardır:

1. Hedeflenen container'larda **CPU isteği tanımlı** olmalı (yüzde neyin yüzdesi?).
2. **Metrik API'si** çalışmalı (izleme yığını).
3. Pod'ların **readiness probe**'u olmalı: hazır olmayan Pod'lar ölçek büyütme hesabında 0 CPU sayılır, açılış dalgalanmaları yanlış kararlara yol açmaz.

```bash
oc autoscale deployment/notes-api --min=1 --max=3 --cpu=50%
oc get hpa notes-api
```

**Açıklama:** `oc autoscale` bir `autoscaling/v2` HPA nesnesi oluşturur. `--max` zorunludur; `--min` verilmezse sunucu varsayılanı (1) kullanılır. `--cpu=50%` hedef ortalama CPU kullanımıdır (isteğin yüzdesi); `--cpu=200m` gibi bir miktar verirseniz yüzde yerine mutlak ortalama hedeflenir. `--memory` aynı biçimde bellek hedefi ekler.

> **Not — `--cpu-percent` kullanımdan kalkıyor:** OpenShift 4.22 belgelerindeki örnekler hâlâ `oc autoscale … --cpu-percent=75` biçimindedir. `oc` 4.22'nin içindeki `kubectl` (Kubernetes 1.35) bu bayrağı kullanımdan kaldırılacak (**deprecated**) olarak işaretler ve bir uyarı yazar; bayrak hâlâ çalışır. Bu derste yeni biçim `--cpu=75%` kullanılır. Sürüm farkı bölüm 7'de.

Bildirimsel karşılığı:

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: notes-api
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: notes-api
  minReplicas: 1
  maxReplicas: 3
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
```

**Örnek çıktı** (`oc get hpa`):

```text
NAME        REFERENCE              TARGETS        MINPODS   MAXPODS   REPLICAS   AGE
notes-api   Deployment/notes-api   cpu: 8%/50%    1         3         1          2m
```

**Okuma:** `TARGETS` sütununda şimdiki ortalama / hedef. `cpu: <unknown>/50%` metrik gelmiyor demektir: metrik API'si yok, Pod'larda CPU isteği yok veya HPA yeni oluşturuldu (metriklerin gelmesi bir iki dakika sürebilir).

**Sınırlar ve gecikme:** HPA birkaç saniyede bir hesaplar; ölçek büyütme hızlıdır ama ölçek küçültme varsayılan olarak 5 dakikalık bir dengeleme penceresi (stabilization window) bekler, böylece kısa yük düşüşlerinde Pod'lar gereksiz yere kapanmaz. HPA varken `oc scale` ile yaptığınız elle ayar HPA tarafından geri alınır. HPA, kota ve node kapasitesini aşamaz: `maxReplicas`'ı kotanıza göre seçin. Özel metrikler, VPA ve cluster autoscaler M32'de.

### 5.7 Helm'e giriş

Şimdiye kadar `notes-api`'yi on kadar `oc` komutuyla adım adım kurdunuz. Aynı kurulumu başka bir projede, başka bir ortamda tekrar etmek zahmetli ve hataya açıktır. **Helm**, Kubernetes için bir paket yöneticisidir: manifest'leri şablon olarak paketler, kurulumu tek komuta indirir ve her değişikliği numaralı bir revizyon olarak saklar.

| Kavram | Ne | `notes-app`'te |
|---|---|---|
| Chart | `Chart.yaml`, `values.yaml` ve `templates/` dizininden oluşan paket | [`deploy/helm/notes-app`](../../applications/notes-app/deploy/helm/notes-app) |
| Values | Şablonlara verilen ayarlar; varsayılanlar `values.yaml`'da | `api.replicas`, `appEnv`, `database.enabled`, `database.secretName`… |
| Release | Chart'ın bir projeye kurulmuş, adlandırılmış örneği | `notes` |
| Revizyon | Release'in her kurulum/yükseltme/geri alma ile artan sürümü | `helm history notes` |
| Repo | Chart'ların yayımlandığı HTTP adresi veya OCI registry | Bu modülde kullanılmaz; chart yerel dizinden kurulur |

Temel komutlar:

```bash
helm template notes ~/openshift/applications/notes-app/deploy/helm/notes-app | less
helm install notes ~/openshift/applications/notes-app/deploy/helm/notes-app
helm list
helm upgrade notes ~/openshift/applications/notes-app/deploy/helm/notes-app --set api.replicas=2
helm history notes
helm rollback notes 1
helm uninstall notes
```

**Açıklama:**

- `helm template RELEASE CHART`: Şablonları değerlerle doldurup üretilecek YAML'ı ekrana yazar; kümeye dokunmaz. Ne kurulacağını kurmadan görmenin yoludur.
- `helm install RELEASE CHART`: Kurar ve revizyon 1'i oluşturur. Helm, release bilgisini projede `sh.helm.release.v1.<release>.v<N>` adlı Secret'larda saklar (Sandbox'ta Secret sayısı kotasına sayılır).
- `--set anahtar=değer`: Tek bir değeri ezer. Çok sayıda değer için `-f benim-values.yaml` ile bir values dosyası verilir. `helm get values notes` kurulumda verdiğiniz değerleri gösterir.
- `helm upgrade`: Yeni değerlerle veya yeni chart sürümüyle günceller, revizyonu artırır. **Dikkat:** `upgrade` sırasında `--set` ile vermediğiniz değerler chart varsayılanına döner (önceki `--set`'ler korunmaz; korumak için `--reuse-values`).
- `helm rollback RELEASE REVİZYON`: Eski bir revizyonun manifest'lerini yeniden uygular ve bunu **yeni** bir revizyon olarak kaydeder (1 → 2 → rollback → 3).
- `helm uninstall`: Release'in oluşturduğu kaynakları siler. `notes-app` chart'ındaki PVC'de `helm.sh/resource-policy: keep` annotation'ı olduğu için PVC silinmez; elle silmeniz gerekir.

`notes-app` chart'ının iki özelliği dikkat çekicidir: (1) Secret oluşturmaz; `database.secretName` ile var olan `notes-db` Secret'ını kullanır (5.2.4 notu). (2) API Pod şablonunda `checksum/config` annotation'ı vardır: `appEnv`, `logLevel` gibi değerler değişince özet değişir ve `helm upgrade` Pod'ları kendiliğinden yeniler (5.1.3 ipucu).

**Console karşılığı:** Software Catalog'da Helm chart'ları listelenir; kurulu release'ler Console'un Helm sayfasında (4.22/5.0 birleşik görünümde menü yolu doğrulanmalı) revizyon geçmişiyle görünür ve oradan yükseltilip geri alınabilir. Console'un gösterdiği release'ler CLI ile kurduklarınızla aynıdır.

**Kurulum:** Helm CLI'ı Console'daki **?** → **Command Line Tools** sayfasındaki bağlantıdan veya Red Hat'in aynasından (`https://mirror.openshift.com/pub/cgw/helm/`) indirirsiniz. OpenShift 4.22 belgelerine göre 4.22'de Helm v3 veya v4 kullanılabilir; 5.0'da v3 hâlâ çalışır ama daha sonraki bir sürüme yükseltmeden önce v4'e geçmeniz gerekir. Hangi sürümün kümenizle uyumlu olduğu bir Red Hat Knowledgebase makalesindeki uyumluluk matrisinde yazar (bu makaleye erişilemedi; doğrulanamadı). Upstream Helm sürüm uyumu tablosuna göre 3.22.x, Kubernetes 1.34–1.37'yi kapsar; yani hem 4.22 (1.35) hem 5.0 (1.36) için uygundur. **Dikkat:** Aynadaki `latest` klasörü ve büyük olasılıkla Console'daki bağlantı, 2026-12-08 itibarıyla daha eski 3.20.2.4-81'i gösterir; 3.20.x upstream tabloda 5.0'ı (1.36) kapsamaz. Bu yüzden lab kesin sürüm klasörünü (3.22.1-95) kullanır. `notes-app` chart'ı `apiVersion: v2` biçimindedir; Helm v3 ve v4 ile kurulabilmesi beklenir (chart henüz `helm lint` ile denetlenmedi). Kurulum adımları LAB-08-05'tedir.

### 5.8 Kustomize'a giriş

**Kustomize** şablon kullanmaz: düz YAML dosyalarından oluşan bir **base** alır ve her ortam için küçük **overlay**'lerle yalnızca farkları yamalar. Sonuç yine düz YAML'dır. `oc` içinde gelir; ayrı kurulum gerekmez.

```text
deploy/kustomize/
├── base/
│   ├── kustomization.yaml        # resources: listesi (14 dosya)
│   └── notes-*.yaml              # deploy/manifests/ ile birebir aynı
└── overlays/
    ├── dev/
    │   ├── kustomization.yaml    # resources: ../../base; replicas: 1; patches:
    │   └── notes-api-configmap-patch.yaml
    └── test/
        ├── kustomization.yaml    # replicas: 2
        └── notes-api-configmap-patch.yaml
```

`overlays/test/kustomization.yaml`:

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base
replicas:
  - name: notes-api
    count: 2
  - name: notes-frontend
    count: 2
patches:
  - path: notes-api-configmap-patch.yaml
```

**Açıklama:** `resources` hangi dosyaların (veya başka bir kustomization dizininin) alınacağını söyler. `replicas` adı verilen iş yüklerinin kopya sayısını değiştirir. `patches` bir yama dosyası uygular; buradaki yama "stratejik birleştirme yaması"dır (strategic merge patch): yalnızca yazdığınız alanlar değişir, gerisi base'den gelir. `test` yaması `APP_ENV: test`, `LOG_LEVEL: INFO`, `MAX_NOTE_LENGTH: "280"` yazar.

```bash
oc kustomize ~/openshift/applications/notes-app/deploy/kustomize/overlays/dev
oc apply -k ~/openshift/applications/notes-app/deploy/kustomize/overlays/dev
oc delete -k ~/openshift/applications/notes-app/deploy/kustomize/overlays/dev
```

**Açıklama:** `oc kustomize DİZİN` sonucu ekrana yazar, kümeye dokunmaz (`helm template`'in karşılığı). `oc apply -k DİZİN` aynı sonucu uygular; `oc delete -k` aynı listeyi siler (PVC dahil, 5.3.4 uyarısı). İki overlay'in farkını kümeye dokunmadan görmek için `diff <(oc kustomize …/dev) <(oc kustomize …/test)` kullanabilirsiniz.

**ConfigMap üreteci (`configMapGenerator`):** Kustomize, ConfigMap'i dosyalardan veya değerlerden kendisi üretebilir ve adına içeriğin özetinden bir ek koyar (`notes-api-7h2k9m…`). İçerik değişince ad değişir, Deployment'taki başvuru da güncellenir ve rollout kendiliğinden başlar; 5.1.3'teki "ConfigMap değişti ama Pod eski değerle çalışıyor" sorunu ortadan kalkar. `notes-app` overlay'leri bilerek **yama** kullanır, böylece bu sorunu LAB-08-05'te yaşayıp `oc rollout restart` ile çözersiniz; üreteç LAB-08-05'in challenge'ındadır.

**Helm mi, Kustomize mi?**

| | Helm | Kustomize |
|---|---|---|
| Yaklaşım | Şablon + değerler | Düz YAML + yamalar |
| Kurulum | Ayrı CLI | `oc` içinde (`-k`) |
| Sürüm ve geri alma | Release revizyonları, `helm rollback` | Yok; Git geçmişi ve `oc apply` |
| Paylaşma | Chart repo / OCI registry; üçüncü taraf yazılımı kurmanın yaygın yolu | Dizin veya Git URL'si |
| Öğrenme eğrisi | Şablon dili (Go template) okunması zor olabilir | YAML bilen hemen okur |
| ConfigMap değişince rollout | Chart'ta checksum annotation'ı varsa | `configMapGenerator` ile |
| Tipik kullanım | Başkalarının kuracağı bir uygulamayı paketlemek; üçüncü taraf yazılımı kurmak | Kendi uygulamanızın ortam farklarını yönetmek; GitOps |

İkisi birbirinin rakibi değildir: Kustomize, bir Helm chart'ının çıktısını da yamalayabilir; Argo CD ikisini de kaynak olarak kullanır (M29).

### 5.9 İlk teşhis yöntemi

Bir uygulama bozulduğunda ilk refleks çoğu zaman "Pod'u sil, belki düzelir" olur. Bu bazen belirtiyi geçici olarak kaldırır ama nedeni yok eder: event'ler kaybolur, önceki container'ın logu gider. Bu derste her arızada aynı sırayı izleyeceksiniz:

| Sıra | Soru | Komut | Console karşılığı |
|---|---|---|---|
| 1. Durum | Ne bozuk? Hangi Pod, hangi durumda, kaç yeniden başlatma? | `oc get pods`, `oc status`, `oc get deployment,rs` | Topology; Pods listesi |
| 2. Event'ler | Kubernetes ne denedi, ne oldu? | `oc describe pod AD` (sondaki **Events**), `oc get events --sort-by=.lastTimestamp`, `oc events --types=Warning` | Pod → **Events** sekmesi |
| 3. Loglar | Uygulama ne söyledi? | `oc logs AD`, `oc logs AD --previous`, `oc logs AD -c CONTAINER`, `oc logs bc/AD` (build) | Pod → **Logs** sekmesi |
| 4. İçeri bakma | Çalışan container'da dosya, değişken, ağ nasıl? | `oc rsh AD`, `oc exec AD -- komut` | Pod → **Terminal** sekmesi |
| 5. `oc debug` | Çöken container'ı çökmeden nasıl incelerim? | `oc debug deployment/AD`, `oc debug deployment/AD -- komut` | — |

**"Önce oku, sonra değiştir" ilkesi:** İlk dört adım salt okunurdur ve hiçbir şeyi bozmaz. Bir şeyi değiştirmeden (env, probe, image, Pod silme) önce kök nedeni bir cümleyle yazabiliyor olmalısınız: "Pod, `LOG_LEVEL` değeri geçersiz olduğu için açılışta çıkıyor." Ardından tek bir değişiklik yapıp sonucu gözlersiniz.

**Önemli ayrıntılar:**

- `oc logs AD` **şimdiki** container'ın logudur. `CrashLoopBackOff`'taki bir Pod'da şimdiki container ya henüz başlamamıştır ya da yeni başlamıştır; bu yüzden ne göreceğiniz o anki duruma bağlıdır. OpenShift Local 5.0.0 provasında, çok hızlı çöken uygulamalarda `oc logs` (bekleme sırasında son çöken container'ın logu) da tam hata satırını gösterdi; ama buna güvenmeyin. Çöken **önceki** container'ın logu için `--previous` (`-p`) kullanın. Pod tam o anda `Error` durumundaysa `--previous` kısa süre `unable to retrieve container logs for cri-o://…` diyebilir; birkaç saniye sonra tekrar deneyin veya `--previous`'suz okuyun.
- `oc describe pod` çıktısında `State`, `Last State` (`Reason`, `Exit Code`, `Started`/`Finished`), `Restart Count` ve en alttaki `Events` en değerli satırlardır.
- Event'ler kalıcı değildir (varsayılan olarak bir saat kadar tutulur); arızayı hemen inceleyin. `oc get events --sort-by=.lastTimestamp` projedeki bütün event'leri zamana göre sıralar.
- `oc rsh` yalnızca **çalışan** bir container'a girer. Container birkaç saniyede bir çöküyorsa giremezsiniz; burada `oc debug` devreye girer.

#### 5.9.1 `oc debug`

```bash
oc debug deployment/notes-api
oc debug deployment/notes-api -- env
oc debug deployment/notes-api -- ls -l /etc/notes-api
```

**Açıklama:** `oc debug`, verdiğiniz iş yükünün Pod şablonundan bir **kopya Pod** başlatır ve şunları değiştirir: container'ın komutu kabukla (`/bin/sh`) değiştirilir, liveness, readiness ve startup probe'ları kaldırılır, etiketler silinir (böylece kopya Pod Service'e ve ReplicaSet'e karışmaz). Image, ortam değişkenleri, ConfigMap/Secret volume'leri ve güvenlik bağlamı aynen kalır. Böylece çöken uygulamanın **tam ortamında**, uygulama başlamadan önce dosyalara ve değişkenlere bakabilir, uygulamayı elle başlatıp hatayı canlı görebilirsiniz. `--` sonrası bir komut verirseniz kabuk açılmaz, komut çalışır ve Pod silinir. Kabuktan `exit` ile çıkınca da kopya Pod silinir.

- `-c CONTAINER` belirli bir container'ı seçer; `--image=…` farklı bir image ile başlatır (image'ın kendisi bozuksa).
- `--as-root` kopyayı root olarak çalıştırmayı dener; normal kullanıcıda SCC buna izin vermez (resmî belge bu adım için cluster-admin yetkisini ön koşul sayar). Sandbox'ta ve ENV-01'de `developer` ile kullanmayın.
- `oc debug node/…` node'un içine bakmak içindir ve cluster-admin ister (M10).

#### 5.9.2 Kanıt toplama: `oc adm inspect` ve `must-gather`

Bir arızayı başka bir ekibe veya Red Hat desteğine iletirken ekran görüntüsü yerine toplu kanıt gönderilir:

- `oc adm inspect ns/$(oc project -q) --dest-dir=./inspect-notes` projenin (ad alanının) kaynaklarını, Pod YAML'larını, event'lerini ve container loglarını bir dizine toplar. `oc project -q` yalnızca etkin projenin adını yazar.
- `oc adm inspect deployment/notes-api` ise **yalnızca Deployment'ın YAML'ını** yazar; Pod'ları, logları ve event'leri toplamaz (ilişkili nesneleri yalnızca ClusterOperator gibi `status.relatedObjects` alanı olan nesnelerde izler). Teşhis kanıtı için ad alanını inceleyin.
- Proje düzeyindeki bir kullanıcıyla (`edit` rolü) ad alanı incelemesinin hangi kaynaklarda yetki uyarısı verdiği canlı kümede doğrulanmadı.
- `oc adm must-gather` bütün cluster'ın teşhis verisini toplar; cluster-admin ister. Seviye 2'de (M09–M10) kullanacaksınız.

> **Uyarı:** `oc adm inspect` Secret'ların `data` değerlerini dökümden çıkarır; ama Deployment ve Pod YAML'larındaki **düz `env` değerleri** (`value:` ile yazılmış parola veya token), ConfigMap içerikleri ve uygulama logları olduğu gibi kalır ve sır içerebilir. Paylaşmadan önce dizini inceleyin ve temizleyin.

### 5.10 `CrashLoopBackOff` ile ilk karşılaşma

**Ne demek:** Container başlıyor, bir süre sonra (çoğu zaman hemen) çıkıyor; kubelet `restartPolicy: Always` gereği yeniden başlatıyor; her başarısızlıktan sonra bir sonraki denemeden önce **artan** bir süre bekliyor (varsayılan olarak 10 sn'den başlayıp her seferinde ikiye katlanır ve 5 dakikada sabitlenir; container 10 dakika sorunsuz çalışırsa sayaç sıfırlanır — Kubernetes belgeleri; yeni sürümlerde bu değerler özellik kapılarıyla değişebilir). `CrashLoopBackOff` bir **neden değil, belirtidir**: "container sürekli çıkıyor ve ben bekliyorum" der. Nedeni loglarda ve `Last State`'te ararsınız.

**Tipik nedenler:**

| Neden | Ayırt edici iz |
|---|---|
| Uygulama hatası (hatalı sürüm) | `oc logs --previous`'ta yığın izi (traceback), `Exit Code: 1` veya uygulamaya özgü kod |
| Eksik veya hatalı yapılandırma | Logda "X must be…", "X is required"; ConfigMap/Secret'taki anahtar adı ya da değeri |
| Eksik ConfigMap/Secret anahtarı (`valueFrom` ile) | Container hiç başlamaz: durum `CreateContainerConfigError`, event'te `couldn't find key` |
| İzin sorunu (rastgele UID) | Logda `Permission denied`; root isteyen bir image (port 80'e bağlanma, `/var/cache`'e yazma) |
| Yanlış komut veya giriş noktası | `exec format error` (yanlış mimari), `executable file not found`, `No such file or directory` |
| Hatalı liveness probe | Logda hata yok; event'lerde `Liveness probe failed`, `will be restarted` |
| `OOMKilled` | `Last State: Terminated`, `Reason: OOMKilled`, `Exit Code: 137`; logda çoğu zaman hiçbir şey yok |

**Çıkış kodu ipuçları:** `0` — süreç "başarıyla" bitti ama sürekli çalışması gerekiyordu (yanlış komut, ön planda çalışmayan bir servis). `1` — genel uygulama hatası. `126`/`127` — komut çalıştırılamadı / bulunamadı. `137` — 128 + 9 (SIGKILL): `OOMKilled` veya liveness sonrası zorla öldürme. `143` — 128 + 15 (SIGTERM). `notes-api` `FAULT_MODE=crash` ile 3 kodunu kullanır (gunicorn'un "worker başlatılamadı" kodu).

**Teşhis akışı (özet; ayrıntı ve çözüm adımları [`RB-018`](../../runbooks/RB-018-crashloopbackoff.md)):** `oc get pods` → `oc describe pod` (`Last State`, `Exit Code`, Events) → `oc logs --previous` → gerekiyorsa `oc debug deployment/AD` ile ortamı incele → tek değişiklikle düzelt → `oc rollout status` ve `READY 1/1` ile doğrula.

### 5.11 `ImagePullBackOff` ile ilk karşılaşma

**Ne demek:** Kubelet image'ı çekmeyi dener, başaramaz: durum `ErrImagePull` olur. Bir süre sonra yeniden dener; denemeler arasında beklerken durum `ImagePullBackOff`'tur. Container hiç başlamadığı için `oc logs` **boştur** (hatta hata verir); bütün bilgi event'lerdedir.

```bash
oc describe pod <pod-adı>
oc get events --field-selector involvedObject.name=<pod-adı>
```

**Tipik nedenler ve event'teki ipuçları:**

| Neden | Event'te aranacak ifade (örnek) |
|---|---|
| Yanlış image adı veya tag | `manifest unknown`, `not found`, `name unknown` |
| Özel registry, kimlik yok veya yanlış | `unauthorized`, `authentication required`, `denied` |
| Hız sınırı (Docker Hub anonim çekme) | `toomanyrequests` |
| Ağ, DNS veya sertifika sorunu | `no such host`, `i/o timeout`, `x509: certificate signed by unknown authority` |
| Mimari uyumsuzluğu | `no matching manifest for linux/amd64` (veya image çekilir ama container `exec format error` ile çöker) |
| Image adında yazım hatası | `InvalidImageName` |

> **Not:** Event metinleri registry'ye ve sürüme göre değişir. Yukarıdaki ifadeler aranacak anahtar sözcüklerdir, birebir çıktı değildir. Kendi ortamınızda gördüğünüz gerçek metni `field-notes.md`'ye yazın.

**Yapılmaması gereken:** Pod'u silip yeniden denemek. Image adı yanlışsa yeni Pod da aynı hatayı alır; event'i okumadan sildiğiniz her Pod, nedenin kanıtını götürür. **Yapılması gereken:** event'teki tam image adını kopyalayıp kendi bilgisayarınızdan `podman pull` veya `skopeo inspect` ile denemek (M03), adı/tag'i düzeltmek (`oc set image`), kimlik gerekiyorsa image çekme secret'ı oluşturup servis hesabına bağlamak (5.2.4).

OpenShift'e özgü bir durum: Deployment'ın image'ı bir ImageStreamTag'den geliyorsa (`notes-api:latest` ve image tetikleyicisi) ve build henüz bitmediyse Pod geçici olarak `ImagePullBackOff` gösterebilir; build tamamlanınca tetikleyici Deployment'ı günceller (`notes-app` README bölüm 8.2).

**Teşhis akışı (özet; ayrıntı [`RB-019`](../../runbooks/RB-019-imagepullbackoff.md)):** `oc get pods` → `oc describe pod` Events → event'teki image adını ve hata ifadesini ayır → (ad/tag mı, kimlik mi, ağ mı?) → düzelt → yeni Pod'un `Running` ve `READY 1/1` olduğunu doğrula.

## 6. Mimari

### Pod'un içine giren her şey

Bir Pod'un sağlıklı çalışması için image dışında beş girdi daha doğru olmalıdır. Arızaların neredeyse tamamı bu altı oktan birindedir:

```mermaid
flowchart LR
  IMG["Image<br/>(registry / ImageStream)"] -->|"çekme (pull secret)"| C
  CM["ConfigMap notes-api"] -->|"env / envFrom / volume"| C
  SEC["Secret notes-db"] -->|"secretKeyRef / volume"| C
  PVC["PVC notes-db"] -->|"volumeMount"| C
  PR["Probe'lar<br/>startup / liveness / readiness"] -.->|"kubelet denetler"| C
  RES["İstek / limit<br/>(LimitRange, kota)"] -.->|"zamanlama, cgroup"| C
  subgraph POD["Pod"]
    C["Container"]
  end
  C -->|"readiness geçince"| EP["Service EndpointSlice"] --> RT["Route"]
```

Mermaid çizimini göremeyenler için:

```text
Image (registry/ImageStream) --pull--> Container
ConfigMap ----env/envFrom/volume----> Container
Secret -------secretKeyRef/volume---> Container
PVC ----------volumeMount-----------> Container
Probe'lar ....kubelet denetler......> Container --readiness geçerse--> Service uç noktası --> Route
İstek/limit ..zamanlama ve cgroup...> Container
```

| Girdi yanlışsa | Belirti | Bölüm |
|---|---|---|
| Image adı/tag'i, registry kimliği | `ErrImagePull` → `ImagePullBackOff` | 5.11 |
| ConfigMap/Secret yok veya anahtar yok | `CreateContainerConfigError` | 5.1, 5.2 |
| ConfigMap değeri geçersiz | `CrashLoopBackOff` (uygulama çıkar) | 5.10 |
| PVC `Pending` | Pod `Pending` | 5.3 |
| Readiness başarısız | `Running`, `READY 0/1`, Route `503` | 5.4 |
| Liveness yanlış | `RESTARTS` artar, `CrashLoopBackOff` | 5.4, 5.10 |
| Bellek limiti düşük | `OOMKilled`, `CrashLoopBackOff` | 5.5 |
| Kota aşılıyor | Yeni Pod hiç oluşmaz (ReplicaSet event'i) | 5.5 |

### Teşhis karar ağacı

```mermaid
flowchart TD
  S["oc get pods"] --> Q1{"Pod var mı?"}
  Q1 -- "Hayır" --> RS["oc describe rs / deployment<br/>kota? (exceeded quota)<br/>SCC? (forbidden)"]
  Q1 -- "Evet" --> Q2{"STATUS?"}
  Q2 -- "Pending" --> P1["oc describe pod: Events<br/>PVC Pending? Insufficient cpu/memory?"]
  Q2 -- "ErrImagePull / ImagePullBackOff" --> P2["oc describe pod: Events<br/>manifest unknown / unauthorized / timeout<br/>RB-019"]
  Q2 -- "CreateContainerConfigError" --> P3["oc describe pod: Events<br/>eksik ConfigMap/Secret veya anahtar"]
  Q2 -- "CrashLoopBackOff / Error" --> P4["oc describe pod: Last State, Exit Code<br/>oc logs --previous<br/>oc debug deployment/AD<br/>RB-018"]
  Q2 -- "Running ama READY 0/1" --> P5["oc describe pod: Readiness probe failed<br/>oc logs; bağımlılık (DB) ayakta mı?"]
  Q2 -- "Running, READY 1/1 ama hata" --> P6["oc logs; Route/Service/EndpointSlice<br/>(M07 bölüm 5.4)"]
```

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Durum | Kaynak / not |
|---|---|---|
| Uygulama parolasını ConfigMap'te tutmak | Yanlış kullanım | ConfigMap gizli değildir; `view` rolü okur |
| Secret'ı Git'e koymak | Yanlış kullanım | Base64 şifreleme değildir (5.2.2); ileri yollar M33 |
| Veritabanı `Deployment`'ını RWO PVC ile birden çok kopyaya ölçeklemek | **Yapılmaz** | Veri bozulması riski (5.3.3) |
| RWO PVC'li Deployment'ta `RollingUpdate` | Önerilmez | Rollout kilitlenebilir; `Recreate` kullanın |
| HPA ile bir veritabanını ölçeklemek | **Yapılmaz** | HPA durumsuz (stateless) iş yükleri içindir |
| HPA'yı CPU isteği tanımlanmamış Deployment'ta kullanmak | Çalışmaz | Hedef yüzde, isteğe göre hesaplanır |
| `oc debug --as-root` | Cluster-admin / uygun SCC gerekir | `starting-debug-pods-with-root-access.adoc` |
| Root isteyen image'ı `anyuid` SCC ile çalıştırmak | Önerilmez; cluster-admin ister; Sandbox'ta yapılamaz | Doğru yol image'ı düzeltmek veya OpenShift'e hazır image seçmek (M07 5.2) |
| Helm v3 | 4.22'de destekli; 5.0'da çalışır ama sonraki sürümden önce v4'e geçilmeli | `installing-helm.adoc` (`enterprise-4.22`) |
| OpenShift Local'da izlemeyi açmak | Desteklenir; en az 14 GiB bellek önerilir; **sonradan kapatılamaz** (instance silinmeli) | `crc-org/docs`, `administrative-tasks.adoc` |
| OpenShift Local'ın bulut VM'inde iç içe sanallaştırmayla çalışması | **Desteklenmez / deneysel** | Kursun GCP yolu bilinçli bir deneysel tercihtir (ENV-01) |

### Developer Sandbox kısıtları (bu modülü etkileyen)

| Konu | Beklenen (şablona göre) | Durum |
|---|---|---|
| PVC | En fazla 10 adet, toplam 80 GiB istek (`storage` kotası; geçici depolama 15 GiB) | Şablondan doğrulandı; canlı projede görülmedi (`oc describe quota storage`) |
| Varsayılan StorageClass, bağlama modu, `reclaimPolicy` | Bilinmiyor | Doğrulanmalı (`oc get storageclass`) |
| `LimitRange` | İstek 10m/64Mi, limit 1000m/1000Mi; en büyük/en küçük sınır yok | Şablondan doğrulandı; canlı projede görülmedi (`oc describe limitrange`) |
| `compute-deploy` kotası | İstek toplamı 3 CPU / 30 GiB; limit toplamı 30 CPU / 30 GiB | Şablondan doğrulandı; canlı projede görülmedi (LAB-08-03'teki sayılar buna göre yazıldı) |
| ConfigMap / Secret / Pod sayısı | 100 / 100 / 50 (Helm release Secret'ları dahil) | Şablondan doğrulandı; canlı projede görülmedi |
| HPA oluşturma ve metrikler | `edit` rolü HPA oluşturabilir (Kubernetes `edit` rolünden); metrik API'sinin bulunması beklenir | Metriklerin gelmesi canlı doğrulanmalı (`oc auth can-i create hpa`, `oc adm top pods`) |
| `oc debug deployment/…` | Kendi projenizde Pod oluşturabildiğiniz için çalışması beklenir | Davranış `oc` kaynağından doğrulandı; Sandbox'ta canlı doğrulanmalı |
| `oc adm top pods` | `pods.metrics.k8s.io` okuma izni | İzin kaynaktan doğrulandı (izleme yığını bu izni `view`/`edit`/`admin` rollerine ekler); Sandbox'ta metriklerin bulunduğu doğrulanmalı |
| Helm release kurma | Kendi projenize, kendi kimliğinizle; ek izin gerekmez | Doğrulanmalı |
| 12 saatlik boşta bekletme | Pod'lar durdurulur; PVC ve veri kalır (beklenen) | Süre (43200 sn) şablondan doğrulandı; PVC'nin kaldığı canlı doğrulanmalı |

### OpenShift Local (ENV-01) kısıtları

| Konu | Durum | Kaynak |
|---|---|---|
| Varsayılan StorageClass | `crc-csi-hostpath-provisioner`, `WaitForFirstConsumer`, `reclaimPolicy: Retain` | `crc-org/snc`, `kubevirt-hostpath-provisioner-csi/csi-sc.yaml` (`release-4.22`, `release-5.0`) |
| Silinen PVC'lerin PV'leri | `Released` kalır, veri node diskinde (`/var/lib/csi-hostpath-data/`) durur; temizlik `kubeadmin` işidir. PV nesnesini silmek diskteki dizini **silmez** (`Retain` PV silinince sağlayıcıya silme çağrısı yapılmaz) | Aynı kaynak (`Retain`); `csi-driver/csi-kubevirt-hostpath-provisioner.yaml`; Kubernetes belgesi, "Retain" |
| Cluster Monitoring Operator | Varsayılan olarak kapalı; `metrics-server` CMO tarafından yönetildiği için metrik API'si de beklenmez | `crc-org/snc` `cvo-overrides.yaml`; `cluster-monitoring-operator` `assets/metrics-server` (`release-4.22`) |
| `LimitRange` / `ResourceQuota` | Yok | — |

### 4.22 ile 5.0 arasında bu modülü etkileyen farklar

| Konu | 4.22 | 5.0 |
|---|---|---|
| `oc set env/volume/probe/data`, `oc debug`, `oc secrets link` | `release-4.22` kaynak kodu | `release-5.0`'da birebir aynı (yalnızca `oc set volume` yardım metnindeki belge bağlantısı değişti) |
| `oc autoscale` | `kubectl` 1.35: `--cpu`/`--memory` var, `--cpu-percent` deprecated | `kubectl` 1.36: aynı |
| `oc` içindeki Kustomize | v5.7.1 | v5.8.1 |
| Helm CLI | v3 veya v4 | v3 çalışır; sonraki sürüme geçmeden v4 gerekir |
| OpenShift Local depolama sınıfı | `crc-csi-hostpath-provisioner` | Aynı |
| Kubernetes sürümü | 1.35 | 1.36 |

Bu modüldeki lablar iki sürümde de aynı adımlarla yapılır. Kullanılan API'ler (`v1` `ConfigMap`, `Secret`, `PersistentVolumeClaim`, `ResourceQuota`; `apps/v1` `Deployment`; `autoscaling/v2` `HorizontalPodAutoscaler`; `kustomize.config.k8s.io/v1beta1` `Kustomization`; Helm chart `apiVersion: v2`) iki sürümde de geçerlidir.

## 8. Uygulamalı Çalışma

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [`LAB-08-01`](labs/LAB-08-01-configmap-secret-in-apps.md) | Uygulamada ConfigMap ve Secret | 35 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-08-02`](labs/LAB-08-02-persistent-data-with-pvc.md) | PVC ile Kalıcı Veri: Veritabanı | 35 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-08-03`](labs/LAB-08-03-probes-requests-limits.md) | Probe'lar, İstekler ve Limitler | 35 dk | rehberli | ENV-00, ENV-01 | developer (ENV-01 kota adımı: `kubeadmin`, isteğe bağlı) |
| [`LAB-08-04`](labs/LAB-08-04-scaling-and-hpa-intro.md) | Elle Ölçekleme ve HPA'ya Giriş | 25 dk | rehberli | ENV-00 (HPA izni doğrulanmalı), ENV-01 (izleme açık) | developer |
| [`LAB-08-05`](labs/LAB-08-05-helm-and-kustomize-intro.md) | Helm ve Kustomize'a Giriş | 35 dk (+~10 dk build beklemesi) | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-08-06`](labs/LAB-08-06-first-diagnosis-events-logs-debug.md) | İlk Teşhis: Event, Log ve `oc debug` | 30 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-08-07`](labs/LAB-08-07-break-and-fix-challenge.md) | Challenge: `CrashLoopBackOff` ve `ImagePullBackOff` Avı | 45 dk | challenge | ENV-00, ENV-01 | developer |

**Sıra:** 5.1–5.2'den sonra LAB-08-01; 5.3'ten sonra LAB-08-02; 5.4–5.5'ten sonra LAB-08-03; 5.6'dan sonra LAB-08-04; 5.7–5.8'den sonra LAB-08-05; 5.9'dan sonra LAB-08-06; 5.10–5.11, 6 ve 12'den sonra LAB-08-07 ve mini proje.

**Bağımlılıklar:** LAB-08-01…04 aynı `notes-api` üzerinde ilerler ve her lab bir öncekinin bıraktığı durumdan başlar. LAB-08-05, elle kurulanları silip aynı uygulamayı üç bileşenli olarak Helm ve Kustomize ile yeniden kurar. LAB-08-06, projede `notes-api:latest` ImageStreamTag'inin bulunmasını bekler (LAB-08-01 veya LAB-08-05'ten gelir). LAB-08-07 bağımsızdır. Her labın "Ön Koşullar" bölümünde önceki labı yapmayanlar için bir **hızlı kurulum** bloğu vardır.

**Öğrenci başına ortam:** Kendi Developer Sandbox projesi veya kendi OpenShift Local'ı. Paylaşımlı bir cluster gerekmez. İşletim sistemi farkı yalnızca Helm CLI kurulumundadır (LAB-08-05); yük üretme döngüsü cluster içinde çalışır.

**Bozuk senaryo betiği:** LAB-08-07 beş bozuk iş yükünü [`scripts/m08/break-and-fix.sh`](../../scripts/m08/break-and-fix.sh) betiğiyle kurar (betik yazıldı ve statik olarak denetlendi, henüz gerçek bir kümede çalıştırılmadı; varsayılan kipi salt okunur önizlemedir, `--apply` kurar, `--status` durumu tablo olarak gösterir, `--delete` yalnızca `course-lab=lab-08-07` etiketli nesneleri siler). LAB-08-06'nın iki bozuk iş yükü ise [`labs/files/lab-08-06/`](labs/files/lab-08-06/) dizinindeki manifest'lerdir.

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- Bir değişiklikten sonra her zaman `oc rollout status deployment/AD` ile sonucu bekleyin; "komut hata vermedi" ile "uygulama çalışıyor" aynı şey değildir.
- ConfigMap'i değiştirdiyseniz kimin onu kullandığını ve nasıl kullandığını (env mi, volume mu) düşünün; gerekiyorsa `oc rollout restart`.
- `oc set env deployment/AD --list` ve `oc set volume deployment/AD` (argümansız) bir Deployment'ın yapılandırma kaynaklarını hızla listeler. `--list` `envFrom`'u göstermez; `envFrom` kullanan Deployment'larda (Helm, Kustomize) `oc describe pod` çıktısındaki `Environment Variables from:` satırına bakın.
- Arıza anında önce teşhis sırası (5.9), sonra değişiklik. Değişiklik notunu (ne, neden, geri alma) ekiple paylaşın.

### Güvenlik

- **Secret hijyeni:** Parolaları komut satırına düz yazmayın (`--from-literal=database-password="$(openssl rand -base64 18)"` veya `read -rs`), loglara ve ekran paylaşımına yansıtmayın, Secret YAML'ını Git'e koymayın. `oc get secret -o yaml` çıktısını paylaşmayın: base64 değerler herkesin çözebileceği metindir.
- **En az yetki:** Uygulamanın kullandığı servis hesabına yalnızca gereken image çekme secret'ını bağlayın. `default` servis hesabına her registry kimliğini eklemek, projedeki her Pod'a o kimliği verir.
- **Root yok:** `CrashLoopBackOff`'un nedeni "root olarak çalışmak istiyor" ise çözüm SCC gevşetmek değil, OpenShift'e hazır (rastgele UID ile çalışan) bir image seçmek veya image'ı düzeltmektir (M03 5.8, M07 5.2).
- **Kanıt paylaşımı:** `oc adm inspect` ve must-gather çıktıları Secret içerebilir (5.9.2).

### Performans

İstek değerini gerçek kullanıma yakın verin: çok yüksek istek kotayı ve node kapasitesini boşa harcar, çok düşük istek Pod'u kalabalık bir node'a yerleştirir. CPU limiti gecikmeye duyarlı uygulamalarda kısılma yaratabilir; bellek limitini ise mutlaka koyun. Değerleri `oc adm top pods` ile birkaç gün gözleyip ayarlayın; otomatik öneri için VPA (M32).

### Yüksek erişilebilirlik

Durumsuz bileşenlerde (API, ön yüz) en az iki kopya + doğru bir readiness probe, bir Pod giderken kullanıcıların kesinti görmemesini sağlar. Tek kopyalı `notes-db` bir tek hata noktasıdır (single point of failure) ve `Recreate` stratejisi her güncellemede kısa bir kesinti demektir; bu, Seviye 1 için bilinçli bir sadeleştirmedir. Gerçek HA için veritabanı çoğaltması (bir Operator ile) ve PodDisruptionBudget gerekir (M32, M34).

### Yedekleme

> **Uyarı — Kalıcı depolama yedek değildir.** Bu modüldeki PVC, `notes-db` Pod'u yeniden oluşturulduğunda veriyi korur; silinen PVC'ye, bozulan veriye veya depolama arızasına karşı korumaz. Sandbox'taki verinizin yedeği yoktur ve hesap süresi dolduğunda silinir. Gerçek bir uygulamada veritabanının düzenli dökümü (`pg_dump`) ve geri yükleme provası, ya da OADP ile proje yedeği alınır; ayrıntı M35.

## 10. Otomasyon

Bu modülde otomasyonun ilk adımını atıyorsunuz: elle yaptığınız `oc set …` adımlarının bildirimsel karşılıkları.

| Elle (LAB-08-01…04) | Bildirimsel (LAB-08-05) |
|---|---|
| `oc create configmap notes-api --from-literal=…` | `templates/api.yaml` içindeki `ConfigMap` (Helm) / `base/notes-api-configmap.yaml` + overlay yaması (Kustomize) |
| `oc set env deployment/notes-api --from=configmap/notes-api` | `envFrom.configMapRef` |
| Secret ortam değişkenleri için yama | `valueFrom.secretKeyRef` (her iki yolda) |
| `oc apply -f notes-db-pvc.yaml` | Chart'taki PVC (`helm.sh/resource-policy: keep`) / base'deki PVC |
| `oc set probe …` | `startupProbe`, `livenessProbe`, `readinessProbe` alanları |
| `oc set resources …` | `values.yaml` → `api.resources` / base manifest'i |
| `oc scale --replicas=2` | `--set api.replicas=2` / overlay'deki `replicas:` |
| `oc rollout restart` (ConfigMap değişince) | Chart'taki `checksum/config` / Kustomize `configMapGenerator` |

Secret her iki yolda da **dışarıda** kalır ve elle oluşturulur. Helm ve Kustomize dizinlerinin Git'ten Argo CD ile uygulanması (GitOps) M29'dadır.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| ConfigMap'i değiştirdim, uygulama eski değeri gösteriyor | Değer ortam değişkeni olarak okunuyor | `oc set env deployment/AD --list` | `oc rollout restart deployment/AD` |
| ConfigMap'e yeni anahtar ekledim, Pod'da yok | `oc set env --from` o anki anahtar listesi için tek tek `configMapKeyRef` başvurusu ekledi; yeni anahtar bu listede yok | `oc set env deployment/AD --list` | Komutu yeniden çalıştırın veya `envFrom` kullanın |
| Pod `CreateContainerConfigError` | ConfigMap/Secret yok veya anahtar adı yanlış (`database-pass` ≠ `database-password`) | `oc describe pod`; `oc get secret AD -o jsonpath='{.data}'` (yalnızca anahtar adlarına bakın) | Anahtar adını düzeltin |
| Uygulama "yanlış parola" diyor, Secret doğru görünüyor | Elle base64'lenmiş değerde satır sonu | `oc extract secret/AD --keys=… --to=-` ile görünmeyen karakter kontrolü | `--from-literal` veya `stringData` ile yeniden oluşturun |
| PVC `Pending` | `WaitForFirstConsumer` (normal) veya varsayılan sınıf yok / kota | `oc describe pvc`; `oc get storageclass` | Pod'un zamanlanmasını bekleyin; sınıf/kota sorununu düzeltin |
| Veritabanı Pod'u `ContainerCreating`'de, `Multi-Attach error` | RWO volume başka node'da bağlı; RollingUpdate | `oc describe pod` | `strategy: Recreate` |
| Veritabanı rollout'u bitmiyor | RollingUpdate + RWO; veya yeni Pod hazır olmuyor | `oc rollout status`; `oc get pods` | `Recreate`; yeni Pod'un loglarına bakın |
| Route `503`, Pod `Running` ama `0/1` | Readiness başarısız (ör. veritabanı kapalı) | `oc describe pod` (`Readiness probe failed`); `oc describe endpointslice -l kubernetes.io/service-name=AD` (`Ready: false`) | Bağımlılığı düzeltin; probe yolunu/portunu kontrol edin |
| `RESTARTS` artıyor, logda hata yok | Liveness probe yanlış | `oc describe pod` Events | Probe yolunu/portunu düzeltin |
| `Last State: OOMKilled`, çıkış kodu 137 | Bellek limiti düşük | `oc describe pod`; `oc adm top pods` | Limiti artırın |
| Yeni Pod hiç oluşmuyor | Kota | `oc describe rs`; `oc describe quota` | İsteği küçültün, kaynak boşaltın |
| HPA `TARGETS` `<unknown>` | Metrik API'si yok, CPU isteği yok veya HPA çok yeni | `oc describe hpa`; `oc adm top pods` | İstek tanımlayın; ENV-01'de izlemeyi açın (`RB-048`, planlandı) |
| HPA ölçeklemiyor, yük var | Hedef çok yüksek, `maxReplicas`'a ulaşıldı veya kota | `oc describe hpa` (Conditions, Events) | Hedefi/sınırı gözden geçirin |
| `helm install`: `... exists and cannot be imported into the current release` | Aynı adlı kaynak Helm dışında (elle veya Kustomize ile) oluşturulmuş | Hata mesajındaki tür ve ad | Kaynağı silin (PVC ise önce yedek) veya release'e farklı ad/proje seçin |
| `helm: command not found` | Helm CLI kurulu değil veya `PATH`'te değil | `command -v helm` | LAB-08-05 Adım 1 |
| `oc apply -k` sonrası uyarı: `missing the kubectl.kubernetes.io/last-applied-configuration annotation` | Nesne daha önce `oc apply` dışında (ör. Helm ile) oluşturulmuş | — | Beklenen; annotation otomatik eklenir |
| `oc logs` boş | Container yeni başladı veya hiç başlamadı | `oc logs --previous`; `oc describe pod` | Önceki container'ın logunu okuyun; container hiç başlamadıysa event'lere bakın |
| `oc logs --previous` → `unable to retrieve container logs for cri-o://…` | Pod o anda `Error` durumunda; önceki container'ın kaydı o an okunamıyor | Birkaç saniye sonra tekrar; `oc logs` (`--previous`'suz) | Pod `CrashLoopBackOff`'a geçince `--previous` yeniden çalışır |
| `oc rsh`: `container not found` / hemen düşüyor | Container çöküyor | `oc get pods` | `oc debug deployment/AD` |
| `ImagePullBackOff` | Ad/tag, kimlik, hız sınırı, ağ | `oc describe pod` Events | `RB-019` |

## 12. Gerçek Hayat Senaryosu

**"Test ortamında çalışıyor, canlıya alınınca sürekli yeniden başlıyor."** Bir lojistik şirketinin sipariş takip API'si test projesinde haftalardır sorunsuz çalışıyor. Cuma akşamı aynı image canlı projeye alınıyor ve birkaç dakika içinde Pod'lar `CrashLoopBackOff`'a düşüyor. Ekip önce Pod'ları siliyor, yeni Pod'lar da aynı hale geliyor; sonra "image bozuk" diyerek geri dönmeyi tartışıyor.

Bu modülde öğrendiklerinizle teşhis şöyle ilerler:

1. **Durum:** `oc get pods` — `RESTARTS` artıyor. `oc describe pod` — `Last State: Terminated`. İki ayrı Pod'da iki ayrı iz var: birinde `Reason: Error, Exit Code: 1`, ötekinde `Reason: OOMKilled, Exit Code: 137`.
2. **Loglar:** `oc logs --previous` — birinci Pod'da uygulama `REPORT_TIMEZONE must be a valid zone, got 'Europe/Istanbull'` yazıp çıkmış. Canlı ortamın ConfigMap'i elle yazılmış ve bir yazım hatası içeriyor. Test ortamının ConfigMap'i doğru.
3. **Kaynaklar:** `oc get deployment -o jsonpath='{…resources}'` — canlı projede birisi "maliyet düşsün" diye bellek limitini 512Mi'den 128Mi'ye indirmiş. Uygulama gece raporu üretirken bellek kullanımı yükseliyor ve çekirdek süreci öldürüyor; logda hiçbir iz kalmıyor.
4. **Karşılaştırma:** `diff <(oc get cm siparis-api -n test -o yaml) <(oc get cm siparis-api -n canli -o yaml)` iki ortamın farkını gösteriyor.
5. **Çözüm:** ConfigMap düzeltilir, bellek limiti eski değerine getirilir, `oc rollout restart` ile Pod'lar yenilenir, `oc rollout status` ile doğrulanır. Geri alma planı: önceki ReplicaSet'e `oc rollout undo`.
6. **Önleme:** İki ortamın farkı elle değil, Kustomize overlay'leriyle (aynı base, yalnızca bilinçli farklar) yönetilir ve Git'te gözden geçirilir; ConfigMap üreteci ile değişiklik kendiliğinden rollout tetikler; uygulama açılışta yapılandırmasını doğrulayıp anlaşılır bir hata yazar (bu senaryoda zaten yazıyordu — okuyan olmadı).

Bu modülün LAB-08-03 (OOMKilled), LAB-08-06 (`--previous` ve `oc debug`) ve LAB-08-07 (beş bozuk senaryo) labları bu senaryonun küçük provalarıdır.

## 13. Mini Proje

### "notes-app'i üç bileşenle, iki ortam için hazırlayın"

Bu mini proje, kurs bitirme projesi `CAP-01`'in doğrudan ön çalışmasıdır. CAP-01 buna Git'ten build, TLS'li Route, dağıtım notları ve rubric'li değerlendirme ekler.

**Görev:**

1. `notes-app`'in üç bileşenini (ön yüz, API, veritabanı) kendi projenizde Kustomize ile kurun. Kurs reposunu çatallayıp (fork) kendi deponuzda çalışabilir veya overlay'leri reponun dışındaki kendi dizininizde, base'i `resources:` ile göstererek yazabilirsiniz.
2. `dev` ve `test` overlay'lerini kendi gereksinimlerinize göre düzenleyin: **farklı kopya sayısı**, **farklı ConfigMap değerleri** (en az `APP_ENV` ve `MAX_NOTE_LENGTH`), **aynı Secret adı** (`notes-db`).
3. Her bileşende probe'lar (startup/liveness/readiness, hangisi uygunsa) ve istek/limit tanımlı olsun; değerleri neden seçtiğinizi bir cümleyle yazın.
4. ConfigMap değişince rollout'un kendiliğinden başlamasını sağlayın (`configMapGenerator` veya eşdeğeri) ve bunu bir değişiklikle gösterin.
5. Kalıcılığı kanıtlayın: bir not ekleyin, `notes-db` Pod'unu silin, yeni Pod açıldıktan sonra notun durduğunu gösterin.
6. Bir arızayı bilerek üretin (ör. API'nin ConfigMap'ine geçersiz bir `LOG_LEVEL`), teşhis sırasıyla (5.9) kök nedeni bulun ve düzeltin.

**Teslim:** Bir Markdown dosyası ve overlay dizininiz. Dosya şunları içerir: kullandığınız komutlar ve kısa açıklamaları; `oc kustomize` ile iki overlay'in farkı (`diff` çıktısının ilgili kısmı); kalıcılık kanıtı (komutlar ve çıktılar); ConfigMap değişikliğinin rollout tetiklediğinin kanıtı; **teşhis notu** (belirti → komutlar → kök neden → çözüm → doğrulama). Parola, token, `oc get secret -o yaml` çıktısı ve kubeconfig içeriği **bulunmaz**; Sandbox kullanıcı adınız yerine `<KULLANICI>` yazın.

**Değerlendirme:** `instructor/rubric.md` (çalışırlık, yapılandırmanın dışsallığı, kalıcılık kanıtı, teşhis notu, sır hijyeni).

**Temizlik:** `oc delete -k <overlay-dizininiz>` (PVC'yi de siler; önce gerekirse notlarınızı dışa alın) ve `oc delete secret notes-db`. CAP-01'e hemen geçecekseniz temizlemeden devam edebilirsiniz.

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) (27 soru, 100 puan, geçme notu 70; cevap anahtarı `instructor/quiz-answers.md`; odak: bağlama yolu seçimi ve değişikliğin ne zaman yansıdığı, Pending PVC nedeni, RWO + rolling, belirtiden probe türü, `OOMKilled`, kota hatası, HPA şartları, Helm/Kustomize eşleştirme, verilen `describe`/event çıktısından kök neden, teşhis komutlarını sıralama).
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) (tek sayfa, yazdırılabilir).
- **Challenge lab:** [`LAB-08-07`](labs/LAB-08-07-break-and-fix-challenge.md).
- **Arıza el kitapları:** [`RB-018`](../../runbooks/RB-018-crashloopbackoff.md), [`RB-019`](../../runbooks/RB-019-imagepullbackoff.md).
- **Mülakat soruları (Seviye 1 düzeyinde, isteğe bağlı):**
  1. "ConfigMap'teki bir değeri değiştirdiniz ama uygulama eski değeri kullanıyor. Neden olabilir, ne yaparsınız?"
  2. "Secret ile ConfigMap arasındaki fark nedir? Secret gerçekten şifreli mi?"
  3. "Liveness ile readiness arasındaki fark nedir? İkisini aynı uç noktaya bağlamak neden risklidir?"
  4. "Bir Pod `OOMKilled` oluyor ama logda hiçbir hata yok. Neden?"
  5. "Bir veritabanını Deployment olarak çalıştırırken hangi stratejiyi seçersiniz, neden?"
  6. "HPA kurdunuz ama `TARGETS` `<unknown>` gösteriyor. Neleri kontrol edersiniz?"
  7. "Helm ile Kustomize'ı hangi durumlarda seçersiniz?"
  8. "`CrashLoopBackOff` gördüğünüzde ilk üç komutunuz nedir?"
  9. "`ImagePullBackOff`'ta Pod'u silmek neden işe yaramaz?"

## 15. Kaynaklar

Doğrulama tarihi: **2026-12-08**. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri, belgelerin kaynak deposu olan `openshift/openshift-docs` reposunun `enterprise-4.22` dalından okundu. `oc` komutlarının bayrakları ve davranışları `openshift/oc` kaynak kodundan (`release-4.22`, karşılaştırma için `release-5.0`) alındı.

**Yapılandırma: ConfigMap ve Secret**

- ConfigMap oluşturma ve kullanma (literal, dosya, dizin; env ve volume): `nodes/pods/nodes-pods-configmaps.adoc` ve içerdiği `modules/nodes-pods-configmap-*.adoc`, `modules/nodes-pods-configmaps-use-case-*.adoc`
- Secret türleri, oluşturma, güncelleme, kullanma, sorun giderme: `nodes/pods/nodes-pods-secrets.adoc` ve `modules/nodes-pods-secrets-*.adoc`
- `oc set env` (`--from`, `--prefix`, `--list`, `ANAHTAR-`; anahtar adının değişken adına çevrilmesi): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/env.go>
- `oc set volume` (`--add`, `--remove`, `--type`, `--configmap-name`, `--secret-name`, `--claim-name/size/mode/class`, `--default-mode` varsayılan `644`, `--overwrite`): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/volume.go>
- `oc set data`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/data.go>; `oc extract`: `pkg/cli/extract/extract.go`
- `oc secrets link --for=pull|mount`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/secrets/link.go>
- Image çekme secret'ları: `openshift_images/managing_images/using-image-pull-secrets.adoc` (`modules/creating-pull-secrets.adoc`, `modules/using-pull-secret.adoc`, `modules/images-pulling-from-private-registries.adoc`)
- ConfigMap volume güncellemesinin gecikmesi, `subPath` istisnası, ortam değişkenlerinin güncellenmemesi, değişmez ConfigMap: <https://kubernetes.io/docs/concepts/configuration/configmap/>

**Depolama**

- PV/PVC yaşam döngüsü, geri kazanma, erişim modları: `storage/understanding-persistent-storage.adoc` (`modules/storage-persistent-storage-*.adoc`)
- PVC koruması (`kubernetes.io/pvc-protection`): <https://kubernetes.io/docs/concepts/storage/persistent-volumes/>
- OpenShift Local depolama sınıfı: <https://github.com/crc-org/snc/blob/release-4.22/kubevirt-hostpath-provisioner-csi/csi-sc.yaml> (`release-5.0` aynı)

**Sağlık, kaynaklar, ölçekleme**

- Uygulama sağlığı ve probe'lar: `applications/application-health.adoc` (`modules/application-health-about.adoc`, `modules/application-health-configuring.adoc`)
- `oc set probe` bayrakları: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/probe.go>
- `oc set resources` bayrakları: `kubernetes/kubernetes` `release-1.35`, `staging/src/k8s.io/kubectl/pkg/cmd/set/set_resources.go`
- Kotalar: `applications/quotas/quotas-setting-per-project.adoc`; `LimitRange`: `nodes/clusters/nodes-cluster-limit-ranges.adoc`
- HPA (çalışma akışı, istek şartı, `autoscaling/v2`, durum okuma): `nodes/pods/nodes-pods-autoscaling.adoc` ve `modules/nodes-pods-autoscaling-*.adoc`
- `oc autoscale` (`--cpu`, `--memory`, `--cpu-percent` deprecated): `kubernetes/kubernetes` `release-1.35` ve `release-1.36`, `staging/src/k8s.io/kubectl/pkg/cmd/autoscale/autoscale.go`; `oc` 4.22'nin `k8s.io/kubectl v0.35.9` kullandığı: <https://github.com/openshift/oc/blob/release-4.22/go.mod>
- `oc adm top`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/admin/top/top.go>; `metrics-server`'ın Cluster Monitoring Operator tarafından yönetilmesi: <https://github.com/openshift/cluster-monitoring-operator/blob/release-4.22/assets/metrics-server/deployment.yaml>
- OpenShift Local'da izlemenin kapalı olması ve açılması: <https://github.com/crc-org/snc/blob/release-4.22/cvo-overrides.yaml>; <https://github.com/crc-org/docs/blob/main/modules/ROOT/pages/administrative-tasks.adoc>

**Helm ve Kustomize**

- Helm'i anlama ve kurma (v3/v4 notu, Console'daki indirme bağlantısı, ayna adresi): `applications/working_with_helm_charts/understanding-helm.adoc`, `applications/working_with_helm_charts/installing-helm.adoc`; Helm release'leriyle çalışma: `applications/working_with_helm_charts/odc-working-with-helm-releases.adoc`
- Helm CLI ikilileri: <https://mirror.openshift.com/pub/cgw/helm/> (3.22.1-95 ve 4.3.0 dizinleri; `latest` → 3.20.2.4-81, 2026-12-08)
- Helm sürüm uyumu (3.22.x → Kubernetes 1.34–1.37; 3.20.x → 1.32–1.35): <https://github.com/helm/helm-www/blob/main/versioned_docs/version-3/topics/version_skew.md> (2026-12-08)
- `oc kustomize` ve `oc` içindeki Kustomize sürümü: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/kubectlwrappers/wrappers.go>, `go.mod` (`sigs.k8s.io/kustomize/kustomize/v5 v5.7.1`; `release-5.0`'da v5.8.1)

**Teşhis**

- Pod hata durumları, Pod durumunu ve loglarını inceleme, çalışan Pod'a erişme, root ile debug Pod'u: `support/troubleshooting/investigating-pod-issues.adoc` (`modules/understanding-pod-error-states.adoc`, `modules/reviewing-pod-status.adoc`, `modules/inspecting-pod-and-container-logs.adoc`, `modules/accessing-running-pods.adoc`, `modules/starting-debug-pods-with-root-access.adoc`)
- `oc debug` davranışı (kopya Pod, kabuk, probe'ların kaldırılması, `--keep-*`, `--as-root`, `--image`): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/debug/debug.go>
- `oc adm inspect` (tek nesne yalnızca kendi YAML'ını yazar; ad alanı incelemesi Pod'ları, event'leri ve logları toplar; Secret `data` değerleri çıkarılır): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/admin/inspect/inspect.go>, `resource.go`, `namespace.go`, `secret.go`; must-gather: `support/gathering-cluster-data.adoc`
- Hazır olmayan Pod'un EndpointSlice'ta `conditions.ready: false` ile kalması: <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/endpointslice/reconciler.go>, `staging/src/k8s.io/endpointslice/util/controller_utils.go`
- Kubelet'in ortam değişkenlerini her container başlatılışında yeniden üretmesi: <https://github.com/kubernetes/kubernetes/blob/release-1.35/pkg/kubelet/kubelet_pods.go> (`makeEnvironmentVariables`), `pkg/kubelet/kuberuntime/kuberuntime_container.go`
- `oc events` (`--for`, `--types`): `kubernetes/kubernetes` `release-1.35`, `staging/src/k8s.io/kubectl/pkg/cmd/events/events.go`
- Container yeniden başlatma geri çekilmesi: <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/>
- Varsayılan uyarı kuralları (`KubePodCrashLooping`, `KubeContainerWaiting`; platform projeleriyle sınırlı): <https://github.com/openshift/cluster-monitoring-operator/blob/release-4.22/assets/control-plane/prometheus-rule.yaml>

**Developer Sandbox**

- Kota, `LimitRange` ve nesne sayısı şablonu: <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns> (`ns_dev.yaml`, `cluster.yaml`)

**Örnek uygulama**

- [`applications/notes-app/README.md`](../../applications/notes-app/README.md) ve `deploy/` dizini (manifest'ler, Kustomize, Helm chart, Secret örneği)

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-08-01…07, ENV-01'de (GCP RHEL 10.3 VM, OpenShift Local 2.64.0 / OpenShift 4.22.14) sahibi tarafından çalıştırıldı; gerçek çıktılar temizlenerek `evidence/` altına kaydedildi
- [ ] Aynı lablar ENV-00'da denendi; Sandbox'taki StorageClass, kota, `LimitRange` değerleri, HPA ve metrik durumu `instructor/field-notes.md`'ye yazıldı
- [ ] `scripts/m08/break-and-fix.sh` ve LAB-08-06 manifest'leri o günkü ortamda denendi (ikisi de yazıldı ve statik olarak denetlendi; kümede çalıştırılmadı)
- [ ] "Doğrulanmalı" maddeleri (field-notes listesi) kapatıldı
- [ ] (İsteğe bağlı) Lablardan biri OpenShift Local 2.65.0 / OpenShift 5.0.0 ile tekrarlandı
- [x] Slayt taslağı (`slides/outline.md`), quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`

## 17. Resmî Doküman Eşlemesi

OpenShift 4.22 belge kitaplarından bu modülün kapsadığı bölümler. Kitap ve bölüm adları belgelerin içindekiler haritasından (`_topic_maps/_topic_map.yml`, `enterprise-4.22`) alınmıştır.

| Kitap | Bölüm | Bu modülde | Derinlik |
|---|---|---|---|
| Nodes | Working with pods → Creating and using config maps | 5.1, LAB-08-01 | Lab |
| Building applications | Using config maps with applications | 5.1 | Kavram |
| Nodes | Working with pods → Providing sensitive data to pods by using secrets | 5.2, LAB-08-01, LAB-08-02 | Lab |
| Images | Managing images → Using image pull secrets | 5.2.4, 5.11, LAB-08-07 | Kavram + challenge |
| Storage | Understanding persistent storage | 5.3, LAB-08-02 | Lab (kullanıcı bakışı; yönetim M15) |
| Building applications | Monitoring application health | 5.4, LAB-08-03 | Lab |
| Building applications | Quotas → Resource quotas per project | 5.5, LAB-08-03 | Okuma + hata yorumu |
| Nodes | Working with clusters → Restrict resource consumption with limit ranges | 5.5.1 | Okuma |
| Nodes | Working with pods → Automatically scaling pods with the horizontal pod autoscaler | 5.6, LAB-08-04 | Lab (giriş; derinlik M32) |
| Building applications | Working with Helm charts → Understanding Helm, Installing Helm, Working with Helm releases | 5.7, LAB-08-05 | Lab |
| CLI tools | OpenShift CLI developer command reference (`oc kustomize`, `oc apply -k`) | 5.8, LAB-08-05 | Lab |
| Support | Troubleshooting → Investigating pod issues | 5.9–5.11, LAB-08-06, LAB-08-07 | Lab |
| Support | Gathering data about your cluster (must-gather) | 5.9.2 | Tanışma (Seviye 2) |
