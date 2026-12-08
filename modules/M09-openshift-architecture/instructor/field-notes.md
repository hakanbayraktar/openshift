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
| LAB-09-01 | 35 dk | | İlk `oc debug node` image çekimi: | |
| LAB-09-02 | 45 dk | | Image çekimi (`httpd-24`): | |
| LAB-09-03 | 30 dk | | `oc adm release info`: | |
| LAB-09-04 | 35 dk | | | |
| LAB-09-05 | 25 dk | | Kurulum betiği: | |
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
| 1 | | | | |
| 2 | | | | |

## Materyal düzeltmeleri

| # | Dosya / bölüm | Sorun (yazım, yanlış bilgi, eksik açıklama, akış) | Önerilen düzeltme | Durum (açık / işlendi → hedef) |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Doğrulanmalı listesi

Her maddeyi ilk provada kapatın. "Sonuç" sütununa gözlemi (sırsız), "İşlendi" sütununa materyalde güncellenen yeri yazın.

> **Not — "Kaynaktan kapatıldı" ne demek?** 2026-12-08 teknik incelemesinde bazı maddeler resmî belge veya kaynak kodla kesinleştirildi ve materyale işlendi ("İşlendi" sütunu). Bunlar **çalıştırma kanıtı değildir**: provada gözleminizi aynı satırın "Sonuç" hücresinin sonuna ekleyin; kaynakla çelişen bir gözlem olursa gözlem kazanır ve materyal düzeltilir.

### Ortak / ders notu / mimari

