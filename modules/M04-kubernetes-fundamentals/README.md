# M04 — Kubernetes Temel Kavramları

Bu ders notu, OpenShift'in çekirdeği olan Kubernetes'i sıfırdan anlatır: cluster'ın parçaları, bildirimsel model, `kubectl`, YAML manifest'leri, Pod, Namespace, label ve selector, Deployment, Service, Ingress, ConfigMap ve Secret, probe'lar, kaynak istek ve limitleri, Job, CronJob ve kalıcı depolamaya giriş.

> **Seviye:** Seviye 0 — Ön Hazırlık · **Süre:** ~9 saat (teori 240 dk + lab ~300 dk) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** ENV-02 hafif alt profili — Podman üzerinde `kind` (ana yol) · ENV-00 Developer Sandbox (yedek, kısıtlı) · ENV-01 OpenShift Local (uyumlu) · **Gerekli yetki:** Yerel `kind` cluster'ında cluster-admin; ENV-00'da yalnızca kendi namespace'iniz
> **Ön koşul modüller:** M00, M01, M02, M03

> **Not — Ortam kararı:** M04'ün ana ortamının Podman üzerinde `kind` olması bir **öneridir** (karar kaydı K-11, mimari karar kaydı henüz yazılmadı). Karar değişirse lab gövdeleri büyük ölçüde aynı kalır; değişen yalnızca LAB-04-01'deki cluster kurulum adımıdır.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri) — 2.1 Kubernetes'ten OpenShift'e köprü
3. [Ön Koşullar](#3-ön-koşullar) — 3.1 Lab ortamı · 3.2 Sürümler · 3.3 Lablarda kullanılan image'lar
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Neden orkestrasyon? · 5.2 Cluster'ın ana parçaları · 5.3 API ve bildirimsel model · 5.4 `kubectl` ile çalışma · 5.5 YAML manifest yapısı · 5.6 Pod · 5.7 Namespace · 5.8 Label ve selector · 5.9 ReplicaSet ve Deployment · 5.10 Service türleri · 5.11 Ingress kavramı · 5.12 ConfigMap ve Secret · 5.13 Sağlık kontrolleri (probe) · 5.14 Kaynak istek ve limitleri · 5.15 Job ve CronJob · 5.16 PersistentVolume ve PersistentVolumeClaim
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

---

## 1. Genel Bakış

M03'te tek bir makinede container çalıştırdınız: `podman run` ile başlattınız, `podman ps` ile izlediniz, durunca elle yeniden başlattınız. Şimdi aynı işi yüz container ve on makine için düşünün. Gece üçte bir container çöktüğünde onu kim yeniden başlatacak? Bir makine bozulduğunda üzerindeki container'lar nereye taşınacak? Yeni sürümü kullanıcıları kesintiye uğratmadan nasıl yayacaksınız? Container'lar birbirini hangi adla bulacak?

Bu soruların cevabı bir **container orkestrasyon (container orchestration)** sistemidir. Bugün bunun fiilî standardı **Kubernetes**'tir. Red Hat OpenShift, Kubernetes'in üzerine kurulmuş bir platformdur: OpenShift'te bir uygulama dağıttığınızda arka planda çalışan şey bir Kubernetes `Deployment`'ı, bir `Pod`, bir `Service`'tir. Bu modülde öğrendiğiniz her kavram M06 ve sonrasındaki OpenShift modüllerinde **aynen** geçerlidir; OpenShift bunlara kendi eklerini (`Route`, `Project`, build'ler, web console) koyar.

Bu modülde Kubernetes'i "ne işe yarar ve en küçük çalışan örneği nedir" düzeyinde öğreneceksiniz. Her kavram için önce sorunu, sonra çözümü, sonra elinizle çalıştıracağınız küçük bir YAML örneğini göreceksiniz. Labları kendi bilgisayarınızda veya lab makinenizde kuracağınız küçük bir Kubernetes cluster'ında (küme) yapacaksınız; bu cluster'da tam yetkiniz olduğu için hiçbir şey sizden gizlenmez.

