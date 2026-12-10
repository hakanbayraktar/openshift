# M09 — OpenShift Mimarisi

Bu ders notu, Seviye 1'de kullandığınız OpenShift'in kapağını açar: control plane'i oluşturan bileşenleri, bir `oc apply` isteğinin API sunucusundan çalışan container'a kadar izlediği yolu, platformu ayakta tutan Operator modelini (CVO ve ClusterOperator'lar), node'un içini (kubelet, CRI-O, RHCOS) ve node yapılandırmasının Ignition'dan Machine Config Operator'a nasıl devredildiğini anlatır. Bu bir **okuma ve kanıt toplama** modülüdür: cluster'da kalıcı hiçbir yapılandırmayı değiştirmezsiniz; her iddiayı bir komut çıktısıyla göstermeyi öğrenirsiniz.

> **Seviye:** Seviye 2 — Orta / Yönetici (seviyenin ilk modülü) · **Süre:** ~6,5 saat (teori 175 dk + lab 170 dk; açılış/kapanış 30 dk ve molalar ayrıca) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** `ENV-01 (GCP VM)` OpenShift Local (kursun ana ortamı: GCP'deki RHEL 10.3 VM `crc-host`; **deneysel — desteklenmiyor**) · `ENV-01 (yerel)` (donanımı yeten öğrenci) · `ENV-00` Developer Sandbox yalnızca LAB-09-02 Bölüm A için · `ENV-04` / `ENV-07` / `ENV-08` yalnızca kayıtlı "çok node" kanıtı olarak (bu ortamları M18'de kurarsınız)
> **Gerekli yetki:** `kubeadmin` (cluster-admin). Yazma işlemleri yalnızca kendi `m09-…` projenizde yapılır. Developer Sandbox'ta cluster-admin olmadığı için bu modülün çoğu Sandbox'ta yapılamaz.
> **Ön koşul modüller:** M04 (Pod, Deployment, Service, API ve bildirimsel model), M06 (`oc`, proje, `-o yaml` / `jsonpath`), M08 (event, log, `oc debug` ile teşhis), M03 (container, Linux namespace ve cgroup), M01 (systemd, `journalctl`)

> **Not — Doğrulama ve bakım:** Komutlar, alan adları ve kavramlar OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/oc`, `openshift/api`, `openshift/machine-config-operator`, `openshift/library-go`, ilgili Operator depolarının, `openshift/etcd`, `crc-org/snc` kaynak kodundan ve kubernetes.io'dan **2026-12-08** tarihinde doğrulandı (teknik inceleme düzeltmeleri dahil). docs.redhat.com otomatik erişime kapalı olduğu için yayımlanmış sayfaların kaynak dosyaları kullanıldı (bölüm 15). Komut çıktılarının **hiçbiri** gerçek bir çalıştırmadan alınmadı; hepsi "Örnek çıktı"dır. Doğrulanamayan maddeler **"doğrulanmalı"** diye işaretlidir.

> **Not — M16 ile ilişki:** M16 (Kurulum Mimarisi) bu modülden önce yazıldı ama bu modülden **sonra** öğretilir. LAB-16-05 aynı nesnelere (statik Pod, tek üyeli etcd, CVO override'ları, capability'ler, `platform=None`) "OpenShift Local üretimden nerede ayrılır?" sorusuyla bakar. M09 aynı nesnelere "bu bileşen ne iş yapar, onu kim başlatır, bozulursa ne olur?" sorusuyla bakar. İki lab aynı komutu kullansa bile aradığınız yanıt farklıdır.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Katmanlar · 5.2 Control plane bileşenleri · 5.3 Statik Pod, Operator, operand, revizyon · 5.4 etcd · 5.5 API'nin yapısı · 5.6 Bir isteğin yolculuğu · 5.7 Admission zinciri · 5.8 Uzlaştırma döngüsü ve lider seçimi · 5.9 Operator modeli: CVO ve ClusterOperator · 5.10 Node'un içi: kubelet, CRI-O, OCI runtime · 5.11 RHCOS · 5.12 Ignition ve MCO · 5.13 Topolojiler · 5.14 4.22 ile 5.0 arasındaki farklar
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

Seviye 1'de OpenShift'i bir **kullanıcı** gibi kullandınız: proje açtınız, uygulama dağıttınız, Route verdiniz, log okudunuz. Bir şey bozulduğunda `oc describe` ve `oc get events` ile Pod düzeyinde teşhis yaptınız (M08). Bu modülde aynı cluster'a bir **yönetici** gözüyle bakıyorsunuz.

Yöneticinin karşılaştığı her arıza sonunda bir bileşene iner:

- "`oc` komutları zaman aşımına uğruyor" → API sunucusu veya etcd.
- "Pod `Pending` kaldı, event yok" → scheduler.
- "Deployment'ı uyguladım ama Pod hiç oluşmadı" → admission (kota, `LimitRange`, SCC) veya controller.
- "Web Console açılmıyor ama `oc` çalışıyor" → `console` veya `authentication` ClusterOperator'ı.
- "Node `NotReady`" → kubelet veya CRI-O.

Bu bileşenlerin ne iş yaptığını, nerede çalıştığını ve kimin tarafından yönetildiğini bilmeyen bir yönetici, belirtiden kök nedene gidemez; yalnızca tahmin eder. Bu modülün sonunda bir isteğin yolunu durak durak çizebilecek ve her durak için "burada olduğunu nasıl kanıtlarım?" sorusunu yanıtlayabileceksiniz.

Modülün haritası:

| Bölüm | Soru | Lab |
|---|---|---|
| 5.1–5.4 | Control plane'de ne var, nerede çalışıyor, onu kim başlatıyor? | LAB-09-01 |
| 5.5–5.8 | Bir istek cluster'ın içinde hangi duraklardan geçiyor? Admission onu nasıl değiştiriyor veya reddediyor? | LAB-09-02, LAB-09-05 |
| 5.9 | Platformu ayakta tutan kim? CVO ve ClusterOperator'lar nasıl okunur? | LAB-09-03 |
| 5.10–5.12 | Node'un içinde ne var? Node neden bir "cihaz" gibi yönetilir? | LAB-09-04 |
| 5.13–5.14 | Üretim topolojileri ve iki sürüm farkı | Quiz, mini proje |

> **Not — Kapsam sınırı:** RBAC, SCC ve kota bu modülde yalnızca istek yolundaki yerleriyle anlatılır; yapılandırmaları M10-A'dadır. Operator kurmak (OLM) M10-B'de, `MachineConfig` uygulamak M45'te, etcd yedeği M19'da, admission webhook yazmak M33-A'da, OVN-Kubernetes veri yolu M14'te, Hosted Control Planes M38'dedir. Bu modülde bunların hiçbirini **yapılandırmazsınız**; yalnızca nerede durduklarını görürsünüz.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Control plane bileşenlerini (kube-apiserver, etcd, kube-scheduler, kube-controller-manager, openshift-apiserver, OAuth bileşenleri) ve her birini yöneten Operator'ı **eşleştirir**; statik Pod olarak çalışan bileşenleri Deployment olarak çalışanlardan **ayırt eder**.
- **H2** — `oc apply` ile gönderilen bir isteğin kimlik doğrulama → yetkilendirme → admission → etcd → controller → scheduler → kubelet → CRI-O yolunu **açıklar** ve her adım için cluster'dan bir kanıt **gösterir**.
- **H3** — Admission zincirinin (mutating → şema doğrulama → validating) bir Pod'u nasıl değiştirdiğini veya reddettiğini çıktıdan **teşhis eder**.
- **H4** — `ClusterVersion` ve `ClusterOperator` durumlarını (`Available`, `Progressing`, `Degraded`, `Upgradeable`; `relatedObjects`) **okur** ve sağlıksız bir Operator'da ilk bakılacak yeri **belirler**.
- **H5** — CVO ile yönetilen platform Operator'larını OLM ile yönetilen eklenti Operator'larından **ayırt eder**; cluster capability kavramını **açıklar**.
- **H6** — Bir node'u `oc debug node`, `crictl`, `systemctl` ve `journalctl` ile **inceler**; kubelet, CRI-O ve RHCOS'un rollerini **ayırt eder**.
- **H7** — Ignition, MCO, `MachineConfig` ve `MachineConfigPool` ilişkisini **açıklar** ve bir node'un hangi rendered yapılandırmada olduğunu **gösterir** (uygulama M45).
- **H8** — HA (3 control plane), compact, SNO, iki node'lu ve Hosted Control Planes topolojilerini bileşen yerleşimi açısından **karşılaştırır**.
- **H9** — 4.22 ile 5.0 cluster'ının tabanını (Kubernetes, CRI-O, RHCOS sürümü) komut çıktısından **karşılaştırır**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Değerlendirme | Mini proje |
|---|---|---|---|---|
| H1 | 5.2, 5.3 | LAB-09-01 | Bileşen ↔ görev eşleştirme | Bileşen sütunu |
| H2 | 5.6 | LAB-09-02 | Adım sıralama; "`Pending` ve event yok" senaryosu | Kanıt tablosu (8 adım) |
| H3 | 5.7 | LAB-09-02, LAB-09-05 | Pod YAML'ından admission izi bulma | "Bozulursa belirti" sütunu |
| H4 | 5.9 | LAB-09-03 | `oc get co` çıktısı yorumu | — |
| H5 | 5.9 | LAB-09-03 | CVO mu OLM mi sınıflandırma | — |
| H6 | 5.10, 5.11 | LAB-09-04 | `crictl` ↔ `oc` eşleme | Node durağı kanıtı |
| H7 | 5.12 | LAB-09-04 | MC → rendered → MCP sıralama | — |
| H8 | 5.13 | — (quiz) | Topoloji ↔ etcd tolerans tablosu | — |
| H9 | 5.1, 5.14 | LAB-09-01, LAB-09-04 challenge | `oc get nodes -o wide` yorumu | — |

## 3. Ön Koşullar

- **Bilgi:** M04'teki Pod, ReplicaSet, Deployment, Service, `EndpointSlice`, bildirimsel model ve uzlaştırma döngüsü; M06'daki `oc login`, proje, `oc get -o yaml`, `-o jsonpath`; M08'deki event okuma ve `oc debug`; M03'teki Linux namespace ve cgroup; M01'deki `systemctl` ve `journalctl`.
- **Ortam:** Çalışan bir OpenShift Local cluster'ı ve `kubeadmin` girişi. Kursun yolu: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md) Faz A–F tamamlanmış, `crc start` en az bir kez çalışmış (M06 LAB-06-07). Pull secret gerekir (M05 5.6.7).
- **Hesap/abonelik:** Ücretsiz Red Hat hesabı ve pull secret. Bu modül ücretli abonelik veya değerlendirme başlatmanızı istemez.
- **Araçlar:** Cluster sürümüyle eşleşen `oc` (`eval $(crc oc-env)`), `grep`, `awk`. `jq` isteğe bağlıdır; hiçbir adım ona bağlı değildir.

> **Uyarı — Maliyet:** `crc-host` VM'i çalıştığı sürece ücretlenir (makine, RHEL PAYG lisansı, disk). Her çalışma oturumunun sonunda `crc stop` çalıştırın ve VM'i durdurun (ENV-01 H.2). Bu modül fiyat vermez.

### 3.1 Ortamınız

| Ortam | Bu modülde ne yapılır | Neden |
|---|---|---|
| `ENV-01 (GCP VM)` — OpenShift Local 5.0.0 (2.65.0) veya 4.22.14 (2.64.0) | Bütün lablar | `kubeadmin` cluster-admin'dir; `oc debug node`, `openshift-*` namespace'leri ve cluster kapsamlı nesneler görünür |
| `ENV-01 (yerel)` | Bütün lablar | Aynı |
| `ENV-00` Developer Sandbox | Yalnızca LAB-09-02 Bölüm A | Kendi projenizde Deployment oluşturabilir ve Pod YAML'ını okuyabilirsiniz; cluster-admin, node ve platform namespace'leri yoktur |
| `ENV-04` / `ENV-07` / `ENV-08` | Kayıtlı kanıt (3 üyeli etcd, çok node) | Tek node'da HA davranışı görülemez. Bu ortamlar M18'de kurulur; o zamana kadar ilgili çıktılar "Örnek çıktı" olarak verilir |

**Öğrenci başına ortam:** Her öğrenci kendi OpenShift Local instance'ında cluster-admin'dir. Paylaşımlı bir cluster'da bu modül yalnızca eğitmen demosu ve kayıtlı kanıtla işlenir; sınıfça `oc debug node` yapılmaz (bölüm 9).

### 3.2 Sürümler

Kaynak: `versions.yaml`, doğrulama 2026-12-07.

| | OpenShift 4.22 hattı | OpenShift 5.0 hattı |
|---|---|---|
| OpenShift Local | 2.64.0 → OpenShift 4.22.14 | 2.65.0 → OpenShift 5.0.0 |
| Kubernetes (alt sürüm) | 1.35 | 1.36 |
| RHCOS tabanı | RHEL 9.8 paketleri (RHCOS 10.2 Teknoloji Önizlemesi olarak seçilebilir) | RHEL 10.2 paketleri (yeni kurulumların varsayılanı) |
| Varsayılan OCI runtime | `crun` | `crun` (`runC` 5.0'da kullanımdan kaldırılmak üzere — deprecated) |

## 4. Terimler

Yeni terimler `docs/glossary.md` sözlüğüne eklendi. Daha önce geçen terimler (Pod, etcd, kubelet, statik Pod, quorum, RHCOS, Ignition, CVO, `ClusterOperator`, cluster yetenekleri) sözlükte bulunur.

| Terim | Açıklama |
|---|---|
| kontrol düzlemi (control plane) | Cluster'ın beyni: API sunucusu, etcd, scheduler, controller manager ve OpenShift'in eklediği API ve OAuth bileşenleri. Belgelerde ve node etiketlerinde hâlâ `master` adıyla da geçer. |
| ayna Pod (mirror pod) | kubelet'in bir statik Pod için API'de oluşturduğu salt okunur kayıt. `oc get pods` statik Pod'u bu kayıt sayesinde gösterir; silmek Pod'u durdurmaz. |
| operand | Bir Operator'ın kurup yönettiği asıl iş yükü. Örnek: kube-apiserver Operator'ının operand'ı `openshift-kube-apiserver` namespace'indeki API sunucusu Pod'larıdır. |
| revizyon (revision) | Statik Pod olarak çalışan bir bileşenin yapılandırmasının numaralı sürümü. Operator her değişiklikte yeni revizyon üretir ve installer Pod'uyla node'a yazar. |
| installer Pod'u (installer pod) | Bir statik Pod revizyonunun dosyalarını node'daki `/etc/kubernetes/` dizinine yazan, işi bitince `Completed` olan kısa ömürlü Pod. |
| Raft | etcd'nin üyeler arasında tek bir lider seçip veriyi çoğunluk onayıyla çoğaltan uzlaşma (consensus) algoritması. |
| API grubu (API group) | Kaynakların sürümle birlikte gruplandığı ad alanı: çekirdek grup `/api/v1`, adlandırılmış gruplar `/apis/<grup>/<sürüm>` (ör. `apps/v1`, `route.openshift.io/v1`). |
| toplanmış API (aggregated API, `APIService`) | kube-apiserver'ın kendisi değil, arkasındaki başka bir API sunucusu (ör. openshift-apiserver) tarafından sunulan API grubu. `oc get apiservices` ile görülür. |
| özel kaynak tanımı (CustomResourceDefinition, CRD) | API'ye yeni bir kaynak türü ekleyen tanım; kaynakları kube-apiserver'ın kendisi saklar. OpenShift'in `config.openshift.io` kaynaklarının çoğu böyle gelir. |
| kimlik doğrulama / yetkilendirme (authentication / authorization) | "Kimsiniz?" (sertifika, token, OAuth) / "Bunu yapmaya izniniz var mı?" (RBAC). İkisi de admission'dan **önce** gelir. |
| değiştiren / doğrulayan admission (mutating / validating admission) | Kabul denetiminin iki evresi: önce nesneyi değiştirebilen eklentiler, şema doğrulamasından sonra yalnızca kabul eden veya reddeden eklentiler çalışır. |
| `ValidatingAdmissionPolicy` | Webhook sunucusu gerektirmeden, CEL ifadeleriyle yazılan doğrulama kuralı (Kubernetes 1.30'dan beri GA). Ayrıntı M33-A. |
| lider seçimi (leader election) | Aynı bileşenin birden çok kopyasından yalnızca birinin etkin olmasını sağlayan mekanizma; `Lease` nesneleriyle yürür. |
| `Lease` | Bir bileşenin "ben buradayım, liderlik bende" kaydını ve node'ların kalp atışını tutan küçük API nesnesi (`coordination.k8s.io/v1`). |
| sürüm imajı (release image, payload) | Bir OpenShift sürümünün bütün bileşen image'larını ve CVO'nun uygulayacağı manifest'leri taşıyan image (M16). |
| CVO istisnası (override) | `ClusterVersion` nesnesinde bir bileşeni CVO yönetiminden çıkaran kayıt. Üretimde desteklenmez; OpenShift Local kullanır (LAB-16-05). |
| `ClusterVersion` | CVO'nun cluster kapsamlı tek nesnesi (`version`): hedef sürüm, geçmiş, capability'ler, koşullar. |
| `relatedObjects` | Bir `ClusterOperator`'ın "benimle ilgili nesneler" listesi; operand'a ve tanılama verisine giden yol. |
| CRI-O | OpenShift'in tek container motoru; kubelet ile Container Runtime Interface (CRI) üzerinden konuşur. |
| `crictl` | CRI uyumlu container motorlarını (CRI-O) node üzerinde sorgulayan komut satırı aracı. Teşhis içindir; container yönetmek için değil. |
| Pod sandbox | CRI'da bir Pod'un paylaşılan ortamı (ağ namespace'i, cgroup üst düzeyi). `crictl pods` sandbox'ları, `crictl ps` container'ları listeler. |
| conmon | CRI-O'nun her container için başlattığı küçük izleyici süreç: container'ın çıkış kodunu ve loglarını toplar. |
| teşhis Pod'u (debug pod) | `oc debug node/<ad>` ile node'da başlatılan ayrıcalıklı geçici Pod; node'un kök dosya sistemi `/host` altına bağlanır. SSH'nin desteklenen, denetlenebilir alternatifidir. |
| Toolbx (`toolbox`) | Değişmez RHCOS'ta teşhis araçlarını bir container içinde çalıştırmaya yarayan araç. 5.0'da `rhcos-toolbox` betiğinin yerini upstream Toolbx aldı. |
| `MachineConfig` / rendered config | Node yapılandırmasının bir parçası (dosya, systemd birimi, çekirdek argümanı) / bir havuzdaki bütün `MachineConfig`'lerin birleştirilmiş hali (`rendered-master-…`). |
| `MachineConfigPool` (MCP) | Aynı yapılandırmayı paylaşan node grubu; varsayılanlar `master` ve `worker`. |
| Machine Config Daemon (MCD) | Her node'da çalışan, rendered config'i uygulayan ve sapmayı (drift) denetleyen MCO bileşeni. |
| denetim günlüğü (audit log) | API sunucularının "kim, ne zaman, hangi isteği yaptı" kaydı. Ayrıntı M33-A. |
| `oc adm inspect` / `oc adm must-gather` | Belirli kaynaklar için tanılama verisini yerel bir dizine toplayan komut / bütün cluster için destek verisi paketi üreten komut (must-gather ayrıntısı M10-B). |

## 5. Konu Anlatımı

### 5.1 Katmanlar

**Sorun:** "OpenShift, Kubernetes'in üstüne bir arayüz mü?" sorusu sık sorulur ve yanlış bir zihinsel model üretir. OpenShift tek bir katman değil, alttan üste birbirine dayanan katmanlardan oluşan bir platformdur.

**Katman pastası** (alttan üste):

| Katman | Ne içerir | Kim yönetir |
|---|---|---|
| 1. Altyapı | Bare metal, sanal makine veya bulut instance'ı | Siz veya bulut sağlayıcı (kurulum yöntemine göre, M16) |
| 2. İşletim sistemi | **RHCOS**: değişmez, container odaklı RHEL türevi; CRI-O ve kubelet burada systemd servisi olarak çalışır | Machine Config Operator (5.12) |
| 3. Kubernetes çekirdeği | kube-apiserver, etcd, kube-scheduler, kube-controller-manager | Her biri kendi Operator'ıyla (5.3) |
| 4. OpenShift servisleri | openshift-apiserver (Route, Project, BuildConfig…), OAuth, Web Console, Ingress (router), dahili image registry, izleme, ağ (OVN-Kubernetes), OLM | CVO'nun yönettiği ClusterOperator'lar (5.9) |
| 5. Eklentiler | OLM ile kurulan Operator'lar (OpenShift Virtualization, GitOps, Pipelines…) | OLM (M10-B) |
| 6. Uygulamalar | Sizin Deployment'larınız | Siz |

M05'teki ürün mimarisi şemasında bu katmanları "dışarıdan" gördünüz. Bu modülde her katmanın içine bakacak ve her birini bir komutla tanıyacaksınız.

**Önemli fark:** Düz Kubernetes'te 2. ve 3. katmanı siz kurar ve yönetirsiniz (işletim sistemi paketleri, kubeadm, etcd yedeği…). OpenShift'te 2–4. katmanlar tek bir sürüm olarak gelir ve **Operator'lar tarafından** yönetilir. Cluster'ın sürümü tek bir sayıdır (`oc get clusterversion`); işletim sistemi dahil her şey o sürüme bağlıdır. Bu yüzden OpenShift'te "node'a şu paketi kurayım", "API sunucusunun bayrağını elle değiştireyim" türü işler desteklenmez (bölüm 7).

**4.22 ↔ 5.0 tabanını görmek (H9):** Tek komut, iki sürümün farkını gösterir:

```bash
oc get nodes -o wide
```

**Açıklama:** `VERSION` sütunu node'daki kubelet'in Kubernetes sürümünü (`v1.35.…` veya `v1.36.…`), `OS-IMAGE` RHCOS sürümünü (9.x veya 10.x), `CONTAINER-RUNTIME` CRI-O sürümünü (`cri-o://1.35.…` veya `cri-o://1.36.…`) gösterir. CRI-O'nun alt sürümü Kubernetes'in alt sürümüyle aynı numarayı taşır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME   STATUS   ROLES                         AGE   VERSION   INTERNAL-IP      EXTERNAL-IP   OS-IMAGE                                                     KERNEL-VERSION                          CONTAINER-RUNTIME
crc    Ready    control-plane,master,worker   39d   v1.36.5   192.168.126.11   <none>        Red Hat Enterprise Linux CoreOS 10.2.20261027-0 (Coughlan)   6.12.0-211.69.1.el10_2.x86_64 (amd64)   cri-o://1.36.6-202610221550.p2.g4f5848d.assembly.stream.el10
```

Node adı `crc`'dir; tek node üç rolü birden taşır. 4.22.14'teki sürüm dizgileri prova edilmedi (`v1.35.…`, RHCOS 9.8, `cri-o://1.35.…` beklenir).

### 5.2 Control plane bileşenleri

OpenShift belgeleri control plane servislerini iki gruba ayırır (`architecture-machine-roles.adoc`, 4.22 = 5.0):

**Kubernetes servisleri:**

| Bileşen | Ne iş yapar | Bozulursa belirti |
|---|---|---|
| **kube-apiserver** | Cluster'ın **tek giriş kapısı**. Bütün istekleri (sizinkiler, controller'larınki, kubelet'inki) karşılar, doğrular, yetkilendirir, admission'dan geçirir ve etcd'ye yazar. etcd'ye yalnızca API sunucuları bağlanır: kube-apiserver ile toplanmış (aggregated) API sunucuları openshift-apiserver ve oauth-apiserver (5.5). Controller'lar, scheduler, kubelet ve `oc` hep API'ye konuşur. | `oc` zaman aşımı, Web Console açılmaz; çalışan Pod'lar çalışmaya devam eder ama yeni hiçbir şey olmaz |
| **etcd** | Cluster durumunun tamamını tutan tutarlı, dağıtık anahtar–değer deposu. "Tek doğruluk kaynağı." | API sunucusu yazamaz/okuyamaz; çoğunluk (quorum) kaybedilirse yazmalar durur, okumalar ancak API sunucusunun önbelleğinden kısmen yanıtlanabilir. Pratikte cluster yönetilemez hale gelir |
| **kube-scheduler** | Henüz bir node'a atanmamış Pod'lar için uygun node'u seçer (filtrele, puanla, bağla). | Yeni Pod'lar `Pending` kalır ve `Scheduled` event'i gelmez; çalışan Pod'lar etkilenmez |
| **kube-controller-manager** | Deployment → ReplicaSet → Pod zincirini, namespace silmeyi, servis hesaplarını yöneten denetleyicileri (controller) tek süreçte çalıştırır; aynı anda yalnızca bir kopyası etkindir. | Ölçekleme, kendini onarma, Deployment rollout'u durur; Pod silinirse yenisi gelmez |

**OpenShift servisleri:**

| Bileşen | Ne iş yapar | Yöneten Operator |
|---|---|---|
| **openshift-apiserver** | OpenShift'e özgü kaynakları (Project, Route, BuildConfig, ImageStream, Template…) doğrular ve yapılandırır. kube-apiserver'ın arkasında **toplanmış API** olarak çalışır (5.5); bu nesneleri aynı etcd'de **doğrudan** saklar. | OpenShift API Server Operator |
| **openshift-controller-manager** | OpenShift nesnelerinin (build, image, route…) denetleyicilerini çalıştırır. | OpenShift Controller Manager Operator |
| **OpenShift OAuth API server** | Kullanıcı, grup ve OAuth token kaynaklarını yönetir (`oauth.openshift.io`, `user.openshift.io`); bunları da toplanmış API olarak sunar ve etcd'de doğrudan saklar. | Cluster Authentication Operator |
| **OpenShift OAuth server** | Kullanıcıların token aldığı sunucu (`oc login`, Web Console girişi). M06'da gördünüz. | Cluster Authentication Operator |

Platforma göre bir de **cloud-controller-manager** vardır: bulut sağlayıcıyla konuşan (yük dengeleyici, node yaşam döngüsü) denetleyici. Bare metal'de ve `platform: none`'da işlevi yoktur; OpenShift Local onu CVO yönetiminden çıkarmıştır (LAB-16-05).

**Nerede çalışırlar? Namespace düzeni.** OpenShift her control plane bileşenini kendi namespace'ine, onu yöneten Operator'ı da `…-operator` ile biten ayrı bir namespace'e koyar:

| Bileşen | Operand namespace'i | Operator namespace'i | `ClusterOperator` adı | Çalışma biçimi |
|---|---|---|---|---|
| kube-apiserver | `openshift-kube-apiserver` | `openshift-kube-apiserver-operator` | `kube-apiserver` | Statik Pod |
| etcd | `openshift-etcd` | `openshift-etcd-operator` | `etcd` | Statik Pod |
| kube-scheduler | `openshift-kube-scheduler` | `openshift-kube-scheduler-operator` | `kube-scheduler` | Statik Pod |
| kube-controller-manager | `openshift-kube-controller-manager` | `openshift-kube-controller-manager-operator` | `kube-controller-manager` | Statik Pod |
| openshift-apiserver | `openshift-apiserver` | `openshift-apiserver-operator` | `openshift-apiserver` | Deployment |
| OAuth API server | `openshift-oauth-apiserver` | `openshift-authentication-operator` | `authentication` | Deployment |
| OAuth server | `openshift-authentication` | `openshift-authentication-operator` | `authentication` | Deployment |
| openshift-controller-manager | `openshift-controller-manager` | `openshift-controller-manager-operator` | `openshift-controller-manager` | Deployment |

Statik Pod sütunundaki dört bileşen belgede adıyla geçer (installer ve revision-pruner Pod'larının çalıştığı dört namespace, `architecture-machine-roles.adoc`). Deployment sütunu LAB-09-01'de Pod'ların sahibine (`ownerReferences`) bakarak doğrulanır.

> **İpucu — Operator mı, operand mı?** `openshift-kube-apiserver-operator` namespace'indeki Pod Operator'ın kendisidir; API isteklerinize **o yanıt vermez**. İsteklerinize yanıt veren Pod `openshift-kube-apiserver` namespace'indedir. Bu iki namespace'i karıştırmak en sık yapılan hatadır.

**Neden kubelet ve CRI-O Pod değil?** Belge açıkça söyler: CRI-O ve kubelet doğrudan host üzerinde **systemd servisi** olarak çalışmalıdır, çünkü başka container'lar çalışmadan önce onların çalışıyor olması gerekir. Pod'ları başlatan bileşen kendisi bir Pod olamaz. `oc get pods -A | grep kubelet` boş döner; kubelet'i node'da `systemctl status kubelet` ile bulursunuz (LAB-09-04).

### 5.3 Statik Pod, Operator, operand, revizyon

**Sorun:** API sunucusu bir Pod'sa, onu kim başlatır? Pod'ları başlatmak için önce API sunucusuna "bu Pod'u oluştur" demek gerekir; ama API sunucusu henüz yoksa?

**Cevap: statik Pod.** kubelet, API sunucusuna sormadan, node'daki bir dizindeki manifest dosyalarından Pod başlatabilir. OpenShift'te bu dizin `/etc/kubernetes/manifests/`'tir. kubelet:

1. Dizindeki her YAML dosyası için bir Pod başlatır ve onu sürekli ayakta tutar.
2. API sunucusu erişilebilir olduğunda, her statik Pod için API'de bir **ayna Pod** (mirror pod) oluşturur. `oc get pods -n openshift-kube-apiserver` çıktısında gördüğünüz `kube-apiserver-<node>` bu aynadır. Ayna Pod'un sahibi (`ownerReferences`) bir ReplicaSet değil **Node**'dur.
3. Ayna Pod'u `oc delete` ile silmek Pod'u durdurmaz; kubelet dosyaya bakar ve aynayı yeniden oluşturur. Pod'u gerçekten durduran tek şey dosyanın değişmesi veya silinmesidir.

Statik Pod yalnızca dört control plane bileşenine özgü değildir. Örneğin Machine Config Operator her control plane node'una `kube-rbac-proxy-crio` adlı bir statik Pod yazar (`/etc/kubernetes/manifests/criometricsproxy.yaml`); CRI-O'nun metrik uç noktasının önünde duran bir vekildir ve ayna Pod'u `openshift-machine-config-operator` namespace'inde `kube-rbac-proxy-crio-<node>` adıyla görünür (`machine-config-operator` kaynak kodu, `release-4.22` = `release-5.0`; LAB-09-04 Adım 2).

**Peki dosyayı kim yazar?** Burada Operator modeli devreye girer. Belgedeki ifadeyle: `installer-*` ve `revision-pruner-*` control plane Pod'ları root yetkisiyle çalışmak zorundadır, çünkü root'a ait `/etc/kubernetes` dizinine yazarlar; bu Pod'lar `openshift-etcd`, `openshift-kube-apiserver`, `openshift-kube-controller-manager` ve `openshift-kube-scheduler` namespace'lerindedir. Akış şöyledir:

```text
Siz bir yapılandırma nesnesini değiştirirsiniz (ör. config.openshift.io/APIServer)
      │
      ▼
Bileşenin Operator'ı (…-operator namespace'i) farkı görür
      │  yeni bir REVİZYON üretir: numaralı ConfigMap ve Secret'lar
      ▼
installer-<N>-<node> Pod'u başlar (Completed olur)
      │  dosyaları /etc/kubernetes/static-pod-resources/<bileşen>-pod-<N>/ altına,
      │  manifest'i /etc/kubernetes/manifests/ altına yazar
      ▼
kubelet manifest'in değiştiğini görür → eski Pod'u durdurur, yenisini başlatır
      │
      ▼
API'de ayna Pod güncellenir; revision-pruner eski revizyonları temizler
```

Revizyon numarasını Operator'ın kendi nesnesinden okuyabilirsiniz; örneğin kube-apiserver için `oc get kubeapiserver cluster -o jsonpath='{.status.latestAvailableRevision}'` (LAB-09-01).

> **Uyarı — "Elle düzeltme yapmayın, Operator geri alır" ilkesi:** `/etc/kubernetes/manifests/` altındaki bir dosyayı elle değiştirirseniz ya control plane'i doğrudan bozarsınız ya da Operator bir sonraki revizyonda değişikliğinizi siler. Aynısı Operator'ın yönettiği Deployment'lar için de geçerlidir: `openshift-console` namespace'indeki Deployment'ın kopya sayısını elle değiştirirseniz Operator onu geri alır. OpenShift'te bir bileşeni değiştirmenin yolu, **o bileşenin Operator'ının sunduğu API'yi** değiştirmektir (ör. `oc edit console.operator.openshift.io cluster`). Belge bunu şöyle özetler: her bileşeni global bir yapılandırma dosyasını değiştirerek değil, Operator'ın sunduğu API'yi değiştirerek yapılandırırsınız (`operators-overview.adoc`).

**Neden bazıları statik Pod, bazıları Deployment?** Statik Pod'lar API sunucusuna ihtiyaç duymadan başlayabilmesi gereken bileşenlerdir: etcd, API sunucusunun kendisi ve API sunucusu kesintisinde de yerinde kalması gereken scheduler ile controller manager. openshift-apiserver ve OAuth bileşenleri ise kube-apiserver ayağa kalktıktan sonra gelir; normal Deployment olarak çalışmaları yeterlidir ve böylece Kubernetes'in olağan yuvarlanan güncelleme mekanizmasından yararlanırlar.

### 5.4 etcd

**Ne:** etcd, cluster'ın bütün durumunu tutan, belleğe sığacak kadar küçük veriyi tutarlı biçimde saklayan dağıtık anahtar–değer deposudur (`etcd-overview.adoc`). Her Pod, Secret, ConfigMap, Route, `ClusterOperator`… etcd'de bir anahtardır. etcd'ye doğrudan bağlananlar yalnızca API sunucularıdır (kube-apiserver; Route, Project, OAuth token gibi kendi nesneleri için openshift-apiserver ve oauth-apiserver). Diğer bütün bileşenler etcd'yi **API sunucusu üzerinden izler** (watch) ve kendilerini istenen duruma getirir.

**Neden önemli:** etcd kaybı cluster kaybıdır. Yedeği (M19) ve sağlığı, yöneticinin bir numaralı sorumluluğudur.

**Nasıl çalışır — Raft:** etcd üyeleri Raft algoritmasıyla bir **lider** seçer. Bütün yazmalar liderden geçer; lider yazmayı üyelerin **çoğunluğu** (quorum) onaylayınca kalıcı sayar. Lider düşerse kalan üyeler yeni lider seçer. Bu yüzden:

| Üye sayısı | Gereken çoğunluk (`⌊n/2⌋ + 1`) | Tolere edilen kayıp |
|---|---|---|
| 1 | 1 | 0 |
| 2 | 2 | 0 |
| 3 | 2 | 1 |
| 4 | 3 | 1 |
| 5 | 3 | 2 |

Çift sayı dayanıklılığı artırmaz: 2 üye 1'den, 4 üye 3'ten daha dayanıklı değildir; yalnızca çoğunluk için gereken üye sayısını yükseltir. OpenShift belgesi bunu açıkça yazar: üretimde tam olarak **üç** control plane node'u kullanılır. Bare metal'de 4 veya 5'e ölçeklenebilir, ancak 4 node'lu control plane 3 node'la aynı toleransa sahiptir; iki eşzamanlı arızayı yalnızca 5 node tolere eder. Dördüncü node eklenince etcd iki yerine üç sağlıklı üye ister; dördüncü node sağlıklı olana kadar özgün üyelerden birini kaybetmek çoğunluğu bozar (`architecture-machine-roles.adoc`).

**Disk gecikmesine duyarlılık:** etcd sürekli küçük yazmalar yapar; belge bu yüzden etcd üyesinin hızlı, düşük gecikmeli bir diskle desteklenmesi gerektiğini söyler. Yavaş disk, kurulumun geçip cluster'ın sonra kararsız çalışmasının en sinsi nedenidir (M16 5.5'teki fsync ölçütü; ölçüm ve ayar M19, M41).

**etcd'yi kim yönetir?** etcd Operator (`openshift-etcd-operator`): üyeleri ekler/çıkarır, sertifikaları ve yedekleme altyapısını yönetir. Belgede Operator'ın döngüsü "gözlemle, karşılaştır, düzelt" olarak anlatılır.

**OpenShift Local'da:** etcd tek üyelidir; çoğunluk 1'dir ve hiçbir arızayı tolere etmez. Lider sütunu doğal olarak tek üyeyi gösterir. Üç üyeli bir cluster'ın çıktısıyla karşılaştırma LAB-09-01'de "Örnek çıktı" olarak verilir (ENV-07/ENV-08 kanıtı gelene kadar).

> **Uyarı — etcd'ye doğrudan yazmayın:** `etcdctl put` / `del` ile etcd'deki bir anahtarı değiştirmek, API sunucusunun doğrulama, admission ve denetim katmanlarını atlar; cluster'ı tutarsız bırakabilir ve desteklenmez. Bu modülde etcd'ye yalnızca `member list`, `endpoint health` ve `endpoint status` ile **bakarsınız**.

### 5.5 API'nin yapısı

Kubernetes API'si REST tabanlıdır ve kaynaklar **gruplara** ve **sürümlere** ayrılır:

- **Çekirdek grup:** `/api/v1` — Pod, Service, ConfigMap, Secret, Namespace, Node.
- **Adlandırılmış gruplar:** `/apis/<grup>/<sürüm>` — `apps/v1` (Deployment), `route.openshift.io/v1` (Route), `config.openshift.io/v1` (ClusterVersion, ClusterOperator), `machineconfiguration.openshift.io/v1` (MachineConfig).

Bunu `oc` ile keşfedersiniz:

```bash
oc api-versions | grep -E 'openshift.io' | head
oc api-resources --api-group=route.openshift.io
oc explain pod.spec.nodeName
```

**Açıklama:**

- `oc api-versions`: Cluster'ın sunduğu bütün `grup/sürüm` çiftleri.
- `oc api-resources --api-group=…`: Bir gruptaki kaynak türleri, kısa adları, namespace'li olup olmadıkları.
- `oc explain`: Bir alanın resmî açıklaması; internete gitmeden şema okumanın yolu (M04).

**API'yi kim sunar?** Üç yol vardır:

| Yol | Kim saklar ve sunar | Örnek | Nasıl görülür |
|---|---|---|---|
| Yerleşik (built-in) | kube-apiserver | `v1` Pod, `apps/v1` Deployment | `oc get apiservices` → `SERVICE` sütunu `Local` |
| CRD ile genişletme | kube-apiserver (nesne etcd'de) | `config.openshift.io/v1` ClusterOperator | `oc get crd`; APIService yine `Local` |
| Toplanmış (aggregated) API | Arkadaki başka bir API sunucusu; kendi nesnelerini aynı etcd'de doğrudan saklar | `route.openshift.io/v1` → openshift-apiserver; `oauth.openshift.io/v1` → oauth-apiserver | `oc get apiservices` → `SERVICE` sütunu `openshift-apiserver/api` gibi bir Service |

Toplanmış API'de istemci yine kube-apiserver'a gelir; kube-apiserver isteği kimlik doğrulama ve yetkilendirmeden sonra arkadaki API sunucusuna aktarır. Arkadaki sunucu nesneyi kube-apiserver üzerinden değil, kendi etcd bağlantısıyla saklar (openshift-apiserver'ın yapılandırmasında `storageConfig.urls: https://etcd.openshift-etcd.svc:2379`; `cluster-openshift-apiserver-operator` kaynak kodu, `release-4.22`). Bu yüzden openshift-apiserver çökerse `oc get pods` çalışır ama `oc get routes` hata verir: belirti, hangi API sunucusunun sorunlu olduğunu söyler (LAB-09-01).

**Sağlık uç noktaları:** API sunucusu kendi sağlığını HTTP uç noktalarından bildirir: `/livez` (canlı mı), `/readyz` (istek almaya hazır mı). `?verbose` her alt kontrolü ayrı satırda gösterir:

```bash
oc get --raw='/readyz?verbose' | tail -5
```

**Açıklama:** `oc get --raw` herhangi bir API yoluna kimliğinizle doğrudan istek atar. Yük dengeleyicilerin API sağlık kontrolü de bu uç noktayı kullanır (M16 5.6). `[+]` başarılı, `[-]` başarısız alt kontrolü gösterir.

**Örnek çıktı:**

```text
[+]poststarthook/apiservice-openapiv3-controller ok
[+]shutdown ok
readyz check passed
```

CRD'lerle API genişletmenin uygulaması M10-B'dedir.

### 5.6 Bir isteğin yolculuğu

Bu bölüm modülün omurgasıdır. Aşağıdaki komutu çalıştırdığınızda cluster'ın içinde neler olduğunu durak durak izlersiniz:

```bash
oc create deployment journey --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080
```

```mermaid
sequenceDiagram
    autonumber
    participant C as oc (istemci)
    participant A as kube-apiserver
    participant E as etcd
    participant CM as kube-controller-manager
    participant S as kube-scheduler
    participant K as kubelet (node)
    participant R as CRI-O + crun
    C->>A: POST /apis/apps/v1/namespaces/PROJE/deployments (TLS)
    Note over A: kimlik doğrulama → yetkilendirme (RBAC)<br/>→ mutating admission → şema doğrulama<br/>→ validating admission
    A->>E: Deployment'ı yaz
    A-->>C: 201 Created
    CM->>A: watch: yeni Deployment → ReplicaSet oluştur
    CM->>A: watch: ReplicaSet → Pod oluştur (nodeName boş)
    Note over A: Pod da admission'dan geçer (SCC, LimitRange)
    S->>A: watch: atanmamış Pod → node seç, bind (nodeName yaz)
    K->>A: watch: bu node'a atanmış Pod
    K->>R: CRI: sandbox + container oluştur
    R-->>K: container çalışıyor
    K->>A: Pod status: Running, Ready
    CM->>A: EndpointSlice: Pod IP'si eklendi (Service varsa)
```

Durak durak:

1. **İstemci.** `oc` hangi sunucuya, hangi kimlikle gideceğini kubeconfig'ten okur (M04, M06). Bağlantı TLS'tir; istemci API sunucusunun sertifikasını kubeconfig'teki CA ile doğrular.
2. **API uç noktası.** İstek `api.<cluster>.<alan>:6443` adresine, oradan yük dengeleyiciyle control plane node'larından birindeki kube-apiserver'a gider. Cluster içindeki bileşenler `api-int` adını kullanır (M16 5.6). OpenShift Local'da yük dengeleyici yoktur; ad doğrudan tek node'a çözülür.
3. **Kimlik doğrulama (authentication).** "Kimsiniz?" İstemci sertifikası, servis hesabı token'ı veya OAuth sunucusunun verdiği `sha256~` token'ı (M06). Başarısızsa **401 Unauthorized**.
4. **Yetkilendirme (authorization).** "Bunu yapmaya izniniz var mı?" RBAC: kullanıcının rolleri bu namespace'te `deployments` için `create` fiiline izin veriyor mu? Başarısızsa **403 Forbidden** ve mesajda `User "…" cannot create resource "…"` ifadesi geçer.
5. **Admission.** Önce değiştiren (mutating) eklentiler, sonra şema doğrulaması, sonra doğrulayan (validating) eklentiler (5.7). Reddedilirse yine **403 Forbidden** ama mesaj RBAC'tan farklıdır: kota, `LimitRange` veya SCC'nin gerekçesini yazar.
6. **etcd'ye yazma.** Nesne etcd'ye yazılır; istemci `201 Created` alır. **İstemcinin işi burada biter.** `oc create` döndüğünde henüz hiçbir container çalışmıyordur; yalnızca "istenen durum" kaydedilmiştir.
7. **Denetleyiciler (controller).** kube-controller-manager'daki Deployment denetleyicisi yeni Deployment'ı görür ve bir ReplicaSet oluşturur; ReplicaSet denetleyicisi de Pod oluşturur. Bu Pod'lar da API sunucusundan, dolayısıyla admission'dan geçer: SCC eklentisi Pod'a güvenlik bağlamını burada ekler. Pod'un `spec.nodeName` alanı boştur.
8. **Scheduler.** Atanmamış Pod'u görür; node'ları **filtreler** (kaynak yetiyor mu, `nodeSelector` uyuyor mu, leke/tolerans), kalanları **puanlar**, en iyisini seçer ve Pod'u node'a **bağlar** (`nodeName` yazılır, `Scheduled` event'i).
9. **kubelet.** Kendi node'una atanmış Pod'u görür; CRI üzerinden CRI-O'dan önce bir **Pod sandbox** (ağ namespace'i, cgroup), sonra container'ları ister. Sandbox oluşurken ağ eklentisi (CNI; OpenShift'te OVN-Kubernetes, M14) Pod'a IP verir.
10. **CRI-O ve OCI runtime.** CRI-O image'ı çeker (`Pulling`, `Pulled`), düşük seviyeli OCI runtime'a (varsayılan `crun`) container'ı oluşturtur (`Created`) ve başlatır (`Started`). Her container'ı küçük bir `conmon` süreci izler.
11. **Durum raporu.** kubelet Pod'un durumunu (`Running`, readiness probe sonucu) API sunucusuna yazar. Bir Service varsa EndpointSlice denetleyicisi hazır Pod'un IP'sini `EndpointSlice`'a ekler; trafik artık Pod'a gidebilir.

**Kanıt tablosu (LAB-09-02'nin iskeleti):**

| # | Durak | Bileşen | Kanıt komutu | Neye bakarsınız |
|---|---|---|---|---|
| 1 | İstemci → API | `oc`, kube-apiserver | `oc create … -v=6` | `POST https://api…/apis/apps/v1/…/deployments … 201 Created` satırı |
| 2 | Yetkilendirme | RBAC | `oc auth can-i create deployments -n <proje>` ve `--as=<başka kullanıcı>` | `yes` / `no`; reddedilen istekte `403` ve `cannot create resource` |
| 3 | Admission | SCC, LimitRanger | `oc get pod <pod> -o yaml` | `openshift.io/scc` annotation'ı, atanmış `runAsUser`, `kubernetes.io/limit-ranger` annotation'ı ve varsayılan `resources` |
| 4 | etcd'ye yazma | kube-apiserver | `oc get deployment journey -o jsonpath='{.metadata.uid}{" "}{.metadata.creationTimestamp}'` | Nesnenin kimliği ve oluşturulma zamanı (etcd'den okunur; etcd'ye doğrudan bakılmaz) |
| 5 | Denetleyiciler | kube-controller-manager | `oc get rs,pod -l app=journey -o wide` ve `oc get pod <pod> -o jsonpath='{.metadata.ownerReferences[0].kind}'` | Deployment → ReplicaSet → Pod sahiplik zinciri |
| 6 | Scheduler | kube-scheduler | `oc get events --field-selector involvedObject.name=<pod>` | `Scheduled` event'i ve `nodeName` |
| 7 | kubelet + CRI-O | kubelet, CRI-O, crun | Event sırası `Pulling → Pulled → Created → Started`; node'da `crictl pods --name journey` | Aynı container kimliği hem `oc` hem `crictl` çıktısında |
| 8 | Servis keşfi | EndpointSlice denetleyicisi | `oc get endpointslices -l kubernetes.io/service-name=journey` | `ENDPOINTS` sütununda Pod IP'si |

> **İpucu — İstek yolu bir teşhis haritasıdır:** Belirti, yolun hangi durakta kesildiğini söyler. Bu ipucundaki numaralar yukarıdaki **11 adımlık listenin** numaralarıdır (kanıt tablosunun 8 satırlık numaraları değil). `401` → 3. durak; `403 … cannot create resource` → 4. durak; `403 … forbidden: exceeded quota` veya `maximum cpu usage` → 5. durak; Deployment var ama ReplicaSet'te `FailedCreate` → 7. durakta oluşturulan Pod admission'a takıldı; Pod `Pending` ve `FailedScheduling` → 8. durak; Pod `Pending` ve **hiç event yok** → scheduler çalışmıyor olabilir; `ContainerCreating` uzun sürüyor → 9–10. durak (ağ veya image); `CrashLoopBackOff` → container başladı ama uygulama çıktı (M08).

### 5.7 Admission zinciri

**Ne:** Kabul denetimi (admission control), kimliği doğrulanmış ve yetkilendirilmiş bir isteğin, nesne etcd'ye yazılmadan **önce** cluster politikalarına uyduğunu denetleyen ve gerekirse nesneyi değiştiren aşamadır. Belgeye göre eklentiler bir zincir halinde sırayla çalışır; herhangi biri reddederse bütün zincir durur ve hata döner (`admission-plug-ins-about.adoc`).

**Sıra (kubernetes.io "Admission control phases"):**

```text
kimlik doğrulama → yetkilendirme → MUTATING (değiştiren) → şema doğrulama → VALIDATING (doğrulayan) → etcd
```

- **Mutating evre:** Nesneyi değiştirebilir. Örnekler: `LimitRanger` kaynak yazılmamış container'a varsayılan `requests`/`limits` ekler; `security.openshift.io/SecurityContextConstraint` Pod'a SCC'yi seçip güvenlik bağlamını (UID, SELinux etiketi, fsGroup) doldurur; `ServiceAccount` Pod'a servis hesabını ekler; `MutatingAdmissionWebhook` dış webhook'ları çağırır.
- **Şema doğrulama:** Değişmiş nesne API şemasına uyuyor mu?
- **Validating evre:** Nesneyi değiştiremez, yalnızca kabul veya ret. Örnekler: `ResourceQuota` (kota aşılıyor mu?), `LimitRanger` (üst sınır aşılıyor mu?), SCC (Pod istediği yetkiyle hiçbir SCC'ye uyuyor mu?), `PodSecurity` (Pod Security Admission), `ValidatingAdmissionPolicy`, `ValidatingAdmissionWebhook`.

Bazı eklentiler (`LimitRanger`, SCC, `PodNodeSelector`…) **iki evrede de** yer alır: mutating evrede varsayılan değer ekler, validating evrede sınırı denetler. OpenShift belgesi varsayılan olarak açık mutating ve validating eklentilerin listesini verir (`admission-plug-ins-default.adoc`). Bu liste her şeyi kapsamaz: `PodSecurity` ve `ValidatingAdmissionPolicy` listede yoktur ama etkindir. OpenShift'e özgü olanlar `security.openshift.io/…`, `quota.openshift.io/…`, `route.openshift.io/IngressAdmission`, `config.openshift.io/Validate…` gibi önekler taşır.

> **Not — Pod Security Admission ve SCC birlikte çalışır:** OpenShift'te Pod Security Admission global olarak `enforce: privileged`, `warn` ve `audit` için `restricted` düzeyiyle çalışır; namespace etiketleri SCC izinlerine göre otomatik eşitlenir (`security-context-constraints-psa-about.adoc`, `…-psa-synchronization.adoc`, 4.22 = 5.0). OpenShift, Deployment gibi iş yükü şablonlarını PSA'ya SCC'nin değiştirdiği haliyle değerlendirtir (`openshift/kubernetes` `release-4.22` kaynak kodu); bu yüzden `oc create deployment` sıradan bir iş yükünde PSA uyarısı vermez. Asıl ret kararını SCC verir. Ayrıntı M10-A.

**Değişikliğin izleri Pod YAML'ındadır.** Siz yalnızca image ve port yazdınız; Pod'a bakınca şunları görürsünüz:

```yaml
metadata:
  annotations:
    openshift.io/scc: restricted-v2                    # added by the SCC admission plugin
    kubernetes.io/limit-ranger: "LimitRanger plugin set: cpu, memory request for container httpd-24; cpu, memory limit for container httpd-24"
spec:
  containers:
  - name: httpd-24
    resources:                                         # defaults from the project's LimitRange
      limits: {cpu: 500m, memory: 512Mi}
      requests: {cpu: 100m, memory: 128Mi}
    securityContext:
      runAsUser: 1000650000                            # taken from the namespace UID range
      allowPrivilegeEscalation: false
      capabilities: {drop: [ALL]}
```

Yukarıdaki parça **örnektir**: container adı, değerler ve UID ortama göre değişir. `kubernetes.io/limit-ranger` annotation'ının adı ve "LimitRanger plugin set:" ön eki Kubernetes kaynak kodundan doğrulandı; annotation yalnızca projede bir `LimitRange` varsa eklenir. UID, namespace'in `openshift.io/sa.scc.uid-range` annotation'ındaki aralıktan gelir (M05, M10-A).

> **Not — Kim oluşturduysa SCC'si odur:** SCC eklentisi Pod'u **isteği yapan kullanıcı** ve Pod'un **servis hesabı** için izin verilen SCC'ler arasından seçer. Bir Deployment'ın Pod'larını ReplicaSet denetleyicisi oluşturduğu için onlar projenin varsayılan servis hesabıyla değerlendirilir ve genellikle `restricted-v2` alır. `kubeadmin` ile doğrudan `oc run` veya `oc apply -f pod.yaml` yaparsanız SCC seçimi cluster-admin'in SCC kümesinden yapılır. Belgeye göre cluster yöneticilerine verilen `anyuid` SCC'si bu kümede önceliklidir ("By default, the `anyuid` SCC granted to cluster administrators is given priority in their SCC set"; `security-context-constraints-about.adoc`, 4.22 = 5.0). `runAsUser` vermeyen bir Pod bu yüzden `anyuid` alır ve sıradan bir kullanıcının Pod'u gibi davranmaz. LAB-09-02'de doğrudan Pod oluşturan adımlarda bu yüzden `--as=developer` kullanılır. Davranış belgeye dayanır ve 2026-12-10 provasında (OpenShift Local 5.0.0) gözlendi: aynı Pod `kubeadmin` ile `anyuid`, `--as=developer` ile `restricted-v2` aldı. SCC seçiminin ayrıntısı M10-A'dadır.

> **Not — `restricted-v2` mi, `restricted-v3` mü?** 4.22 ve 5.0 belgeleri (SCC tablosu, iki dalda aynı metin) yeni kurulumlarda `restricted-v3` adlı ek bir SCC tanımlar: `restricted-v2` gibidir, ek olarak Pod'un Linux kullanıcı ad alanında (user namespace, `hostUsers: false`) çalışmasını zorunlu kılar. Belge `restricted-v2` için "used by default for authenticated users", `restricted-v3` için "the most restrictive SCC provided by a new installation and will be used by default for authenticated users" der (`security-context-constraints-about.adoc`). İkisi de `system:authenticated` grubuna bağlıdır ve OpenShift Local'da da bulunur. Kaynak kod sonucu netleştirir: SCC eşleştiricisi, `restricted-v3`'ü `hostUsers` alanı **boş veya `true`** olan Pod'a uygulamaz (varsayılan değer de atamaz). Bu yüzden `hostUsers: false` belirtmeyen sıradan bir Pod `restricted-v2` alır; `restricted-v3` yalnızca `hostUsers: false` isteyen Pod'lara uygulanır (`openshift/apiserver-library-go` `release-4.22` ve `release-5.0`, `pkg/securitycontextconstraints/sccmatching/provider.go`). 2026-12-10 provasında (OpenShift Local 5.0.0) `developer`'ın Pod'ları `restricted-v2` aldı. Ayrıntı M10-A.

**Ret nasıl görünür?** Admission reddi de `403 Forbidden` döner ama gerekçe farklıdır:

| Mesajda | Aşama |
|---|---|
| `User "…" cannot create resource "pods" … in the namespace "…"` | Yetkilendirme (RBAC) |
| `maximum cpu usage per Container is 500m, but limit is 1` | Admission — `LimitRanger` (validating) |
| `exceeded quota: …, requested: …, used: …, limited: …` | Admission — `ResourceQuota` (validating) |
| `failed quota: …: must specify requests.cpu for: <container>` | Admission — `ResourceQuota` (validating): kota bir kaynağı izliyor ama container o kaynak için istek yazmamış |
| `unable to validate against any security context constraint` | Admission — SCC (validating) |

İlk satırın biçimi Kubernetes RBAC'a, `LimitRanger` ve `ResourceQuota` satırları Kubernetes kaynak kodundaki ileti şablonlarına dayanır; tam metin ortama göre değişir. Bir Deployment'ın Pod'u admission'a takıldığında hatayı **siz görmezsiniz**: Pod'u oluşturmaya çalışan ReplicaSet denetleyicisi görür. Mesaj ReplicaSet'in event'lerinde (`FailedCreate`) çıkar (LAB-09-05).

Webhook'larla ve `ValidatingAdmissionPolicy` ile kendi kurallarınızı yazmak M33-A'nın konusudur. Kubernetes'te ayrıca `MutatingAdmissionPolicy` de vardır. `openshift/api` kaynak koduna göre bu özellik 4.22'de yalnızca Teknoloji Önizlemesi (`TechPreviewNoUpgrade`) feature set'inde açıktır; 5.0'da varsayılan (`Default`) feature set'te açıktır. Belgedeki resmî destek ifadesi doğrulanamadı.

### 5.8 Uzlaştırma döngüsü ve lider seçimi

**Uzlaştırma (reconcile):** Kubernetes'teki her denetleyici aynı döngüyü çalıştırır: istenen durumu (`spec`) oku, gerçek durumu (`status`, cluster'daki nesneler) oku, farkı kapatacak en küçük adımı at, tekrarla (M04). OpenShift'in Operator'ları da aynı döngüyü daha büyük nesneler (bir API sunucusu, bir etcd kümesi, bir Web Console) için çalıştırır. Bu yüzden:

- Bir Operator'ın yönettiği Pod'u silerseniz önce ReplicaSet yeni Pod açar (Kubernetes düzeyi), Operator da Deployment'ın kendisini istenen durumda tutar (OpenShift düzeyi).
- Operator'ın yönettiği bir alanı elle değiştirirseniz bir sonraki döngüde geri alınır (5.3).

**Lider seçimi:** kube-controller-manager ve kube-scheduler HA cluster'da üç control plane node'unda da çalışır; ama iki denetleyicinin aynı ReplicaSet için aynı anda Pod açması kabul edilemez. Bu yüzden belgenin ifadesiyle "aynı anda bir etkin lider" vardır. Lider, bir **`Lease`** nesnesini düzenli olarak yeniler; yenileyemezse başka bir kopya liderliği alır. Aynı mekanizmayı Operator'lar da kullanır.

```bash
oc get lease -n openshift-kube-scheduler
oc get lease -n kube-node-lease
```

**Açıklama:**

- `openshift-kube-scheduler` namespace'indeki `Lease`: scheduler'ın liderlik kaydı. `HOLDER` sütunu lider kopyanın kimliğini gösterir. OpenShift'in scheduler yapılandırması liderlik kaydını bu namespace'te tutar (`cluster-kube-scheduler-operator`, `defaultconfig.yaml`).
- `kube-node-lease` namespace'i: her node için bir `Lease`. kubelet bu nesneyi kısa aralıklarla yeniler; bu, node'un "kalp atışı"dır. Yenilenmezse node bir süre sonra `NotReady` olur.

Tek node'da her `Lease`'in tek bir adayı vardır; lider değişimi gözlenemez (eğitmen notu: kayıtlı kanıt).

### 5.9 Operator modeli: CVO ve ClusterOperator

**Sorun:** OpenShift onlarca platform bileşeninden oluşur. Bunların hepsini doğru sürümde, doğru yapılandırmada ve uyumlu tutmak kimin işidir?

**Cevap: iki katmanlı Operator modeli.** Belge, OpenShift'teki Operator'ları amaçlarına göre ikiye ayırır ve her grubun ayrı bir sistemle yönetildiğini söyler (`operators-overview.adoc`):

| | **Cluster Operator'ları (platform)** | **Eklenti Operator'ları (add-on)** |
|---|---|---|
| Yöneten | **Cluster Version Operator (CVO)** | **Operator Lifecycle Manager (OLM)** |
| Nereden gelir | Release image'ın içinden, cluster sürümüyle birlikte | Katalogdan (software catalog), siz kurarsınız |
| Nesne | `ClusterOperator` (`oc get co`) | `Subscription`, `ClusterServiceVersion` (CSV) |
| Sürüm | Cluster sürümüyle birlikte güncellenir | Kendi kanalıyla, ayrı güncellenir |
| Örnek | `kube-apiserver`, `etcd`, `ingress`, `console`, `network`, `machine-config` | OpenShift Virtualization, OpenShift GitOps, OpenShift Pipelines |

Belge ayrıca şunu not eder: OLM, OpenShift mimarisini oluşturan cluster Operator'larını **yönetmez** (`arch-olm-operators.adoc`). OLM'in kendisi ise bir cluster Operator'ıdır (`operator-lifecycle-manager` ClusterOperator'ı); OLM v1 için ayrıca `olm` ClusterOperator'ı vardır. Kurulum ve OLM ayrıntısı M10-B'dedir.

**CVO ne yapar?** Release image (payload) bir OpenShift sürümünün bütün bileşen image'larını ve manifest'lerini taşır. CVO:

1. Release image'daki manifest'leri belirli bir sırayla cluster'a uygular (ClusterOperator'lar, onların Deployment'ları, CRD'ler…).
2. Uyguladıklarını **sürekli** istenen durumda tutar: biri bir manifest nesnesini değiştirirse geri alır.
3. Her ClusterOperator'ın durumunu toplar ve `ClusterVersion` nesnesinde özetler.
4. OpenShift Update Service'ten geçerli güncelleme yollarını alır (`cluster-version-operator.adoc`; güncelleme M19).

CVO'nun kendisi `openshift-cluster-version` namespace'inde bir Deployment'tır ve **release image'ın kendisinden** çalışır: Pod'unun image'ı ile `ClusterVersion`'daki `status.desired.image` aynı digest'tir (LAB-09-03).

**`ClusterVersion` nasıl okunur?**

```bash
oc get clusterversion
```

**Örnek çıktı:**

```text
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         35m     Cluster version is 5.0.0
```

`PROGRESSING=True` bir güncellemenin veya ilk kurulumun sürdüğünü gösterir; arıza değildir.

**`ClusterOperator` koşulları.** Her ClusterOperator dört temel koşul taşır. Anlamları `openshift/api` kaynak kodundaki tanımlara dayanır:

| Koşul | Anlamı | Dikkat |
|---|---|---|
| `Available` | Bileşen (Operator ve bütün operand'ları) işlevsel ve kullanılabilir. `False` bileşenin en azından bir kısmının çalışmadığı ve **hemen** yönetici müdahalesi gerektiği anlamına gelir. | Normal bir güncellemede `False` olmamalıdır |
| `Progressing` | Bileşen yeni kod veya yapılandırma yayıyor, bir kararlı durumdan diğerine geçiyor. | **Arıza değildir.** Güncellemede beklenir |
| `Degraded` | Bileşen bir süredir istenen duruma uymuyor; hizmet kalitesi düşmüş. Bileşen `Degraded` iken `Available` olabilir. | `Degraded=True, Available=True` = "çalışıyor ama sağlıksız" (ör. 3 Pod'dan biri çöküyor) |
| `Upgradeable` | Bileşenin güncellemeye uygun olup olmadığı. ClusterOperator'da `False`, **alt sürüm** güncellemelerini engeller. | Koşulun hiç olmaması veya `Unknown` olması engellemez |

**Koşul matrisi (en sık görülen kombinasyonlar):**

| `Available` | `Progressing` | `Degraded` | Yorum | İlk bakış |
|---|---|---|---|---|
| True | False | False | Sağlıklı, kararlı | — |
| True | True | False | Güncelleme veya yapılandırma değişikliği sürüyor | Bekleyin; `oc get co <ad> -o yaml` → `Progressing` mesajı |
| True | False | True | Çalışıyor ama sağlıksız | `Degraded` mesajı; `relatedObjects` → operand Pod'ları |
| False | — | — | Bileşen çalışmıyor | Hemen: `Available` mesajı, operand namespace'indeki Pod'lar, Operator log'u |

**Sağlıksız bir ClusterOperator'da ilk bakılacak yer (H4):**

1. `oc get co <ad> -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'` — koşulun **mesajı** çoğunlukla kök nedeni söyler.
2. `oc get co <ad> -o jsonpath='{range .status.relatedObjects[*]}{.resource}/{.name} ns={.namespace}{"\n"}{end}'` — `relatedObjects` Operator'ın ilgilendiği namespace'leri ve nesneleri listeler; operand'a buradan inersiniz.
3. Operand namespace'inde `oc get pods`, `oc get events`; Operator namespace'inde Operator Pod'unun log'u.
4. Gerekirse kanıtı paketleyin: `oc adm inspect clusteroperator/<ad> --dest-dir=<dizin>` (LAB-09-03). Bütün cluster için destek paketi `oc adm must-gather`'dır (M10-B).

**Cluster yetenekleri (capabilities).** Bazı platform bileşenleri isteğe bağlıdır: `Console`, `ImageRegistry`, `Build`, `DeploymentConfig`, `MachineAPI`, `marketplace`, `openshift-samples`, `Insights`, `Storage`, `CSISnapshot`, `NodeTuning`, `Ingress`, `OperatorLifecycleManager`, `OperatorLifecycleManagerV1`, `CloudCredential`, `CloudControllerManager`, `baremetal` ve diğerleri. 5.0'ın API'si iki yeni capability daha tanımlar: `ClusterAPI` ve `CompatibilityRequirements` (`openshift/api` `release-5.0`; 4.22'de yoktur). Kurulumda `baselineCapabilitySet` (`None`, `v4.11`…`v4.18`, `vCurrent`) ve `additionalEnabledCapabilities` ile seçilir. Belgenin iki önemli kuralı (`cluster-capabilities.adoc`, 4.22 = 5.0):

- Capability'ler kurulumdan sonra da **etkinleştirilebilir**.
- Etkinleştirilmiş bir capability **devre dışı bırakılamaz**.

Bir capability kapalıysa ilgili ClusterOperator `oc get co` listesinde **hiç görünmez**. "Listede `console` yok" bir arıza değil, bir kurulum kararı olabilir. OpenShift Local'ın kapalı capability'leri ve override'ları LAB-16-05'te kanıtlanır; bu modülde yalnızca "sağlıklı ama eksik satır neden olabilir" sorusunu sorarsınız.

> **Uyarı — Override desteklenmez:** `ClusterVersion` nesnesinin `spec.overrides` alanıyla bir bileşeni CVO yönetiminden çıkarmak üretimde desteklenen bir yapılandırma değildir ve güncellemeleri engelleyebilir. OpenShift Local bunu kaynak tasarrufu için yapar (LAB-16-05). Kendi cluster'ınızda kullanmayın.

### 5.10 Node'un içi: kubelet, CRI-O, OCI runtime

Belge her worker node'da çalışan önemli servisleri şöyle sayar (`architecture-machine-roles.adoc`, 4.22 = 5.0): container motoru **CRI-O**; container iş yüklerini başlatma ve durdurma isteklerini kabul edip yerine getiren **kubelet**; Pod'lar arası iletişimi yöneten bir servis vekili (service proxy); container'ları oluşturan ve çalıştıran düşük seviyeli **crun veya runC** container runtime'ı. Varsayılan `crun`'dur; `runC`'yi bir `ContainerRuntimeConfig` nesnesiyle seçebilirsiniz (M45).

**Node kesiti:**

```text
            API sunucusu
                 ▲  watch / status
                 │
   ┌─────────────┴──────────────── node (RHCOS) ───────────────────────┐
   │  kubelet (systemd)  ──CRI (gRPC, /var/run/crio/crio.sock)──►  CRI-O (systemd)
   │                                                                 │
   │                                       ┌─────────────────────────┤
   │                                       ▼                         ▼
   │                                 CNI (OVN-Kubernetes)      conmon ─► crun ─► container süreci
   │                                 Pod'a IP verir            (her container için)
   │  CSI sürücüleri: birim bağlama (M13)
   └────────────────────────────────────────────────────────────────────┘
```

- **kubelet** bir systemd servisidir. API sunucusundan kendi node'una atanmış Pod'ları izler, CRI-O'ya ne yapacağını söyler, probe'ları çalıştırır, Pod durumunu ve node'un kalp atışını (`Lease`) raporlar. Statik Pod'ları da (5.3) kubelet başlatır.
- **CRI-O**, kubelet'in Container Runtime Interface (CRI) isteklerini karşılayan container motorudur; belgeye göre OpenShift'te kullanılabilen **tek** motordur. Image çeker, depolar (`/var/lib/containers`), sandbox ve container oluşturur.
- **OCI runtime** (`crun`): Linux namespace'lerini ve cgroup'ları kurup container sürecini başlatan küçük program (M03'te Podman'ın da aynısını kullandığını gördünüz).
- **conmon**: her container'ın yanında duran izleyici; çıkış kodunu ve log'u toplar.
- **cgroup v2**: OpenShift 4.22 ve 5.0 belgeleri cgroup v2 kullanıldığını yazar (`architecture-about-cgroup-v2.adoc`, iki dalda aynı). Node'da `stat -fc %T /sys/fs/cgroup` → `cgroup2fs` (LAB-09-04).

**`crictl` ile `oc` arasındaki eşleme.** `oc` API sunucusunun gözünden, `crictl` CRI-O'nun gözünden bakar:

| Soru | API görünümü (`oc`) | Node görünümü (`crictl`, `oc debug node` içinde) |
|---|---|---|
| Bu node'da hangi Pod'lar var? | `oc get pods -A --field-selector spec.nodeName=<node>` | `crictl pods` (sandbox'lar) |
| Pod'un container'ları? | `oc get pod <pod> -o jsonpath='{.status.containerStatuses[*].containerID}'` | `crictl ps --pod <sandbox-kimliği>` |
| Container ayrıntısı | `oc describe pod <pod>` | `crictl inspect <container-kimliği>` |
| Container log'u | `oc logs <pod> -c <container>` | `crictl logs <container-kimliği>` |
| Image'lar | `oc get pod -o jsonpath='{..image}'` | `crictl images` |

`oc`'nin gösterdiği `containerID` `cri-o://<64 karakter>` biçimindedir; `crictl ps` aynı kimliğin ilk 13 karakterini gösterir. İki çıktıyı bu kimlikle eşleştirirsiniz (LAB-09-02 Bölüm C, LAB-09-04).

> **Not — Sandbox container değildir:** `crictl pods` çıktısındaki her satır bir **Pod sandbox**'ıdır: Pod'un paylaşılan ağ namespace'i ve cgroup üst düzeyi. Uygulama container'ları `crictl ps` ile listelenir. Bir Pod için bir sandbox satırı ve container sayısı kadar `ps` satırı görürsünüz.

**API kapalıyken bile node'a nasıl bakılır?** `oc debug node` API sunucusuna ve kubelet'e ihtiyaç duyar. İkisi de çalışmıyorsa belge son çare olarak `ssh core@<node>` yolunu gösterir ve SSH'nin önerilmediğini, önce `oc adm must-gather` ve diğer `oc` komutlarının yeterli olup olmadığına bakmanız gerektiğini vurgular (`gathering-crio-logs.adoc`). API çalışıyor ama `oc debug` çalışmıyorsa node servis log'larını API üzerinden okuyabilirsiniz:

```bash
oc adm node-logs <node> -u kubelet --tail=20
oc adm node-logs <node> -u crio --tail=20
```

**Açıklama:** `oc adm node-logs` node'daki journald birimlerinin (`-u`) veya `/var/log/` altındaki dosyaların (`--path`) log'unu getirir. `--tail` son satır sayısını sınırlar; `--role=master` bütün control plane node'larını seçer. cluster-admin ister.

### 5.11 RHCOS

**Ne:** Red Hat Enterprise Linux CoreOS (RHCOS), OpenShift node'larının işletim sistemidir. Belge onun temel özelliklerini şöyle sıralar (`rhcos-key-features.adoc`, 4.22 = 5.0):

- **RHEL tabanlı:** RPM paketlerinden oluşur, RHEL çekirdeği ve systemd ile açılır.
- **Denetimli değişmezlik (controlled immutability):** Yerel olarak yalnızca birkaç ayar değiştirilebilir; yönetim cluster'dan uzaktan yapılır. Bu sayede OpenShift her node'un son durumunu bilir ve yeni node'u aynı yapılandırmayla üretebilir.
- **CRI-O:** Tek container motoru.
- **Container araçları:** `podman`, `skopeo`, `crictl` vardır; belge bunların doğrudan kullanımını önermez, yalnızca teşhis için uygundur.
- **`rpm-ostree` güncellemeleri:** İşletim sistemi paket paket değil, **bütün olarak** (atomik) güncellenir. Güncellemeler container image'ı olarak gelir, diske yazılır, önyükleyici yeni sürüme yönlendirilir ve node yeniden başlatılır. Bir sorun olursa tek bir geri alma ve yeniden başlatma önceki duruma döndürür.
- **MCO ile güncellenir:** İşletim sistemi yükseltmesi cluster güncellemesinin parçasıdır.

**Dosya sistemi düzeni:**

| Yol | Durum |
|---|---|
| `/usr` | İşletim sistemi programları ve kütüphaneleri; **salt okunur**. Değiştirilmesi desteklenmez. |
| `/etc`, `/boot`, `/var` | Yazılabilir, ama yalnızca MCO tarafından değiştirilmesi amaçlanır. |
| `/var/lib/containers` | Container image'larının depolandığı yer. |

> **Not — OpenShift Local'da farklı:** OpenShift Local bundle'ı node'a `99-enable-transient-ro` adlı bir `MachineConfig` uygular: composefs'i zorunlu kılar ve kök dosya sistemini `transient-ro` kipine alır (`crc-org/snc` deposu, `release-4.22` ve `release-5.0` dalları). composefs açıkken `/usr` ayrı bir bağlama noktası değildir; bu yüzden LAB-09-04 `/usr`'yi içeren dosya sistemine `findmnt -T /usr` ile bakar. 2026-12-10 provasında (OpenShift Local 5.0.0) `findmnt /usr` boş döndü, `findmnt -T /usr` kökü `rw` bir overlay olarak gösterdi (`ro` yok). Bu ayar OpenShift Local'ın kök dosya sistemini standart RHCOS'tan ayırır ve üretimde desteklenen bir yapılandırma değildir; standart RHCOS'taki `ro` görünümü bu kursun ortamlarında gözlenmedi.

**Neden `dnf install` yok?** Çünkü node bir sunucu değil, bir **cihaz** gibi yönetilir: hepsi aynı image'dan gelen, yapılandırması cluster'da tutulan, gerektiğinde silinip yeniden üretilebilen birimler. Node'a elle kurulan bir paket bir sonraki işletim sistemi güncellemesinde kaybolur ve node'u sürüklenmiş (drift) duruma sokar. Node'da kalıcı bir değişiklik gerekiyorsa yolu `MachineConfig`'tir (5.12, M45).

**Teşhis aracı lazımsa:** `toolbox` (5.0'da upstream **Toolbx**) teşhis araçlarını node'a kurmadan bir container içinde çalıştırır. Belgeye göre kullanımı RHCOS 9.x ve 10.x'te farklıdır; 5.0 sürüm notları `rhcos-toolbox` betiğinin yerini Toolbx'in aldığını ve `sosreport` üretmek için artık bir toolbox container'ı açmanın gerekmediğini yazar. Bu modülde `toolbox` yalnızca anlatılır; image çekimi uzun sürer.

**SSH yerine `oc debug node`.** Node'a SSH ile girmek yerine:

```bash
oc debug node/<node> -- chroot /host rpm-ostree status
```

**Açıklama:**

- `oc debug node/<node>`: Node'da ayrıcalıklı, geçici bir teşhis Pod'u (debug Pod'u) başlatır ve komut bitince siler. Node'un kök dosya sistemi Pod'da `/host` altına bağlanır. Etkin projenizde Pod Security `enforce=privileged` etiketi yoksa (sıradan projelerde yoktur) `oc` Pod'u `openshift-debug-` ile başlayan **geçici bir namespace** içinde açar ve iş bitince o namespace'i de siler; bunu `Temporary namespace openshift-debug-… is created for debugging node...` ve `Temporary namespace … was removed.` satırlarıyla bildirir.
- `chroot /host`: Komutu node'un kendi dosya sisteminde çalıştırır; node'un programlarını (`rpm-ostree`, `crictl`, `systemctl`, `journalctl`) böyle kullanırsınız. Belgedeki CRI-O denetim yordamı da bu iki adımı kullanır (`verifying-crio-status.adoc`).
- `-- <komut>` ile verilen komut tek seferlik çalışır. Node debug'ında `oc`, komut verseniz de vermeseniz de standart hataya (stderr) "To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`." ipucunu yazar (`openshift/oc` `release-4.22`, `pkg/cli/debug/debug.go`).
- Neden SSH'den iyi? Her `oc debug` çağrısı API sunucusundan geçer: kim, ne zaman açtı, denetim günlüğünde (audit log) kayıtlıdır. SSH anahtarı paylaşmak gerekmez.

**4.22 ↔ 5.0:** 4.22'nin RHCOS'u RHEL 9.8, 5.0'ınki RHEL 10.2 paketlerini kullanır; 5.0'da yeni kurulumlar RHCOS 10.2 ile açılır. 4.22'de RHCOS 10.2 Teknoloji Önizlemesi (Technology Preview) olarak seçilebilir (4.22 sürüm notları); üretimde desteklenmez. 4.x'ten 5.0'a güncellenen bir cluster'ın node'ları RHCOS 10.2'ye ayrıca geçirilebilir; bunu yaparsanız bütün node'ları geçirmeniz gerekir, karışık 9.x/10.2 node'lu cluster desteklenmez ve 10.2'den 9.x'e geri dönüş desteklenmez (5.0 sürüm notları).

### 5.12 Ignition ve MCO

**İlk açılış: Ignition.** RHCOS bir makinede ilk kez açıldığında **Ignition** yapılandırmasını okur ve uygular: diskleri bölümler, dosya sistemlerini oluşturur, dosyaları ve systemd birimlerini yazar, `core` kullanıcısını oluşturur (M16 5.1). Belgenin vurguladığı farklar (`rhcos-about-ignition.adoc`):

- Ignition **sistemi başlatmak** içindir, var olan bir sistemi değiştirmek için değil. Makine kurulduktan sonraki **bütün** yapılandırmayı Machine Config Operator yapar.
- Ignition bildirimseldir ve "ya hep ya hiç" çalışır: yarım yapılandırılmış bir makine cluster'a katılmaz.
- Control plane makineleri Ignition dosyalarını kurulumda bootstrap makinesinden, worker'lar bir control plane makinesinden (machine config server, port 22623) alır.

**Sonrası: Machine Config Operator (MCO).** MCO `openshift-machine-config-operator` namespace'inde dört parçadan oluşur:

| Parça | Nerede | Ne yapar |
|---|---|---|
| machine-config-operator | Deployment | MCO'nun kendisi; diğer parçaları kurar ve yönetir |
| machine-config-controller | Deployment | `MachineConfig`'leri havuz başına birleştirip **rendered config** üretir; node'lara sırayla hangi config'e geçeceklerini söyler |
| machine-config-server | DaemonSet (control plane) | Yeni node'lara Ignition yapılandırmasını sunar (port 22623) |
| machine-config-daemon (MCD) | DaemonSet (her node) | Node'da rendered config'i uygular (dosya, systemd, işletim sistemi image'ı), gerekirse node'u boşaltıp yeniden başlatır; yapılandırma sapmasını (drift) denetler |

**Nesneler arası ilişki:**

```text
MachineConfig (00-master, 01-master-kubelet, 99-…)  ──┐
MachineConfig (…)                                    ──┼──► machine-config-controller birleştirir
                                                       │       (00* → 99* sırasıyla; aynı dosya
                                                       │        birden çok yerdeyse sonuncusu kazanır)
                                                       ▼
                                            rendered-master-<özet>  (rendered config)
                                                       │
                                                       ▼
                                            MachineConfigPool "master" ──► node'lar (rol etiketiyle)
                                                       │
                                                       ▼
                         node annotation'ları: currentConfig / desiredConfig / state  ◄── MCD yazar
```

- **`MachineConfig`:** Node yapılandırmasının bir parçası. Belgeye göre MCO config'leri adlarına göre `00*`'dan `99*`'a sırayla okur; aynı dosya birden çok config'te varsa sonuncusu kazanır; girdi config'ler birleştirilip "rendered" bir `MachineConfig` üretilir (`digging-into-machine-config.adoc`).
- **`MachineConfigPool` (MCP):** Aynı yapılandırmayı paylaşan node grubu. Varsayılan iki havuz `master` ve `worker`'dır; bir node yalnızca bir havuzda olabilir (`architecture-machine-config-pools.adoc`).
- **Node annotation'ları:** MCD her node'a şu annotation'ları yazar (`machine-config-operator` kaynak kodu, `release-4.22` ve `release-5.0` aynı):
  - `machineconfiguration.openshift.io/currentConfig` — node'un şu an uyguladığı rendered config;
  - `machineconfiguration.openshift.io/desiredConfig` — geçmesi istenen rendered config;
  - `machineconfiguration.openshift.io/state` — `Done`, `Working`, `Degraded`, `Rebooting` veya `Unreconcilable`.

  Sağlıklı, kararlı bir node'da `currentConfig` = `desiredConfig` = havuzun rendered config'i ve `state` = `Done`'dır. Bir `MachineConfig` değişikliği sürerken bu üçü ayrışır (M45). Node güncellemesinin ayrıntılı ilerleyişi ayrıca `MachineConfigNode` nesnesinde izlenir (M45).

> **Not — Bu modülde yalnızca okursunuz.** `MachineConfig` oluşturmak, havuzu duraklatmak (`paused`), kesinti politikaları ve RHCOS sürüm geçişi M45'in konusudur. Bir `MachineConfig` uygulamak node'ları yeniden başlatabilir; OpenShift Local'da tek node yeniden başlarsa cluster'ın tamamı kesintiye girer.

### 5.13 Topolojiler

Aynı bileşenler farklı topolojilerde farklı yerleşir (kurulum açısından M16 5.5; buradaki soru "bileşenler nerede, kaç kopya?"):

| Topoloji | Control plane | etcd üyesi / tolerans | Uygulama Pod'ları | Statik Pod'lar | Not |
|---|---|---|---|---|---|
| **HA (3+N)** | 3 control plane node | 3 / 1 kayıp | Worker'larda | Her control plane node'unda bir kopya | Genel üretim. Scheduler ve controller manager 3 kopya, 1 lider |
| **Compact (3)** | 3 node (worker rolü de) | 3 / 1 | Aynı 3 node'da | Her node'da | Küçük üretim, sanallaştırma cluster'ı |
| **SNO** | 1 node (her rol) | 1 / 0 | Aynı node'da | Tek kopya | HA yok; OpenShift Local'a en yakın üretim topolojisi |
| **İki node + arbiter** | 2 control plane + 1 küçük arbiter | 3 (arbiter etcd üyesidir) / 1 | 2 control plane node'unda; arbiter iş yükü çalıştırmaz | 2 node + arbiter'da etcd | 4.22 ve 5.0'da GA (M16 5.5) |
| **İki node + fencing (TNF)** | 2 control plane + BMC fencing | 2 üye; çoğunluk sorunu fencing ile çözülür | 2 node'da | 2 node'da | 4.22 ve 5.0'da GA; yalnızca `baremetal`, `external`, `none` (M16 5.5) |
| **Hosted Control Planes** | Control plane bileşenleri **yönetim cluster'ında Pod** olarak | Yönetim cluster'ında | Barındırılan cluster'ın worker'larında | Barındırılan cluster'da control plane node'u yoktur | M38 |

> **Not — OpenShift Local tek node'dur.** HA davranışı (lider değişimi, bir etcd üyesinin kaybı, control plane node'u kapandığında API'nin diğer node'dan yanıt vermesi) burada görülmez. Bu davranışlar ENV-07/ENV-08 kurulduğunda kayıtlı kanıtla gösterilecek; o zamana kadar ilgili çıktılar "Örnek çıktı"dır.

**Yük dengeleyicinin yeri:** HA cluster'da `api` ve `api-int` adları bir yük dengeleyiciye, o da üç control plane node'undaki kube-apiserver'lara gider; birinin düşmesi istemciye görünmez. Bu yüzden yük dengeleyici `/readyz` ile sağlık kontrolü yapar (5.5, M16 5.6).

### 5.14 4.22 ile 5.0 arasındaki farklar

Yalnızca resmî kaynaktan doğrulanmış farklar:

| Konu | 4.22 | 5.0 | Kaynak |
|---|---|---|---|
| Kubernetes alt sürümü | 1.35 | 1.36 | `versions.yaml` (`openshift/kubernetes` dalları) |
| RHCOS tabanı | RHEL 9.8 paketleri; RHCOS 10.2 Teknoloji Önizlemesi olarak seçilebilir | RHEL 10.2 paketleri; yeni kurulumların varsayılanı; karışık 9.x/10.2 node desteklenmez | Sürüm notları (iki dal) |
| Varsayılan OCI runtime | `crun` | `crun`; `runC` kullanımdan kaldırılmak üzere (deprecated) ve `runC` kullanan cluster'da RHCOS sürümü güncellenemez | `architecture-machine-roles.adoc`, 5.0 sürüm notları |
| Node teşhis aracı | `toolbox` | Upstream Toolbx (`rhcos-toolbox` betiğinin yerine) | `about-toolbox.adoc`, 5.0 sürüm notları |
| etcd veritabanı boyutu | Varsayılan 8 GiB; `backendQuotaGiB` ile artırma **Teknoloji Önizlemesi** (8–32 GiB; yalnızca artırılabilir) | Varsayılan 8 GiB; feature gate gerekmeden 16 GiB'a kadar artırılabilir, sonra azaltılamaz | `etcd-increase-db.adoc` (4.22), `etcd-selectable-db.adoc` ve sürüm notları (5.0) |
| `MutatingAdmissionPolicy` | Yalnızca Teknoloji Önizlemesi feature set'inde açık | Varsayılan feature set'te açık | `openshift/api` `features/features.go` (iki dal); belgedeki destek ifadesi doğrulanamadı |
| cgroup | v2 | v2 | `architecture-about-cgroup-v2.adoc` (iki dalda aynı) |
| Capability tanımları | — | `openshift/api` iki yeni capability adı tanımlar: `ClusterAPI`, `CompatibilityRequirements`; ama OpenShift Local 5.0.0'ın `knownCapabilities` listesinde bu ikisi görünmedi (provada 17 tanınan capability). 4.22 ile fark prova edilmedi (**doğrulanmalı**) | `openshift/api` `config/v1/types_cluster_version.go` (`release-5.0`); LAB-09-03 Adım 5 provası |
| Control plane mimarisi, admission eklenti listesi, ClusterOperator başvuru listesi, capability tablosu | — | Belgelerde iki dalda aynı | `control-plane.adoc`, `admission-plug-ins-default.adoc`, `operator-reference.adoc`, `capabilities-table.adoc` |

Gerçek cluster'da görülen ClusterOperator sayısı belgeyle değil, etkin capability'lerle ve override'larla belirlenir: OpenShift Local 5.0.0'da (izleme açık) `oc get co` 25 satırdır (2026-12-10 provası); tam bir cluster'da daha fazladır. 4.22.14'teki sayı gözlenmedi (**doğrulanmalı**). RHCOS 10'da da varsayılan node güncelleme yolu `rpm-ostree`'dir: 5.0'da MCO'nun `bootc` yolu (`BootcNodeManagement` feature gate'i) yalnızca Teknoloji Önizlemesi feature set'inde açıktır (`openshift/api` `release-5.0`, `features/features.go`); belgeler de iki sürümde `rpm-ostree` güncellemelerini anlatır. `rpm-ostree status` RHCOS 10.2'de dağıtımı image adresiyle gösterir (`* ostree-unverified-registry:…ocp-v5.0-art-dev@sha256:…`, `Digest`, `Version`; OpenShift Local'da ayrıca `LayeredPackages`); 2026-12-10 provasında gözlendi (LAB-09-04 Adım 1).

## 6. Mimari

Bu modülün bütün diyagramları, bileşen tabloları ve "arıza → bileşen" haritası [`architecture.md`](architecture.md) dosyasındadır:

- **D1** katman pastası (5.1) · **D2** control plane ↔ node yerleşimi (5.2, 5.13) · **D3** bileşen ↔ namespace ↔ Operator haritası (5.2)
- **D4** statik Pod yaşam döngüsü (5.3) · **D5** etcd çoğunluk infografiği (5.4)
- **D6** istek yolu sıra diyagramı — modülün ana görseli (5.6) · **D7** admission hunisi (5.7) · **D8** uzlaştırma döngüsü ve lider seçimi (5.8)
- **D9** CVO ve OLM (5.9) · **D10** ClusterOperator koşul matrisi (5.9)
- **D11** node kesiti (5.10) · **D12** RHCOS dosya sistemi (5.11) · **D13** Ignition → MCO zaman çizgisi (5.12)
- **D14** topoloji karşılaştırması (5.13) · **D15** arıza → bileşen karar ağacı (11)

**En kısa özet (tahtaya çizilecek):**

```text
oc ─TLS─► api:6443 ─► [authn → authz → mutating → şema → validating] ─► etcd
                                                                        │ watch
        kube-controller-manager ◄───────────────────────────────────────┤  Deployment → ReplicaSet → Pod
        kube-scheduler         ◄────────────────────────────────────────┤  Pod → nodeName
        kubelet (node)         ◄────────────────────────────────────────┘  CRI → CRI-O → conmon → crun
                                                                            CNI → Pod IP → EndpointSlice

CVO ─► ClusterOperator'lar ─► her biri kendi operand'ı (statik Pod veya Deployment)
MCO ─► MachineConfig → rendered config → MachineConfigPool → MCD (her node) → RHCOS
```

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Destek durumu | Kaynak / not |
|---|---|---|
| Statik Pod manifest'ini (`/etc/kubernetes/manifests/`) elle değiştirmek | Desteklenmez | Operator geri alır veya control plane bozulur (5.3) |
| Operator'ın yönettiği bir nesneyi (Deployment, ConfigMap) elle değiştirmek | Desteklenmez | Bileşen Operator'ının API'si değiştirilir (`operators-overview.adoc`) |
| Node'a paket kurmak, `/usr`'yi değiştirmek | Desteklenmez | `rhcos-key-features.adoc`: `/usr` salt okunur, değiştirilmesi desteklenmez; `/etc` ve `/var` yalnızca MCO'ya |
| Node'a rutin SSH erişimi | Önerilmez | Yalnızca API veya kubelet çalışmıyorsa son çare (`gathering-crio-logs.adoc`); normal yol `oc debug node` |
| `ClusterVersion` `spec.overrides` kullanmak | Desteklenmez | Güncellemeleri engelleyebilir; OpenShift Local kullanır (LAB-16-05) |
| etcd'ye `etcdctl` ile doğrudan yazmak | Desteklenmez | API katmanlarını atlar (5.4) |
| Control plane node'ları için özel `MachineConfigPool` | Desteklenmez | `architecture-machine-config-pools.adoc` |
| Üretimde 3'ten farklı sayıda control plane | Yalnızca bare metal'de 4 veya 5 | `architecture-machine-roles.adoc`; tek sayı önerilir |
| `kubelet`'in `kube-apiserver`'dan yeni olması | Desteklenmez | `architecture-machine-roles.adoc` (kubelet sürüm kayması tablosu) |
| 5.0'da karışık RHCOS 9.x / 10.2 node'lu cluster | Desteklenmez | 5.0 sürüm notları |
| OpenShift Local'ın iç içe sanallaştırmada çalışması (`ENV-01 (GCP VM)`) | **Deneysel — desteklenmiyor** | `crc.dev/docs/installing` |

**OpenShift Local'ın bu modülü etkileyen farkları:** tek node (HA yok, lider değişimi yok); bazı capability'ler kapalı ve üç bileşen (`cloud-credential`, `cluster-autoscaler`, `cloud-controller-manager`) override ile CVO yönetiminden çıkarılmış (`oc get co` listesi gerçek cluster'dan kısa; 5.0.0'da 25 satır); `platform=None` (cloud-controller-manager ve Machine API'nin oluşturacağı makine yok); cluster izleme varsayılan olarak kapalı. Kanıtları LAB-16-05'tedir.

## 8. Uygulamalı Çalışma

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [LAB-09-01](labs/LAB-09-01-control-plane-component-discovery.md) | Control Plane Bileşen Keşfi | 35 dk | rehberli | `ENV-01` | cluster-admin (salt okunur) |
| [LAB-09-02](labs/LAB-09-02-journey-of-a-request.md) | Bir İsteğin Yolculuğu | 45 dk | rehberli | `ENV-01` (Bölüm A: `ENV-00`'da da) | Bölüm A developer; Bölüm B–C cluster-admin |
| [LAB-09-03](labs/LAB-09-03-clusterversion-clusteroperators.md) | ClusterVersion ve ClusterOperator Okuma | 30 dk | rehberli | `ENV-01` | cluster-admin (salt okunur) |
| [LAB-09-04](labs/LAB-09-04-inside-the-node-rhcos-crio.md) | Node'un İçi: kubelet, CRI-O, RHCOS, MCO İzleri | 35 dk | rehberli | `ENV-01` | cluster-admin (node'da salt okunur) |
| [LAB-09-05](labs/LAB-09-05-who-changed-my-pod-challenge.md) | Challenge: "Pod'umu Kim Değiştirdi, Kim Reddetti?" | 25 dk | challenge | `ENV-01` | Kurulum betiği cluster-admin; teşhis developer |

Toplam: 170 dk (ilk `oc debug node` ve `oc adm release info` image çekimleri ölçülmedi). Sıra: LAB-09-01 → 02 → 03 → 04 → 05; LAB-09-04, LAB-09-02 Bölüm C'deki `crictl` alışkanlığını varsayar.

Her labda iki kutu bulunur: **"Üretimde bu nasıl olur"** (tek node ↔ üç control plane) ve **"4.22'de farklı"** (yalnızca bölüm 5.14'te doğrulanmış farklar).

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- **Önce `oc get co`.** Bir yöneticinin güne başlarken ve her arızada çalıştırdığı ilk dört komut: `oc get clusterversion`, `oc get co`, `oc get nodes`, `oc get mcp`. Sağlıklı cluster'da ClusterOperator'lar `True / False / False`, node'lar `Ready`, MCP'ler `UPDATED=True`'dur.
- **Değişikliği Operator'ın API'siyle yapın.** Bir bileşenin davranışını değiştirmek istediğinizde önce "bunu hangi Operator yönetiyor, hangi nesnesi var?" diye sorun (ör. `oc get console.operator.openshift.io cluster`, `oc get apiserver cluster`).

### Güvenlik

- **Node erişimi denetlenebilir olmalı.** `oc debug node` API'den geçer ve denetim günlüğüne yazılır; cluster-admin ister. Kimin node'a debug Pod'u açabileceği RBAC ile sınırlanır (M10-A).
- **`system:admin` kubeconfig'i.** Kurulumun ürettiği `auth/kubeconfig` ve OpenShift Local'ın `~/.crc/machines/crc/kubeconfig` dosyası, OAuth'a bağlı olmayan, sertifikayla kimlik doğrulayan `system:admin` kimliğini taşır. Bu sertifika token gibi kısa ömürlü değildir; dosyayı ele geçiren cluster'ın tamamına sahip olur. Repoya, sohbete, ekran görüntüsüne girmez.
- **`-v=8` ve `-v=9` çıktıları.** İstek ve yanıt gövdelerini de yazar; bir Secret okuyan komutta Secret içeriği ekrana dökülür. Başlıklardaki kimlik bilgisinin maskelenmesine güvenmeyin. `evidence/` altına yalnızca `-v=6` çıktısı girer. `oc whoami -t` doğrudan token yazar; hiçbir yere kopyalanmaz.
- **etcd'de Secret'lar vardır.** etcd'nin verisine erişen her şey (yedek dosyası dahil) cluster'ın bütün Secret'larına erişir. etcd şifreleme ve yedek güvenliği M19 ve M33'tedir.
- **`oc adm inspect` Secret içeriğini toplamaz:** Secret değerlerini "N bytes long" ile değiştirir (`tls.crt`, `ca.crt`, `service-ca.crt` hariç; `openshift/oc` kaynak kodu). Yine de toplanan Pod log'ları ve olaylar IP, kullanıcı adı gibi bilgiler içerebilir; paylaşmadan önce gözden geçirin.

### Performans

- etcd disk gecikmesine duyarlıdır (5.4). Ölçüm ve ayar M19 ve M41'dedir.
- `oc adm node-logs --path=kube-apiserver/audit.log` çıktısı çok büyüktür; her zaman filtreyle (`grep`, `--tail` yalnızca servis log'larında çalışır) kullanın.

### Yüksek erişilebilirlik ve yedekleme

**Bu modülde uygulanmaz.** HA'nın bileşen düzeyindeki anlamı (3 etcd üyesi, lider seçimi, yük dengeleyici) 5.4, 5.8 ve 5.13'te anlatıldı. HA cluster kurulumu M18'de, etcd yedeği ve geri yükleme M19 ve M35-A'dadır.

## 10. Otomasyon

**Bu modülde otomasyon uygulanmaz.** Önce elle okumayı öğrenirsiniz. Lablardaki komutları elle tamamladıktan sonra, kurs reposundaki salt okunur özet betikleriyle aynı bilgiyi tek raporda görebilirsiniz:

- `scripts/m16/crc-inspect.sh --section cluster` — `ClusterVersion`, `ClusterOperator`, node, `Infrastructure`, etcd özeti (M16; mevcut).
- `scripts/m09/pod-cases.sh` — LAB-09-05'in vakalarını kendi projenizde kuran (`setup`, cluster-admin), durumunu salt okunur denetleyen (`check`, `developer` ile de çalışır) ve projeyi silen (`reset`; varsayılan olarak yalnızca listeler, `reset --yes` proje adını yazarak onaylamanızı ister) betik. Bu bir otomasyon dersi değil, challenge'ın kurulum aracıdır. Durum: `STATICALLY_VALIDATED` (sahte `oc` ile denendi) · VM provası: geçti (2026-12-10, OpenShift Local 5.0.0).
- `scripts/m09/cluster-anatomy.sh` — bu modülün bileşen haritasını (`ClusterVersion`, control plane ClusterOperator'ları, operand Pod'larının sahip türü ve `revision` etiketi, liderlik ve node `Lease`'leri, node'lar ve MCP'ler) tek raporda yazan isteğe bağlı salt okunur betik (`--section version|operators|pods|leases|nodes`). Durum: `STATICALLY_VALIDATED`. Ayrıntı: `scripts/README.md`.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

**"Arıza → bileşen" haritası (ilk üç bakış):**

| Belirti | Olası bileşen | İlk üç bakış | Ayrıntı |
|---|---|---|---|
| `oc` zaman aşımı veya `connection refused` | kube-apiserver, etcd, yük dengeleyici | (1) `oc get --raw='/readyz?verbose'` (yanıt veriyorsa hangi kontrol `[-]`?) (2) API yanıt vermiyorsa: OpenShift Local'da `crc status`, gerçek cluster'da yük dengeleyici ve control plane node'ları (3) `oc adm node-logs --role=master -u kubelet --tail=50` (API kısmen çalışıyorsa) | M36 |
| `oc get routes` hata veriyor ama `oc get pods` çalışıyor | openshift-apiserver (toplanmış API) | (1) `oc get apiservices \| grep -v Local` → `AVAILABLE` sütunu (2) `oc get co openshift-apiserver` (3) `oc get pods -n openshift-apiserver` | 5.5 |
| Web Console açılmıyor, `oc` çalışıyor | `console`, `authentication`, `ingress` | (1) `oc get co console authentication ingress` (2) ilgili CO'nun `Degraded`/`Available` mesajı (3) `relatedObjects` → operand Pod'ları | Bölüm 12 |
| Bir ClusterOperator `Degraded=True` | O Operator'ın operand'ı | (1) koşul mesajı (2) `relatedObjects` (3) operand namespace'inde Pod ve event'ler; `oc adm inspect clusteroperator/<ad>` | 5.9 |
| Node `NotReady` | kubelet, CRI-O, node kaynakları | (1) `oc describe node <ad>` → `Conditions` (2) `oc adm node-logs <ad> -u kubelet --tail=50` (3) `oc adm node-logs <ad> -u crio --tail=50` | M36 |
| Pod `Pending`, `FailedScheduling` var | Scheduler'ın filtresi (kaynak, `nodeSelector`, leke) | (1) event mesajı (2) `oc describe node` → `Allocatable` ve ayrılmış kaynak (3) Pod'un `nodeSelector`/`tolerations` alanları | LAB-09-05 |
| Pod `Pending`, **hiç event yok** | kube-scheduler çalışmıyor | (1) `oc get co kube-scheduler` (2) `oc get pods -n openshift-kube-scheduler` (3) `oc get lease -n openshift-kube-scheduler` | 5.8 |
| Deployment var, Pod yok | Admission (kota, `LimitRange`, SCC) veya kube-controller-manager | (1) `oc describe rs -l app=<ad>` → `FailedCreate` mesajı (2) `oc get quota,limitrange` (3) mesaj yoksa `oc get co kube-controller-manager` | 5.7, LAB-09-05 |
| `403 Forbidden` | RBAC veya admission | Mesaj `cannot … resource` içeriyorsa RBAC (`oc auth can-i`); `exceeded quota` / `maximum … usage` / `security context constraint` içeriyorsa admission | 5.7 |
| `oc debug node` uzun süre `Starting pod` bekliyor | Araç image'ı ilk kez çekiliyor veya node kaynak baskısında | `oc get events -A --sort-by=.lastTimestamp \| tail` | LAB-09-04 |
| `oc debug node` içinde `crictl: command not found` | `chroot /host` yapılmadı | `oc debug node/<ad> -- chroot /host crictl pods` | 5.11 |
| `oc get co` listesinde beklenen bir satır yok | Capability kapalı veya override | `oc get clusterversion version -o jsonpath='{.status.capabilities.enabledCapabilities}'` | 5.9, LAB-16-05 |

Ayrıntılı sorun giderme M36'dadır.

## 12. Gerçek Hayat Senaryosu

**"Pazartesi sabahı konsol açılmıyor, `oc` çalışıyor."**

Bir bankanın platform ekibine 08:40'ta bir çağrı gelir: geliştiriciler Web Console'a giremiyor, tarayıcı bir süre bekleyip hata veriyor. `oc` ile giriş yapmış olanlar sorunsuz çalışıyor. Nöbetçi yönetici şu sırayla okur:

1. **Kapsam:** `oc get --raw='/readyz'` → `ok`. API sağlıklı; sorun API'nin önünde değil. Bu, istek yolunun 1–6. duraklarının çalıştığını gösterir.
2. **Platform özeti:** `oc get co` → `console` `Available=False`, `authentication` `Degraded=True`. Diğerleri sağlıklı.
3. **Hangisi kök neden?** Web Console girişi OAuth sunucusuna yönlendirir; `authentication` bozuksa `console` da etkilenir. Önce `authentication`'ın mesajı okunur: `oc get co authentication -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.message}{"\n"}{end}'`. Mesaj, OAuth sunucusunun Route'una erişilemediğini söylüyor.
4. **`relatedObjects` ile operand'a iniş:** `openshift-authentication` namespace'indeki `oauth-openshift` Pod'ları çalışıyor. Route var. O halde trafik Route'a ulaşamıyor: `oc get co ingress` → `Degraded=True`; `openshift-ingress` namespace'indeki router Pod'larından biri bir node'da `Pending`.
5. **Node:** O node hafta sonu bir bakımdan sonra `SchedulingDisabled` bırakılmış (cordon). Router Pod'u başka uygun node bulamamış.
6. **Çözüm ve ders:** Node `oc adm uncordon` ile açılır; router Pod'u yerleşir, `ingress`, ardından `authentication` ve `console` kendiliğinden `Available` olur. Kimse console Pod'unu silmedi, hiçbir Operator'ın nesnesine elle dokunulmadı.

**Bu modülün katkısı:** Belirtiden kök nedene gitmek için tahmin değil, okuma sırası kullanıldı: API sağlığı → `oc get co` → koşul mesajı → `relatedObjects` → operand → altındaki bileşen. Ekip sonrasında bakım runbook'una "bakım sonrası `oc get nodes` ve `oc get co` temiz olmadan pencereyi kapatma" maddesini ekledi.

## 13. Mini Proje

### "Bir isteğin yolculuğu" mimari notu

Kendi seçtiğiniz bir uygulama için (`Deployment` + `Service` + `Route`; M07'deki bir manifest olabilir) `oc apply` isteğinin istemciden çalışan container'a ve oradan Route'a kadar yolunu, **her bileşende bir kanıtla** belgeleyen 2–3 sayfalık bir not yazın.

**Teslim:** `~/m09/mini-project/journey-note.md`

**İçerik:**

1. **Sıra diyagramı (Mermaid):** En az 8 durak: istemci, kimlik doğrulama/yetkilendirme, admission, etcd, controller'lar, scheduler, kubelet + CRI-O, EndpointSlice/Route.
2. **Kanıt tablosu:** Sütunlar: `#`, durak, bileşen, komut, çıktının ilgili satırı (kendi çalıştırmanızdan), **"bu adım bozulursa belirti ne olur"**.
3. **Admission izleri:** Pod YAML'ında admission'ın eklediği en az üç alan ve hangi eklentinin eklediği.
4. **Bir "ya şöyle olsaydı":** Durakların birinde bir arıza seçin (ör. scheduler kapalı) ve cluster'da neyin çalışmaya devam edip neyin duracağını yazın.

**Kurallar:** Çıktılar sizin çalıştırmanızdan gelir; çalıştıramadığınız satıra "çalıştırılamadı: neden" yazın. Token, parola, kubeconfig içeriği yoktur; harici IP ve kişisel adlar yer tutucuyla değiştirilir.

**Bağlantı:** Bu not, CAP-02 devir belgesinin "mimari özet" bölümüne girdi olur. Değerlendirme ölçütleri: `instructor/rubric.md` (eğitmen dosyası).

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) (25 puanlı soru + 6 sözlü mülakat sorusu; 100 puan, geçme notu 70; cevap anahtarı `instructor/quiz-answers.md`).
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) (tek sayfa; `(CA)` cluster-admin gerektiren komutları işaretler).
- **Mülakat soruları (Seviye 2):** Kendinizi sınamak için yanıtlarınızı yazın; model yanıtlar eğitmen dosyalarındadır.
  1. "Bir Pod `Pending` durumunda ve hiç event'i yok. Hangi bileşen henüz işini yapmadı? Nasıl kanıtlarsınız?"
  2. "etcd'yi 2 üyeyle çalıştırmak neden 1 üyeden daha güvenli değildir? 4 üye neden önerilmez?"
  3. "CVO ile OLM arasındaki fark nedir? `oc get co` listesinde görünmeyen bir Operator'ın durumuna nereden bakarsınız?"
  4. "`ClusterOperator` `Available=True, Degraded=True` gösteriyor. Bu ne anlama gelir, ilk ne yaparsınız?"
  5. "Bir node'a teşhis aracı kurmanız gerekiyor. RHCOS'ta bunu nasıl yaparsınız, neden `dnf install` değil?"

## 15. Kaynaklar

Resmî belgeler `openshift/openshift-docs` deposunun `enterprise-4.22` ve `enterprise-5.0` dallarından okundu (docs.redhat.com otomatik erişime 403 döndürüyor). Aksi belirtilmedikçe dosya iki dalda aynıdır. Doğrulama tarihi: **2026-12-08**.

**Mimari ve control plane:**

- `architecture/control-plane.adoc` — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/architecture/control-plane.adoc>
- `modules/architecture-machine-roles.adoc` (control plane servisleri, worker servisleri, crun/runC, statik Pod namespace'leri, 3/4/5 control plane) — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/architecture-machine-roles.adoc>
- `modules/operators-overview.adoc`, `modules/arch-cluster-operators.adoc`, `modules/arch-olm-operators.adoc`
- `modules/etcd-overview.adoc`, `etcd/etcd-overview.adoc`
- `modules/architecture-machine-config-pools.adoc`, `modules/digging-into-machine-config.adoc`
- `architecture/architecture-rhcos.adoc`, `modules/rhcos-key-features.adoc`, `modules/rhcos-about-ignition.adoc`
- `modules/architecture-about-cgroup-v2.adoc`

**Admission:**

- `architecture/admission-plug-ins.adoc`, `modules/admission-plug-ins-about.adoc`, `modules/admission-plug-ins-default.adoc` — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/admission-plug-ins-default.adoc>
- `modules/security-context-constraints-about.adoc` (varsayılan SCC tablosu: `restricted-v2`, `restricted-v3`, `nested-container`; iki dalda aynı) — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/security-context-constraints-about.adoc>
- `modules/rbac-overview.adoc` (varsayılan roller; proje `admin`'i kota dışında her kaynağı değiştirebilir; iki dalda aynı)
- kubernetes.io — Admission control: <https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/> ("Admission control phases")
- kubernetes.io — Validating Admission Policy (v1.30 stable): <https://kubernetes.io/docs/reference/access-authn-authz/validating-admission-policy/>
- kubernetes.io — Controlling access to the Kubernetes API: <https://kubernetes.io/docs/concepts/security/controlling-access/>
- `LimitRanger` annotation ve ileti şablonları: <https://github.com/kubernetes/kubernetes/blob/release-1.35/plugin/pkg/admission/limitranger/admission.go>; kota iletisi: `staging/src/k8s.io/apiserver/pkg/admission/plugin/resourcequota/controller.go`

**Operator modeli ve CVO:**

- `operators/operator-reference.adoc`, `modules/cluster-version-operator.adoc`, `modules/exploring-cvo.adoc`
- `installing/overview/cluster-capabilities.adoc`, `snippets/capabilities-table.adoc`
- `modules/summarizing-cluster-specifications-through-clusterversion.adoc`
- ClusterOperator koşul tanımları: <https://github.com/openshift/api/blob/release-4.22/config/v1/types_cluster_operator.go> (`release-5.0` dalı da mevcut)

**Node, teşhis, log:**

- `modules/verifying-crio-status.adoc`, `modules/gathering-crio-logs.adoc`, `modules/gathering-kubelet-logs.adoc`
- `modules/about-toolbox.adoc` (4.22: "About `toolbox`", 5.0: "About Toolbx")
- `security/audit-log-view.adoc`, `modules/nodes-nodes-audit-log-basic-viewing.adoc`, `modules/security-audit-log-filtering.adoc`
- `modules/about-must-gather.adoc`, `modules/support-gather-data.adoc`
- `oc adm` örnekleri: `modules/oc-adm-by-example-content.adoc` (`inspect`, `node-logs`, `release info`, `must-gather`)
- `oc` kaynak kodu (`release-4.22`): `pkg/cli/debug/debug.go` (debug namespace ve iletiler), `pkg/cli/admin/inspect/` (`--dest-dir`, Secret gizleme), `pkg/cli/admin/node/logs.go` (`--tail`, `-u`, `--path`, `--role`), `pkg/cli/admin/release/info.go` ve `pkg/cli/image/manifest/manifest.go` (`-a`, `--registry-config`)
- `crictl` alt komutları ve bayrakları: <https://github.com/kubernetes-sigs/cri-tools/blob/master/docs/crictl.md>, `cmd/crictl/sandbox.go`, `cmd/crictl/container.go`
- MCD node annotation'ları: <https://github.com/openshift/machine-config-operator/blob/release-4.22/pkg/daemon/constants/constants.go> (`release-5.0` aynı)
- Ignition sonuç dosyası (upstream varsayılanı `/etc/.ignition-result.json`): <https://github.com/coreos/ignition/blob/main/internal/distro/distro.go>
- Scheduler liderlik `Lease` namespace'i: <https://github.com/openshift/cluster-kube-scheduler-operator/blob/release-4.22/bindata/assets/config/defaultconfig.yaml>
- etcd sağlık ve lider sütunu: `modules/etcd-defrag.adoc`, `modules/installation-verifying-etcd-health.adoc`
- API sağlık uç noktaları: <https://kubernetes.io/docs/reference/using-api/health-checks/>
- Statik Pod'lar: <https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/>
- etcd çoğunluk: <https://etcd.io/docs/v3.5/faq/>
- etcd'ye doğrudan bağlanan toplanmış API sunucuları: <https://github.com/openshift/cluster-openshift-apiserver-operator/blob/release-4.22/bindata/v3.11.0/config/defaultconfig.yaml> (`storageConfig.urls`), <https://github.com/openshift/cluster-authentication-operator/blob/release-4.22/bindata/oauth-apiserver/deploy.yaml> (`--etcd-*` bayrakları)
- installer/pruner Pod'larının sahibi (`revision-status-<N>` ConfigMap'i) ve revizyon budama sınırı: <https://github.com/openshift/library-go/blob/release-4.22/pkg/operator/staticpod/controller/installer/installer_controller.go>, `…/controller/prune/prune_controller.go`
- `kube-rbac-proxy-crio` statik Pod'u: <https://github.com/openshift/machine-config-operator/blob/release-5.0/templates/master/01-master-kubelet/_base/files/criometricsproxy.yaml> (`release-4.22` aynı)
- etcdctl 3.6 `endpoint status` tablo sütunları: <https://github.com/openshift/etcd/blob/openshift-5.0/etcdctl/ctlv3/command/printer.go> (`openshift-4.22` aynı)
- SCC eşleştirme ve `restricted-v3` (`hostUsers`): <https://github.com/openshift/apiserver-library-go/blob/release-4.22/pkg/securitycontextconstraints/sccmatching/provider.go> (`release-5.0` aynı)
- Pod Security Admission ve SCC: `modules/security-context-constraints-psa-about.adoc`, `modules/security-context-constraints-psa-synchronization.adoc`
- Kota ret iletisi (`must specify … for: …`): <https://github.com/kubernetes/kubernetes/blob/release-1.35/pkg/quota/v1/evaluator/core/pods.go>
- OpenShift Local'ın node ayarları (`99-enable-transient-ro`): <https://github.com/crc-org/snc/blob/release-5.0/99-enable-transient-ro.yaml>

**Sürüm farkları:**

- `modules/rn-ocp-release-notes-new-features.adoc` (`enterprise-4.22` ve `enterprise-5.0`) — RHCOS 10.2, runC'nin kullanımdan kaldırılması, Toolbx, etcd veritabanı boyutu.
- `modules/etcd-increase-db.adoc` (`enterprise-4.22`), `modules/etcd-selectable-db.adoc` (`enterprise-5.0`) — etcd veritabanı boyutu.
- `openshift/api` `features/features.go` (`release-4.22`, `release-5.0`) — `MutatingAdmissionPolicy`, `BootcNodeManagement` feature set'leri; `config/v1/types_cluster_version.go` (`release-5.0`) — yeni capability'ler.
- `versions.yaml` — OpenShift Local, Kubernetes eşlemesi, RHCOS tabanı.

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Beş labın her biri sahibi tarafından en az bir kez `ENV-01 (GCP VM)` üzerinde (5.0.0 ve mümkünse 4.22.14) çalıştırıldı; temizlenmiş çıktılar `evidence/LAB-09-NN/` altında. (2026-12-10: beş lab da kursun VM'inde OpenShift Local 5.0.0 ile prova edildi; gerçek çıktılar lab metinlerinde, özet `evidence/README.md`. 4.22.14 ve sahibin kendi çalıştırması bekleniyor.)
- [ ] Bütün "doğrulanmalı" maddeleri kapatıldı veya `instructor/field-notes.md`'de gerekçesiyle açık bırakıldı.
- [x] `scripts/m09/` betikleri (LAB-09-05 kurulum betiği `pod-cases.sh` zorunlu, `cluster-anatomy.sh` isteğe bağlı) yazıldı ve statik olarak doğrulandı (`STATICALLY_VALIDATED`; `pod-cases.sh` 2026-12-10'da OpenShift Local 5.0.0'da gerçek cluster'da çalıştı).
- [ ] 3 üyeli etcd ve HA `oc get nodes` "Örnek çıktı"ları ENV-07/ENV-08 kanıtıyla değiştirildi.
- [x] Slayt (`slides/outline.md`), quiz ve cheat sheet üretildi.
- [x] M16 README 3.1'deki M09 geri atfı kontrol edildi; M16'daki "M09 henüz yazılmadı" ifadeleri güncellendi (2026-12-08).

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): LAB-09-01 … LAB-09-05 geçti (ayrıntı her labın "Doğrulama Durumu" tablosunda) |
| Ortam | `ENV-01 (GCP VM)`, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, izleme açık |
| Kanıt | Lab metinlerindeki "Gerçek çıktı" blokları ve görüntüler; özet: [`evidence/README.md`](evidence/README.md) |
| Açık engeller | 4.22.14 (OpenShift Local 2.64.0) provası; 3 üyeli etcd ve HA çıktıları (ENV-07/ENV-08); Web Console challenge'ı (LAB-09-03 Challenge 3); `scripts/m09/cluster-anatomy.sh` gerçek cluster'da çalıştırılmadı |

## 17. Resmî Doküman Eşlemesi

| Resmî doküman bölümü | Bu modülde | Derinlik |
|---|---|---|
| Architecture → Architecture overview, Control plane architecture | 5.1–5.3, 5.8, 5.9 | Tam (kavram) |
| Architecture → Red Hat Enterprise Linux CoreOS | 5.11, 5.12 | Tam (kavram); uygulama M45 |
| Architecture → Admission plugins | 5.7 | Kavram; webhook ve politika M33-A |
| Architecture → Installation and update | Atıf | M16, M19 |
| Operators → Cluster Operators reference | 5.2, 5.9, LAB-09-03 | Okuma |
| etcd → Overview of etcd | 5.4 | Kavram; performans ve yedek M19, M41 |
| Machine configuration → Overview | 5.12 | Kavram; uygulama M45 |
| Nodes → Overview of nodes | 5.10, LAB-09-04 | Okuma |
| Support → Summarizing cluster specifications | 5.9, LAB-09-03 | Uygulama |
| Support → Gathering data (must-gather, `oc adm inspect`), Troubleshooting (CRI-O, node logs) | 5.9, 5.10, 11, LAB-09-03, LAB-09-04 | Giriş; must-gather M10-B, ayrıntı M36 |
| Security → Viewing audit logs | LAB-09-02 (isteğe bağlı adım) | Tek bakış; ayrıntı M33-A |
| Web console → Cluster dashboard | LAB-09-03 Challenge 3 | Okuma |
| Release notes | 5.14 | Okuma çalışması |
| API reference | 5.5 (başvuru) | Başvuru |
