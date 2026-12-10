# M08 — Öğrenirken Notlarım

Bu dosya, M08'i (Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme) öğrenci gözüyle çalışırken aldığım notlar içindir: Developer Sandbox ve OpenShift Local'da gördüğüm gerçek çıktılar, süreler, takıldığım yerler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notu (`README.md`), yedi lab (`LAB-08-01`–`LAB-08-07`), `instructor/` dosyaları ve `RB-018`/`RB-019` runbook'larında "doğrulanmalı" diye işaretlenmiş maddeleri tek yerde toplar; ilk provada bu liste kapatılır.

> **Not — Bu modülde sır sızıntısı riski yüksektir** (Secret'lar, veritabanı parolası, registry kimlikleri). Gerçek komut çıktılarını buraya değil, `evidence/LAB-08-NN/` altına koyun; burada yalnızca bağlantısını verin. Kaydetmeden önce şunları yer tutucuyla değiştirin veya silin:
>
> - **Hiçbir zaman kaydedilmez:** `oc get secret -o yaml` çıktısı, `oc extract secret/…` çıktısı, `notes-db` parolası, `.dockerconfigjson` içeriği, `podman login` kimlik dosyası, `oc adm inspect` dizinindeki Secret ve ortam değişkeni dosyaları, OAuth token'ı (`sha256~…`), `oc login --token=…`, `~/.kube/config`, pull secret, `kubeadmin` parolası.
> - **GCP bilgileri:** proje kimliği, VM adı, harici IP, Linux kullanıcı adı → `<PROJE_ID>`, `<VM_ADI>`, `<GENEL_IP>`, `<KULLANICI>`.
> - **Developer Sandbox bilgileri:** kullanıcı adı, proje adı, API adresi, Route alan adı → `<KULLANICI>`, `<SANDBOX_NS>`, `<SANDBOX_API>`, `<SANDBOX_APPS_DOMAIN>`.
>
> Pod adları, image digest'leri, PV adları (`pvc-…`), event metinleri, OpenShift Local'ın yerel adları (`api.crc.testing`, `*.apps-crc.testing`) kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| İstemci bilgisayar | işletim sistemi (`uname -s`): · mimari (`uname -m`): · kabuk (`$SHELL`): · `curl --version` (ilk satır): |
| Developer Sandbox (ENV-00) | etkin mi? · OpenShift / Kubernetes sürümü: · varsayılan StorageClass: |
| ENV-01 makinesi | GCP RHEL 10.3 VM (bölge, makine türü, vCPU/RAM) / yerel |
| OpenShift Local | `crc version`: (2.64.0 / OpenShift 4.22.14 veya 2.65.0 / OpenShift 5.0.0) · `crc config get memory`: · izleme açık mı (`crc config get enable-cluster-monitoring`): |
| `oc` (ENV-01 VM / yerel) | `oc version`: |
| Helm | `helm version`: · kurulum yolu (ayna klasörü, işletim sistemi): |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen (ENV-00) | Ölçülen (ENV-01) | Bekleme (image çekme, build) | Not |
|---|---|---|---|---|---|
| README okuma (1–5.2) | ~45 dk | | | — | |
| README okuma (5.3–5.5) | ~45 dk | | | — | |
| README okuma (5.6–5.8, 10) | ~40 dk | | | — | |
| README okuma (5.9–5.11, 6, 11, 12) | ~45 dk | | | — | |
| `LAB-08-01` — ConfigMap ve Secret | ~35 dk | | | hızlı kurulum build'i: · volume güncellemesi: | |
| `LAB-08-02` — PVC ile veritabanı | ~35 dk | | | PostgreSQL image çekme: · `Pending` → `Bound`: | |
| `LAB-08-03` — Probe, istek, limit | ~35 dk | | | — | |
| `LAB-08-04` — Ölçekleme ve HPA | ~25 dk | | | HPA tepkisi: · küçülme: | |
| `LAB-08-05` — Helm ve Kustomize | ~35 dk (+~10 dk) | | | Helm build turu: · Kustomize build turu: | |
| `LAB-08-06` — İlk teşhis | ~30 dk | | | — | |
| `LAB-08-07` — Challenge | ~45 dk | | | arızaların oluşması: | |
| Mini proje | — | | | — | |
| Demo D1–D5 provası (`demo-script.md`) | ~33 dk | | | — | |
| ENV-01 izlemeyi açma (`crc stop` + `crc start`) | ~20 dk | — | | | |
| Ders sonrası sıfırlama ve durdurma (`notes.md` §7) | — | | | `crc stop` + VM `TERMINATED`: | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir; ölçülen süreler buraya yazıldıktan sonra materyal güncellenir.

## Ortam gözlemleri

| # | Gözlem konusu | ENV-00 (Sandbox) | ENV-01 (OpenShift Local) | Tarih |
|---|---|---|---|---|
| 1 | `oc get storageclass` (ad, provisioner, `volumeBindingMode`, `reclaimPolicy`, varsayılan işareti) | | | |
| 2 | `oc describe quota` (`compute-deploy`, `compute-build`, `storage`, nesne sayıları) | | — | |
| 3 | `oc describe limitrange` (varsayılan istek/limit) | | — | |
| 4 | `oc adm top pods` çalışıyor mu? | | | |
| 5 | `oc auth can-i create horizontalpodautoscalers.autoscaling` | | | |
| 6 | Secret volume'de `--default-mode=0400` ile görülen gerçek izin ve sahiplik (`LAB-08-01` Adım 7) | | | |
| 7 | ConfigMap volume güncellemesinin gerçek gecikmesi (`LAB-08-01` Adım 5) | | | |
| 8 | PostgreSQL Pod'unun UID'si ve veri dizininin izinleri (`oc exec deployment/notes-db -- id; ls -ld /var/lib/pgsql/data`) | | | |
| 9 | `OOMKilled` için gereken bellek limiti (32Mi yetti mi?) (`LAB-08-03` Adım 7) | | | |
| 10 | Bir yük Pod'uyla HPA'nın ulaştığı kopya sayısı (`LAB-08-04` Adım 7) | | | |

## Takıldığım yerler

| # | Lab / adım | Ortam | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Ortam | Komut | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|---|
| 1 | | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Doğrulanmalı listesi

İşaretlemeden önce sonucu kısa bir notla yazın; sonuç materyaldekinden farklıysa "Malzemede düzeltilmesi gerekenler" tablosuna da satır ekleyin. Canlı kanıtları arındırılmış biçimde `evidence/LAB-08-NN/` altına kaydedin.

> **Not — VM provası (2026-12-10):** Aşağıdaki maddelerin bir kısmı kursun GCP VM'inde (OpenShift Local 5.0.0, Kubernetes v1.36.5, izleme açık, `crc-host`, `developer`) yapılan provada kapatıldı; her birinin sonunda "Prova gözlemi" notu ve işlendiği yer (→) yazılıdır. `[x]` yalnızca gözlemin maddeyi tamamen kapattığı yerlerde konmuştur; Sandbox (ENV-00) ve Console ile ilgili maddeler açık kalır. Bu notlar provanın kaydıdır; kendi çalışmanızda farklı bir sonuç görürseniz "Sonuç:" kısmına yazın. Prova özeti: `../evidence/README.md`.

### Kaynaktan kapatılanlar (teknik inceleme, 2026-12-08)

Aşağıdaki maddeler resmî kaynak koddan veya şablondan doğrulandı ve materyalden "doğrulanmalı" ifadesi kaldırıldı. Canlı kümede **görülmediler**; ilk provada gördüğünüz değer farklıysa "Malzemede düzeltilmesi gerekenler" tablosuna yazın.

- Sandbox şablonu (`codeready-toolchain/host-operator`, `base1ns`): `compute-deploy` istek 3000m CPU / 30Gi, limit 30000m / 30Gi; `storage` 10 PVC, 80Gi, geçici depolama 15Gi; `LimitRange` varsayılan limit 1000m/1000Mi, varsayılan istek 10m/64Mi; ConfigMap 100, Secret 100, Pod 50; boşta kalma süresi 43200 sn (12 saat).
- OpenShift Local izleme: en az 14336 MiB önerilir; açıldıktan sonra kapatılamaz (`crc-org/docs`, `administrative-tasks.adoc`).
- OpenShift Local depolama: `crc-csi-hostpath-provisioner`, `Retain`, `WaitForFirstConsumer`; veri `/var/lib/csi-hostpath-data/` altında. `Retain` PV silinince disk dizini **silinmez** (`crc-org/snc` `release-4.22`; Kubernetes belgesi). Disk boşaltma adımı `notes.md` §7.2'ye yazıldı (yıkıcı, isteğe bağlı).
- Ortam değişkenleri: kubelet her container başlatılışında ConfigMap/Secret'tan yeniden üretir; `CrashLoopBackOff`'ta bekleyen container düzeltilmiş ConfigMap'i bir sonraki denemede okur (`kubelet_pods.go`).
- EndpointSlice: readiness'ı başarısız `Running` Pod dilimde kalır, `conditions.ready: false` taşır; `oc get endpointslice` `ENDPOINTS` sütunu bütün adresleri basar (Kubernetes `release-1.35`). LAB-08-03 Adım 4 buna göre değiştirildi.
- `oc new-project` yeni bir kubeconfig bağlamı (`ns/cluster/user`) yazar; CRC'nin `crc-developer` bağlamında ad alanı boştur. LAB-08-03 8-B artık bağlam değiştirmez (`oc --context=crc-admin … -n lab08-notes`).
- `oc adm inspect deployment/…` yalnızca Deployment YAML'ını yazar; Pod/log/event için `oc adm inspect ns/<proje>`; Secret `data` değerleri çıkarılır, düz `env` değerleri kalır.
- sclorg PostgreSQL: `PGUSER=postgres` + yerel soket → `oc exec … psql` parolasız çalışır; parola her container başlangıcında yeniden ayarlanır (`set_passwords.sh`); kullanıcı adı değişince dolu PVC'de `notes-db` `CrashLoopBackOff` (`role "..." does not exist`).
- `oc set env --list` biçimi ve `envFrom`'u göstermemesi; `oc set env --from`'un değer değil `configMapKeyRef` yazması ve anahtar sırasının rastgele olması (`env.go`).
- `oc set volume --overwrite` kaynağı korur; `--default-mode` yalnızca secret/configmap için; liste başlığı `Tür Ad` biçiminde (`volume.go`; tür boş gelebilir).
- `oc debug`: `/bin/sh`, probe'ları ve etiketleri kaldırır, `RestartPolicy: Never`, Pod adı `<ad>-debug-xxxxx` (`debug.go`).
- `oc new-build` etiketi `build=<ad>` (`newbuild.go`).
- `oc status --suggest` "is crash-looping" metni (`kubegraph/analysis/pod.go`).
- `oc secrets link` varsayılanı `--for=mount`; `edit` rolü ServiceAccount güncelleyebildiği için `oc secrets link` için yeter.
- `oc policy add-role-to-user system:image-puller system:serviceaccount:A:default -n B` 4.22 belgesiyle aynı (RB-019 N9).
- `KubePodCrashLooping` ve `KubeContainerWaiting` yalnızca `openshift-.*|kube-.*|default` ad alanlarını kapsar; `KubeContainerWaiting` 1 saat bekler ve `CrashLoopBackOff`'u dışlar (CMO `release-4.22`).
- `oc adm top pods` izni: metrik okuma izni `view`/`edit`/`admin` rollerine eklenir (CMO). Sandbox'ta metriklerin gelmesi ayrıca aşağıda.
- Kustomize `behavior: merge`: birleşen ConfigMap sonek alır, Deployment başvurusu güncellenir (Kustomize `api/v0.20.1`).
- Helm: upstream sürüm uyumu tablosuna göre 3.22.x → Kubernetes 1.34–1.37 (4.22 ve 5.0 için uygun); aynadaki `latest` 2026-12-08'de 3.20.2.4-81'i gösteriyor (3.20.x → 1.32–1.35, 5.0'ı kapsamaz). Lab 3.22.1-95'e sabit. Red Hat KB uyumluluk matrisine erişilemedi.
- `fsGroup` + Secret volume `defaultMode 0400` → `0440` beklentisi kaynakla uyumlu (canlı izin aşağıda).
- LAB-08-03 Adım 1 kota örneği: `limits.cpu` kullanımı 2 (notes-api LimitRange 1 + notes-db manifest 1).

### Ortam ve izinler (README 3.1, 7) — canlı teyit

- [ ] Sandbox: varsayılan StorageClass, bağlama modu, `reclaimPolicy`; `oc get storageclass` izni. Sonuç:
- [ ] Sandbox: şablon değerlerinin (yukarıda) canlı projede aynı görünmesi (`oc describe quota`, `oc describe limitrange`). Sonuç:
- [ ] Sandbox: metrik API'sinin yanıt vermesi (`oc adm top pods`); `oc auth can-i create horizontalpodautoscalers.autoscaling`. Sonuç:
- [ ] Sandbox: `oc debug deployment/…` çalışması. Sonuç:
- [ ] Sandbox: Helm release kurma (ek izin gerekmemesi); release Secret'larının etiketi (`owner=helm`). Sonuç:
- [ ] Sandbox: 12 saatlik boşta bekletmeden sonra PVC ve verinin durması. Sonuç:
- [ ] ENV-01: izlemeyi açtıktan sonra metrik API'sinin gelmesi; 24576 MiB'ın yeterliliği; bağlam adları `crc-admin`/`crc-developer`; `oc --context=crc-admin` ile kota oluşturma ve sonra `oc project -q` → `lab08-notes`. `crc-admin` token'ının süresi dolmuş muydu? Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İzleme açık kümede `oc adm top pods` `developer` ile çalıştı; HPA metrik aldı. Bağlam adları `crc-admin` (ad alanı `default`, boş değil), `crc-developer` (ad alanı boş), `lab08-notes/api-crc-testing:6443/developer`. `oc --context=crc-admin create quota … -n lab08-notes` sonrası `oc whoami` → `developer`, `oc project -q` → `lab08-notes`. `crc-admin` token'ı geçerliydi. 24576 MiB'ın yeterliliği ölçülmedi (lab süresince küme yanıt verdi). → LAB-08-03 8-B, LAB-08-04

### ConfigMap ve Secret (README 5.1–5.2, `LAB-08-01`)

- [x] ConfigMap volume güncellemesinin gerçek gecikmesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 61–81 sn. → LAB-08-01 Adım 5
- [x] `--default-mode=0400` ile `fsGroup` altında görülen gerçek izin (`0440` bekleniyor). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `0440` (`-r--r-----`), grup `fsGroup`. → LAB-08-01 Adım 7
- [x] `oc apply` ile `last-applied-configuration` uyarısının metni. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Warning: resource persistentvolumeclaims/notes-db is missing the kubectl.kubernetes.io/last-applied-configuration annotation which is required by oc apply. oc apply should only be used on resources created declaratively by either oc create --save-config or oc apply. The missing annotation will be patched automatically.` (LAB-08-05 Adım 10'da görüldü). → LAB-08-05 Adım 10
- [x] `oc set volume deployment/AD` liste başlığının gerçek biçimi (`Deployment notes-api` mı, ` notes-api` mı?). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ` notes-api` (başta boşluk, tür boş); LAB-08-06'da ` m08-diag-worker`. → LAB-08-01, LAB-08-06 Adım 9

### PVC ve veritabanı (README 5.3, `LAB-08-02`)

- [ ] PostgreSQL image'ının (`registry.redhat.io/rhel9/postgresql-16:9.9`) Sandbox ve ENV-01'de kümenin pull secret'ıyla çekilmesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ENV-01'de kümenin pull secret'ıyla çekildi (15,7 sn). Sandbox prova edilmedi. → LAB-08-02 Adım 4
- [x] Rastgele UID ile hostpath volume'de veritabanının açılması. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `uid=1001290000`; `/var/lib/pgsql/data` `drwxrwsr-x root 1001290000`; `1/1` 29 sn. → LAB-08-02 Adım 4
- [ ] Kullanıcı adı değişikliğinde `notes-db` logundaki tam metin (`role "..." does not exist`). Sonuç:
- [x] Log satırlarının tam metni (`storage: postgresql …`). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `… INFO notes_api: notes-api v1 (env=dev-2) starting on …; storage: postgresql (host=notes-db port=5432 dbname=notes user=notes)`. → LAB-08-02 Adım 6
- [ ] ENV-01: hostpath dizin adının PV adıyla eşleşmesi (`/var/lib/csi-hostpath-data/<PV>`); disk boşaltmadan önce/sonra `df` (`notes.md` §7.2). Sonuç:

### Probe'lar, kaynaklar, kota (README 5.4–5.5, `LAB-08-03`)

- [x] 32 MiB limitin `OOMKilled` üretmesi (yoksa 24 MiB). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 32 MiB yetti; 2 sn'de `OOMKilled`, `Exit Code: 137`. → LAB-08-03 Adım 7
- [x] `oc describe deployment` probe satırlarının biçimi; event metinleri (`Readiness probe failed`, `Liveness probe failed`, `Killing`, `BackOff`). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `    Liveness:   http-get http://:8080/healthz delay=0s timeout=2s period=10s #success=1 #failure=3` (iki nokta sonrası iki boşluk hizası). Kubernetes 1.36'da event mesajları `spec.containers{notes-api}:` önekiyle başlıyor; `Killing` → `Container notes-api failed liveness probe, will be restarted`; `BackOff` → `Back-off restarting failed container notes-api in pod …_lab08-notes(<uid>)`. → LAB-08-03 Adım 3, 4, 6; README 5.4.3 notu
- [x] Adım 4'teki EndpointSlice jsonpath çıktısı (`<IP> ready=false`, sekmeyle ayrılmış). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `10.217.0.249	ready=false`; düz `oc get endpointslice` IP'yi göstermeye devam etti. → LAB-08-03 Adım 4
- [x] 8-A/8-B `exceeded quota` mesajının tam metni; Pod adı önek biçiminde mi (`pods "notes-api-6d9f8b7c5-"`), tam ad mı? (README 5.5.2 ve LAB-08-03 önek biçimini kullanıyor.) Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Tam ad: `Error creating: pods "notes-api-5595f4656f-ms5hr" is forbidden: exceeded quota: lab08-compute, requested: requests.cpu=2, used: requests.cpu=150m, limited: requests.cpu=1`; her deneme farklı Pod adıyla ayrı event (10 sn'de 10), sonra `(combined from similar events)`. Önek biçimi yanlıştı. 8-A (Sandbox) prova edilmedi. → LAB-08-03 8-A/8-B, README 5.5.2, slides/outline.md (slayt 31)
- [x] Python S2I image'ında `curl` bulunması (`LAB-08-03` Challenge 3). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `/usr/bin/curl` var. → LAB-08-03 İpucu 3, `challenge-solutions.md`

### Ölçekleme ve HPA (README 5.6, `LAB-08-04`)

- [x] Tek `curl` döngüsünün HPA'yı tetiklemeye yetmesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Yetti: 26 sn'de `402%`, 1 → 3; üç kopyada ~275%. → LAB-08-04 Adım 7
- [x] `oc describe hpa` koşul ve event metinleri; `<unknown>` durumundaki ifade. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İlk anda `cpu: <unknown>/50%`, `REPLICAS 0`; bir dakika sonra `ValidMetricFound`; yük altında `ScaleDownStabilized`, `ScalingLimited True TooManyReplicas`; event `New size: 3; reason: cpu resource utilization (percentage of request) above target`, `New size: 1; reason: All metrics below target`. Metrik API'si olmadığındaki ifade görülmedi (izleme açıktı). → LAB-08-04 Adım 5, 7, 8
- [x] Router'ın tek Service'li Route'ta istekleri dağıtma davranışı (`LAB-08-04` Adım 2). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 3 kopyada 9'ar istekli iki denemede yalnızca iki Pod yanıt verdi (7/2, 5/4); yeni Pod'lar 4 sn'likti. → LAB-08-04 Adım 2
- [ ] agnhost image'ının Sandbox'ta rastgele UID ile `curl` çalıştırması. Sonuç:

### Helm ve Kustomize (README 5.7–5.8, `LAB-08-05`)

- [ ] Console'daki **Command Line Tools** bağlantısının hangi Helm sürümünü gösterdiği (`latest` mi?). Sonuç:
- [ ] Helm v4 arşivinin içeriği ve labdaki komutların v4'te aynı çalışması. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Denenmedi (yalnızca 3.22.1-95). → —
- [x] `notes-app` chart'ının `helm lint` ve `helm template` ile hatasız işlenmesi (`2 kind: ConfigMap`). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `helm lint`: 0 hata, `[INFO] Chart.yaml: icon is recommended`; `helm template` 14 nesne, 2 `ConfigMap`. → LAB-08-05 Adım 4
- [x] Helm'in bıraktığı PVC'nin `oc apply -k` ile sorunsuz devralınması. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `last-applied-configuration` uyarısıyla `persistentvolumeclaim/notes-db configured`; veri korundu (`helm ile kuruldu` notu Kustomize kurulumunda da var). → LAB-08-05 Adım 10
- [ ] `behavior: merge` sonrası gerçek sonekli ConfigMap adı (`LAB-08-05` Challenge 1). Sonuç:
- [ ] Console'daki Helm sayfasının menü yolu (4.22 birleşik görünüm). Sonuç:

### Teşhis (README 5.9–5.11, `LAB-08-06`, `LAB-08-07`, RB-018, RB-019)

- [x] `oc rsh` hata metni çöken container'da. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `error: unable to upgrade connection: container not found ("m08-diag-worker")` (iki denemede aynı). → LAB-08-06 Adım 7
- [x] Console'da önceki container logunun nasıl seçildiği. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10, Console, `kubeadmin`): Pod → **Logs** sekmesinde sağ üstte **Current log** açılır listesi; seçenekler **Current log** ve **Previous log**. Events sekmesi aynı event'i tek kartta sayıyor ("14 times in the last 42 minutes"). → LAB-08-06 Adım 10
- [x] `oc adm inspect ns/<proje>`'nin `edit` rolüyle hangi kaynaklarda yetki uyarısı verdiği. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `developer` ile `egressfirewalls.k8s.ovn.org`, `egressqoses.k8s.ovn.org`, `servicemonitors.monitoring.coreos.com` listelenemedi; dizin yazıldı ama komut `error: inspection completed with the errors …` ile bitti. Dökümde `core/secrets.yaml` da var (içerik açılmadı). → LAB-08-06 Adım 11
- [x] LAB-08-06: `notes-api` açılış satırının biçimi (`2026-12-08 10:09:41,512 INFO notes_api: …`); worker'ın ilk `heartbeat` satırının 30 sn sonra gelmesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `2026-12-10 15:46:09,751 INFO notes_api: notes-api v1 (env=diag) starting on …; storage: in-memory (…)`; worker'ın ilk `heartbeat` satırı 30 sn sonra geldi. → LAB-08-06 Adım 5, 9
- [x] `break-and-fix.sh` ilk canlı çalıştırma: önizleme, `--apply`, `--status` biçimi, `--delete --yes`. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Ön izleme `8 pass`, `--apply` 21 nesne ve `7 pass`; `--status` tablosu metindeki biçimde, 5/5 sağlıklıyken `exit=0`; `--delete --yes` yalnızca 21 etiketli nesneyi sildi, `4 pass`, proje kaldı. Betiğin önerdiği komutlar göreli yol (`bash scripts/m08/…`) kullanıyor. → LAB-08-07 Adım 1, Temizlik
- [ ] `ImagePullBackOff` event metinleri: `registry.access.redhat.com`'da var olmayan etiket (`manifest unknown`?), quay.io'da var olmayan depo (`unauthorized`?), `mirror.gcr.io` erişimi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `spec.containers{httpd}: Failed to pull image "…httpd-24:10.3.1": unable to pull image or OCI artifact: pull image err: initializing source docker://…: reading manifest 10.3.1 in registry.access.redhat.com/ubi10/httpd-24: manifest unknown; artifact err: …`; T2: `… reading manifest sha256:… in quay.io/m08-course-example/billing: unauthorized: access to the requested resource is not authorized`. `mirror.gcr.io/library/httpd:2.4` ENV-01'den çekildi. Sandbox prova edilmedi. → LAB-08-07, `challenge-solutions.md`
- [x] Resmî `httpd:2.4` image'ının rastgele UID ile hata metni (`could not bind to address [::]:80`). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `(13)Permission denied: AH00072: make_sock: could not bind to address [::]:80`, aynısı `0.0.0.0:80` için, `no listening sockets available, shutting down`, `AH00015: Unable to open logs`; `Exit Code: 1`, SCC `restricted-v2`. → `challenge-solutions.md`
- [x] T5'te arızanın ortaya çıkma süresi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İlk öldürme ~1 dk'da (3 dk'lık Pod'da `Killing (x3 over 2m10s)`); 2. dakikada `RESTARTS 2`, 3. dakikada `3`. `--status` 2. dakikada `0/1 503`, 3. dakikada `1/1 200` gösterdi. → LAB-08-07 Adım 1 Not, `challenge-solutions.md`
- [ ] RB-018: CRI-O'da bulunamayan çalıştırılabilir dosyanın gerçek nedeni ve metni (`CreateContainerError` / `RunContainerError`, `executable file not found in $PATH`). Sonuç:
- [ ] RB-018 geri alma: yalnızca `.data` yedeğiyle `oc set data` dönüşü. Sonuç:
- [ ] RB-019 N8: politika engeli metinleri (`is blocked in /etc/containers/registries.conf…`, `rejected by policy`) — yalnızca yönetici izniyle, izole bir kümede. Sonuç:
- [ ] RB-018/RB-019'daki PromQL ifadelerinin ve etiket adlarının hedef kümede çalışması. Sonuç:

### Provada ortaya çıkan ek gözlemler (2026-12-10)

- [x] `oc logs --previous` Pod `Error` durumundayken `unable to retrieve container logs for cri-o://…` verdi (LAB-08-07 T3); aynı Pod `CrashLoopBackOff`'tayken hem `oc logs` hem `oc logs --previous` hata satırını gösterdi. LAB-08-06'da da düz `oc logs` tam çöküş logunu gösterdi. → README 5.9 ve sorun giderme tablosu, slayt 50 notu, LAB-08-07 ipuçları ve Sık hatalar
- [x] VM'de `skopeo` kurulu değil. `podman search --list-tags REGISTRY/DEPO` varsayılan sınırda `ubi10/httpd-24` için `10.3`'ü göstermedi; `--limit 1000` ile göründü. → LAB-08-07 İpucu A, Sık hatalar
- [x] Düzeltilmiş `m08-orders` Pod'u `--delete`'ten sonra en az 11 sn `Terminating` kaldı (Python sunucusu `SIGTERM` işleyicisi tanımlamıyor; çıkarım). → LAB-08-07 Temizlik
- [x] LAB-08-07 T4 katmanlı: image düzelince Route `503`, EndpointSlice portu `80`; Service `targetPort` 8080 yapılınca `200`. → `challenge-solutions.md`
- [x] Probe'ların tek başına sıfır kesinti sağlamadığı: RollingUpdate sırasında 78 istekte 2, 82 istekte 2 hata; `preStop` ile 0/92 ve 0/96. → LAB-08-03 Ek bölümü
- [x] Rollout'un hemen ardından `{.items[0]}` ve `oc logs deployment/AD` eski Pod'u seçebiliyor (`Found 2 pods, using pod/…`). → LAB-08-02, LAB-08-03, LAB-08-07 Sık hatalar
- [x] `oc status --suggest` çöken her Pod için `oc adm policy add-scc-to-user anyuid` önerisi ekliyor; öğrenciye bunun çözüm olmadığı söylenmeli. → LAB-08-06 Uyarı
- [x] `oc get all` ve `oc status` OpenShift 5.0'da `apps.openshift.io/v1 DeploymentConfig is deprecated in v4.14+, unavailable no sooner than v6.0+` uyarısı yazıyor. → LAB-08-05, LAB-08-07 Temizlik
- [x] LAB-08-06 hızlı kurulumu (`oc new-build`) ENV-01'de 1 dk sürdü; nesnelerde `build=notes-api` etiketi var. `oc new-build`'in ImageStream'inde `lookupPolicy.local` kapalı olduğu için Adım 1'den sonra ilk ReplicaSet `notes-api:latest` adıyla bir Pod açtı (`docker.io/library/notes-api: requested access to the resource is denied`, `ImagePullBackOff`) ve bu Pod yeni ReplicaSet hazır olmadığı için kapanmadı (iki denemede aynı). `oc set image-lookup notes-api` sonrası tek Pod. → LAB-08-06 hızlı kurulum İpucu, Sık hatalar
- [x] Kubernetes 1.36 event mesajları `spec.containers{AD}: ` önekiyle başlıyor. RB-018/RB-019 tabloları ve quiz örnekleri öneksiz bırakıldı (anahtar ifadeler aynı). → README 5.4.3 notu

### Demolar (`demo-script.md`)

- [ ] D2'de `ubi-minimal`'in rastgele UID ile `/data`'ya yazabilmesi. Sonuç:
- [ ] D1'de volume güncellemesinin süresi. Sonuç:
- [ ] Yedek planda `agnhost netexec`'in bilinmeyen yola `404` döndürmesi. Sonuç:

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Canlı provadan sonra şu "Örnek çıktı" bloklarını gerçek (arındırılmış) çıktılarla değiştirin veya örnek olarak bırakıp `evidence/` bağlantısı ekleyin:

> **Not — Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10):** Lab metinlerindeki ENV-01 çıktıları "Gerçek çıktı" görüntüleriyle değiştirildi (her labın Doğrulama Durumu tablosu ve `../evidence/README.md`). ENV-00'a özgü örnek bloklar (ör. LAB-08-03 8-A) ile RB-018/RB-019 tabloları örnek olarak kaldı.

- `LAB-08-02` Adım 2–3 (`oc get storageclass`, PVC `Pending` event'i)
- `LAB-08-03` Adım 1 (`LimitRange`, kota), Adım 7 (`OOMKilled`), Adım 8-A (`exceeded quota`)
- `LAB-08-04` Adım 5 ve 7 (`oc describe hpa`)
- `LAB-08-05` Adım 5 (`helm install`), Adım 9 (`diff`)
- `LAB-08-06` Adım 3–4 ve 8
- `RB-018` bölüm 7 ve `RB-019` bölüm 7 tablolarındaki ifadeler
