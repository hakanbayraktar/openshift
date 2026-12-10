# M09 — Öğrenirken Notlarım

Bu dosya, M09'u öğrenci gözüyle çalışırken aldığım notlar içindir:

- `crc-host` üzerinde gördüğüm gerçek çıktılar;
- ölçtüğüm süreler (ilk `oc debug node`, `oc adm release info`, lablar);
- takıldığım yerler;
- materyalde düzeltilmesi gerekenler.

Dosyayı ben doldururum. Her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notunda, mimari belgede ve lablarda "doğrulanmalı" diye işaretlenmiş maddelerin tek yerde toplanmış halidir.

> **Uyarı — Bu modülde token sızdırma riski yüksektir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-09-NN/` altına koyun; burada yalnızca bağlantısını verin. Aşağıdakiler **hiçbir zaman** kaydedilmez:
>
> - `oc whoami -t` çıktısı ve `oc login --token=…` satırları;
> - `-v=7`, `-v=8`, `-v=9` çıktıları (`Authorization: Bearer …` başlığı içerir). Kanıta yalnızca `-v=6` girer;
> - `kubeadmin` ve `developer` parolaları ile `crc console --credentials` çıktısı;
> - `~/.kube/config` ve `oc config view --raw` çıktısı;
> - pull secret içeriği (LAB-09-03 Adım 3);
> - `oc adm inspect` dizinindeki sertifika ve anahtar içerikleri (LAB-09-03 Adım 7; Secret'lar "N bytes long" diye gizlenir ama `tls.crt`, `ca.crt`, `service-ca.crt` açık kalır);
> - denetim günlüğü satırlarındaki kullanıcı adı/IP dışında kalan tam istek gövdeleri (LAB-09-02 Adım 11).
>
> Kaydetmeden önce şunları yer tutucuyla değiştirin:
>
> - GCP proje kimliği → `<PROJE_ID>`;
> - VM adı → `<VM_ADI>`;
> - harici IP → `<GENEL_IP>`;
> - Linux kullanıcı adı (proje adlarındaki `m09-<KULLANICI>` dahil) → `<KULLANICI>`;
> - e-posta → `<E_POSTA>`.
>
> OpenShift Local'ın iç adları (`api.crc.testing`, `*.apps-crc.testing`), cluster içi IP'ler, Pod adları, container kimlikleri ve release image digest'leri kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Lab makinesi | `crc-host` (GCP; bölge, makine türü, vCPU/RAM) / yerel |
| Etkin OpenShift Local | `crc version`: (2.65.0 / 5.0.0 veya 2.64.0 / 4.22.14) |
| `oc` | `oc version` (istemci / sunucu / Kubernetes): |
| Node | `oc get nodes -o wide` → ad, `VERSION`, `OS-IMAGE`, `CONTAINER-RUNTIME`: |
| `crc config` | `cpus`: · `memory`: · `enable-cluster-monitoring`: |
| İkinci sürüm de denendi mi? | evet / hayır (H9 ve challenge'lar için) |
| Son yeniden doğrulama | `notes.md` bölüm 6.1 tablosunun doldurulduğu tarih: |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme | Not |
|---|---|---|---|---|
| README okuma (1–5.4) + `architecture.md` D1–D5 | ~45 dk | | — | |
| README okuma (5.5–5.9) | ~45 dk | | — | |
| README okuma (5.10–5.14, 6–14) | ~45 dk | | — | |
| LAB-09-01 | 35 dk | | İlk `oc debug node` image çekimi: | Prova gözlemi (2026-12-10): Adım 3 (ilk `oc debug` dahil) ~28 sn |
| LAB-09-02 | 45 dk | | Image çekimi (`httpd-24`): | Prova gözlemi (2026-12-10): image önbellekteydi; oluşturma → hazır ~1 sn, yeniden başlatma ~2 sn |
| LAB-09-03 | 30 dk | | `oc adm release info`: | Prova gözlemi (2026-12-10): `release info` ~3 sn (pull secret'sız); `oc adm inspect` ~7 sn, 25 MB |
| LAB-09-04 | 35 dk | | | Prova gözlemi (2026-12-10): her `oc debug` ~2 sn (araç image'ı node'daydı) |
| LAB-09-05 | 25 dk | | Kurulum betiği: | Prova gözlemi (2026-12-10): `setup` ~3 sn (image'lar önbellekte); düzeltme → `Running` ~2 sn |
| Mini proje | — | | — | |
| Demo D1 / D2 / D3 / D4 / D5 provası | ~5 / ~5 / ~8 / ~6 / ~6 dk | | D4: yeni Console Pod'unun `Running` olma süresi: | |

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
| 1 | LAB-09-02 Adım 2 | `fieldValidation=Strict` | Prova gözlemi (2026-12-10): `fieldValidation=Ignore` (`oc create` için); işlendi → LAB-09-02 Adım 2 | `../evidence/README.md` |
| 2 | LAB-09-03 Challenge 2 | reason `ClusterVersionOverridesSet`; override'lı dört bileşen | Prova gözlemi: reason `ClusterVersionOverrides`; üç bileşen; işlendi → challenge-solutions 3.2, LAB-09-03, README | `../evidence/README.md` |
| 3 | LAB-09-04 Adım 1 | `RHEL_VERSION=10.2`; `●` işaretli dağıtım; `/usr` `ro` | Prova gözlemi: `RHEL_VERSION` yok (`VERSION_ID`); `*`; kök `rw` overlay (`99-enable-transient-ro`); işlendi → LAB-09-04, quiz | `../evidence/README.md` |
| 4 | LAB-09-04 Adım 3 | `crictl ps --name console` tek container | Prova gözlemi: `console-operator` da eşleşti; çapalı filtre; işlendi → LAB-09-04 Adım 3, quiz-answers | `../evidence/README.md` |
| 5 | LAB-09-04 Adım 4 | `/usr/bin/runc` var | Prova gözlemi: yok; işlendi → LAB-09-04 Adım 4 | `../evidence/README.md` |
| 6 | LAB-09-04 Adım 5 | Bundle MC'lerinde `99_master-chronyd-mask` | Prova gözlemi: yok; `99-node-sizing-for-crc` var; işlendi → LAB-09-04 Adım 5 | `../evidence/README.md` |
| 7 | LAB-09-05 Kurulum | `check` kurulumdan hemen sonra gerçek durumu gösterir | Prova gözlemi: `case-4-legacy` bir an `READY`; ~30 sn bekleme önerisi; işlendi → LAB-09-05 İpucu, Eğitmen Notu | `../evidence/README.md` |

## Materyal düzeltmeleri

| # | Dosya / bölüm | Sorun (yazım, yanlış bilgi, eksik açıklama, akış) | Önerilen düzeltme | Durum (açık / işlendi → hedef) |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Doğrulanmalı listesi

Her maddeyi ilk provada kapatın. "Sonuç" sütununa gözlemi (sırsız), "İşlendi" sütununa materyalde güncellenen yeri yazın.

> **Not — VM provası (2026-12-10):** Aşağıdaki maddelerin çoğu kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`; `kubeadmin` için `crc-admin`, `developer` için `crc-developer` context'i) yapılan provada gözlendi; her birinin "Sonuç" hücresinin sonunda "Prova gözlemi" notu vardır. Bu notlar provanın kaydıdır, sizin gözleminiz değildir: kendi çalışmanızda farklı bir sonuç görürseniz yanına yazın. 4.22.14, 3 üyeli etcd, Web Console (L3-09) ve ENV-00 açık kalır. Prova özeti: `../evidence/README.md`.