> **Not:** Kapsam sınırı: Control plane bileşenlerinin iç yapısı, etcd, zamanlayıcının karar algoritması, container ağ eklentileri (CNI) ve depolama sürücüleri (CSI) M09'da; ağın derinliği M14'te; kalıcı depolamanın derinliği M15'te anlatılır. `Deployment` güncelleme stratejileri ve `Route` M07'de ayrıntılanır. Metinde bu noktalar "ileride: M09" gibi işaretlenir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Orkestrasyonun çözdüğü sorunları ve cluster'ın ana parçalarını (control plane, node) **açıklayabilir**; bildirimsel modeli ve "istenen durum – gerçek durum" döngüsünü **anlatabilir**.
- **H2** — Bir YAML manifest'in dört ana alanını (`apiVersion`, `kind`, `metadata`, `spec`) **yazabilir** ve `kubectl` ile kaynak **oluşturabilir, inceleyebilir, silebilir**.
- **H3** — Pod, ReplicaSet ve Deployment ilişkisini **açıklayabilir**; bir Deployment'ı **dağıtabilir, ölçekleyebilir, güncelleyebilir**.
- **H4** — Label ve selector kullanarak bir Service **yapılandırabilir**; ClusterIP, NodePort ve LoadBalancer türlerini ve Ingress'in yerini **karşılaştırabilir**.
- **H5** — ConfigMap ve Secret'ı ortam değişkeni ve dosya olarak bir Pod'a **bağlayabilir**; probe ile istek/limit **tanımlayabilir**.
- **H6** — Job ve CronJob **çalıştırabilir**; PersistentVolumeClaim ile kalıcı veri **talep edebilir**.
- **H7** — Çalışmayan bir iş yükünün nedenini `get`, `describe`, `logs` ve event'lerle **teşhis edebilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Lab adımı | Quiz | Mini proje |
|---|---|---|---|
| H1 | `LAB-04-01` adım 6–7 (control plane Pod'ları); `LAB-04-03` adım 3 (kendini onarma) | `quiz.md` (bileşen–görev eşleştirme, uzlaştırma döngüsü) | — |
| H2 | `LAB-04-01` adım 8–9; `LAB-04-02` | `quiz.md` (manifest'te hata bulma, komut tamamlama) | Manifest dizini, tek `kubectl apply -f` |
| H3 | `LAB-04-03` | `quiz.md` (Deployment/ReplicaSet/Pod senaryosu) | 2 kopyalı Deployment |
| H4 | `LAB-04-04`; `LAB-04-08` adım 6–9 | `quiz.md` (Service türü seçimi, selector uyuşmazlığı) | Service, label tutarlılığı |
| H5 | `LAB-04-05`; `LAB-04-06` | `quiz.md` (Secret base64, readiness/liveness, `requests`/`limits`) | ConfigMap, probe, istek/limit |
| H6 | `LAB-04-07`; `LAB-04-08` adım 1–5 | `quiz.md` (Job/CronJob, PV/PVC/StorageClass) | — |
| H7 | Bütün lablardaki "Sık Karşılaşılan Hatalar"; `LAB-04-09` | `quiz.md` (`describe` çıktısından kök neden) | — |

### 2.1 Kubernetes'ten OpenShift'e köprü

Bu tabloyu modül boyunca yanınızda tutun. Sol sütunu bu modülde öğreneceksiniz; sağ sütunu M05–M08'de göreceksiniz.

| Kubernetes'te (bu modül) | OpenShift'te | Fark (kısaca) |
|---|---|---|
| `kubectl` | `oc` | `oc`, `kubectl`'in bütün komutlarını içerir ve `oc login`, `oc new-project`, `oc new-app`, `oc rsh` gibi OpenShift'e özgü komutlar ekler. Bu modüldeki her `kubectl` komutu OpenShift'te de çalışır. |
| `Namespace` | `Project` | Project, ek açıklamalar (annotation) ve erişim kurallarıyla gelen bir namespace'tir. Normal kullanıcı namespace'i doğrudan oluşturamaz; `oc new-project` ile proje ister (M06). |
| `Ingress` | `Route` (ve `Ingress` desteği) | OpenShift'in kendi HTTP dışa açma kaynağı `Route`'tur (M07). Bir `Ingress` oluşturursanız OpenShift ondan otomatik olarak bir `Route` üretir. |
| `Deployment`, `ReplicaSet`, `Pod`, `Service`, `ConfigMap`, `Secret`, `Job`, `CronJob`, `PersistentVolumeClaim` | Aynı | Birebir aynı API nesneleri. |
| Container'lar image'da yazan kullanıcıyla (çoğu zaman root) çalışır | Container'lar rastgele, root olmayan bir kullanıcı kimliğiyle (UID) çalışır | Root varsayan image'lar OpenShift'te bozulabilir (M01 5.4, M03). Bu modüldeki image'lar bu yüzden root gerektirmeyecek şekilde seçildi. |
| Yerel `kind` cluster'ında cluster-admin | Developer Sandbox'ta yalnızca kendi projenizde düzenleme yetkisi | Sandbox'ta node göremez, namespace oluşturamazsınız (bölüm 7). |

## 3. Ön Koşullar

- **Bilgi:** M00–M03 tamamlanmış olmalı. Özellikle şunları bildiğiniz varsayılır: terminalde komut çalıştırma ve dosya düzenleme (M01), port, DNS ve `curl` (M02), image, registry, tag, port yayımlama ve `podman pod` (M03). Kubernetes bilgisi **varsayılmaz**.
- **Ortam:** Podman çalışan bir makine: Linux lab makinesi (kursun ana yolu GCP'deki RHEL 10 VM'i) veya macOS/Windows'ta Podman machine (M00, LAB-00-05). Ayrıntı bölüm 3.1'de.
- **Yetki:** Yerel cluster'ı kuracağınız makinede normal kullanıcı. Linux'ta kurulum sırasında birkaç komut için `sudo` gerekir (araçları `/usr/local/bin` altına koymak; RHEL 10'da `kernel-modules-extra` paketini kurmak ve iptables çekirdek modüllerini açılışta yüklenecek şekilde ayarlamak). Cluster'ın kendisini `sudo` olmadan, **rootless** Podman ile çalıştıracaksınız.
- **Hesap/abonelik:** Ana yol için hesap gerekmez; `kind`, `kubectl` ve lab image'ları ücretsiz ve kimlik doğrulamasız indirilir. Yedek yol ENV-00 için ücretsiz Red Hat hesabı ve Developer Sandbox gerekir (M00, LAB-00-04).
- **Disk ve bellek:** `kind` düğüm image'ı ve lab image'ları için birkaç GB boş disk. Bellek ölçülmedi; macOS/Windows'ta Podman machine'e en az 4 GB bellek ve 2 CPU verilmesi önerilir (öneri, doğrulanmalı).

### 3.1 Lab ortamı

**Ana yol — ENV-02 hafif alt profili: Podman üzerinde `kind`.** `kind` (Kubernetes IN Docker), her Kubernetes node'unu bir container olarak çalıştıran resmî bir Kubernetes alt projesidir. Docker'ın yanında Podman ile de çalışabilir. Tek bir container'dan oluşan, tam yetkili, saf (upstream) bir Kubernetes cluster'ı birkaç dakikada kurulur ve saniyeler içinde silinir. Ayrıca M03'te öğrendiğiniz Podman'ı kullanır; ek bir sanallaştırma yazılımı gerekmez.

| Seçenek | Kimin için | Not |
|---|---|---|
| GCP'deki RHEL 10 lab VM'i (`n2-standard-8`, PAYG image'ı) | Kendi başına çalışan ve ENV-01 VM'ini zaten kuran katılımcı | Podman `dnf` ile RHUI depolarından kurulur; `subscription-manager` kaydı **gerekmez**. RHEL 10'da `kind`'ın ağ bileşenleri için `kernel-modules-extra` paketi de kurulur (LAB-04-01 Adım 1a). VM ücretlidir; oturum sonunda durdurun. OpenShift Local (`crc`) aynı VM'deyse M04 süresince `crc stop` ile durdurmanız önerilir (kaynak ve kubeconfig karışıklığı). |
| Kendi Linux bilgisayarınız (Fedora, RHEL ailesi, Ubuntu) | Linux kullanan öğrenci | Rootless Podman için cgroup v2 ve `systemd` 252+ gerekir (LAB-04-01 ön kontrolü). |
| macOS (Apple Silicon veya Intel) + Podman machine | macOS kullanan öğrenci | Podman machine'e yeterli bellek verin. Rootless çalışmazsa rootful moda geçin (doğrulanmalı). 8 GB bellekli bilgisayarlarda zorlanabilir. |
| Windows + Podman machine (WSL2) | Windows kullanan öğrenci | Lab komutları **bash** içindir; Windows'ta bütün komutları bir WSL2 Linux dağıtımının terminalinde çalıştırır ve `kind`/`kubectl`'in **Linux** ikililerini kurarsınız (PowerShell kullanılmaz; yalnızca `podman machine` komutları Windows tarafındadır). Podman Desktop belgelerine göre `kind` için Podman machine **rootful** olmalıdır (`podman machine set --rootful`). WSL2'den Podman machine'e bağlanma yolu doğrulanmalı. |
| ENV-00 Developer Sandbox | Bilgisayarı yetersiz olan veya kurulum yapamayan öğrenci | Yedek yol. Cluster kurulmaz; Red Hat'in OpenShift'ine `kubectl` ile bağlanılır. Namespace oluşturma, node görme, NodePort ve LoadBalancer adımları yapılamaz veya farklı davranır (bölüm 7). |
| ENV-01 OpenShift Local | ENV-01'i zaten çalıştıran katılımcı | Bütün lablar uyumludur ama bu modül için gereğinden ağırdır. Namespace yerine `oc new-project` kullanılır. |

> **Uyarı (maliyet):** GCP VM'i çalıştığı her saat için ücretlendirilir. Her oturumun sonunda VM'i durdurun. VM durduğunda `kind` cluster'ı da durur. VM'i yeniden başlattıktan sonra cluster'ı `podman start m04-control-plane` ile geri getirmeyi deneyin; gelmezse silip yeniden oluşturun (LAB-04-01, "Sık Karşılaşılan Hatalar"). Rootless Podman'da `kind` cluster'ının yeniden başlatma sonrası davranışı **doğrulanmalı**. Bu ders notu fiyat vermez.

**Lab makinesine girme.** GCP VM'inde: Cloud Shell'den `gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap` (ENV-01 kılavuzu, Faz D.1). Bazı lab adımlarında ikinci bir terminal gerekir; GCP'de bu, ikinci bir Cloud Shell sekmesinde aynı `gcloud compute ssh` komutudur. macOS/Windows'ta normal terminaliniz yeterlidir.

### 3.2 Sürümler

Doğrulama tarihi: 2026-12-07. Kaynaklar bölüm 15'te.

| Bileşen | Sürüm | Not |
|---|---|---|
| `kind` | v0.33.0 | Son kararlı sürüm. Varsayılan düğüm image'ı Kubernetes **v1.37.0** (`kindest/node:v1.37.0@sha256:a1ed56cf…`). Aynı sürümün v1.36.4, v1.35.8 ve v1.34.11 düğüm image'ları da vardır. |
| `kubectl` | v1.37.3 | `https://dl.k8s.io/release/stable.txt` değeri. `kubectl`, cluster'ın API sunucusundan en fazla **bir alt sürüm (minor)** eski veya yeni olabilir: v1.37 istemci, v1.36, v1.37 ve v1.38 API sunucularıyla desteklenir. ENV-00 ve ENV-01'de bu `kubectl`'i değil, cluster'ın sürümüyle eşleşen istemciyi kullanın: web console → **?** → **Command Line Tools** (`oc`; aynı sayfadaki arşivde eşleşen `kubectl` de bulunur, doğrulanmalı). |
| Podman | Rootless `kind` için en az 3.0 | RHEL 10 deposundaki sürüm yeterlidir; kursun izlediği güncel sürümler `versions.yaml` içinde. |
| OpenShift (köprü için) | 4.22 → Kubernetes 1.35; 5.0 → Kubernetes 1.36 | `oc` istemcisi kendi cluster sürümüyle eşleşir. Kursun `kubectl` sürümü (v1.37), OpenShift 5.0 ile sürüm kayması (version skew) kuralı içinde kalır (fark 1); OpenShift 4.22 ile **kalmaz** (fark 2). OpenShift'e bağlanırken cluster'la eşleşen `oc`/`kubectl` kullanılır. |

> **Not:** `kind` sürüm notları, düğüm image'larının tag yerine **digest** ile sabitlenmesini önerir; LAB-04-01'deki cluster yapılandırması bu yüzden `@sha256:…` içerir. Düğüm image'ları amd64 ve arm64 için yayımlanır ve ana makinenizin mimarisiyle eşleşmelidir.

### 3.3 Lablarda kullanılan image'lar

Lablar, sınıfta tek bir IP'den çok sayıda indirme yapıldığında hız sınırına takılmamak ve OpenShift'in rastgele UID kuralıyla uyumlu kalmak için şu üç image'ı kullanır. Üçü de kimlik doğrulamasız çekilir ve amd64 ile arm64 için yayımlanır (2026-12-07'de registry'den kontrol edildi).

| Image | Ne için | Not |
|---|---|---|
| `registry.k8s.io/e2e-test-images/agnhost:2.68.0` | Küçük web uygulaması (`serve-hostname`: kendi Pod adını döndürür), canlılık (liveness) probe örneği (`liveness`) | Kubernetes projesinin kendi test image'ı; resmî Kubernetes belgelerindeki probe örnekleri de bunu kullanır. Port 8080. |
| `registry.access.redhat.com/ubi10/httpd-24:10.3` | Dosya sunan web sunucusu (ConfigMap'ten sayfa, kalıcı veri, Ingress) | Red Hat Universal Base Image (UBI) tabanlı Apache httpd. UID 1001 ile çalışır, port 8080, içerik dizini `/var/www/html`. |
| `registry.access.redhat.com/ubi10/ubi-minimal:10.3` | Test istemcisi (`curl`), Job'lar, bellek limiti denemesi | İçinde `bash`, `curl`, `sleep`, `tail`, `date` var; `hostname` komutu yok (yerine `$HOSTNAME`). |

> **Uyarı — eski x86 işlemciler:** RHEL 10 ve UBI 10 image'ları x86_64 üzerinde **x86-64-v3** işlemci düzeyi ister (Intel Haswell, 2013 ve sonrası; AMD Excavator, 2015 ve sonrası). Çok eski bir işlemcide UBI 10 container'ı `Fatal glibc error: CPU does not support x86-64-v3` hatasıyla hemen kapanır. Bu durumda lablarda `ubi10/...:10.3` yerine `ubi9/httpd-24:9.8` ve `ubi9/ubi-minimal:9.8` kullanın. Apple Silicon (arm64) ve GCP `n2` makineleri etkilenmez.

> **M03'teki `hello-web` image'ı:** Ders planı, probe ve kalıcı veri lablarında M03'te oluşturacağınız `hello-web` image'ını kullanmayı öngörüyordu. Lablar o image'a bağımlı kalmasın diye yukarıdaki genel image'larla yazıldı; kendi image'ınızı mini projede (bölüm 13) cluster'a yükleyip kullanacaksınız.

---

## 4. Terimler

| Terim | Açıklama |
|---|---|
| orkestrasyon (orchestration) | Çok sayıda container'ı çok sayıda makinede otomatik olarak yerleştirme, izleme, yeniden başlatma, ölçekleme ve güncelleme işi. |
| cluster (küme) | Birlikte yönetilen makineler (node'lar) ve onları yöneten control plane bütünü. |
| node (düğüm) | İş yüklerinin çalıştığı makine (fiziksel, sanal veya `kind`'da bir container). |
| control plane (kontrol düzlemi) | Cluster'ın "beyni": API sunucusu, etcd, zamanlayıcı ve denetleyiciler. |
| API sunucusu (API server) | Cluster'a giden bütün isteklerin girdiği tek kapı; `kubectl` onunla konuşur. |
| etcd | Cluster'ın bütün durumunu saklayan anahtar–değer veritabanı. |
| zamanlayıcı (scheduler) | Yeni bir Pod'un hangi node'da çalışacağına karar veren bileşen. |
| denetleyici (controller) | Bir kaynak türünün gerçek durumunu sürekli istenen duruma yaklaştıran döngü. |
| kubelet | Her node'da çalışan, o node'a atanan Pod'ların container'larını başlatan ve izleyen ajan. |
| container çalışma zamanı (container runtime) | Container'ları fiilen çalıştıran yazılım (`containerd`, CRI-O). |
| bildirimsel (declarative) | "Ne istediğinizi" tarif ettiğiniz yaklaşım: "3 kopya çalışsın". |
| buyurgan (imperative) | "Ne yapılacağını" adım adım söylediğiniz yaklaşım: "şu container'ı başlat". |
| istenen durum (desired state) | Manifest'te `spec` altında yazdığınız hedef. |
| gerçek durum (actual state) | Cluster'da o anda olan; `status` altında görünür. |
| uzlaştırma döngüsü (reconciliation loop) | Denetleyicinin "istenen ile gerçek farklı mı? Farklıysa düzelt" döngüsü. |
| manifest | Bir veya birkaç Kubernetes nesnesini tarif eden YAML (veya JSON) dosyası. |
| `kubectl` | Kubernetes'in resmî komut satırı istemcisi. |
| kubeconfig | `kubectl`'in hangi cluster'a, hangi kimlikle bağlanacağını tutan dosya (`~/.kube/config`). |
| bağlam (context) | kubeconfig'te cluster + kullanıcı + varsayılan namespace üçlüsünün adı. |
| `Pod` | Kubernetes'te çalışan en küçük birim: ağı ve depolaması ortak bir veya birkaç container. |
| namespace (ad alanı) | Cluster içindeki kaynakları mantıksal olarak ayıran bölme. |
| label (etiket) | Nesnelere iliştirilen anahtar–değer çifti, ör. `app=web`. |
| selector (seçici) | Label'lara göre nesne kümesi seçen ifade. |
| açıklama (annotation) | Nesneye iliştirilen, seçim için kullanılmayan anahtar–değer bilgisi. |
| `ReplicaSet` | Belirli sayıda özdeş Pod'un çalışmasını sağlayan denetleyici nesnesi. |
| `Deployment` | ReplicaSet'leri yöneterek ölçekleme, güncelleme ve geri alma sağlayan nesne. |
| kendini onarma (self-healing) | Çöken veya silinen Pod'un yerine otomatik olarak yenisinin konması. |
| yuvarlanan güncelleme (rolling update) | Pod'ların yeni sürümle kademeli olarak değiştirilmesi. |
| `Service` | Bir Pod grubuna sabit bir ad ve sanal IP veren nesne. |
| servis keşfi (service discovery) | Uygulamaların birbirini IP yerine adla bulması (cluster içi DNS). |
| `EndpointSlice` (uç nokta dilimi) | Bir Service'in arkasındaki hazır Pod IP'lerinin listesi. |
| `Ingress` | Dışarıdan gelen HTTP(S) trafiğini host ve yol kurallarıyla Service'lere yönlendiren nesne. |
| Ingress denetleyicisi (Ingress controller) | `Ingress` nesnelerini okuyup trafiği gerçekten taşıyan yazılım. |
| `ConfigMap` | Gizli olmayan yapılandırma verisini tutan nesne. |
| `Secret` | Parola, token gibi hassas veriyi tutan nesne (varsayılan olarak yalnızca base64 kodlanmıştır). |
| probe (sağlık kontrolü) | kubelet'in container'ın canlı/hazır olup olmadığını düzenli olarak sınaması. |
| request (kaynak isteği) | Bir container için ayrılması istenen en az CPU/bellek; zamanlamada kullanılır. |
| limit (kaynak sınırı) | Bir container'ın kullanabileceği en çok CPU/bellek. |
| `OOMKilled` | Container'ın bellek limitini aştığı için çekirdek tarafından sonlandırılması. |
| `Job` / `CronJob` | Bitip giden iş / zamanlanmış olarak tekrar eden iş. |
| `PersistentVolume` (PV, kalıcı birim) | Cluster'daki bir depolama parçası. |
| `PersistentVolumeClaim` (PVC, kalıcı birim talebi) | Bir uygulamanın "bana şu boyutta depolama lazım" isteği. |
| `StorageClass` (depolama sınıfı) | PVC'ye göre PV'yi otomatik oluşturan (dinamik sağlama) depolama türü tanımı. |
| iş yükü (workload) | Cluster'da çalışan uygulama veya iş: Pod, Deployment, Job vb. |

Kursun bütün terimleri için tek kaynak: [`docs/glossary.md`](../../docs/glossary.md).

---

## 5. Konu Anlatımı

### 5.1 Neden orkestrasyon?

M03'te bir container'ı şöyle çalıştırdınız: `podman run -d -p 8080:8080 IMAGE`. Bu, bir makinede bir container için mükemmeldir. Gerçek bir sistemde ise şu işler ortaya çıkar:

| İhtiyaç | Elle yaparsanız | Kubernetes'te |
|---|---|---|
| **Zamanlama (scheduling)** | Hangi makinede yer var? Siz bakıp seçersiniz. | Zamanlayıcı, boş CPU/belleğe göre node seçer. |
| **Kendini onarma** | Container çökerse biri fark edip yeniden başlatır. Makine ölürse container'lar başka makinede elle başlatılır. | kubelet çöken container'ı yeniden başlatır; denetleyici eksik Pod'un yerine yenisini başka node'da açar. |
| **Ölçekleme** | Yük artınca yeni container'ları elle başlatırsınız. | `replicas: 5` yazarsınız veya tek komut çalıştırırsınız. |
| **Servis keşfi ve yük dağıtma** | Container'ların IP'lerini bir yere yazarsınız; IP değişince her şey bozulur. | `Service` sabit bir ad ve IP verir, trafiği hazır Pod'lara dağıtır. |
| **Yuvarlanan güncelleme** | Eski container'ları tek tek durdurup yenilerini başlatırsınız; hata olursa geri dönüş elle. | Image'ı değiştirirsiniz; Pod'lar kademeli değişir, sorun olursa tek komutla geri alırsınız. |
| **Yapılandırma ve sırlar** | Her makinede ortam değişkeni, dosya kopyalama. | `ConfigMap` ve `Secret` merkezde durur, Pod'lara bağlanır. |

**Kubernetes ne değildir?** Kubernetes uygulamanızı derlemez, image üretmez (bunu M03'te Podman ile yaptınız; OpenShift ise build özellikleri ekler, M07). Bir veritabanı, mesaj kuyruğu veya izleme sistemi içermez; bunları onun üzerinde çalıştırırsınız. Kod yazmanızı veya mimarinizi zorunlu kılmaz. Kubernetes bir **platform yapı taşıdır**; OpenShift gibi ürünler bu yapı taşının üstüne geliştirici araçları, güvenlik varsayılanları ve işletim kolaylığı ekler.

### 5.2 Cluster'ın ana parçaları

Bir Kubernetes cluster'ı iki tür parçadan oluşur: kararları veren **control plane** ve işi yapan **node'lar**.

```mermaid
flowchart LR
    U["Siz<br/>kubectl"] -->|HTTPS istekleri| API
    subgraph CP["Control plane"]
        API["API sunucusu<br/>(kube-apiserver)"]
        ETCD[("etcd<br/>cluster durumu")]
        SCH["Zamanlayıcı<br/>(kube-scheduler)"]
        CM["Denetleyici yöneticisi<br/>(kube-controller-manager)"]
        API <--> ETCD
        SCH <--> API
        CM <--> API
    end
    subgraph N1["Node"]
        KL["kubelet"] --> CR["Container çalışma zamanı<br/>(containerd / CRI-O)"]
        CR --> P1["Pod"]
        CR --> P2["Pod"]
        KP["kube-proxy<br/>Service kuralları"]
    end
    KL <--> API
    KP <--> API
```

**Control plane** (birer cümle):

- **API sunucusu (kube-apiserver):** Cluster'a giden her istek buradan geçer; kimliği ve yetkiyi denetler, nesneyi doğrular ve etcd'ye yazar. `kubectl` yalnızca onunla konuşur.
- **etcd:** Cluster'ın bütün durumunu (her nesnenin `spec`'i ve `status`'u) saklayan dağıtık anahtar–değer veritabanı.
- **Zamanlayıcı (kube-scheduler):** Henüz bir node'a atanmamış Pod'ları görür ve kaynak durumuna göre her biri için bir node seçer.
- **Denetleyici yöneticisi (kube-controller-manager):** ReplicaSet, Deployment, Job gibi kaynakların denetleyicilerini çalıştırır; her biri kendi kaynağının gerçek durumunu istenen duruma yaklaştırır.

**Node** (birer cümle):

- **kubelet:** Kendisine atanan Pod'ların container'larını çalışma zamanına başlattırır, probe'ları çalıştırır ve durumu API sunucusuna bildirir.
- **Container çalışma zamanı:** Container'ları fiilen çalıştırır; `kind` ve upstream Kubernetes'te genellikle `containerd`, OpenShift'te **CRI-O**.
- **kube-proxy:** Service'lerin sanal IP'lerine gelen trafiği arka plandaki Pod'lara yönlendiren ağ kurallarını node üzerinde kurar. Bu kuralları Linux çekirdeğinin paket filtreleme altyapısıyla yazar: `iptables` (uzun süre varsayılan) veya daha yeni `nftables` kipi. LAB-04-01'deki cluster `nftables` kipini kullanır.

> **Not — `kind`'da her şey tek container'da:** LAB-04-01'de kuracağınız cluster tek bir node'dan oluşur ve o node bir Podman container'ıdır (`m04-control-plane`). Control plane bileşenleri de o node'da birer Pod olarak çalışır; `kubectl get pods -n kube-system` ile hepsini göreceksiniz. Üretimde control plane en az üç ayrı makinede, iş yükleri ayrı worker node'larda çalışır. OpenShift'in mimarisi M09'da.

### 5.3 API ve bildirimsel model

Kubernetes'te **her şey bir API kaynağıdır**: Pod, Service, Namespace, hatta node'un kendisi. Her kaynak türünün bir adı (`kind`), bir API grubu ve sürümü (`apiVersion`) vardır. Bir şey oluşturmak, aslında API sunucusuna "şu nesneyi kaydet" demektir.

İki çalışma biçimi vardır:

| | Buyurgan (imperative) | Bildirimsel (declarative) |
|---|---|---|
| Ne söylersiniz? | "Şunu yap": `kubectl create deployment web --image=... --replicas=3` | "Böyle olsun": bir YAML'da `replicas: 3` yazar, `kubectl apply -f web.yaml` çalıştırırsınız |
| Tekrar çalıştırınca | Çoğu zaman hata: "already exists" | Bir şey değişmez; zaten istenen durumdaysa `unchanged` |
| Kayıt | Komut geçmişinizde kalır | YAML dosyası Git'te durur; kim neyi değiştirdi görülür |
| Ne zaman? | Hızlı deneme, tek seferlik iş, iskelet üretme | Kalıcı her şey: uygulamalar, ortamlar |

**Uzlaştırma döngüsü (reconciliation loop).** Bildirimsel modelin kalbi şudur: siz istenen durumu yazarsınız, denetleyiciler gerçek durumu durmadan ona yaklaştırır.

```mermaid
flowchart LR
    A["İstenen durum<br/>(spec: replicas 3)"] --> C{"Denetleyici:<br/>gerçek = istenen?"}
    B["Gerçek durum<br/>(status: 2 Pod çalışıyor)"] --> C
    C -->|Hayır: 1 eksik| D["Eylem: 1 Pod oluştur"]
    D --> B
    C -->|Evet| E["Bekle, izlemeye devam et"]
    E --> C
```

Bir Pod'u elle silerseniz denetleyici "istenen 3, gerçek 2" farkını görür ve yenisini oluşturur. Kendini onarma ayrı bir özellik değil, bu döngünün doğal sonucudur. `kubectl apply`'ın tekrar tekrar güvenle çalıştırılabilmesinin nedeni de budur: dosyadaki istenen durum zaten gerçekleşmişse yapılacak bir şey yoktur.

> **İpucu:** Bu fikri M01'deki `systemd` ile karşılaştırın: `systemctl enable` ile "bu servis açılışta çalışsın" demiştiniz. Kubernetes aynı fikri bütün bir cluster'a ve her kaynak türüne uygular.

### 5.4 `kubectl` ile çalışma

`kubectl`, API sunucusuyla HTTPS üzerinden konuşan komut satırı istemcisidir. Neredeyse her komut şu kalıptadır:

```text
kubectl <eylem> <kaynak-türü> [<ad>] [seçenekler]
kubectl get     pods          web     -n lab04 -o wide
```

#### kubeconfig, context ve namespace

`kubectl` hangi cluster'a ve hangi kimlikle bağlanacağını **kubeconfig** dosyasından okur; varsayılan yol `~/.kube/config`'tir (`KUBECONFIG` ortam değişkeniyle değiştirilebilir). Dosyada üç liste vardır: **cluster'lar** (API adresi ve sertifikası), **kullanıcılar** (kimlik bilgisi) ve bunları eşleyen **context**'ler. Her context'in bir varsayılan namespace'i olabilir.

```bash
kubectl config get-contexts
kubectl config current-context
kubectl config use-context kind-m04
kubectl config set-context --current --namespace=lab04
```

**Açıklama:** `get-contexts` bütün context'leri listeler; başında `*` olan etkin olandır. `current-context` yalnızca etkin olanın adını yazar. `use-context` etkin context'i değiştirir. `set-context --current --namespace=lab04` etkin context'in varsayılan namespace'ini değiştirir; bundan sonra `-n lab04` yazmanız gerekmez.

> **Uyarı:** Sık yapılan ve tehlikeli hata: yanlış context'te çalışmak. Silme gibi yıkıcı bir işlemden önce **her zaman** `kubectl config current-context` ile nerede olduğunuza bakın. Lab VM'inizde OpenShift Local da varsa kubeconfig'inizde onun context'leri de bulunur. kubeconfig dosyası cluster'a tam erişim veren kimlik bilgileri içerir; kimseyle paylaşmayın, repoya koymayın.

#### En sık kullanılan komutlar

| Komut | Ne yapar | Örnek |
|---|---|---|
| `get` | Kaynakları listeler | `kubectl get pods`, `kubectl get pods -o wide`, `kubectl get deploy web -o yaml`, `kubectl get pods -w` |
| `describe` | Bir kaynağın ayrıntısını ve **event**'lerini gösterir | `kubectl describe pod web` |
| `apply -f` | Dosyadaki istenen durumu uygular (oluşturur veya günceller) | `kubectl apply -f web.yaml`, `kubectl apply -f dizin/` |
| `create` | Buyurgan olarak oluşturur | `kubectl create namespace lab04` |
| `delete` | Siler | `kubectl delete -f web.yaml`, `kubectl delete pod web` |
| `logs` | Container'ın standart çıktısını gösterir | `kubectl logs web`, `kubectl logs -f deploy/web`, `kubectl logs web --previous` |
| `exec` | Çalışan container'da komut çalıştırır | `kubectl exec web -- ls /`, `kubectl exec -it web -- bash` |
| `port-forward` | Yerel bir portu bir Pod'a veya Service'e tüneller | `kubectl port-forward pod/web 18080:8080` |
| `explain` | Bir alanın belgesini gösterir | `kubectl explain pod.spec.containers` |
| `api-resources` | Cluster'ın bildiği kaynak türlerini, kısa adlarını ve API gruplarını listeler | `kubectl api-resources` |
| `get events` | Son olayları gösterir | `kubectl get events --sort-by=.lastTimestamp` |

**Önemli seçenekler:**

- `-n NAMESPACE` / `--namespace`: Komutu o namespace'te çalıştırır. `-A` (`--all-namespaces`) bütün namespace'ler.
- `-o wide`: Ek sütunlar (Pod IP'si, node). `-o yaml` / `-o json`: Nesnenin tamamı. `-o jsonpath='{...}'`: Tek bir alan.
- `-w` (`--watch`): Değişiklikleri canlı izler; `Ctrl+C` ile çıkılır.
- `-l app=web`: Label'a göre süzer (bölüm 5.8).
- **Kısa adlar:** `po` (pods), `deploy` (deployments), `rs` (replicasets), `svc` (services), `cm` (configmaps), `ns` (namespaces), `pvc`, `ing` (ingresses). `kubectl api-resources` tablosundaki `SHORTNAMES` sütunu.

#### `--dry-run=client -o yaml` ile iskelet üretme

YAML'ı sıfırdan ezbere yazmanız gerekmez. Buyurgan bir komutu **çalıştırmadan**, üreteceği nesneyi YAML olarak yazdırabilirsiniz:

```bash
kubectl create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --replicas=3 --dry-run=client -o yaml > web.yaml
```

**Açıklama:** `--dry-run=client` nesneyi API sunucusuna göndermez, yalnızca istemci tarafında oluşturur. `-o yaml` onu YAML olarak basar; `>` bir dosyaya yazar. Sonra dosyayı düzenleyip `kubectl apply -f web.yaml` ile uygularsınız. İskelette `creationTimestamp: null`, `status: {}` gibi boş alanlar bulunur; bunları silebilirsiniz.

> **İpucu — komut tamamlama:** `source <(kubectl completion bash)` komutu, `Tab` ile kaynak adlarını ve seçenekleri tamamlamayı açar. Kalıcı yapmak için aynı satırı `~/.bashrc` dosyasına ekleyin (`echo 'source <(kubectl completion bash)' >> ~/.bashrc`).

> **OpenShift bağlantısı:** OpenShift'te aynı komutları `oc` ile yazarsınız: `oc get pods`, `oc apply -f`, `oc logs`. `kubectl` da çalışır, çünkü OpenShift API'si Kubernetes API'sini içerir. `oc` ayrıca giriş (`oc login`), proje (`oc new-project`, `oc project`) ve build gibi işler için ek komutlar getirir (M06).

### 5.5 YAML manifest yapısı

#### YAML'ın beş kuralı

YAML insan tarafından okunabilir bir veri biçimidir. Kubernetes manifest'leri için bilmeniz gerekenler:

1. **Girinti anlam taşır.** Bir alanın neyin altında olduğunu girinti belirler. Her düzey için **iki boşluk** kullanın.
2. **Sekme (Tab) karakteri yasaktır.** Girinti yalnızca boşlukla yapılır. Editörünüzü "Tab tuşu boşluk eklesin" diye ayarlayın.
3. **Eşleme (mapping):** `anahtar: değer`. İki noktadan sonra bir boşluk zorunludur.
4. **Liste:** Her öğe `- ` ile başlar. Liste öğesi bir eşlemeyse ilk anahtar tirenin yanına yazılır, sonraki anahtarlar onunla aynı hizaya gelir.
5. **Belge ayırıcı:** Aynı dosyada birden çok nesne `---` satırıyla ayrılır.

```yaml
# A mapping, a nested mapping and a list of mappings
metadata:
  name: web
  labels:
    app: web
spec:
  containers:
  - name: web
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    ports:
    - containerPort: 8080
```

**Okuma:** `metadata` bir eşlemedir; altında `name` ve `labels` var. `containers` bir listedir; tek öğesi `name`, `image`, `ports` anahtarlarına sahip bir eşlemedir. `image`, `name` ile aynı hizada olduğu için aynı liste öğesine aittir.

> **Uyarı:** Sayı veya `yes`/`no`/`on`/`off` gibi görünen değerler YAML'da metin değil sayı ya da mantıksal değer olarak okunabilir. Ortam değişkeni değerleri ve label değerleri metin olmalıdır; şüphede kaldığınızda tırnak kullanın: `value: "8080"`, `enabled: "true"`.

#### Dört ana alan

Her Kubernetes manifest'i şu dört üst düzey alanı taşır:

| Alan | Ne söyler | Örnek |
|---|---|---|
| `apiVersion` | Nesnenin ait olduğu API grubu ve sürümü | `v1` (çekirdek grup: Pod, Service, ConfigMap, Secret, Namespace, PVC), `apps/v1` (Deployment, ReplicaSet), `batch/v1` (Job, CronJob), `networking.k8s.io/v1` (Ingress) |
| `kind` | Nesnenin türü | `Pod`, `Deployment`, `Service` |
| `metadata` | Kimlik bilgisi | `name`, `namespace`, `labels`, `annotations` |
| `spec` | **İstenen durum** | Container'lar, kopya sayısı, portlar |

Beşinci bir alan daha görürsünüz: **`status`**. Onu siz yazmazsınız; cluster yazar ve gerçek durumu gösterir (Pod'un IP'si, hangi node'da olduğu, kaç kopyanın hazır olduğu). `kubectl get pod web -o yaml` çıktısında `spec`'in altında `status`'u görürsünüz.

Hangi türün hangi `apiVersion`'da olduğunu ezberlemeyin; cluster'a sorun:

```bash
kubectl api-resources | grep -E '^(pods|deployments|services|ingresses|cronjobs) '
kubectl explain deployment
```

**Açıklama:** `api-resources` çıktısındaki `APIVERSION` sütunu, o türün manifest'te yazılacak `apiVersion` değeridir. `kubectl explain deployment` en üstte `GROUP: apps`, `VERSION: v1` gösterir. `kubectl explain deployment.spec.replicas` gibi noktayla alt alanlara inebilirsiniz.

#### Çok belgeli dosya

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: lab04
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: web-config
  namespace: lab04
data:
  GREETING: "Merhaba"
```

`kubectl apply -f dosya.yaml` iki nesneyi de sırayla oluşturur. Bir dizindeki bütün dosyalar için `kubectl apply -f dizin/`.

### 5.6 Pod

**Pod**, Kubernetes'te çalıştırabileceğiniz en küçük birimdir. Kubernetes container'ı doğrudan çalıştırmaz; container'ı bir Pod'un içine koyar. Bir Pod'daki bütün container'lar:

- **aynı ağ namespace'ini** paylaşır: tek bir IP adresleri vardır ve birbirlerine `localhost` üzerinden ulaşırlar;
- tanımlanmışsa **aynı volume'ları** bağlayabilir;
- **aynı node'da** birlikte zamanlanır, birlikte başlar ve birlikte silinir.

Bu size tanıdık gelmeli: M03'te `podman pod` ile iki container'ı ortak bir ağda çalıştırmış ve `podman kube generate` ile `kind: Pod` YAML'ı üretmiştiniz. Kubernetes Pod'u aynı fikirdir.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web
  labels:
    app: web
spec:
  containers:
  - name: web
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    args: ["serve-hostname", "--http=true", "--port=8080"]
    ports:
    - containerPort: 8080
```

**Açıklama:** `args`, image'ın giriş noktasına (`ENTRYPOINT`) verilen argümanlardır; agnhost image'ının giriş noktası `/agnhost`'tur, burada onun `serve-hostname` alt komutu 8080'de HTTP ile çalıştırılır. Bu uygulama her isteğe kendi host adını, yani Pod'un adını döndürür. `containerPort` bilgi amaçlıdır: container'ın hangi portu dinlediğini belgeler, portu dışarı açmaz. Image'ın `CMD`'sini değiştirmek için `args`, `ENTRYPOINT`'ini değiştirmek için `command` kullanılır.

**Tek ve çok container'lı Pod.** Çoğu Pod tek container'lıdır. Çok container'lı Pod, birbirine sıkı bağlı ve birlikte yaşaması gereken süreçler içindir: ana uygulama ile birlikte çalışan, ör. log taşıyan bir **yardımcı container (sidecar)**. "Web ve veritabanını aynı Pod'a koymak" yanlış bir örnektir: bağımsız ölçeklenmeleri ve güncellenmeleri gerekir.

**Pod geçicidir.** Bir Pod silindiğinde, node'u bozulduğunda veya yeniden oluşturulduğunda **yeni bir Pod** gelir: yeni adı, yeni IP'si olur ve container'ın içinde yazılan dosyalar kaybolur. Bu yüzden:

- Pod IP'sine güvenmeyin, Service kullanın (bölüm 5.10).
- Kalıcı veri için volume ve PVC kullanın (bölüm 5.16).
- Pod'ları tek tek değil, bir denetleyiciyle (Deployment, Job) yönetin.

**Pod aşamaları (phase)** — `kubectl get pod web -o jsonpath='{.status.phase}'`:

| Aşama | Anlamı |
|---|---|
| `Pending` | Pod kabul edildi ama container'lar henüz çalışmıyor: node bekleniyor veya image indiriliyor. |
| `Running` | Pod bir node'a atandı ve en az bir container çalışıyor (veya başlıyor/yeniden başlıyor). |
| `Succeeded` | Bütün container'lar başarıyla (çıkış kodu 0) bitti ve yeniden başlatılmayacak. |
| `Failed` | Bütün container'lar bitti ve en az biri hatayla (sıfırdan farklı çıkış kodu) bitti. |
| `Unknown` | Pod'un durumu alınamıyor (çoğunlukla node ile iletişim kopmuştur). |

> **Not:** `kubectl get pods` çıktısındaki `STATUS` sütunu aşamadan daha ayrıntılıdır: `ContainerCreating`, `CrashLoopBackOff`, `ImagePullBackOff`, `Completed`, `Error`, `OOMKilled` gibi değerler container düzeyindeki nedenleri gösterir. Bunları bölüm 11'de çözeceksiniz.

**`restartPolicy`** — container bittiğinde kubelet ne yapsın?

| Değer | Davranış | Tipik kullanım |
|---|---|---|
| `Always` (varsayılan) | Container hangi kodla biterse bitsin yeniden başlatılır | Sürekli çalışan uygulamalar (Deployment yalnızca bunu kabul eder) |
| `OnFailure` | Yalnızca hatayla biterse yeniden başlatılır | Job'lar |
| `Never` | Hiç yeniden başlatılmaz | Tek seferlik deneme, Job'lar |

Hep çöken bir container her seferinde biraz daha uzun bir beklemeden sonra yeniden başlatılır; bu bekleme durumuna **`CrashLoopBackOff`** denir. M03'te gördüğünüz kural burada da geçerlidir: container'ın ana süreci (PID 1) biterse container biter.

### 5.7 Namespace

Bir **namespace**, cluster'ı mantıksal bölmelere ayırır. Aynı cluster'ı kullanan ekipler, ortamlar (geliştirme/test) veya uygulamalar kendi namespace'lerinde çalışır.

- **Ad kapsamı:** Bir namespace içinde aynı türden iki nesnenin adı aynı olamaz, ama farklı namespace'lerde aynı ad kullanılabilir (`lab04/web` ve `default/web`).
- **Kapsamı olmayan kaynaklar:** Node, Namespace'in kendisi, PersistentVolume ve StorageClass bir namespace'e ait değildir (cluster kapsamlı). `kubectl api-resources` çıktısındaki `NAMESPACED` sütunu bunu gösterir.
- **Yalıtım değil, düzen:** Namespace tek başına ağ veya güvenlik yalıtımı sağlamaz. Erişim yetkileri (RBAC), kaynak kotaları (ResourceQuota) ve ağ politikaları namespace'e bağlanır; bunları M10 ve M14'te göreceksiniz.

Yeni bir cluster'da hazır gelen namespace'ler:

| Namespace | İçinde ne var |
|---|---|
| `default` | Namespace belirtmediğinizde nesneler buraya gider. |
| `kube-system` | Kubernetes'in kendi bileşenleri (API sunucusu, DNS, kube-proxy). |
| `kube-public` | Herkesin okuyabildiği küçük bilgiler; nadiren kullanılır. |
| `kube-node-lease` | Node'ların "hayattayım" sinyalleri (lease nesneleri). |
| `local-path-storage` | (Yalnızca `kind`) Varsayılan depolama sağlayıcısı. |

```bash
kubectl get namespaces
kubectl create namespace lab04
kubectl get pods -n kube-system
```

> **OpenShift bağlantısı — Project:** OpenShift'te namespace'in kullanıcıya dönük yüzü **`Project`**'tir: aynı namespace'tir, ama ek açıklamalar ve proje şablonuyla gelir. Normal kullanıcılar `kubectl create namespace` yapamaz; `oc new-project lab04` ile proje ister ve proje sahibi olarak yetki alır. Developer Sandbox'ta size hazır bir proje verilir ve yeni proje oluşturamazsınız. OpenShift'te `openshift-` ile başlayan çok sayıda sistem namespace'i göreceksiniz (M06, M09).

### 5.8 Label ve selector

**Label**, bir nesneye iliştirdiğiniz anahtar–değer çiftidir: `app=web`, `tier=frontend`, `env=test`. Kubernetes label'ların anlamını bilmez; onları siz anlamlandırırsınız. **Selector** ise label'lara göre nesne kümesi seçer.

```bash
kubectl get pods --show-labels
kubectl get pods -l app=web
kubectl get pods -l 'app=web,tier!=db'
kubectl label pod web env=test
kubectl label pod web env=prod --overwrite
kubectl label pod web env-
```

**Açıklama:** `--show-labels` label'ları ek sütunda gösterir. `-l app=web` yalnızca o label'a sahip olanları listeler; virgül "ve" anlamındadır, `!=` "eşit değil". `kubectl label` label ekler; var olan bir label'ı değiştirmek için `--overwrite` gerekir; sonuna `-` eklenmiş anahtar (`env-`) label'ı siler.

**Neden bu kadar önemli?** Kubernetes nesneleri birbirini **adla değil label'la** bulur:

- Bir **ReplicaSet/Deployment**, `selector`'ına uyan Pod'ları "benim Pod'larım" diye sayar.
- Bir **Service**, `selector`'ına uyan **ve hazır olan** Pod'lara trafik gönderir.

```mermaid
flowchart LR
    D["Deployment web<br/>selector: app=web"] -.->|sayar ve yönetir| P1
    D -.-> P2
    S["Service web<br/>selector: app=web"] -->|trafik| P1
    S --> P2
    P1["Pod<br/>labels: app=web"]
    P2["Pod<br/>labels: app=web"]
    P3["Pod<br/>labels: app=debug"]
```

Yukarıdaki `app=debug` label'lı Pod ne Deployment tarafından sayılır ne de Service'ten trafik alır. LAB-04-04'te bir Pod'un label'ını değiştirip bunu canlı göreceksiniz: Pod Service'ten düşer **ve** ReplicaSet eksik kalan sayıyı tamamlamak için yeni bir Pod açar.

**Label ile annotation farkı.** **Açıklama (annotation)** da anahtar–değerdir ama seçimde kullanılmaz; insanlar ve araçlar için bilgi taşır: değişikliğin nedeni, sahibin iletişim bilgisi, bir aracın ayarı. Örnek: `kubectl annotate deployment web kubernetes.io/change-cause="image 2.68.0"`.

> **İpucu:** Tutarlı bir label şeması seçin ve her yerde kullanın. Kubernetes'in önerdiği ortak label'lar `app.kubernetes.io/name`, `app.kubernetes.io/component`, `app.kubernetes.io/part-of` gibi adlardır. Bu modülde okunabilirlik için kısa `app: web` biçimi kullanılır.

### 5.9 ReplicaSet ve Deployment

**ReplicaSet**, "bu şablondan her zaman N tane Pod çalışsın" der. Pod sayısı azalırsa (Pod silindi, node bozuldu) yenisini oluşturur, fazlaysa siler. Ama ReplicaSet'i doğrudan neredeyse hiç yazmazsınız; onu bir **Deployment** yönetir.

**Deployment** ReplicaSet'in üstüne sürüm yönetimi ekler: image'ı değiştirdiğinizde yeni bir ReplicaSet oluşturur, yeni Pod'ları kademeli olarak artırıp eskileri azaltır (yuvarlanan güncelleme) ve eski ReplicaSet'i geri alma için saklar.

```text
Deployment web            (siz yönetirsiniz: image, replicas)
  └── ReplicaSet web-7c9f8d6b5c   (Deployment oluşturur; şablonun bir sürümü)
        ├── Pod web-7c9f8d6b5c-abcde
        ├── Pod web-7c9f8d6b5c-fghij
        └── Pod web-7c9f8d6b5c-klmno
```

Adlara dikkat edin: ReplicaSet adı Deployment adı + şablonun özet değeri (hash); Pod adı ReplicaSet adı + rastgele ek. Her Pod'un `metadata.ownerReferences` alanı sahibi olan ReplicaSet'i, ReplicaSet'inki Deployment'ı gösterir.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
```

**Okuma:**

- `spec.replicas`: istenen Pod sayısı.
- `spec.selector.matchLabels`: Deployment'ın hangi Pod'ları kendisininki sayacağı. **`spec.template.metadata.labels` ile eşleşmek zorundadır**; eşleşmezse API sunucusu nesneyi reddeder (`selector does not match template labels`).
- `spec.template`: Oluşturulacak Pod'ların şablonu. İçi, bölüm 5.6'daki Pod'un `metadata` + `spec` kısmıyla aynıdır.

**Günlük işlemler:**

```bash
kubectl apply -f web-deployment.yaml
kubectl get deploy,rs,pods -l app=web
kubectl scale deployment web --replicas=5
kubectl set image deployment/web web=registry.k8s.io/e2e-test-images/agnhost:2.67.0
kubectl rollout status deployment/web
kubectl rollout history deployment/web
kubectl rollout undo deployment/web
```

**Açıklama:** `scale` kopya sayısını değiştirir. `set image deployment/web web=IMAGE` Deployment'taki `web` adlı container'ın image'ını değiştirir ve yeni bir yuvarlanan güncelleme başlatır. `rollout status` güncelleme bitene kadar bekler ve sonucu yazar. `rollout history` sürüm geçmişini, `rollout undo` bir önceki sürüme dönüşü sağlar.

> **Uyarı — bildirimsel tutarlılık:** `kubectl scale` veya `kubectl set image` ile yaptığınız değişiklik YAML dosyanızda yoktur. Bir sonraki `kubectl apply -f` dosyadaki değeri geri getirir. Kalıcı değişikliği **dosyada** yapın, sonra `apply` edin. Buyurgan komutları deneme ve acil durum için kullanın.

> **Not:** Bir Deployment'ın Pod'unu `kubectl edit pod` ile düzenlemek kalıcı değildir: Pod silindiğinde ReplicaSet onu şablondaki haliyle yeniden oluşturur. Değişikliği Deployment'ta yapın. Güncelleme stratejileri (`RollingUpdate`, `Recreate`, `maxSurge`, `maxUnavailable`) M07'de.

### 5.10 Service türleri

Pod'lar gelip gider, IP'leri değişir. Bir istemci "web uygulamasına" nasıl güvenilir şekilde ulaşır? **Service**, bir Pod grubuna **sabit bir ad** ve **sabit bir sanal IP (ClusterIP)** verir ve gelen trafiği selector'ına uyan **hazır** Pod'lara dağıtır.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: 8080
```

**`port` ile `targetPort`:** `port`, istemcilerin Service'e bağlandığı porttur (`http://web:80`). `targetPort`, trafiğin iletildiği **container portudur** (uygulamanın gerçekten dinlediği port, burada 8080). Bu ikisini karıştırmak en sık yapılan hatalardan biridir: `targetPort` yanlışsa Service vardır, endpoint'ler vardır, ama bağlantı reddedilir.

**Cluster içi DNS.** Her Service için cluster içi DNS'te bir ad oluşur: `SERVİS.NAMESPACE.svc.cluster.local`. Aynı namespace'teki bir Pod kısa adı (`web`), başka namespace'teki bir Pod `web.lab04` veya tam adı kullanabilir. Bu, M02'de öğrendiğiniz DNS'in cluster içindeki karşılığıdır (DNS sunucusu `kube-system` namespace'indeki CoreDNS'tir).

**Endpoint'ler.** Service'in arkasındaki hazır Pod IP'leri **EndpointSlice** nesnelerinde tutulur:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=web
kubectl describe service web
```

> **Not:** Eski `Endpoints` API'si Kubernetes 1.33'te kullanımdan kaldırılmış (deprecated) olarak işaretlendi; `kubectl get endpoints` hâlâ çalışır ama bir uyarı yazdırır. Yeni kullanım `EndpointSlice`'tır. `kubectl describe service` çıktısındaki `Endpoints:` satırı hızlı bakış için yeterlidir.

**Service türleri:**

| Tür | Kim erişir? | Nasıl? | Tipik kullanım |
|---|---|---|---|
| `ClusterIP` (varsayılan) | Yalnızca cluster içinden | Sanal IP + DNS adı | Uygulamalar arası iletişim (web → API → veritabanı) |
| `NodePort` | Cluster dışından, node IP'si üzerinden | ClusterIP'ye ek olarak her node'da 30000–32767 aralığından bir port açılır | Basit test, kendi yük dengeleyicinizin arkası |
| `LoadBalancer` | Dışarıdan, ayrı bir IP ile | NodePort'a ek olarak bulut sağlayıcısından (veya ortamdaki bir denetleyiciden) harici yük dengeleyici istenir | Bulutta TCP/HTTP uygulamasını dışa açma |
| `ExternalName` | — | Cluster dışındaki bir DNS adına takma ad (CNAME) verir; Pod seçmez | Dış veritabanına cluster içi adla erişim |

```mermaid
flowchart LR
    C["Cluster dışı istemci"] -->|LB IP:80| LB["Harici yük dengeleyici<br/>(LoadBalancer)"]
    C -->|NodeIP:30080| NP["Her node'da NodePort"]
    LB --> NP
    NP --> CIP["ClusterIP<br/>10.96.x.x:80"]
    IC["Cluster içi Pod<br/>curl http://web"] --> CIP
    CIP -->|targetPort 8080| P1["Pod"]
    CIP --> P2["Pod"]
```

> **Not — `kind`'da LoadBalancer:** Yerel `kind` cluster'ında bir bulut sağlayıcısı yoktur. `type: LoadBalancer` bir Service oluşturursanız `EXTERNAL-IP` sütunu `<pending>` olarak kalır. `kind` bunun için `cloud-provider-kind` adlı ayrı bir araç önerir; bu modülde yalnızca LAB-04-08'in isteğe bağlı Ingress adımında kullanılır.

> **OpenShift bağlantısı:** OpenShift'te Service'ler aynıdır. Uygulamayı dışa açmanın olağan yolu NodePort veya LoadBalancer değil, OpenShift router'ı üzerinden çalışan `Route`'tur (M07). Developer Sandbox'ta NodePort ve LoadBalancer kullanımı kısıtlı olabilir (doğrulanmadı).

### 5.11 Ingress kavramı

Service türleri dördüncü katmanda (TCP/UDP) çalışır. Web uygulamalarında genellikle tek bir dış giriş noktasından, **host adına ve URL yoluna göre** farklı uygulamalara yönlendirmek istersiniz: `shop.example.com` → mağaza, `shop.example.com/api` → API. Bunu HTTP katmanında (M02'deki 7. katman) **Ingress** yapar.

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web
spec:
  rules:
  - host: web.m04.test
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web
            port:
              number: 80
```

**Okuma:** `web.m04.test` host adıyla gelen ve yolu `/` ile başlayan istekler `web` Service'inin 80 numaralı portuna gider. `pathType: Prefix` "bu önekle başlayan yollar" demektir (`Exact` tam eşleşme). İsteğe bağlı `spec.ingressClassName` alanı, Ingress'i hangi Ingress denetleyicisinin işleyeceğini seçer; yazılmazsa cluster'daki varsayılan Ingress sınıfı kullanılır.

**İki ayrı parça:**

| Parça | Nedir | Kim sağlar |
|---|---|---|
| `Ingress` kaynağı | Kuralları tarif eden YAML nesnesi | Siz yazarsınız |
| Ingress denetleyicisi (controller) | Kuralları okuyup trafiği gerçekten taşıyan proxy | Cluster yöneticisi kurar |

Cluster'da bir Ingress denetleyicisi **yoksa** Ingress nesnesi oluşturulur ama hiçbir şey olmaz: `ADDRESS` boş kalır, trafik akmaz. Bu durumu LAB-04-08'de bizzat göreceksiniz.

> **Not — Ingress'in geleceği:** Kubernetes projesi Ingress API'sini "dondurulmuş (frozen)" olarak işaretledi: genel kullanımdadır ve kaldırılması planlanmıyor, ama yeni özellik eklenmiyor; yeni özellikler **Gateway API**'ye geliyor. Yaygın kullanılan Ingress NGINX denetleyicisi Kubernetes projesi tarafından Mart 2026'da emekliye ayrıldı (artık güncelleme ve güvenlik düzeltmesi yok). Ingress'i öğrenmek yine de önemlidir: çok sayıda mevcut sistem onu kullanır ve OpenShift onu destekler. Gateway API ileri ağ modülünde (M14).

> **OpenShift bağlantısı — Route:** OpenShift'in kendi HTTP dışa açma kaynağı **`Route`**'tur ve Ingress'ten önce vardı; OpenShift router'ı (HAProxy tabanlı Ingress denetleyicisi) hazır kurulu gelir. OpenShift'te bir `Ingress` oluşturduğunuzda OpenShift ondan **otomatik olarak bir `Route` üretir** ve yaşam döngüsünü yönetir. Bunun için `spec.rules[].host` **zorunludur**. TLS türü `route.openshift.io/termination` açıklamasıyla seçilir. `Route` ayrıntısı M07'de.

### 5.12 ConfigMap ve Secret

Aynı image'ı geliştirme, test ve üretimde kullanmak istersiniz; değişen yalnızca yapılandırmadır (veritabanı adresi, karşılama metni, özellik bayrakları). Yapılandırmayı image'ın içine gömmek her ortam için ayrı image demektir. Kubernetes'te yapılandırma image'dan ayrılır:

- **ConfigMap:** Gizli olmayan yapılandırma (anahtar–değer çiftleri veya bütün dosyalar).
- **Secret:** Parola, token, sertifika gibi hassas veri.

```bash
kubectl create configmap web-config --from-literal=GREETING="Merhaba M04" --from-literal=LOG_LEVEL=info
kubectl create secret generic db-secret --from-literal=DB_USER=app --from-literal=DB_PASSWORD='lab-parolasi-123'
```

Bir Pod bunları iki yolla kullanır:

```yaml
spec:
  containers:
  - name: web
    image: registry.access.redhat.com/ubi10/httpd-24:10.3
    env:
    - name: GREETING                  # one key as an environment variable
      valueFrom:
        configMapKeyRef:
          name: web-config
          key: GREETING
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: db-secret
          key: DB_PASSWORD
    envFrom:
    - configMapRef:                   # every key as an environment variable
        name: web-config
    volumeMounts:
    - name: config-files
      mountPath: /etc/web-config      # every key becomes a file here
      readOnly: true
  volumes:
  - name: config-files
    configMap:
      name: web-config
```

| Yol | Nasıl görünür | Değişince ne olur? |
|---|---|---|
| Ortam değişkeni (`env`, `envFrom`) | `printenv GREETING` | Çalışan container'da **değişmez**; Pod yeniden oluşturulunca (ör. `kubectl rollout restart`) yeni değer gelir. |
| Volume (dosya) | Her anahtar bir dosya: `/etc/web-config/GREETING` | kubelet dosyaları bir süre sonra **günceller** (anında değil). `subPath` ile bağlanan dosyalar güncellenmez. Uygulamanın dosyayı yeniden okuması gerekir. |

> **Uyarı — Secret şifreli değildir:** Secret'taki değerler varsayılan olarak yalnızca **base64 ile kodlanır**; base64 bir şifreleme değildir, herkes tek komutla çözebilir: `kubectl get secret db-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d`. Secret'ın ConfigMap'ten farkı şudur: ayrı erişim yetkileriyle korunabilir, `kubectl describe` çıktısında değerleri gösterilmez ve cluster yöneticisi yapılandırırsa etcd'de şifreli saklanabilir (bekleyen veri şifrelemesi, encryption at rest). Secret değerlerini Git'e koymayın, loglara yazmayın; okuma yetkisini kısıtlayın. Harici sır yönetimi (Vault, External Secrets) ileri modüllerde.

> **İpucu:** Manifest'te değerleri base64'e elle çevirmek yerine `stringData` alanını kullanabilirsiniz; API sunucusu onu sizin için kodlayıp `data` alanına yazar. Yine de bu dosya düz metin parola içerir; repoya koymayın.

### 5.13 Sağlık kontrolleri (probe)

Container'ın süreci çalışıyor diye uygulamanın sağlıklı olduğu söylenemez: kilitlenmiş, veritabanına bağlanamamış veya henüz ısınmamış olabilir. **Probe**'lar, kubelet'in container'ı düzenli olarak sınamasını sağlar.

| Probe | Sorusu | Başarısız olursa |
|---|---|---|
| **Hazır olma (readiness)** | "Trafik almaya hazır mısın?" | Pod **Service endpoint'lerinden çıkarılır**; yeniden başlatılmaz. Hazır olunca geri eklenir. `READY` sütunu `0/1` olur. |
| **Canlılık (liveness)** | "Hâlâ yaşıyor musun, yoksa kilitlendin mi?" | Container **yeniden başlatılır**; `RESTARTS` artar. |
| **Başlangıç (startup)** | "Açılışını bitirdin mi?" | Başarılı olana kadar diğer iki probe çalışmaz; süre dolarsa container yeniden başlatılır. Yavaş açılan uygulamalar içindir. |

Sınama yöntemleri: `httpGet` (HTTP isteği; 200–399 arası kod başarı), `tcpSocket` (port açık mı), `exec` (container içinde komut; çıkış kodu 0 başarı), `grpc`.

```yaml
    readinessProbe:
      httpGet:
        path: /ready.html
        port: 8080
      periodSeconds: 5
    livenessProbe:
      httpGet:
        path: /healthz
        port: 8080
      initialDelaySeconds: 3
      periodSeconds: 3
      failureThreshold: 3
```

**Ayarlar:** `initialDelaySeconds` ilk sınamadan önceki bekleme (varsayılan 0), `periodSeconds` sınama aralığı (varsayılan 10), `timeoutSeconds` yanıt için bekleme süresi (varsayılan 1), `failureThreshold` kaç ardışık başarısızlıktan sonra "başarısız" sayılacağı (varsayılan 3).

> **Uyarı — yanlış liveness probe kendi kendine kesinti üretir:** Liveness probe'u yanlış yola, yanlış porta veya çok kısa zaman aşımına ayarlarsanız kubelet sağlıklı container'ı sürekli öldürür ve Pod `CrashLoopBackOff`'a düşer. Liveness probe'u dış bağımlılıklara (veritabanı) bağlamayın: veritabanı yavaşladığında bütün uygulama Pod'larınız aynı anda yeniden başlar. Kural: **readiness** "şu an trafik verebilir miyim?", **liveness** "kendimi yeniden başlatmadan düzelemeyecek kadar bozuk muyum?".

### 5.14 Kaynak istek ve limitleri

Her container için CPU ve bellek iki değerle tarif edilir:

```yaml
    resources:
      requests:
        cpu: 100m
        memory: 64Mi
      limits:
        cpu: 500m
        memory: 128Mi
```

| | `requests` (istek) | `limits` (sınır) |
|---|---|---|
| Ne için? | **Zamanlama:** zamanlayıcı, istekleri karşılayacak boş kapasitesi olan node'u seçer. | **Üst sınır:** container bundan fazlasını kullanamaz. |
| Aşılırsa? | İstek bir garanti tabanıdır; container daha fazla kullanabilir (limit varsa limite kadar). Hiçbir node'da yer yoksa Pod `Pending` kalır (`Insufficient cpu`). | **CPU:** container kısılır (CPU throttling), yavaşlar ama öldürülmez. **Bellek:** container çekirdek tarafından öldürülür → `OOMKilled` (çıkış kodu 137), sonra `restartPolicy`'ye göre yeniden başlatılır. |

**Birimler:**

- **CPU:** `1` = bir CPU çekirdeği (vCPU). `100m` = 100 milicore = 0,1 çekirdek. `0.5` ile `500m` aynıdır.
- **Bellek:** `Mi` (mebibayt, 1024²), `Gi` (gibibayt, 1024³). `M` ve `G` 1000 tabanlıdır; karıştırmamak için `Mi`/`Gi` kullanın. Küçük `m` bellekte "mili" demektir; `128m` bellek yazmak neredeyse sıfır bayt demektir, sık yapılan bir yazım hatasıdır.

> **Uyarı:** `limits` değeri `requests`'ten küçük olamaz; API sunucusu böyle bir Pod'u reddeder. Yalnızca `limits` yazarsanız, `requests` aynı değere eşitlenir.

**Hizmet kalitesi sınıfı (Quality of Service, QoS)** — bir cümleyle: Kubernetes her Pod'a istek/limit tanımına göre bir sınıf verir (`Guaranteed`: her container'da istek = limit; `Burstable`: en az bir istek veya limit var; `BestEffort`: hiçbiri yok); node'da bellek daraldığında ilk önce `BestEffort`, en son `Guaranteed` Pod'lar çıkarılır. Görmek için: `kubectl get pod NAME -o jsonpath='{.status.qosClass}'`.

> **OpenShift bağlantısı:** OpenShift projelerinde (ve Developer Sandbox'ta) çoğu zaman bir **ResourceQuota** ve **LimitRange** bulunur: istek/limit yazmazsanız varsayılan değerler atanır, kotayı aşan Pod oluşturulamaz. Bu yüzden istek ve limiti alışkanlık olarak her container'a yazın (M08, M10).

### 5.15 Job ve CronJob

Deployment sürekli çalışan uygulamalar içindir; container bitse bile yeniden başlatılır. Bir kez çalışıp bitmesi gereken işler (veritabanı göçü, rapor üretimi, yedek alma) için **Job**, düzenli tekrar eden işler için **CronJob** kullanılır.

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: report
spec:
  completions: 3
  parallelism: 1
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: report
        image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
        command: ["sh", "-c", "echo rapor hazirlaniyor; sleep 3; echo bitti"]
```

| Alan | Anlamı |
|---|---|
| `completions` | Kaç başarılı Pod tamamlanınca Job bitmiş sayılır (varsayılan 1). |
| `parallelism` | Aynı anda en çok kaç Pod çalışır (varsayılan 1). |
| `backoffLimit` | Job "başarısız" sayılmadan önce kaç yeniden deneme yapılır (varsayılan 6). |
| `restartPolicy` | Job'da `Never` veya `OnFailure` olmalıdır (`Always` kabul edilmez). |
| `ttlSecondsAfterFinished` | Bitmiş Job'un kaç saniye sonra otomatik silineceği (isteğe bağlı, önerilir). |

**CronJob**, belirlenen zamanlarda Job oluşturur. Zaman, Linux `cron`'undaki beş alanlı ifadeyle yazılır:

```text
┌───────── dakika (0-59)
│ ┌─────── saat (0-23)
│ │ ┌───── ayın günü (1-31)
│ │ │ ┌─── ay (1-12)
│ │ │ │ ┌─ haftanın günü (0-6, 0 = pazar)
│ │ │ │ │
* * * * *
```

Örnekler: `*/5 * * * *` her beş dakikada; `0 2 * * *` her gece 02:00'de; `0 9 * * 1` her pazartesi 09:00'da.

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: hello
spec:
  schedule: "*/1 * * * *"
  timeZone: "Europe/Istanbul"
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 1
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
          - name: hello
            image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
            command: ["sh", "-c", "date; echo CronJob calisti"]
```

**Açıklama:** `jobTemplate`, her seferinde oluşturulacak Job'un şablonudur. `timeZone` yazılmazsa zaman, control plane'deki denetleyicinin saat dilimine göre yorumlanır. `successfulJobsHistoryLimit` (varsayılan 3) ve `failedJobsHistoryLimit` (varsayılan 1) kaç eski Job'un saklanacağını belirler. CronJob'u geçici olarak durdurmak için `spec.suspend: true`.

### 5.16 PersistentVolume ve PersistentVolumeClaim

Container'ın dosya sistemi geçicidir: Pod silinince içinde yazılan her şey kaybolur (M03'te container için gördüğünüz gibi). Veritabanı, yüklenen dosyalar gibi kalıcı veri için Kubernetes depolamayı üç nesneyle ayırır:

| Nesne | Kim yazar | Benzetme |
|---|---|---|
| `PersistentVolume` (PV) | Yönetici veya otomatik sağlayıcı | Depodaki bir disk |
| `PersistentVolumeClaim` (PVC) | Uygulama geliştiricisi | "Bana 1 GiB, tek node'dan yazılabilir disk lazım" talebi |
| `StorageClass` | Cluster yöneticisi | Disk türü ve onu otomatik üretecek sağlayıcı (dinamik sağlama) |

```mermaid
flowchart LR
    POD["Pod<br/>volumes: persistentVolumeClaim web-data"] --> PVC["PVC web-data<br/>100Mi, ReadWriteOnce"]
    PVC -->|bağlanır: Bound| PV["PV pvc-1a2b...<br/>(otomatik oluşturuldu)"]
    SC["StorageClass standard<br/>(varsayılan)"] -->|dinamik sağlama| PV
    PV --> DISK[("Gerçek depolama<br/>kind: node içindeki bir dizin")]
```

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: web-data
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 100Mi
```

`storageClassName` yazılmadığı için cluster'ın **varsayılan StorageClass**'ı kullanılır. Pod bu talebi `spec.volumes[].persistentVolumeClaim.claimName: web-data` ile bağlar.

**Erişim modları (ad düzeyinde):** `ReadWriteOnce` (RWO — tek node'dan okuma-yazma), `ReadOnlyMany` (ROX — çok node'dan salt okuma), `ReadWriteMany` (RWX — çok node'dan okuma-yazma), `ReadWriteOncePod` (RWOP — yalnızca tek Pod). Hangi modların desteklendiği depolama sağlayıcısına bağlıdır.

> **Not — `kind`'daki depolama:** `kind`, `standard` adında varsayılan bir StorageClass ile gelir. Sağlayıcısı `rancher.io/local-path`'tir: veriyi node container'ının içindeki bir dizinde (`/var/local-path-provisioner`) tutar ve yalnızca `ReadWriteOnce` destekler. `volumeBindingMode: WaitForFirstConsumer` olduğu için PVC, onu kullanan bir Pod oluşturulana kadar `Pending` görünür; bu bir hata değildir. `reclaimPolicy: Delete` olduğu için PVC silinince veri de silinir. Cluster'ı silerseniz bütün veri gider; bu bir öğrenme ortamıdır.

> **OpenShift bağlantısı:** OpenShift'te PVC aynı şekilde yazılır; StorageClass'lar platforma göre değişir (bulut diski, ODF, LVM). OpenShift Local ve Developer Sandbox'ta hangi StorageClass'ın varsayılan olduğunu `kubectl get storageclass` ile görürsünüz. Derinlik M15'te.

---

## 6. Mimari

### Cluster bileşenleri ve bir isteğin yolculuğu

Aşağıdaki diyagram, `kubectl apply -f web-deployment.yaml` komutundan Pod'ların çalışmasına kadar olanları özetler.

```mermaid
sequenceDiagram
    participant U as Siz (kubectl)
    participant A as API sunucusu
    participant E as etcd
    participant C as Deployment ve ReplicaSet denetleyicileri
    participant S as Zamanlayıcı
    participant K as kubelet (node)
    U->>A: Deployment web (replicas 3)
    A->>E: Nesneyi kaydet
    C->>A: Yeni Deployment var → ReplicaSet oluştur
    C->>A: ReplicaSet istenen 3, gerçek 0 → 3 Pod oluştur
    S->>A: Atanmamış 3 Pod → her birine node seç
    K->>A: Bana atanan Pod'lar var
    K->>K: Image çek, container başlat, probe'ları çalıştır
    K->>A: status: Running, Ready
```

Okuma ipuçları:

- Bileşenler birbirine doğrudan emir vermez; hepsi **API sunucusunu izler** ve ona yazar. API sunucusu tek doğruluk kaynağıdır, durumu etcd'de tutar.
- Her denetleyici yalnızca kendi işini yapar: Deployment denetleyicisi ReplicaSet oluşturur, ReplicaSet denetleyicisi Pod oluşturur, zamanlayıcı node atar, kubelet çalıştırır.
- Bir parça geçici olarak dursa bile istenen durum etcd'de kalır; parça geri geldiğinde uzlaştırmaya kaldığı yerden devam eder.

### Nesneler arası ilişki

```mermaid
flowchart LR
    ING["Ingress<br/>host: web.m04.test"] -->|backend| SVC["Service web<br/>selector app=web"]
    SVC -->|EndpointSlice: hazır Pod IP'leri| POD1["Pod<br/>app=web"]
    SVC --> POD2["Pod<br/>app=web"]
    DEP["Deployment web"] -->|sahibi| RS["ReplicaSet web-xxxx"]
    RS -->|sahibi| POD1
    RS --> POD2
    CM["ConfigMap"] -.->|env / dosya| POD1
    SEC["Secret"] -.->|env / dosya| POD1
    PVC["PVC"] -.->|volume| POD1
    PVC --> PV["PV"]
```

Okuma ipuçları:

- **Sahiplik zinciri** (Deployment → ReplicaSet → Pod) `ownerReferences` ile kurulur; üstteki silinince alttakiler de silinir.
- **Trafik zinciri** (Ingress → Service → Pod) **label ve selector** ile kurulur; Service Pod'ları adla değil label'la bulur.
- ConfigMap, Secret ve PVC Pod'a **bağlanır**; Pod silinse de onlar yerinde kalır.
- OpenShift'te zincirin başında Ingress yerine çoğunlukla `Route` bulunur; geri kalanı aynıdır.

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Ortam | Durum | Not |
|---|---|---|
| Podman üzerinde `kind` — Linux (RHEL 10 GCP VM dahil), rootless | Ana yol, `DOCUMENTED` | `kind` belgelerine göre rootless Podman için Podman 3.0+, cgroup v2, `cpu` denetleyicisinin kullanıcı servislerine devredilmesi (`systemd` 252+ ile varsayılan) ve iptables çekirdek modüllerinin ana makinede yüklü olması gerekir; modüller yüklenmezse cluster içi ağ bileşenlerinin çoğu çalışmaz. RHEL 10'da bu modüller `kernel-modules-extra` paketindedir; paket çalışan çekirdekle aynı sürümde kurulmalıdır (LAB-04-01 Adım 1a). Kursun `kind` yapılandırması kube-proxy'yi `nftables` kipinde çalıştırır (`kind`'ın varsayılanı `iptables`; `nftables` Kubernetes v1.31+ için desteklenir); `iptables` kipi yedek yoldur. Sağlayıcıyı seçen ortam değişkeninin adı `KIND_EXPERIMENTAL_PROVIDER`'dır. `nftables` kipi ve SELinux etkinken davranış RHEL 10'da **doğrulanmalı**. |
| Podman üzerinde `kind` — macOS (Podman machine) | Uyumlu (beklenen), `DOCUMENTED` | Rootless mu rootful mu gerektiği resmî belgelerde açık değil (doğrulanmalı). Podman machine'e yeterli bellek verilmelidir. |
| Podman üzerinde `kind` — Windows (Podman machine, WSL2) | Uyumlu (koşullu), `DOCUMENTED` | Komutlar WSL2 içindeki bir Linux dağıtımında, Linux ikilileriyle çalıştırılır. Podman Desktop belgelerine göre Podman machine rootful olmalı. WSL2'den Podman machine'e bağlanma yolu doğrulanmalı. |
| Docker üzerinde `kind` | Uyumlu | `kind`'ın birincil sağlayıcısıdır. Kurs Docker kurulumunu anlatmaz. |
| `minikube` | Alternatif | Lablar standart Kubernetes nesneleri kullandığı için çoğu adım çalışır; cluster kurulumu, NodePort erişimi ve Ingress adımları farklıdır. Doğrulanmadı. |
| ENV-00 Developer Sandbox | Yedek yol, kısıtlı | Aşağıdaki tablo. |
| ENV-01 OpenShift Local | Uyumlu | `developer` kullanıcısıyla Namespace yerine `oc new-project`; NodePort ve Ingress davranışı OpenShift'e özgü. Doğrulanmadı. |

> **Uyarı — öğrenme cluster'ı üretim değildir:** `kind`, Kubernetes'in kendisini test etmek ve yerel geliştirme için tasarlanmıştır. Tek node, yedeksiz etcd, node içinde duran veri ve gevşek güvenlik varsayılanlarıyla üretimde **kullanılmaz**. Burada öğrendiğiniz nesneler üretimde aynıdır; cluster'ın kendisi değildir.

**Developer Sandbox'ta (ENV-00) yapılamayanlar ve farklar** (hiçbiri henüz Sandbox'ta denenmedi; doğrulanmadı):

| Lab adımı | ENV-02 (`kind`) | ENV-00 (Sandbox) |
|---|---|---|
| Cluster kurma, `kind` komutları | Var | Yok; hazır cluster'a bağlanırsınız |
| `kubectl get nodes`, `kube-system` Pod'larını görme | Var | Yetki yok (beklenen: `Forbidden`) |
| `kubectl create namespace` | Var | Yok; size verilen `<kullanıcı>-dev` projesini kullanırsınız |
| NodePort ile dışarıdan erişim | Var (port eşlemesiyle) | Kısıtlı veya yok |
| `type: LoadBalancer` | `<pending>` | Kotayla engellenmiş olabilir |
| Ingress | İsteğe bağlı denetleyiciyle | Ingress'ten otomatik `Route` üretilir; host adı küme alan adı altında olmalıdır |
| Deployment, Service (ClusterIP), ConfigMap, Secret, probe, Job, CronJob, PVC | Var | Var (kota ve LimitRange dahilinde) |
| Container kullanıcısı | Image'daki kullanıcı (agnhost ve ubi-minimal root, httpd UID 1001) | Rastgele UID; lab image'ları buna uygun seçildi |

**Sürüm uyumu:**

- `kubectl`, API sunucusundan en fazla bir alt sürüm eski veya yeni olmalıdır. `kind` v0.33.0'ın varsayılanı Kubernetes v1.37.0'dır; `kubectl` v1.37.x ile tam uyumludur. OpenShift sürümleri şu Kubernetes sürümlerine dayanır: **4.22 → Kubernetes 1.35; 5.0 → Kubernetes 1.36**. `kubectl` v1.37, OpenShift 5.0 ile kural içindedir (fark 1), OpenShift 4.22 ile değildir (fark 2). ENV-00 ve ENV-01'de cluster'ın web console'undaki **?** → **Command Line Tools** sayfasından cluster'la eşleşen `oc` (ve `kubectl`) istemcisini indirin; ya da komutlarda `kubectl` yerine `oc` yazın.
- Bu modüldeki API sürümleri (`v1`, `apps/v1`, `batch/v1`, `networking.k8s.io/v1`) Kubernetes 1.34–1.37 ve OpenShift 4.22/5.0'da geçerlidir. Eski belgelerde görebileceğiniz `extensions/v1beta1` (Ingress, Deployment) ve `batch/v1beta1` (CronJob) sürümleri artık yoktur.
- `kubectl get endpoints` Kubernetes 1.33'ten beri uyarı yazdırır; `EndpointSlice` kullanın.

## 8. Uygulamalı Çalışma

Labları sırayla yapın. LAB-04-01 cluster'ı, LAB-04-02 `lab04` namespace'ini kurar; sonraki lablar ikisini de kullanır. Her lab kendi oluşturduğu iş yüklerini temizlik adımında siler; namespace ve cluster modül sonuna kadar kalır.

| Lab | Başlık | Süre | Tür | Ortam |
|---|---|---|---|---|
| [`LAB-04-01`](labs/LAB-04-01-local-cluster-and-kubectl.md) | Yerel Cluster ve `kubectl` ile İlk Temas | 35 dk | rehberli | ENV-02 (tam) · ENV-00/01 (kurulum yerine giriş) |
| [`LAB-04-02`](labs/LAB-04-02-pods-namespaces-yaml.md) | İlk Pod, Namespace ve YAML Manifest | 35 dk | rehberli | ENV-02 · ENV-00 (Namespace adımı atlanır) · ENV-01 |
| [`LAB-04-03`](labs/LAB-04-03-deployments-replicasets.md) | Deployment, ReplicaSet ve Kendini Onarma | 35 dk | rehberli | ENV-02 · ENV-00 · ENV-01 |
| [`LAB-04-04`](labs/LAB-04-04-services-labels-selectors.md) | Service, Label ve Selector | 35 dk | rehberli | ENV-02 (NodePort dahil) · ENV-00/01 (NodePort kısıtlı) |
| [`LAB-04-05`](labs/LAB-04-05-configmap-secret.md) | ConfigMap ve Secret | 30 dk | rehberli | ENV-02 · ENV-00 · ENV-01 |
| [`LAB-04-06`](labs/LAB-04-06-probes-requests-limits.md) | Probe'lar ve Kaynak İstek/Limitleri | 35 dk | rehberli | ENV-02 · ENV-00 · ENV-01 |
| [`LAB-04-07`](labs/LAB-04-07-jobs-cronjobs.md) | Job ve CronJob | 20 dk | rehberli | ENV-02 · ENV-00 · ENV-01 |
| [`LAB-04-08`](labs/LAB-04-08-pvc-and-ingress.md) | PersistentVolumeClaim ve Ingress'e Giriş | 35 dk | rehberli | ENV-02 (Ingress denetleyicisi isteğe bağlı) · ENV-00/01 (Ingress → Route) |
| [`LAB-04-09`](labs/LAB-04-09-fix-broken-manifests-challenge.md) | Challenge: Bozuk Manifest'leri Onarın | 40 dk | challenge | ENV-02 · ENV-00 · ENV-01 |

**Öğrenci başına ortam:** Her öğrencinin kendi bilgisayarında (veya kendi lab VM'inde) kendi `kind` cluster'ı; yedek olarak kendi Developer Sandbox hesabı. Paylaşımlı bir cluster gerekmez.

**İki ders gününe bölme önerisi:** 1. gün bölüm 5.1–5.10 ve LAB-04-01…04; 2. gün bölüm 5.11–5.16, LAB-04-05…08 ve challenge.

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

- **Günlük operasyon:** Bir cluster'a bağlandığınızda alışkanlık haline getirin: `kubectl config current-context` (doğru cluster mı?), `kubectl config view --minify -o jsonpath='{..namespace}'` (varsayılan namespace ne?), `kubectl get pods` (her şey `Running`/`Ready` mi?), `kubectl get events --sort-by=.lastTimestamp | tail` (son olaylar). Değişiklikleri dosyada yapın, `kubectl diff -f dosya.yaml` ile önizleyin, sonra `kubectl apply -f`.
- **Güvenlik:** kubeconfig dosyası bir anahtar gibidir; paylaşmayın, repoya koymayın. Secret base64'tür, şifreleme değildir. Root olarak çalışmayan image'lar seçin (OpenShift bunu zorunlu kılar). Image'ları tag'le, mümkünse digest ile sabitleyin; `latest` kullanmayın (M03). Yerel `kind` cluster'ında cluster-admin olmanız sizi rahatlatmasın: gerçek cluster'larda yalnızca gerektiği kadar yetkiniz olacak (RBAC, M10).
- **Performans:** Her container'a istek ve limit yazın. Bellek limitini uygulamanın gerçek ihtiyacının altında tutarsanız `OOMKilled`, CPU limitini çok düşük tutarsanız yavaşlama görürsünüz. Ölçüm (`kubectl top`) metrics-server ister; `kind`'da hazır gelmez ve bu modülde gerekmez (M35).
- **Yüksek erişilebilirlik:** Bu modülde yalnızca kavram düzeyinde: birden çok kopya (`replicas`) + readiness probe + Service, tek Pod'un kaybını kullanıcıya hissettirmez. Tek node'lu `kind` cluster'ı node kaybına karşı korumaz. Control plane HA'sı M09'da.
- **Yedekleme:** Bu modülde uygulanmaz. Tek alışkanlık: manifest'lerinizi Git'te tutun; cluster'ı silip yeniden kurduğunuzda `kubectl apply -f dizin/` ile uygulamalar geri gelir. Kalıcı verinin yedeği (OADP) ileri modüllerde.

## 10. Otomasyon

Bu modülde otomasyon aracı kullanılmaz; ilke "önce elle, sonra otomasyon"dur. Ama bildirimsel model zaten otomasyonun temelidir: bütün manifest'lerinizi bir dizinde toplarsanız uygulamanın tamamı tek komutla kurulur ve silinir.

```bash
kubectl apply -f ~/m04/mini-proje/
kubectl delete -f ~/m04/mini-proje/
```

**Açıklama:** `-f DİZİN` dizindeki bütün `.yaml`, `.yml` ve `.json` dosyalarını uygular (alt dizinler için `-R` eklenir). Dosya adlarını `01-configmap.yaml`, `02-deployment.yaml` gibi numaralandırmak okuyan insana sırayı gösterir.

Sonraki adımlar kursun ilerleyen bölümlerinde: manifest'leri ortamlara göre özelleştirme (Kustomize, Helm), manifest'lerin Git'ten otomatik uygulanması (GitOps, OpenShift GitOps — M29) ve image üretiminin pipeline'a taşınması (M28). Bugün Git'te tuttuğunuz her manifest yarın GitOps'un girdisidir.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

### Teşhis sırası: get → describe → logs → events

Neredeyse her sorun aynı dört adımla çözülür:

1. **`kubectl get pods`** → `STATUS`, `READY`, `RESTARTS` sütunları ne diyor?
2. **`kubectl describe pod POD`** → en alttaki **Events** bölümü. Zamanlama, image çekme, probe ve bağlama hatalarının çoğu burada yazar.
3. **`kubectl logs POD`** → uygulama ne diyor? Container yeniden başladıysa bir önceki çalışmanın logu: `kubectl logs POD --previous`.
4. **`kubectl get events --sort-by=.lastTimestamp`** → namespace'teki bütün son olaylar (Pod'u olmayan sorunlar için de).

### Dört temel akış

**Pod `Pending` kalıyor**

1. `kubectl describe pod POD` → Events: `FailedScheduling`?
2. `Insufficient cpu` / `Insufficient memory` → istekleri (`requests`) küçültün veya kapasite ekleyin.
3. `pod has unbound immediate PersistentVolumeClaims` veya PVC `Pending` → `kubectl get pvc`, `kubectl describe pvc`.
4. `kind`'da node `Ready` mi? → `kubectl get nodes`.

**`ImagePullBackOff` / `ErrImagePull`**

1. `kubectl describe pod POD` → Events'teki tam hata: `not found` (yanlış ad veya tag), `unauthorized` (özel registry, kimlik bilgisi yok), `toomanyrequests` (hız sınırı), zaman aşımı (ağ).
2. Image adını ve tag'ini karakter karakter kontrol edin; registry'de var mı?
3. Ana makinede `podman pull IMAGE` deneyin; orada da çekilemiyorsa sorun cluster'da değildir.

**`CrashLoopBackOff`**

1. `kubectl logs POD --previous` → uygulama neden çıktı?
2. `kubectl describe pod POD` → `Last State: Terminated`, `Reason` (`Error`, `OOMKilled`, `Completed`) ve `Exit Code`. 137 genellikle bellek limitini veya `SIGKILL`'i, 1 uygulama hatasını gösterir.
3. Events'te `Liveness probe failed` var mı? → probe yolu, portu ve süreleri doğru mu?
4. Eksik ConfigMap/Secret → durum `CreateContainerConfigError` olur, Events'te `not found` yazar.

**Service'e erişilemiyor**

1. Pod'lar `Ready` mi? → `kubectl get pods -l app=web` (`READY 1/1`).
2. Service'in endpoint'i var mı? → `kubectl describe svc web` (`Endpoints:` boşsa selector Pod label'larıyla eşleşmiyordur veya Pod'lar hazır değildir).
3. Selector'ı ve label'ları yan yana koyun: `kubectl get svc web -o jsonpath='{.spec.selector}'` ve `kubectl get pods --show-labels`.
4. `targetPort` container'ın dinlediği portla aynı mı? → `kubectl get svc web -o yaml`, Deployment'taki `containerPort` ve uygulamanın gerçekten dinlediği port.
5. Cluster içinden deneyin: `kubectl exec client -- curl -sv http://web` (LAB-04-04'teki test Pod'u).

### Belirti tablosu

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `No resources found in default namespace.` ama kaynağı oluşturdunuz | Yanlış namespace veya yanlış context | `kubectl config current-context`; `kubectl get pods -A \| grep AD` | `-n NAMESPACE` veya `kubectl config set-context --current --namespace=...` |
| `The connection to the server localhost:8080 was refused` | `kubectl` bir kubeconfig bulamıyor | `ls ~/.kube/config`; `echo $KUBECONFIG` | Cluster'ı oluşturun veya `kind export kubeconfig --name m04` |
| `error: error parsing x.yaml: error converting YAML to JSON: yaml: line N: ...` | YAML sözdizimi: sekme, girinti, eksik boşluk | Dosyayı N. satır civarında inceleyin; `grep -n $'\t' x.yaml` sekme içeren satırları numarasıyla gösterir (`cat -et x.yaml` de sekmeleri `^I` olarak gösterir; GNU'ya özgü `cat -A` macOS'ta yoktur) | Sekmeleri boşlukla değiştirin, girintiyi düzeltin |
| `strict decoding error: unknown field "spec.template.spec.ports"` | Alan yanlış düzeye yazılmış (girinti) veya yazım hatası | `kubectl explain deployment.spec.template.spec.containers.ports` | Alanı doğru düzeye taşıyın |
| `selector does not match template labels` | Deployment `selector` ile şablon label'ları farklı | Dosyada iki bölümü karşılaştırın | Aynı label'ı yazın |
| `ImagePullBackOff` | Yanlış image adı/tag, özel registry, hız sınırı | `kubectl describe pod` | Image'ı düzeltin; ana makinede `podman pull` ile sınayın |
| `CrashLoopBackOff` | Uygulama hemen çıkıyor, yanlış liveness probe, eksik yapılandırma | `kubectl logs --previous`; `describe` | Kök nedene göre |
| `CreateContainerConfigError` | Başvurulan ConfigMap/Secret veya anahtarı yok | `kubectl describe pod` (Events: `configmap "x" not found`) | Kaynağı oluşturun veya adı düzeltin |
| `OOMKilled`, çıkış kodu 137 | Bellek limiti aşıldı | `kubectl describe pod` (`Last State`) | Limiti gerçek ihtiyaca göre artırın veya uygulamayı düzeltin |
| Pod `Running` ama `READY 0/1` | Readiness probe başarısız | `kubectl describe pod` (`Readiness probe failed`) | Probe yolunu/portunu veya uygulamayı düzeltin |
| Service var, `Endpoints: <none>` | Selector–label uyuşmazlığı veya hazır Pod yok | `kubectl describe svc`; `kubectl get pods --show-labels` | Selector'ı veya label'ları düzeltin |
| `curl: (7) Failed to connect` (Service'e) ama endpoint'ler var | `targetPort` yanlış | `kubectl get svc -o yaml`; container portu | `targetPort`'u düzeltin |
| `EXTERNAL-IP <pending>` | `kind`'da LoadBalancer sağlayan bir şey yok | `kubectl get svc` | Beklenen; NodePort veya `port-forward` kullanın |
| Ana makineden `localhost:30080`'e bağlanılamıyor | `kind` yapılandırmasında port eşlemesi yok veya `nodePort` farklı | `podman port m04-control-plane`; `kubectl get svc` | Cluster'ı LAB-04-01'deki yapılandırmayla oluşturun; `nodePort: 30080` |
| PVC sürekli `Pending` | `kind`'da onu kullanan Pod henüz yok (`WaitForFirstConsumer`) | `kubectl describe pvc` (`waiting for first consumer`) | Beklenen; Pod'u oluşturun |
| `Forbidden` (Sandbox'ta) | O işlem için yetkiniz yok (node, namespace) | `kubectl auth can-i create namespaces` | Bölüm 7'deki tablo; ilgili adımı atlayın |

## 12. Gerçek Hayat Senaryosu

**Durum:** Küçük bir ekip, M03'teki gibi Podman ile bir sunucuda tek container olarak çalışan bir web uygulamasına sahip. Uygulama haftada birkaç kez kilitleniyor; biri fark edip `podman restart` yapana kadar site kapalı kalıyor. Yeni sürüm çıkarmak için container durduruluyor, bu da birkaç dakika kesinti demek. Yapılandırma (karşılama metni, API anahtarı) image'ın içine gömülü. Sizden uygulamayı "üç kopyalı, kendini onaran" hale getirmeniz isteniyor.

**Bu modülle nasıl yaklaşırsınız:**

1. **Image'ı hazırlayın.** Image root olmadan çalışmalı ve tag'li olmalı (M03). Gömülü yapılandırmayı image'dan çıkarın: karşılama metni ortam değişkeninden, API anahtarı bir dosyadan okunsun.
2. **Yapılandırmayı ayırın.** Karşılama metni için `ConfigMap`, API anahtarı için `Secret` (bölüm 5.12). Secret'ı Git'e koymayın.
3. **Deployment yazın.** `replicas: 3`, image tag'i sabit, `requests`/`limits` tanımlı, `readinessProbe` (trafik almaya hazır mı) ve dikkatle ayarlanmış bir `livenessProbe` (kilitlenince yeniden başlat). Kilitlenme sorunu artık bir insanın fark etmesini beklemez: liveness probe başarısız olur, kubelet container'ı yeniden başlatır; bu sırada diğer iki kopya trafiği taşır.
4. **Service ekleyin.** `selector: app: web`, `port: 80`, `targetPort: 8080`. İstemciler artık tek tek container IP'lerine değil `web` adına gider.
5. **Dışa açın.** Kubernetes'te Ingress (bir Ingress denetleyicisiyle); OpenShift'te `Route` (M07).
6. **Güncellemeyi deneyin.** Yeni tag ile `kubectl apply` → yuvarlanan güncelleme; readiness probe sayesinde yeni Pod hazır olmadan trafik almaz. Sorun çıkarsa `kubectl rollout undo`.
7. **Kanıtlayın.** Bir terminalde `kubectl get pods -w`, diğerinde bir Pod'u silin; yenisinin geldiğini ve bu sırada `curl` döngüsünün kesilmediğini gösterin.

**Kök neden (tek cümle):** Uygulama, kendisini izleyip yeniden başlatan ve birden fazla kopyayla çalıştıran bir denetleyici olmadan tek container olarak çalıştığı için her kilitlenme ve her güncelleme doğrudan kesintiye dönüşüyordu.

Bu senaryonun OpenShift karşılığını M07 (dağıtım, `Route`) ve M08 (yapılandırma, sorun giderme) modüllerinde yapacaksınız.

## 13. Mini Proje

### "Uygulamanızı Kubernetes'e taşıyın"

M03 mini projesinde hazırladığınız image'ı (`hello-web` veya kendi image'ınız) yerel cluster'ınıza taşıyın ve tek bir `kubectl apply -f` ile kurulabilen bir manifest dizini hazırlayın. Bu proje CAP-00 bitirme projesinin ikinci yarısıdır.

**İstenenler** (`~/m04/mini-proje/` dizini):

1. `01-configmap.yaml` — Karşılama metnini tutan bir ConfigMap.
2. `02-deployment.yaml` — 2 kopyalı bir Deployment: image tag'i sabit (`latest` değil); karşılama metni ConfigMap'ten ortam değişkeni veya dosya olarak geliyor; her container'da `requests` ve `limits`; bir `readinessProbe` ve bir `livenessProbe`.
3. `03-service.yaml` — Uygulamayı cluster içinde `port: 80` üzerinden sunan bir ClusterIP Service.
4. Bütün nesnelerde tutarlı label'lar (ör. `app: mini-proje`).
5. Kısa bir `README.md`: kurulum komutu, doğrulama komutları (`kubectl get pods`, test Pod'undan `curl`), silme komutu.

**Kendi image'ınızı `kind`'a yükleme (doğrulanmalı):** `kind` cluster'ı image'ları kendi içinden çeker; ana makinenizdeki Podman image'larını kendiliğinden görmez. Image'ınız bir registry'de (ör. quay.io) herkese açıksa doğrudan adıyla kullanın. Yalnızca yerelde duruyorsa bir arşive kaydedip cluster'a yükleyin:

```bash
podman save -o hello-web.tar localhost/hello-web:v1
kind load image-archive hello-web.tar --name m04
```

**Açıklama:** `podman save` image'ı bir tar arşivine yazar; `kind load image-archive` arşivi cluster'ın node'una yükler. Manifest'te image adını yüklediğiniz adla aynen yazın (`localhost/hello-web:v1`) ve `imagePullPolicy: IfNotPresent` ekleyin; böylece kubelet image'ı internetten çekmeye çalışmaz. Bu akışın Podman sağlayıcısıyla çalışması henüz denenmedi.

**M03 image'ınız yoksa:** `registry.access.redhat.com/ubi10/httpd-24:10.3` image'ını kullanın ve karşılama metnini ConfigMap'ten `/var/www/html/index.html` olarak bağlayın (LAB-04-05'teki yöntem).

**Değerlendirme ölçütleri:** çalışırlık (`kubectl apply -f ~/m04/mini-proje/` sonrası bütün Pod'lar `Ready`, test Pod'undan `curl http://SERVİS` yanıt veriyor), bildirimsel bütünlük (elle yapılmış hiçbir değişiklik yok; dizin silinip yeniden uygulanınca aynı sonuç), label tutarlılığı (Deployment selector, şablon label'ları ve Service selector uyumlu), probe doğruluğu (probe'lar gerçekten var olan bir yola/porta bakıyor; liveness bir dış bağımlılığa bağlı değil). Ayrıntılı ölçütler eğitmendedir.

**Temizlik:** `kubectl delete -f ~/m04/mini-proje/` (dizini CAP-00 için saklayın).

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) — 53 soru: çoktan seçmeli, gerekçeli doğru/yanlış, kısa cevap, YAML ve çıktı okuma (hata bulma), komut yazma, dört uygulamalı görev, iki sorun giderme senaryosu. Konular: bileşenler ve uzlaştırma döngüsü, Deployment/ReplicaSet/Pod, Service ve selector, ConfigMap/Secret, probe'lar, `requests`/`limits` ve QoS, Job/CronJob, PV/PVC/StorageClass, Ingress ve Route. Kısa sınav için cevap anahtarı 15 soruluk bir çekirdek set önerir.
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) — `kubectl` komutları, nesne tablosu, probe/istek/limit/QoS, Pod durumuna göre teşhis tablosu (Pending, ImagePullBackOff, CrashLoopBackOff, CreateContainerConfigError, endpoint yok), OpenShift ve sürüm kayması notu.
- **Challenge lab:** [`LAB-04-09`](labs/LAB-04-09-fix-broken-manifests-challenge.md) — beş kasıtlı hatayı rehbersiz bulup düzeltme ve her biri için kök nedeni yazma.
- **Mülakat soruları:** Quiz'in H bölümünde sekiz soru vardır: uzlaştırma ve istenen durum, Deployment ile Pod, Service selector ve EndpointSlice, probe'lar, QoS, `WaitForFirstConsumer`, Ingress ile Route, `kubectl` sürüm kayması.

## 15. Kaynaklar

Doğrulama tarihi: 2026-12-07. Kubernetes belgelerinin içerik doğrulamaları `kubernetes/website` deposunun ana dalındaki kaynak dosyalardan yapıldı.

**`kind` ve yerel cluster**

- `kind` sürümleri (v0.33.0, varsayılan düğüm image'ı v1.37.0 ve digest'i, önceden üretilmiş düğüm image'ları): <https://github.com/kubernetes-sigs/kind/releases>
- `kind` hızlı başlangıç (kurulum komutları, `KIND_EXPERIMENTAL_PROVIDER`, `kind-<ad>` context'i, `extraPortMappings`, `kind load`): <https://kind.sigs.k8s.io/docs/user/quick-start/>
- `kind` rootless (Podman 3.0+, cgroup v2, `Delegate=yes`, iptables modülleri, `systemd-run --scope --user`, ayrıcalıklı port): <https://kind.sigs.k8s.io/docs/user/rootless/>
- `kind` yapılandırma (`networking.kubeProxyMode`: varsayılan `iptables`, `nftables` Kubernetes v1.31+): <https://kind.sigs.k8s.io/docs/user/configuration/>
- RHEL 10 ağ planlaması (iptables, ip6tables, ipset, ebtables çekirdek modülleri `kernel-modules-extra` paketinde): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/plan-networking>; RHEL 10.2'de `nft_compat`/`xt_CT` taşınması: <https://github.com/openshift/microshift/pull/7069>
- `kind` bilinen sorunlar (`kubectl` sürüm kayması, inotify sınırları): <https://kind.sigs.k8s.io/docs/user/known-issues/>
- `kind` Ingress kılavuzu (cloud-provider-kind v0.9.0+ ile yerleşik Ingress desteği): <https://kind.sigs.k8s.io/docs/user/ingress/>
- `kind` LoadBalancer kılavuzu: <https://kind.sigs.k8s.io/docs/user/loadbalancer/>
- `kind` varsayılan StorageClass tanımı (`standard`, `rancher.io/local-path`, `WaitForFirstConsumer`, `Delete`): <https://github.com/kubernetes-sigs/kind/blob/main/pkg/build/nodeimage/const_storage.go>
- cloud-provider-kind (v0.12.0, kurulum, `--enable-lb-port-mapping`, macOS/Windows/rootless notları): <https://github.com/kubernetes-sigs/cloud-provider-kind>
- Podman Desktop, `kind` için Windows'ta rootful Podman machine: <https://podman-desktop.io/docs/kind/configuring-podman-for-kind-on-windows>

**Kubernetes**

- `kubectl` kurulumu (Linux, macOS, Windows) ve bir alt sürüm kuralı: <https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/>, <https://kubernetes.io/docs/tasks/tools/install-kubectl-macos/>, <https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/>
- Kararlı sürüm değeri (v1.37.3): <https://dl.k8s.io/release/stable.txt>
- Sürüm kayması politikası: <https://kubernetes.io/releases/version-skew-policy/>
- Kubernetes bileşenleri: <https://kubernetes.io/docs/concepts/overview/components/>
- Nesne yönetimi (buyurgan ve bildirimsel): <https://kubernetes.io/docs/concepts/overview/working-with-objects/object-management/>
- `kubectl` başvuru: <https://kubernetes.io/docs/reference/kubectl/>
- Pod ve Pod yaşam döngüsü: <https://kubernetes.io/docs/concepts/workloads/pods/>, <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/>
- Namespace: <https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/>
- Label ve selector, annotation, önerilen label'lar: <https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/>, <https://kubernetes.io/docs/concepts/overview/working-with-objects/annotations/>, <https://kubernetes.io/docs/concepts/overview/working-with-objects/common-labels/>
- ReplicaSet ve Deployment: <https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/>, <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- Service ve cluster içi DNS: <https://kubernetes.io/docs/concepts/services-networking/service/>, <https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/>
- EndpointSlice ve `Endpoints` API'sinin kullanımdan kaldırılması: <https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/>, <https://kubernetes.io/blog/2025/04/24/endpoints-deprecation/>
- Ingress (API'nin dondurulması, `ingressClassName`): <https://kubernetes.io/docs/concepts/services-networking/ingress/>
- Ingress NGINX'in emekliye ayrılması: <https://kubernetes.io/blog/2025/11/11/ingress-nginx-retirement/>, <https://kubernetes.io/blog/2026/01/29/ingress-nginx-statement/>
- ConfigMap ve Secret: <https://kubernetes.io/docs/concepts/configuration/configmap/>, <https://kubernetes.io/docs/concepts/configuration/secret/>
- Probe'lar: <https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/>, <https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/>
- Kaynak yönetimi ve QoS: <https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/>, <https://kubernetes.io/docs/concepts/workloads/pods/pod-qos/>
- Job ve CronJob (`backoffLimit` varsayılan 6, geçmiş sınırları 3/1, `timeZone`): <https://kubernetes.io/docs/concepts/workloads/controllers/job/>, <https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/>
- PersistentVolume, StorageClass: <https://kubernetes.io/docs/concepts/storage/persistent-volumes/>, <https://kubernetes.io/docs/concepts/storage/storage-classes/>

**Image'lar**

- agnhost (alt komutlar `serve-hostname`, `liveness`, `netexec`): <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/README.md>; image etiketleri `registry.k8s.io/e2e-test-images/agnhost` (2.68.0 için amd64/arm64 manifest'i 2026-12-07'de kontrol edildi)
- Red Hat httpd container image belgesi (`/var/www`, port 8080): <https://github.com/sclorg/httpd-container>
- `registry.access.redhat.com/ubi10/httpd-24:10.3` ve `ubi10/ubi-minimal:10.3` — etiketlerin varlığı, mimariler, kullanıcı ve port bilgisi registry API'sinden okundu (2026-12-07)
- Red Hat container uyumluluk matrisi (RHEL 10 image'ları için x86-64-v3): <https://access.redhat.com/support/policy/rhel-container-compatibility>

**OpenShift köprüsü**

- OpenShift, Ingress nesnesinden Route oluşturma (`spec.rules[].host` zorunlu, `route.openshift.io/termination`): <https://github.com/openshift/openshift-docs/blob/enterprise-4.22/modules/nw-ingress-creating-a-route-via-an-ingress.adoc> (yayımlanmış hali docs.redhat.com'da "Creating a route through an Ingress object")
- Developer Sandbox koşulları: <https://developers.redhat.com/developer-sandbox>, `versions.yaml` → `developer_sandbox`

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Bütün lablar en az bir kez sahibi tarafından ENV-02'de (RHEL 10 GCP VM, rootless Podman) çalıştırıldı (`evidence/LAB-04-NN/`)
- [ ] En az bir lab macOS (Podman machine) üzerinde denendi
- [ ] ENV-00 uyumluluk satırları Developer Sandbox'ta denendi ve bölüm 7'deki tablo güncellendi
- [ ] Ortam kararı (K-11) mimari karar kaydı olarak yazıldı
- [ ] "Doğrulanmalı" maddeleri (`instructor/field-notes.md` listesi) gerçek çalıştırmada kontrol edildi ve metin güncellendi
- [ ] Eğitmen notları, slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`