| # | Madde | Nerede | Nasıl doğrulanır | Sonuç | İşlendi |
|---|---|---|---|---|---|
| D-01 | Node adı `crc`; Kubernetes, RHCOS, CRI-O sürüm dizgileri (iki sürüm) | README 5.1; LAB-09-01 Adım 1 | `oc get nodes -o wide` | | |
| D-02 | Yeni bir Pod'un `restricted-v2` mi `restricted-v3` mü aldığı (`hostUsers` belirtilmeden) | README 5.7 notu; LAB-09-02 Adım 5 | `openshift.io/scc` annotation'ı; `oc get scc restricted-v3` | Kaynaktan kapatıldı (2026-12-08): `restricted-v2`. `restricted-v3` `hostUsers` boş/`true` olan Pod'a uygulanmaz (`apiserver-library-go` `sccmatching/provider.go`, 4.22 = 5.0); iki SCC de `system:authenticated`'a bağlı. Gözlem provada. | README 5.7 notu; LAB-09-02 Adım 5; challenge-solutions 2.3 |
| D-03 | `kubeadmin`'in doğrudan oluşturduğu Pod'un daha geniş bir SCC (`anyuid`) alması | README 5.7 notu; LAB-09-02 Adım 9 | `--as` olmadan bir test Pod'u, `openshift.io/scc` | Kaynaktan kapatıldı (2026-12-08): belge: cluster-admin'in SCC kümesinde `anyuid` önceliklidir (`security-context-constraints-about.adoc`). Gözlem provada. | README 5.7 notu; LAB-09-02 Adım 9; notes.md 5 |
| D-04 | `MutatingAdmissionPolicy`'nin OpenShift 4.22 / 5.0'daki durumu | README 5.7 | `oc api-resources \| grep -i admissionpolicy`; sürüm notları | Kaynaktan kapatıldı (2026-12-08): 4.22: yalnızca TechPreviewNoUpgrade/DevPreviewNoUpgrade; 5.0: Default feature set (`openshift/api` `features/features.go`). Belgedeki destek ifadesi doğrulanamadı. | README 5.7, 5.14; architecture.md 17 |
| D-05 | 4.22'de etcd veritabanı boyutu varsayılanı | README 5.14 | 4.22 belgesi (`etcd/`) | Kaynaktan kapatıldı (2026-12-08): 4.22 varsayılan 8 GiB; artırma Teknoloji Önizlemesi, 8–32 GiB, yalnızca artırılabilir (`etcd-increase-db.adoc`). 5.0: feature gate olmadan 16 GiB'a kadar (`etcd-selectable-db.adoc`). | README 5.14; architecture.md 17 |
| D-06 | ClusterOperator sayısı (iki sürüm) | README 5.14; LAB-09-03 Adım 5 | `oc get co --no-headers \| wc -l` | | |
| D-07 | `operator.openshift.io` türleri (`kubeapiserver`, `etcd`, `kubescheduler`, `kubecontrollermanager` …) | `architecture.md` D3 tablosu | `oc api-resources --api-group=operator.openshift.io` | Kaynaktan kapatıldı (2026-12-08): `operator.openshift.io/v1` türleri mevcut: kubeapiservers, etcds, kubeschedulers, kubecontrollermanagers, openshiftapiservers, authentications, openshiftcontrollermanagers, machineconfigurations (`openshift/api` `release-5.0`). D3 sütunu doğru. | architecture.md D3 |
| D-08 | kube-controller-manager liderlik `Lease`'inin namespace'i ve adı | `architecture.md` D8; LAB-09-01 Adım 6 | `oc get lease -A \| grep controller-manager` | Kaynaktan kapatıldı (2026-12-08): `kube-system/kube-controller-manager` (KCM Operator'ı upstream varsayılanı değiştirmez); scheduler `openshift-kube-scheduler`. `kube-system`'de `apiserver-…` kimlik Lease'leri de listelenir. | LAB-09-01 Adım 6; architecture.md D8; challenge-solutions 1.4 |
| D-09 | `oc api-resources`, `apiservices` listesinde `Local` ↔ toplanmış API'ler | README 5.5; LAB-09-01 Adım 7 | `oc get apiservices` | | |
| D-10 | etcd'ye doğrudan bağlananlar: kube-apiserver, openshift-apiserver, oauth-apiserver | README 5.2, 5.4, 5.5; notes.md 3 | Kaynak: `cluster-openshift-apiserver-operator` `storageConfig.urls`, `cluster-authentication-operator` `--etcd-*` | Kaynaktan kapatıldı (2026-12-08); README'deki eski "hiçbir bileşen etcd'ye doğrudan konuşmaz" ifadesi düzeltildi | README 5.2, 5.4, 5.5; architecture.md D3; notes.md 3 |
| D-11 | RHCOS `rpm-ostree` ↔ `bootc` (5.0) | README 5.14 | `openshift/api` `release-5.0` `BootcNodeManagement` | Kaynaktan kapatıldı (2026-12-08): `bootc` yolu yalnızca TP feature set'inde; varsayılan `rpm-ostree`. `rpm-ostree status` biçimi provada | README 5.14 |

### LAB-09-01

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L1-01 | Control plane Pod adları ve `OWNER` değerleri (statik Pod → `Node/crc`; installer Pod'larının sahibi) | Kaynaktan kapatıldı (2026-12-08): statik Pod → `Node`; installer/pruner → `ConfigMap` (`revision-status-<N>`; `library-go` installer/prune denetleyicileri). Pod adları provada. | LAB-09-01 Adım 2; challenge-solutions 1.1 |
| L1-02 | `apiserver=true` ve `revision` etiketleri | Kaynaktan kapatıldı (2026-12-08): `apiserver: "true"` ve `revision` etiketleri Pod şablonunda var (`cluster-kube-apiserver-operator` `release-5.0`). | LAB-09-01 Adım 3 |
| L1-03 | `nodeStatuses` → `targetRevision`'ın kararlı durumda boş mu, `currentRevision`'a eşit mi olduğu | Kaynaktan kapatıldı (2026-12-08): başarılı kurulumdan sonra `targetRevision` 0, alan `omitempty` → jsonpath boş; örnekteki `target=` doğru (`library-go`, `openshift/api` `operator/v1/types.go`). | LAB-09-01 Adım 3; challenge-solutions 1.2 |
| L1-04 | Operator Deployment adları | Kaynaktan kapatıldı (2026-12-08): `kube-apiserver-operator`, `etcd-operator`, `authentication-operator` (Operator depolarının `manifests/` Deployment'ları). | LAB-09-01 Adım 4 |
| L1-05 | `/readyz?verbose` satırları | | |
| L1-06 | `Lease` adları ve `HOLDER` biçimi | Kaynaktan kapatıldı (2026-12-08): Lease adları `kube-scheduler`, `kube-controller-manager`. `HOLDER` biçimi provada gözlenecek. | LAB-09-01 Adım 6 |
| L1-07 | Kalan `installer-*` Pod sayısı ve `revision-pruner` ilişkisi (Challenge 2) | Kaynaktan kapatıldı (2026-12-08): `succeededRevisionLimit`/`failedRevisionLimit` varsayılan 5 (`library-go` `prune_controller.go`; `openshift/api`). Kalan installer Pod sayısı provada. | challenge-solutions 1.6 |
| L1-08 | `oc debug` iletileri (`Starting pod/…`, `Removing debug pod …`, `To use host binaries…`, `Temporary namespace …`) | Kaynak koddan doğrulandı (2026-12-08): ipucu satırı komutla çalıştırıldığında da yazılır; geçici namespace yalnızca etkin projede PSA `enforce=privileged` yoksa açılır. VM provasında gözlenecek | LAB-09-01/02/04 örnek çıktıları; README 5.11; M16 LAB-16-05 Adım 2 |
| L1-09 | etcd 3.6 `endpoint status -w table` 16 sütunlu biçim ve `QUOTA` değeri (`8.6 GB` beklenir) | Biçim kaynaktan (`openshift/etcd` `printer.go`); değerler provada | LAB-09-01 Adım 5; demo-script D2 |
| L1-10 | `ls -dv` ile revizyon dizinlerinin sayısal sıralanması | Komut düzeltildi (2026-12-08; `ls -d` revizyon ≥10'da yanlış sıralıyordu); provada gözlenecek | LAB-09-01 Adım 3 |

### LAB-09-02

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L2-01 | `-v=6` log satırının biçimi (`round_trippers.go`) ve `POST … 201 Created` satırı | | |
| L2-02 | Event `FROM` değerleri ve `AddedInterface` olayı | Kaynaktan kapatıldı (2026-12-08): Kubernetes 1.35/1.36 kubelet olay metinleri `Container created` / `Container started` (`kuberuntime_container.go`). `FROM` ve `AddedInterface` provada. | LAB-09-02 Adım 4 |
| L2-03 | `kubernetes.io/limit-ranger` annotation'ının tam metni | Kaynaktan kapatıldı (2026-12-08): şablon doğrulandı (`limitranger/admission.go`); tam metin provada. | LAB-09-02 Adım 5, 8 |
| L2-04 | `LimitRange` aşımı ret iletisinin tam metni (Adım 9) | Kaynaktan kapatıldı (2026-12-08): şablon doğrulandı (`limitranger/admission.go`); tam metin provada. | LAB-09-02 Adım 9 |
| L2-05 | `crictl pods` / `crictl ps` sütunları | | |
| L2-06 | Denetim günlüğü yolu (`kube-apiserver/audit.log`) ve OpenShift Local'da denetim profilinin açık olması (Adım 11) | Kaynaktan kapatıldı (2026-12-08): yol belgeyle doğru: `oc adm node-logs <node> --path=kube-apiserver/<dosya>`; tek node'da node adı öneki yok (`oc` `logs.go`). OpenShift Local denetim profili doğrulanamadı. | LAB-09-02 Adım 11 |
| L2-07 | Challenge 1: `exceeded quota` iletisinin tam metni ve `oc scale`'in başarılı dönmesi | Kaynaktan kapatıldı (2026-12-08): `exceeded quota` şablonu doğrulandı (`resourcequota/controller.go`); tam metin ve `oc scale` davranışı provada. | challenge-solutions 2.1 |

### LAB-09-03

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L3-01 | `ClusterVersion` koşul listesi ve `reason`'lar | | |
| L3-02 | CVO Pod image'ı = `status.desired.image` (OpenShift Local'da ayna adresi farkı) | | |
| L3-03 | `oc adm release info`'nun OpenShift Local'da pull secret'sız / `-a` ile çalışması ve süresi | Kaynaktan kapatıldı (2026-12-08): `-a` = `--registry-config`; argümansız çağrı bağlı cluster'ın sürümünü okur; `--pullspecs` var (`oc` kaynak kodu). Pull secret'sız çalışması ve süresi provada. | LAB-09-03 Adım 3 |
| L3-04 | `kube-apiserver` ClusterOperator'ının `relatedObjects` listesi | | |
| L3-05 | `capability.openshift.io/name` annotation'ının canlı ClusterOperator'larda bulunması | Kaynaktan kapatıldı (2026-12-08): CO manifest'leri `capability.openshift.io/name` taşır (ör. `olm` → `OperatorLifecycleManagerV1`, `cluster-olm-operator`). Canlı nesnede provada. | LAB-09-03 Adım 5 |
| L3-06 | `oc get csv -A`'da yalnızca `packageserver` görünmesi | Kaynaktan kapatıldı (2026-12-08): OpenShift Local'da `OperatorLifecycleManager` etkin (snc `install-config.yaml`) → `packageserver` CSV beklenir; ayrıca `co/operator-lifecycle-manager-packageserver`. | LAB-09-03 Adım 6; challenge-solutions 3.1 |
| L3-07 | `oc adm inspect` iletisi, dizin yapısı ve boyutu | | |
| L3-08 | Override tanımlıyken `ClusterVersion` `Upgradeable` koşulu ve gerekçe adı (Challenge 2) | Kaynaktan kapatıldı (2026-12-08): `Upgradeable=False`, reason `ClusterVersionOverridesSet` (birden çok neden → `MultipleReasons`; CVO `pkg/cvo/upgradeable.go`). | challenge-solutions 3.2 |
| L3-09 | Web Console **Administration → Cluster Settings** sekmeleri (Challenge 3; 5.0 düzeni) | | |

### LAB-09-04

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L4-01 | `/etc/os-release` alanları (`OSTREE_VERSION`, `RHEL_VERSION` vb.) iki sürümde | | |
| L4-02 | `rpm-ostree status` çıktı biçimi (RHCOS 10.2'de image tabanlı gösterim) | | |
| L4-03 | `/usr`'nin `ro` bağlanması (`findmnt`) | | |
| L4-04 | kubelet log satırlarındaki süreç adı (`kubenswrapper` / `kubelet`) | Kaynaktan kapatıldı (2026-12-08): `kubenswrapper` (MCO `kubelet.service` şablonu, `ExecStart=/usr/local/bin/kubenswrapper`). | LAB-09-04 Adım 2 |
| L4-05 | Console Pod etiketi `app=console` | Kaynaktan kapatıldı (2026-12-08): `app=console` (`console-operator` Deployment şablonu); D4 için de geçerli. | LAB-09-04 Adım 3; demo-script D4 |
| L4-06 | `crictl inspect` go-template yolları (`.info.pid`, `.info.runtimeSpec.linux.cgroupsPath`) | Kaynaktan kapatıldı (2026-12-08): `.info.pid` ve `.info.runtimeSpec.linux.cgroupsPath` CRI-O 1.35/1.36'da geçerli; crictl şablonu PID'i bilimsel gösterime çevirmez. `\$CID` kaçışları doğru. | LAB-09-04 Adım 3 |
| L4-07 | `crio status config` çıktısında `default_runtime` | Kaynaktan kapatıldı (2026-12-08): `crio status config` `/config` uç noktasından tam TOML döndürür; `grep "^\s*default_runtime"` eşleşir. | LAB-09-04 Adım 4 |
| L4-08 | `runc` programının RHCOS 10.2'de bulunup bulunmadığı | | |
| L4-09 | MCP üyeliği (tek node `master` havuzunda, `worker` `MACHINECOUNT=0`) | | |
| L4-10 | Ignition izi: `/etc/.ignition-result.json`, `journalctl -t ignition` (Adım 6) | | |
| L4-11 | Challenge 2: `runtimeSpec.linux.resources` değerlerinin `limits` ile eşleşmesi | | |
| L4-12 | Challenge 3: `01-master-kubelet` dosya yolları | Kaynaktan kapatıldı (2026-12-08): `01-master-kubelet` dosyaları: `/etc/kubernetes/cloud.conf`, `/etc/kubernetes/crio-metrics-proxy.cfg`, `/etc/kubernetes/manifests/criometricsproxy.yaml`, `/etc/kubernetes/kubelet.conf`, `/usr/local/bin/kubenswrapper`; birimler `kubelet.service`, `kubelet-cleanup.service`. Canlı liste provada. | challenge-solutions 4.3 |
| L4-13 | `findmnt -T /usr -no TARGET,FSTYPE,OPTIONS` satırı; OpenShift Local'da `oc get mc 99-enable-transient-ro` ve composefs/`transient-ro` etkisi | Komut değiştirildi (2026-12-08; `findmnt /usr` composefs'te boş dönebilir). Gerçek görünüm provada | LAB-09-04 Adım 1; README 5.11 |
| L4-14 | `grep -iE 'kubelet\|crio'` → `kube-rbac-proxy-crio-<node>` statik Pod satırı | Kaynaktan (MCO `criometricsproxy.yaml`); provada gözlenecek | LAB-09-04 Adım 2, 5; README 5.3 |
| L4-15 | MCD `state` değerleri: `Done`, `Working`, `Degraded`, `Rebooting`, `Unreconcilable` | Kaynaktan kapatıldı (2026-12-08; MCO `constants.go`) | README 5.12; LAB-09-04 Adım 5; architecture.md |

### LAB-09-05

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L5-01 | `scripts/m09/pod-cases.sh` yazıldı mı; `setup`/`check`/`reset` çalışıyor mu | Betik yazıldı: `STATICALLY_VALIDATED` (sahte `oc` ile; `scripts/README.md`). Gerçek cluster'da `setup`/`check`/`reset --yes` provada. | LAB-09-05; README 10, 16; challenge-solutions 5, 7 |
| L5-02 | Dört vakanın iki sürümde aynı belirtiyi vermesi | | |
| L5-03 | Vaka 2 `FailedCreate` iletisinin tam metni ve `used` değeri | | |
| L5-04 | Vaka 3 `FailedScheduling` iletisinin tam metni | | |
| L5-05 | Vaka 4: `ubi-minimal`'da `id` ve `sleep infinity`; log satırı | | |
| L5-06 | Proje `admin` rolünün `ResourceQuota`/`LimitRange` yazamaması (ek gözlem) | Kaynaktan kapatıldı (2026-12-08): proje `admin`'i `limitranges`/`resourcequotas` yazamaz (Kubernetes bootstrap politikası yalnız okuma; OpenShift ek rolleri yazma eklemez). Ek gözlem iletisi provada. | LAB-09-02 Adım 8; challenge-solutions 7 |
| L5-07 | Ek challenge 1: `runAsUser: 0` için Pod Security uyarısı ve SCC ret iletisi | | |

## Örnek çıktıların kanıtla değiştirilmesi

Her lab "Örnek çıktı" blokları taşır. Gerçek çıktı `evidence/` altına (sırsız) kaydedilince ilgili blok "Gerçek çıktı (`evidence/…`, tarih)" olarak güncellenir. 3 üyeli etcd ve HA çıktıları `ENV-07`/`ENV-08` kurulana kadar örnek kalır (K-M09-2).

| Lab / adım | Örnek çıktı bloğu | `evidence/` dosyası | Tarih | Güncellendi mi? |
|---|---|---|---|---|
| LAB-09-01 Adım 1–7 | readyz, nodes, sahip tablosu, revizyon, etcd (tek üye), lease, apiservices | `evidence/LAB-09-01/` | | |
| LAB-09-01 Adım 5 | etcd 3 üye | `ENV-07`/`ENV-08` kanıtı | | |
| LAB-09-02 Adım 2–11 | `-v=6`, event'ler, admission izleri, iki 403, `crictl`, audit | `evidence/LAB-09-02/` | | |
| LAB-09-03 Adım 1–7 | clusterversion, CVO image, release info, co, capability, csv, inspect | `evidence/LAB-09-03/` | | |
| LAB-09-04 Adım 1–6 | os-release, rpm-ostree, servisler, crictl, runtime, MCP | `evidence/LAB-09-04/` | | |
| LAB-09-05 | `check` çıktısı, dört vakanın belirtileri | `evidence/LAB-09-05/` | | |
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