> **Not — "Kaynaktan kapatıldı" ne demek?** 2026-12-08 teknik incelemesinde bazı maddeler resmî belge veya kaynak kodla kesinleştirildi ve materyale işlendi ("İşlendi" sütunu). Bunlar **çalıştırma kanıtı değildir**: provada gözleminizi aynı satırın "Sonuç" hücresinin sonuna ekleyin; kaynakla çelişen bir gözlem olursa gözlem kazanır ve materyal düzeltilir.

### Ortak / ders notu / mimari

| # | Madde | Nerede | Nasıl doğrulanır | Sonuç | İşlendi |
|---|---|---|---|---|---|
| D-01 | Node adı `crc`; Kubernetes, RHCOS, CRI-O sürüm dizgileri (iki sürüm) | README 5.1; LAB-09-01 Adım 1 | `oc get nodes -o wide` | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `crc`, `v1.36.5`, `Red Hat Enterprise Linux CoreOS 10.2.20261027-0 (Coughlan)`, `cri-o://1.36.6-202610221550.p2.g4f5848d.assembly.stream.el10`, çekirdek `6.12.0-211.69.1.el10_2.x86_64`. 4.22.14 prova edilmedi. | LAB-09-01 Adım 1; README 5.1 |
| D-02 | Yeni bir Pod'un `restricted-v2` mi `restricted-v3` mü aldığı (`hostUsers` belirtilmeden) | README 5.7 notu; LAB-09-02 Adım 5 | `openshift.io/scc` annotation'ı; `oc get scc restricted-v3` | Kaynaktan kapatıldı (2026-12-08): `restricted-v2`. `restricted-v3` `hostUsers` boş/`true` olan Pod'a uygulanmaz (`apiserver-library-go` `sccmatching/provider.go`, 4.22 = 5.0); iki SCC de `system:authenticated`'a bağlı. Gözlem provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `developer`'ın Pod'u `restricted-v2` aldı (LAB-09-02 Adım 5, LAB-05-02 Adım B4). | README 5.7 notu; LAB-09-02 Adım 5; challenge-solutions 2.3 |
| D-03 | `kubeadmin`'in doğrudan oluşturduğu Pod'un daha geniş bir SCC (`anyuid`) alması | README 5.7 notu; LAB-09-02 Adım 9 | `--as` olmadan bir test Pod'u, `openshift.io/scc` | Kaynaktan kapatıldı (2026-12-08): belge: cluster-admin'in SCC kümesinde `anyuid` önceliklidir (`security-context-constraints-about.adoc`). Gözlem provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Doğrulandı: aynı `securityContext`'siz Pod `--dry-run=server` ile `kubeadmin` olarak `anyuid` (`runAsUser` boş), `--as=developer` ile `restricted-v2` (`runAsUser=1001170000`) aldı. | README 5.7 notu; LAB-09-02 Adım 9; notes.md 5; LAB-09-02 Adım 9; challenge-solutions 2.3 (`images/LAB-09-02-scc-kubeadmin.png`) |
| D-04 | `MutatingAdmissionPolicy`'nin OpenShift 4.22 / 5.0'daki durumu | README 5.7 | `oc api-resources \| grep -i admissionpolicy`; sürüm notları | Kaynaktan kapatıldı (2026-12-08): 4.22: yalnızca TechPreviewNoUpgrade/DevPreviewNoUpgrade; 5.0: Default feature set (`openshift/api` `features/features.go`). Belgedeki destek ifadesi doğrulanamadı. | README 5.7, 5.14; architecture.md 17 |
| D-05 | 4.22'de etcd veritabanı boyutu varsayılanı | README 5.14 | 4.22 belgesi (`etcd/`) | Kaynaktan kapatıldı (2026-12-08): 4.22 varsayılan 8 GiB; artırma Teknoloji Önizlemesi, 8–32 GiB, yalnızca artırılabilir (`etcd-increase-db.adoc`). 5.0: feature gate olmadan 16 GiB'a kadar (`etcd-selectable-db.adoc`). | README 5.14; architecture.md 17 |
| D-06 | ClusterOperator sayısı (iki sürüm) | README 5.14; LAB-09-03 Adım 5 | `oc get co --no-headers \| wc -l` | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 5.0.0 (izleme açık): 25. 4.22.14 prova edilmedi. | README 5.14; LAB-09-01, LAB-09-03 Adım 4; architecture.md |
| D-07 | `operator.openshift.io` türleri (`kubeapiserver`, `etcd`, `kubescheduler`, `kubecontrollermanager` …) | `architecture.md` D3 tablosu | `oc api-resources --api-group=operator.openshift.io` | Kaynaktan kapatıldı (2026-12-08): `operator.openshift.io/v1` türleri mevcut: kubeapiservers, etcds, kubeschedulers, kubecontrollermanagers, openshiftapiservers, authentications, openshiftcontrollermanagers, machineconfigurations (`openshift/api` `release-5.0`). D3 sütunu doğru. | architecture.md D3 |
| D-08 | kube-controller-manager liderlik `Lease`'inin namespace'i ve adı | `architecture.md` D8; LAB-09-01 Adım 6 | `oc get lease -A \| grep controller-manager` | Kaynaktan kapatıldı (2026-12-08): `kube-system/kube-controller-manager` (KCM Operator'ı upstream varsayılanı değiştirmez); scheduler `openshift-kube-scheduler`. `kube-system`'de `apiserver-…` kimlik Lease'leri de listelenir. | LAB-09-01 Adım 6; architecture.md D8; challenge-solutions 1.4 |
| D-09 | `oc api-resources`, `apiservices` listesinde `Local` ↔ toplanmış API'ler | README 5.5; LAB-09-01 Adım 7 | `oc get apiservices` | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 13 toplanmış APIService (`Local` olmayan); `openshift-apiserver/api`, `openshift-oauth-apiserver/api`, OLM `packageserver` ve `metrics.k8s.io` dahil. | LAB-09-01 Adım 7; challenge-solutions 1.5 |
| D-10 | etcd'ye doğrudan bağlananlar: kube-apiserver, openshift-apiserver, oauth-apiserver | README 5.2, 5.4, 5.5; notes.md 3 | Kaynak: `cluster-openshift-apiserver-operator` `storageConfig.urls`, `cluster-authentication-operator` `--etcd-*` | Kaynaktan kapatıldı (2026-12-08); README'deki eski "hiçbir bileşen etcd'ye doğrudan konuşmaz" ifadesi düzeltildi | README 5.2, 5.4, 5.5; architecture.md D3; notes.md 3 |
| D-11 | RHCOS `rpm-ostree` ↔ `bootc` (5.0) | README 5.14 | `openshift/api` `release-5.0` `BootcNodeManagement` | Kaynaktan kapatıldı (2026-12-08): `bootc` yolu yalnızca TP feature set'inde; varsayılan `rpm-ostree`. `rpm-ostree status` biçimi provada | README 5.14 |

### LAB-09-01

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L1-01 | Control plane Pod adları ve `OWNER` değerleri (statik Pod → `Node/crc`; installer Pod'larının sahibi) | Kaynaktan kapatıldı (2026-12-08): statik Pod → `Node`; installer/pruner → `ConfigMap` (`revision-status-<N>`; `library-go` installer/prune denetleyicileri). Pod adları provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Statik Pod'lar `OWNER Node/crc`; `installer-*` Pod'u hiç kalmamıştı, `openshift-kube-controller-manager`'da yalnızca `revision-pruner-7-crc` (sahibi ConfigMap). | LAB-09-01 Adım 2; challenge-solutions 1.1; LAB-09-01 Adım 2; challenge-solutions 1.1, 1.6 |
| L1-02 | `apiserver=true` ve `revision` etiketleri | Kaynaktan kapatıldı (2026-12-08): `apiserver: "true"` ve `revision` etiketleri Pod şablonunda var (`cluster-kube-apiserver-operator` `release-5.0`). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Etiketler canlı Pod'da var; kube-apiserver `revision=11`. | LAB-09-01 Adım 3 |
| L1-03 | `nodeStatuses` → `targetRevision`'ın kararlı durumda boş mu, `currentRevision`'a eşit mi olduğu | Kaynaktan kapatıldı (2026-12-08): başarılı kurulumdan sonra `targetRevision` 0, alan `omitempty` → jsonpath boş; örnekteki `target=` doğru (`library-go`, `openshift/api` `operator/v1/types.go`). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `target=` boş, `latestAvailableRevision=11`, `current=11`; node'da `ls -dv` → 9, 10, 11. | LAB-09-01 Adım 3; challenge-solutions 1.2 |
| L1-04 | Operator Deployment adları | Kaynaktan kapatıldı (2026-12-08): `kube-apiserver-operator`, `etcd-operator`, `authentication-operator` (Operator depolarının `manifests/` Deployment'ları). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Adlar doğru. | LAB-09-01 Adım 4 |
| L1-05 | `/readyz?verbose` satırları | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `readyz check passed`; `/readyz?verbose` 43 kontrol satırı + sonuç (`[+]ping ok`, `[+]log ok`, `[+]api-openshift-apiserver-available ok`, `[+]api-openshift-oauth-apiserver-available ok` …); `/livez` → `ok`. | LAB-09-01 Adım 1 |
| L1-06 | `Lease` adları ve `HOLDER` biçimi | Kaynaktan kapatıldı (2026-12-08): Lease adları `kube-scheduler`, `kube-controller-manager`. `HOLDER` biçimi provada gözlenecek. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `HOLDER` `crc_<uuid>` (scheduler ve KCM); `kube-node-lease/crc` holder `crc`. `openshift-kube-scheduler`'da ayrıca `cert-recovery-controller-lock`; `kube-system`'de `apiserver-<id>` kimlik Lease'i. | LAB-09-01 Adım 6; LAB-09-01 Adım 6; challenge-solutions 1.4 |
| L1-07 | Kalan `installer-*` Pod sayısı ve `revision-pruner` ilişkisi (Challenge 2) | Kaynaktan kapatıldı (2026-12-08): `succeededRevisionLimit`/`failedRevisionLimit` varsayılan 5 (`library-go` `prune_controller.go`; `openshift/api`). Kalan installer Pod sayısı provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Kalan `installer-*` Pod'u 0; `succeededRevisionLimit`/`failedRevisionLimit` ayarlanmamış (boş). Revizyonlar: kube-apiserver 11, scheduler 5, KCM 7, etcd 2. | challenge-solutions 1.6; challenge-solutions 1.6 (`images/LAB-09-01-challenge.png`) |
| L1-08 | `oc debug` iletileri (`Starting pod/…`, `Removing debug pod …`, `To use host binaries…`, `Temporary namespace …`) | Kaynak koddan doğrulandı (2026-12-08): ipucu satırı komutla çalıştırıldığında da yazılır; geçici namespace yalnızca etkin projede PSA `enforce=privileged` yoksa açılır. VM provasında gözlenecek Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Etkin proje `default` (PSA `privileged`) olduğu için `Temporary namespace` satırları çıkmadı; ilk satır `Starting pod/crc-debug-xxxxx ...` (`command was` yok); ipucu satırı ve `Removing debug pod ...` görüldü. Sınırlı: `sh -c` son komutu sıfırdan farklı biterse `error: non-zero exit code from debug container`. | LAB-09-01/02/04 örnek çıktıları; README 5.11; M16 LAB-16-05 Adım 2; LAB-09-01/02/04 gerçek çıktıları |
| L1-09 | etcd 3.6 `endpoint status -w table` 16 sütunlu biçim ve `QUOTA` değeri (`8.6 GB` beklenir) | Biçim kaynaktan (`openshift/etcd` `printer.go`); değerler provada Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 16 sütunlu biçim doğrulandı; etcd `3.6.13`, storage `3.6.0`, ~81 MB, `QUOTA 8.6 GB`, `RAFT TERM 11`. | LAB-09-01 Adım 5; demo-script D2 |
| L1-10 | `ls -dv` ile revizyon dizinlerinin sayısal sıralanması | Komut düzeltildi (2026-12-08; `ls -d` revizyon ≥10'da yanlış sıralıyordu); provada gözlenecek Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `ls -dv` → `kube-apiserver-pod-9`, `-10`, `-11` (doğru sıra). | LAB-09-01 Adım 3 |

### LAB-09-02

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L2-01 | `-v=6` log satırının biçimi (`round_trippers.go`) ve `POST … 201 Created` satırı | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Biçim: `round_trippers.go:632] "Response" verb="POST" url="https://api.crc.testing:6443/apis/apps/v1/namespaces/<proje>/deployments?fieldManager=kubectl-create&fieldValidation=Ignore" status="201 Created" milliseconds=17`. Metinde `fieldValidation=Strict` yazıyordu; düzeltildi. | LAB-09-02 Adım 2 |
| L2-02 | Event `FROM` değerleri ve `AddedInterface` olayı | Kaynaktan kapatıldı (2026-12-08): Kubernetes 1.35/1.36 kubelet olay metinleri `Container created` / `Container started` (`kuberuntime_container.go`). `FROM` ve `AddedInterface` provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `FROM`: `default-scheduler`, `multus` (`AddedInterface`: `Add eth0 [10.217.0.187/23] from ovn-kubernetes`), `kubelet`. Image önbellekteydi: `Pulling` yok, `Pulled … already present on machine`. | LAB-09-02 Adım 4 |
| L2-03 | `kubernetes.io/limit-ranger` annotation'ının tam metni | Kaynaktan kapatıldı (2026-12-08): şablon doğrulandı (`limitranger/admission.go`); tam metin provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Tam metin: `LimitRanger plugin set: cpu, memory request for container …; cpu, memory limit for container …`. | LAB-09-02 Adım 5, 8; LAB-09-02 Adım 5, 8; LAB-09-05 Bilet #1 |
| L2-04 | `LimitRange` aşımı ret iletisinin tam metni (Adım 9) | Kaynaktan kapatıldı (2026-12-08): şablon doğrulandı (`limitranger/admission.go`); tam metin provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Tam metin: `maximum cpu usage per Container is 500m, but limit is 1`. | LAB-09-02 Adım 9; LAB-09-02 Adım 9, Challenge 2 |
| L2-05 | `crictl pods` / `crictl ps` sütunları | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `crictl pods`: `POD ID CREATED STATE NAME NAMESPACE ATTEMPT RUNTIME`; `crictl ps`: `CONTAINER IMAGE CREATED STATE NAME ATTEMPT POD ID POD NAMESPACE`. Çapasız `--name` filtresi kısmi eşleşir (LAB-09-04 Adım 3). | LAB-09-02 Adım 10; LAB-09-04 Adım 3 |
| L2-06 | Denetim günlüğü yolu (`kube-apiserver/audit.log`) ve OpenShift Local'da denetim profilinin açık olması (Adım 11) | Kaynaktan kapatıldı (2026-12-08): yol belgeyle doğru: `oc adm node-logs <node> --path=kube-apiserver/<dosya>`; tek node'da node adı öneki yok (`oc` `logs.go`). OpenShift Local denetim profili doğrulanamadı. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Denetim profili `Default`; `oc adm node-logs <node> --path=kube-apiserver/audit.log` çalıştı, `create` satırı bulundu. | LAB-09-02 Adım 11 |
| L2-07 | Challenge 1: `exceeded quota` iletisinin tam metni ve `oc scale`'in başarılı dönmesi | Kaynaktan kapatıldı (2026-12-08): `exceeded quota` şablonu doğrulandı (`resourcequota/controller.go`); tam metin ve `oc scale` davranışı provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `oc scale` başarılı; `READY 1/2`; ReplicaSet'te 10 `FailedCreate` (sonuncusu `(combined from similar events)`): `exceeded quota: m09-pods, requested: pods=1, used: pods=1, limited: pods=1`. | challenge-solutions 2.1; challenge-solutions 2.1 (`images/LAB-09-02-challenge-1.png`) |

### LAB-09-03

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L3-01 | `ClusterVersion` koşul listesi ve `reason`'lar | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `RetrievedUpdates=True`, `Upgradeable=False/ClusterVersionOverrides`, `ImplicitlyEnabledCapabilities=False/AsExpected`, `ReleaseAccepted=True/PayloadLoaded`, `Available=True`, `Failing=False`, `Progressing=False`. | LAB-09-03 Adım 1 |
| L3-02 | CVO Pod image'ı = `status.desired.image` (OpenShift Local'da ayna adresi farkı) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Eşit; release image `quay.io/crcont/ocp-release@sha256:9caa…` (OpenShift Local'ın kendi release image'ı). | LAB-09-03 Adım 2 |
| L3-03 | `oc adm release info`'nun OpenShift Local'da pull secret'sız / `-a` ile çalışması ve süresi | Kaynaktan kapatıldı (2026-12-08): `-a` = `--registry-config`; argümansız çağrı bağlı cluster'ın sürümünü okur; `--pullspecs` var (`oc` kaynak kodu). Pull secret'sız çalışması ve süresi provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Pull secret'sız çalıştı (~3 sn); 996 manifest, 197 image; `cluster-kube-apiserver-operator` image'ı `quay.io/crcont/…`. | LAB-09-03 Adım 3 |
| L3-04 | `kube-apiserver` ClusterOperator'ının `relatedObjects` listesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Liste canlıda alındı (LAB-09-03 Adım 4 gerçek çıktısı). | LAB-09-03 Adım 4 |
| L3-05 | `capability.openshift.io/name` annotation'ının canlı ClusterOperator'larda bulunması | Kaynaktan kapatıldı (2026-12-08): CO manifest'leri `capability.openshift.io/name` taşır (ör. `olm` → `OperatorLifecycleManagerV1`, `cluster-olm-operator`). Canlı nesnede provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Canlı CO'ların 10'unda annotation var. | LAB-09-03 Adım 5 |
| L3-06 | `oc get csv -A`'da yalnızca `packageserver` görünmesi | Kaynaktan kapatıldı (2026-12-08): OpenShift Local'da `OperatorLifecycleManager` etkin (snc `install-config.yaml`) → `packageserver` CSV beklenir; ayrıca `co/operator-lifecycle-manager-packageserver`. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Yalnızca `packageserver` (`0.0.1-snapshot`). | LAB-09-03 Adım 6; challenge-solutions 3.1 |
| L3-07 | `oc adm inspect` iletisi, dizin yapısı ve boyutu | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ~7 sn, 25 MB; 7 namespace toplandı (`openshift-config`, `-config-managed`, `-kube-apiserver`, `-kube-apiserver-operator`, `-machine-api`, `-monitoring`, `-multus`); `DeploymentConfig` ve `v1 Endpoints` uyarıları. | LAB-09-03 Adım 7 |
| L3-08 | Override tanımlıyken `ClusterVersion` `Upgradeable` koşulu ve gerekçe adı (Challenge 2) | Kaynaktan kapatıldı (2026-12-08): `Upgradeable=False`, reason `ClusterVersionOverridesSet` (birden çok neden → `MultipleReasons`; CVO `pkg/cvo/upgradeable.go`). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): **Farklı:** reason `ClusterVersionOverrides` (kaynaktaki `ClusterVersionOverridesSet` değil); ileti `Disabling ownership via cluster version overrides prevents updates between minor or major versions. …`. Override'lı bileşen sayısı üç (6 kayıt). | challenge-solutions 3.2; challenge-solutions 3.2; LAB-09-03 Adım 1 (`images/LAB-09-03-challenge.png`) |
| L3-09 | Web Console **Administration → Cluster Settings** sekmeleri (Challenge 3; 5.0 düzeni) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Prova edilmedi (Web Console). |  |

### LAB-09-04

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L4-01 | `/etc/os-release` alanları (`OSTREE_VERSION`, `RHEL_VERSION` vb.) iki sürümde | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): RHCOS 10.2: `NAME`, `VERSION="10.2.20261027-0 (Coughlan)"`, `VERSION_ID="10.2"`, `OSTREE_VERSION`, `OPENSHIFT_VERSION="5.0"`; **`RHEL_VERSION` yok**. Komuta `VERSION_ID` ve `OPENSHIFT_VERSION` eklendi. RHCOS 9.8 prova edilmedi. | LAB-09-04 Adım 1; quiz.md; quiz-answers.md |
| L4-02 | `rpm-ostree status` çıktı biçimi (RHCOS 10.2'de image tabanlı gösterim) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `State: idle`, tek dağıtım, satır başı `*` (`●` değil): `ostree-unverified-registry:quay.io/openshift-release-dev/ocp-v5.0-art-dev@sha256:…`, `Digest`, `Version`, `LayeredPackages: 9pfs cloud-init gvisor-tap-vsock-gvforwarder hyperv-daemons`. | LAB-09-04 Adım 1 |
| L4-03 | `/usr`'nin `ro` bağlanması (`findmnt`) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): OpenShift Local'da `ro` yok: `findmnt -T /usr` → `/ overlay rw,…,lowerdir+=/run/ostree/.private/cfsroot-lower,…`; `findmnt /usr` boş (`rc=1`); `[composefs] enabled = yes`, `[sysroot] readonly = true`; `/sysroot` xfs `rw`. | LAB-09-04 Adım 1 ve notu; README 5.11 |
| L4-04 | kubelet log satırlarındaki süreç adı (`kubenswrapper` / `kubelet`) | Kaynaktan kapatıldı (2026-12-08): `kubenswrapper` (MCO `kubelet.service` şablonu, `ExecStart=/usr/local/bin/kubenswrapper`). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `crc kubenswrapper[5570]: …` görüldü. Ek: `kubelet.service` birimi `disabled; preset: disabled` ama `active`; drop-in'lerde `wants-crc-custom.conf`; `changed on disk` uyarısı. | LAB-09-04 Adım 2 |
| L4-05 | Console Pod etiketi `app=console` | Kaynaktan kapatıldı (2026-12-08): `app=console` (`console-operator` Deployment şablonu); D4 için de geçerli. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Doğrulandı (`console-7bbfc495bb-qlqnq`). | LAB-09-04 Adım 3; demo-script D4 |
| L4-06 | `crictl inspect` go-template yolları (`.info.pid`, `.info.runtimeSpec.linux.cgroupsPath`) | Kaynaktan kapatıldı (2026-12-08): `.info.pid` ve `.info.runtimeSpec.linux.cgroupsPath` CRI-O 1.35/1.36'da geçerli; crictl şablonu PID'i bilimsel gösterime çevirmez. `\$CID` kaçışları doğru. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Çalıştı: `59108 kubepods-burstable-pod…slice:crio:8915c69…`. Çapasız `--name console` `console-operator`'ı da eşledi; komut `--namespace '^openshift-console$' --name '^console$'` olarak değişti. | LAB-09-04 Adım 3; LAB-09-04 Adım 3; quiz-answers.md |
| L4-07 | `crio status config` çıktısında `default_runtime` | Kaynaktan kapatıldı (2026-12-08): `crio status config` `/config` uç noktasından tam TOML döndürür; `grep "^\s*default_runtime"` eşleşir. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `default_runtime = "crun"` satırı çıktı. | LAB-09-04 Adım 4 |
| L4-08 | `runc` programının RHCOS 10.2'de bulunup bulunmadığı | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): RHCOS 10.2'de **yok** (`ls: cannot access '/usr/bin/runc'`); yalnızca `/usr/bin/crun`. | LAB-09-04 Adım 4; challenge-solutions 4.1 |
| L4-09 | MCP üyeliği (tek node `master` havuzunda, `worker` `MACHINECOUNT=0`) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Doğrulandı: `master` 1/1/1, `worker` 0. Havuz başına iki rendered config (38 günlük ve 174 dakikalık). Bundle MC'leri: `99-enable-transient-ro`, `99-node-sizing-for-crc`, `99-openshift-machineconfig-master-console`, `99-openshift-machineconfig-master-dummy-networks`; `99_master-chronyd-mask` **yok**. `machine-config-operator` Pod'u `1/1`. | LAB-09-04 Adım 5 |
| L4-10 | Ignition izi: `/etc/.ignition-result.json`, `journalctl -t ignition` (Adım 6) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `/etc/.ignition-result.json` var (`-rw-------`, 143 bayt, 1 Kasım 03:52); `journalctl -t ignition` → `-- No entries --`. | LAB-09-04 Adım 6 |
| L4-11 | Challenge 2: `runtimeSpec.linux.resources` değerlerinin `limits` ile eşleşmesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `case-1-web` (istek 100m/128Mi, sınır 200m/256Mi): `memory.limit=268435456`, `swap=268435456`, `cpu.quota=20000`, `period=100000`, `shares=102`. Çözümdeki `50m → 51` örneği `100m → 102` olarak güncellendi. | challenge-solutions 4.2 (`images/LAB-09-04-challenge-2.png`) |
| L4-12 | Challenge 3: `01-master-kubelet` dosya yolları | Kaynaktan kapatıldı (2026-12-08): `01-master-kubelet` dosyaları: `/etc/kubernetes/cloud.conf`, `/etc/kubernetes/crio-metrics-proxy.cfg`, `/etc/kubernetes/manifests/criometricsproxy.yaml`, `/etc/kubernetes/kubelet.conf`, `/usr/local/bin/kubenswrapper`; birimler `kubelet.service`, `kubelet-cleanup.service`. Canlı liste provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Canlı liste kaynakla aynı (beş `Path:`). | challenge-solutions 4.3; challenge-solutions 4.3 (`images/LAB-09-04-challenge-3.png`) |
| L4-13 | `findmnt -T /usr -no TARGET,FSTYPE,OPTIONS` satırı; OpenShift Local'da `oc get mc 99-enable-transient-ro` ve composefs/`transient-ro` etkisi | Komut değiştirildi (2026-12-08; `findmnt /usr` composefs'te boş dönebilir). Gerçek görünüm provada Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `99-enable-transient-ro` var (`IGNITIONVERSION 3.2.0`, `GENERATEDBYCONTROLLER` boş). Görünüm L4-03'te. | LAB-09-04 Adım 1; README 5.11; LAB-09-04 Adım 1 notu |
| L4-14 | `grep -iE 'kubelet\|crio'` → `kube-rbac-proxy-crio-<node>` statik Pod satırı | Kaynaktan (MCO `criometricsproxy.yaml`); provada gözlenecek Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Tek satır: `openshift-machine-config-operator  kube-rbac-proxy-crio-crc  1/1  Running`. | LAB-09-04 Adım 2, 5; README 5.3 |
| L4-15 | MCD `state` değerleri: `Done`, `Working`, `Degraded`, `Rebooting`, `Unreconcilable` | Kaynaktan kapatıldı (2026-12-08; MCO `constants.go`) Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Canlıda `state=Done` görüldü; diğer değerler gözlenmedi. | README 5.12; LAB-09-04 Adım 5; architecture.md |

### LAB-09-05

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L5-01 | `scripts/m09/pod-cases.sh` yazıldı mı; `setup`/`check`/`reset` çalışıyor mu | Betik yazıldı: `STATICALLY_VALIDATED` (sahte `oc` ile; `scripts/README.md`). Gerçek cluster'da `setup`/`check`/`reset --yes` provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `setup` (7 PASS, ~3 sn), `check` (`developer`, 3 PASS), `reset` (kuru, 2 PASS) ve `reset --yes` (3 PASS, proje silindi) gerçek cluster'da çalıştı. `reset --yes` TTY ister. Kurulumdan hemen sonra `check` `case-4-legacy`'yi bir an `READY` gösterdi (zamanlama). | LAB-09-05; README 10, 16; challenge-solutions 5, 7; LAB-09-05 Kurulum, Doğrulama, Temizlik, Eğitmen Notu |
| L5-02 | Dört vakanın iki sürümde aynı belirtiyi vermesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 5.0.0'da dört vaka beklenen belirtiyi verdi. 4.22.14 prova edilmedi. | challenge-solutions 5.1 |
| L5-03 | Vaka 2 `FailedCreate` iletisinin tam metni ve `used` değeri | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `exceeded quota: m09-lab05-quota, requested: requests.memory=1Gi, used: requests.memory=384Mi, limited: requests.memory=1Gi` (düzeltme sırasında bir olayda `used: 768Mi`). | challenge-solutions 5.1 (`images/LAB-09-05-bilet-2.png`) |
| L5-04 | Vaka 3 `FailedScheduling` iletisinin tam metni | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector. no new claims to deallocate, preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.` | challenge-solutions 5.1 (`images/LAB-09-05-bilet-3.png`) |
| L5-05 | Vaka 4: `ubi-minimal`'da `id` ve `sleep infinity`; log satırı | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Log: `ERROR: this app must run as root (uid=1001210000)`; `restricted-v2`; `CrashLoopBackOff`, `Exit Code: 1`. | challenge-solutions 5.1 (`images/LAB-09-05-bilet-4.png`) |
| L5-06 | Proje `admin` rolünün `ResourceQuota`/`LimitRange` yazamaması (ek gözlem) | Kaynaktan kapatıldı (2026-12-08): proje `admin`'i `limitranges`/`resourcequotas` yazamaz (Kubernetes bootstrap politikası yalnız okuma; OpenShift ek rolleri yazma eklemez). Ek gözlem iletisi provada. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Error from server (Forbidden): resourcequotas "m09-lab05-quota" is forbidden: User "developer" cannot patch resource "resourcequotas" …`; `can-i patch resourcequotas` → `no`, `can-i delete limitranges` → `no`. | LAB-09-02 Adım 8; challenge-solutions 7; challenge-solutions 5.1 (`images/LAB-09-05-ek-gozlem.png`) |
| L5-07 | Ek challenge 1: `runAsUser: 0` için Pod Security uyarısı ve SCC ret iletisi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): PodSecurity uyarısı hem `--dry-run=server` hem gerçek yamada (`runAsUser=0 (container "legacy" must not set runAsUser=0)` dahil); ReplicaSet `FailedCreate`: `unable to validate against any security context constraint: […restricted-v2: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: [1001210000, 1001219999], restricted-v3: …hostUsers…, restricted-v3: …[1000, 65534] …]`. `--type=merge` yama `containers` listesini ezip `image: Required value` verdi; stratejik yama kullanıldı. | challenge-solutions 5.2 (`images/LAB-09-05-ek-challenge-1.png`) |

## Örnek çıktıların kanıtla değiştirilmesi

Her lab "Örnek çıktı" blokları taşır. Gerçek çıktı `evidence/` altına (sırsız) kaydedilince ilgili blok "Gerçek çıktı (`evidence/…`, tarih)" olarak güncellenir. 3 üyeli etcd ve HA çıktıları `ENV-07`/`ENV-08` kurulana kadar örnek kalır (K-M09-2).

| Lab / adım | Örnek çıktı bloğu | `evidence/` dosyası | Tarih | Güncellendi mi? |
|---|---|---|---|---|
| LAB-09-01 Adım 1–7 | readyz, nodes, sahip tablosu, revizyon, etcd (tek üye), lease, apiservices | `evidence/README.md`; lab metni + `labs/images/LAB-09-01-*.png` | 2026-12-10 | Evet (VM provası) |
| LAB-09-01 Adım 5 | etcd 3 üye | `ENV-07`/`ENV-08` kanıtı | | Hayır (örnek kalır) |
| LAB-09-02 Adım 2–11 | `-v=6`, event'ler, admission izleri, iki 403, `crictl`, audit | `evidence/README.md`; lab metni + `labs/images/LAB-09-02-*.png` | 2026-12-10 | Evet (VM provası) |
| LAB-09-03 Adım 1–7 | clusterversion, CVO image, release info, co, capability, csv, inspect | `evidence/README.md`; lab metni + `labs/images/LAB-09-03-*.png` | 2026-12-10 | Evet (VM provası) |
| LAB-09-04 Adım 1–6 | os-release, rpm-ostree, servisler, crictl, runtime, MCP | `evidence/README.md`; lab metni + `labs/images/LAB-09-04-*.png` | 2026-12-10 | Evet (VM provası) |
| LAB-09-05 | `check` çıktısı, dört vakanın belirtileri | `evidence/README.md`; lab metni + `instructor/images/LAB-09-05-*.png` | 2026-12-10 | Evet (VM provası) |
| `demo-script.md` D1–D5 | Demo çıktıları | `evidence/M09-demos/` | | |

## Durum değişikliği

Bir lab baştan sona çalıştırılıp kanıtı `evidence/` altına kaydedildiğinde lab dosyasının "Doğrulama Durumu" bölümünü ben güncellerim (`DOCUMENTED` → `FUNCTIONALLY_VERIFIED`).

| Lab | Tarih | Ortam | Sonuç | Kanıt |
|---|---|---|---|---|
| LAB-09-01 | | | | |
| LAB-09-02 | | | | |
| LAB-09-03 | | | | |
| LAB-09-04 | | | | |
| LAB-09-05 | | | | |
