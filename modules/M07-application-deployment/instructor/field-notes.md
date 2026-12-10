# M07 — Öğrenirken Notlarım

Bu dosya, M07'yi (Uygulama Dağıtımı: Deployment, Service, Route ve Build) öğrenci gözüyle çalışırken aldığım notlar içindir: Developer Sandbox ve OpenShift Local'da gördüğüm gerçek çıktılar, build süreleri, takıldığım yerler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notu (`README.md`), yedi lab (`LAB-07-01`–`LAB-07-07`) ve `instructor/` dosyalarında "doğrulanmalı" diye işaretlenmiş maddeleri tek yerde toplar; ilk provada bu liste kapatılır.

> **Not — Bu modülde sır sızıntısı riski vardır.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-07-NN/` altına koyun; burada yalnızca bağlantısını verin. Kaydetmeden önce şunları yer tutucuyla değiştirin veya silin:
>
> - **Hiçbir zaman kaydedilmez:** `oc get bc -o yaml` çıktısı (webhook `secret:` değerleri), `oc get secret -o yaml` çıktısı (`tls.key`), webhook adresinin sırlı hali, OAuth token'ı (`sha256~…`), `oc login --token=…`, `~/.kube/config`, pull secret.
> - **GCP bilgileri:** proje kimliği, VM adı, harici IP, Linux kullanıcı adı → `<PROJE_ID>`, `<VM_ADI>`, `<GENEL_IP>`, `<KULLANICI>`.
> - **Developer Sandbox bilgileri:** kullanıcı adı, proje adı, API adresi, Route alan adı → `<KULLANICI>`, `<SANDBOX_NS>`, `<SANDBOX_API>`, `<SANDBOX_APPS_DOMAIN>`.
> - **GitHub:** fork adresindeki kullanıcı adı → `<GITHUB_KULLANICI>`.
>
> Pod adları, image digest'leri, build numaraları, OpenShift Local'ın yerel adları (`api.crc.testing`, `*.apps-crc.testing`) ve sertifika konu/imzalayan satırları kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| İstemci bilgisayar | işletim sistemi (`uname -s`): · mimari (`uname -m`): · kabuk (`$SHELL`): · `curl --version` (ilk satır): · `openssl version`: |
| Developer Sandbox (ENV-00) | etkin mi? · OpenShift / Kubernetes sürümü: · router uygulama alan adı biçimi: |
| ENV-01 makinesi | GCP RHEL 10.3 VM (bölge, makine türü, vCPU/RAM) / yerel |
| OpenShift Local | `crc version`: (2.64.0 / OpenShift 4.22.14 veya 2.65.0 / OpenShift 5.0.0) |
| `oc` (ENV-01 VM / yerel) | `oc version`: |
| Builder etiketi | `oc get istag python:3.12-ubi9 -n openshift` ENV-00: · ENV-01: |
| `hello-web` image yolu | Yol A' (kurs image'ı `ghcr.io/hakanbayraktar/hello-web:v3`, önerilen) / Yol A (kendi registry) / Yol B (`ubi10/httpd-24:10.3`) |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen (ENV-00) | Ölçülen (ENV-01) | Bekleme (image çekme, build) | Not |
|---|---|---|---|---|---|
| README okuma (1–5.3, 5.6) | ~50 dk | | | — | |
| README okuma (5.4–5.5) | ~45 dk | | | — | |
| README okuma (5.7–5.8) | ~40 dk | | | — | |
| README okuma (5.9–5.10, 6–12) | ~45 dk | | | — | |
| `LAB-07-01` — Hazır image ve Service | ~35 dk | | | image çekme: | |
| `LAB-07-02` — Route (+ NetworkPolicy ek adımı) | ~35 dk (+10 dk) | | | — | |
| `LAB-07-03` — TLS türleri | ~30 dk | | | Secret + Pod: | |
| `LAB-07-04` — Git'ten build | ~45 dk | | | 1. build: · 2. build: | |
| `LAB-07-05` — Rollout, rollback, ölçekleme | ~35 dk | | | — | |
| `LAB-07-06` — Dağıtım stratejileri | ~30 dk | | | Recreate kesintisi (sn): | |
| `LAB-07-07` — Challenge: kanarya | ~30 dk | | | `notes-api-v2` build: | |
| Mini proje | — | | | — | |
| Demo D1–D6 provası (`demo-script.md`) | ~41 dk | | | D4 build: | |
| Ders sonrası sıfırlama ve durdurma (`notes.md` §7) | — | | | `crc stop` + VM `TERMINATED`: | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir; ölçülen süreler buraya yazıldıktan sonra materyal güncellenir.

## Ortam gözlemleri

| # | Gözlem konusu | ENV-00 (Sandbox) | ENV-01 (OpenShift Local) | Tarih |
|---|---|---|---|---|
| 1 | `oc new-app <image>` ile oluşan nesneler ve etiketler (`LAB-07-01` Adım 6) | | | |
| 2 | `oc new-app` sonrası 0 kopyalı yer tutucu ReplicaSet ve revizyon 1'in boş image'ı (`LAB-07-01` Adım 6, `LAB-07-04` Adım 7) | | | |
| 3 | Route sertifikasının konusu ve imzalayanı (`show_cert`) | | | |
| 4 | Edge + Redirect'te HTTP yanıt kodu (302 mi?) ve başlıklar (`LAB-07-02` Adım 4) | | | |
| 5 | Projede hazır gelen NetworkPolicy'ler ve `oc auth can-i create networkpolicies` | | | |
| 6 | Build kotası değerleri (`oc describe quota`) | | — | |
| 7 | Route adının VM'de kendiliğinden çözülmesi (`getent hosts`) | — | | |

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

İşaretlemeden önce sonucu kısa bir notla yazın; sonuç materyaldekinden farklıysa "Malzemede düzeltilmesi gerekenler" tablosuna da satır ekleyin. Canlı kanıtları arındırılmış biçimde `evidence/LAB-07-NN/` altına kaydedin.

> **Not — VM provası (2026-12-10):** Aşağıdaki maddelerin bir kısmı kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, `developer`) yapılan provada kapatıldı; her birinin sonunda "Prova gözlemi" notu ve işlendiği yer (→) yazılıdır. `[x]` yalnızca gözlemin maddeyi tamamen kapattığı yerlerde konmuştur; Sandbox (ENV-00) ve Console ile ilgili maddeler açık kalır. Provada kaynakla kapatılmış iki madde de canlıda farklı çıktı (`host-network` seçicisinin gerekliliği; `oc new-build --strategy=docker` hata metni); bunlar da aşağıda not edildi. Bu notlar provanın kaydıdır; kendi çalışmanızda farklı bir sonuç görürseniz "Sonuç:" kısmına yazın. Prova özeti: `../evidence/README.md`.

> **Not — Kaynakla kapatılan maddeler (2026-12-08):** Teknik incelemede bazı maddeler resmî kaynak kodu ve belgelerle kesinleşti; bunlar `[x]` ve "Kaynakla kapandı" notuyla işaretlidir, materyalde de kesin bilgi olarak yazılmıştır. Canlı provada farklı bir sonuç görürseniz yine "Malzemede düzeltilmesi gerekenler" tablosuna yazın. Yalnızca canlı ortamda görülebilecek kısımlar ayrı `[ ]` maddesi olarak kalmıştır.

### Deployment, image ve Service (README 5.1–5.3, 5.6, `LAB-07-01`)

- [x] `oc new-app <harici image>` ile oluşan nesneler. Kaynakla kapandı: ImageStream + Deployment (image alanı yer tutucu `" "` + `image.openshift.io/triggers`) + Service; Pod seçicisi `deployment=<ad>`; etiketler `app`, `app.kubernetes.io/component`, `app.kubernetes.io/instance` (`oc` `release-4.22`, `app.go`, `imageref.go`).
- [x] `oc new-app` sonrası yer tutucu ReplicaSet'in (0 kopya, `FailedCreate`) canlıda görünmesi; Service port adları (`8080-tcp`?). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İki ReplicaSet: biri 0 kopyalı, olayı `Invalid value: " ": must not have leading or trailing whitespace`; Service port adı `8080-tcp`. Pod ve ReplicaSet'ler yalnızca `deployment=<ad>` etiketini taşıdığı için `oc get all -l app=…` onları göstermez. → LAB-07-01 Adım 6
- [x] `restricted-v2`'nin `runAsUser`'ı container `securityContext`'ine yazması (`LAB-07-01` Adım 3). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Container `securityContext`: `{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]},"runAsNonRoot":true,"runAsUser":1001030000}`; `id` → `uid=1001030000 gid=0(root)`; proje aralığı `1001030000/10000`; Pod Security uyarısı çıkmadı. → LAB-07-01 Adım 3
- [ ] Console **+Add → Container images** formunun Route oluşturma seçeneği (README 5.6). Sonuç:
- [x] `hello-web:v3` için herkese açık kurs image adresi. Kapandı: `ghcr.io/hakanbayraktar/hello-web:v3` (`linux/amd64` + `linux/arm64`; yalnızca `v3` etiketi; anonim manifest isteği `200`, 2026-12-08).
- [ ] Kurs image'ının Sandbox ve OpenShift Local'dan sorunsuz çekilmesi (`LAB-07-01` Adım 2). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ENV-01'de sorunsuz (image önbellekteydi, rollout 1 sn). Sandbox prova edilmedi. → LAB-07-01 Adım 2
- [x] OpenShift'e hazır yedek image (`LAB-07-01` Challenge 1). Kapandı: `ubi9/nginx-124` S2I builder'ıdır, varsayılan komutu `usage` olduğu için doğrudan dağıtılınca çıkar; çözüm anahtarı `ubi10/httpd-24:10.3`'e geçirildi (`User 1001`, 8080/8443, `run-httpd`; registry image yapılandırması, 2026-12-08).
- [x] Root `nginx:1.27`'nin gerçek log satırı (`LAB-07-01` Challenge 1). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `nginx: [emerg] mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)`; Pod `Error`, `Exit Code: 1`. `oc logs --previous` bir kez `unable to retrieve container logs for cri-o://…` verdi, `--previous`'suz `oc logs` hatayı gösterdi. → `challenge-solutions.md` LAB-07-01 Challenge 1

### Route ve NetworkPolicy (README 5.4, `LAB-07-02`)

- [x] `oc expose service`'in Route'a `spec.port` yazması. Kaynakla kapandı: her zaman yazar; adsız portta `targetPort` değeri (`8080`), adlı portta port adı (`expose.go`, `create/route/route.go`).
- [x] Edge + Redirect'te HTTP yönlendirme kodu. Kaynakla kapandı: `302` (router şablonu).
- [x] Redirect yanıt başlıklarının tam listesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Durum satırı `HTTP/1.1 302 Found` ve yalnızca üç başlık: `content-length: 0`, `location: https://…/`, `cache-control: no-cache`. → LAB-07-02 Adım 4
- [ ] Sandbox router sertifikasının genel olarak güvenilen bir sertifika olması. Sonuç:
- [ ] Sandbox'ta `oc auth can-i create networkpolicies` sonucu (RBAC'a göre `yes` beklenir) ve canlı politika listesi (şablonda 10 politika). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ENV-01'de politika yok (`No resources found`), `can-i` → `yes`. Sandbox prova edilmedi. → LAB-07-02 Ek-1
- [x] OpenShift Local router'ının host network kipinde olup olmadığı. Kaynakla kapandı: CRC `platform: none` → Ingress Operator varsayılanı HostNetwork; Ek-2'deki `host-network` seçicisi gerekli (`crc-org/snc` `install-config.yaml`; `cluster-ingress-operator` `computeEffectivePublishingStrategy`). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): HostNetwork doğrulandı (`kubeadmin` ile `endpointPublishingStrategy.type` → `HostNetwork`). Ama "`host-network` seçicisi gerekli" kısmı bu sürümde **geçerli değil**: `openshift-host-network` projesi `policy-group.network.openshift.io/ingress=` etiketini de taşıyor (ilgili hata kaydı OCPBUGS-29299). → README 5.4.7, LAB-07-02 Ek-2, `notes.md` §6.2
- [x] `LAB-07-02` Ek-2 politikalarıyla Route'un canlı `200` vermesi; `host-network` maddesi çıkarılınca bozulması. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İki politikayla başka projeden `000` / çıkış kodu 28, aynı projeden `200`, Route `200`. `host-network` maddesi çıkarılınca Route **bozulmadı** (iki denemede `200`), çünkü `openshift-host-network` `ingress` etiketini de taşıyor. Metindeki "yalnızca birinci maddeyle 503" ifadesi düzeltildi. → LAB-07-02 Ek-2, Sık hatalar, Eğitmen Notu
- [ ] Sandbox'ta özel host adı (`--hostname`) kısıtı. Sonuç:
- [x] `--path=/healthz` Route'unda `/` isteğinin `503` vermesi (`LAB-07-02` Challenge 1). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `/healthz` → `200` (`ok`), `/` → `503`. → `challenge-solutions.md` LAB-07-02 Challenge 1
- [x] Edge Route'ta `insecureEdgeTerminationPolicy: None` iken HTTP isteğinin `503` alması (README 5.5.2). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `None` → `503`, `Allow` → `200`, `Redirect` → `302`. → `challenge-solutions.md` LAB-07-02 Challenge 2
- [x] `oc create route edge --service=deployment/…` hata metni (`LAB-07-02` Challenge 3). Kaynakla kapandı: `error: cannot expose deployments.apps as routes` (`routeedge.go`, `resolveServiceName`).

### TLS (README 5.5, `LAB-07-03`)

- [ ] Sandbox'ta serving certificate annotation'ı, passthrough ve re-encrypt Route izni. Sonuç:
- [x] Pod'larda `/var/run/secrets/kubernetes.io/serviceaccount/service-ca.crt` dosyası. Kaynakla kapandı: projected SA volume'a `openshift-service-ca.crt` ConfigMap'inden eklenir (`openshift/kubernetes` `admission.go`).
- [x] `-k`'sız passthrough isteğinde `curl` çıkış kodu (60?). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `000` ve `exit=60`. → LAB-07-03 Adım 4
- [x] `LAB-07-03` Challenge 1 (edge → TLS Pod: 400/502/503?) ve Challenge 2 (re-encrypt → HTTP Pod) router yanıt kodları. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Challenge 1 → `400` ve gövde `Client sent an HTTP request to an HTTPS server.`; Challenge 2 → `503`. Ek gözlem: `tls-app-cert` Secret'ı Service'e sahip referansıyla bağlı; Service silinince kendiliğinden silindi. → `challenge-solutions.md` LAB-07-03, LAB-07-03 Temizlik
- [x] `LAB-07-03` Challenge 3 (passthrough + path) hata metni. Kaynakla kapandı: `spec.path: Invalid value: "/hostname": passthrough termination does not support paths` (`library-go` route validation).

### Build ve ImageStream (README 5.7–5.8, `LAB-07-04`)

- [x] Sandbox build kotası. Kaynakla kapandı (şablon): `compute-build` istek 3 CPU / 14Gi, limit 20 CPU / 14Gi; eşzamanlı build **sayısı** sınırı yok (`ns_dev.yaml`).
- [ ] Sandbox'ta iki build'in aynı anda kotaya sığması (`LAB-07-07` Görev 2). Sonuç:
- [x] Build log satırlarının gerçek metni (S2I aşamaları). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Cloning …`, `Commit:`/`Author:` (kişisel e-posta içerir, kanıta alınmaz), `STEP 1/9 … STEP 9/9`, `---> Installing application source ...`, `---> Installing dependencies ...`, `Successfully pushed …`, `Push successful`. 1. build 1m7s, 2. build 56s. → LAB-07-04 Adım 3, 7
- [x] Yeniden build'in yeni digest üretmesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Aynı commit'ten yeni digest (`68c8…` → `410d…`); tetikleyici yeni rollout başlattı. → LAB-07-04 Adım 7
- [x] Yedek builder (`registry.access.redhat.com/ubi9/python-312:9.9`) ile `ImageChange` tetikleyicisi. Kaynakla kapandı: vardır; projede ayrıca `python-312` ImageStream'i oluşur (`imagestreamlookup.go`).
- [ ] Yedek builder ile oluşan `python-312` ImageStream'inin `app=notes-api` etiketini alıp temizlikte silinmesi. Sonuç:
- [x] `oc new-build --strategy=docker` hata metni. Kaynakla kapandı: "No Dockerfile was found in the repository and the requested build strategy is 'docker'" (`cmd/resolve.go`). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `git`'siz ENV-01 VM'inde bu metin görülemedi; iki `warning: Cannot … git` satırından sonra `error: --strategy is specified and none of the arguments provided could be classified as a source code location`. → LAB-07-04 Challenge 1, `challenge-solutions.md`
- [ ] YAML'lı Docker stratejili BuildConfig'in build'i; Sandbox'ta Docker stratejisi izni. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ENV-01'de build 58 sn; boyut `401.9MB in 9 layers` (S2I `403.1MB in 5 layers`). Sandbox izni prova edilmedi. → `challenge-solutions.md` LAB-07-04 Challenge 1
- [ ] Webhook ENV-00: Sandbox kullanıcısının `oc policy add-role-to-group system:webhook system:unauthenticated` bağlamasını oluşturabilmesi ve GitHub'dan (`application/json`) uçtan uca tetiklenme. Sonuç:
- [x] Webhook sırrı sızınca `oc set triggers bc/AD --from-github`'ın yeni sır üretmesi. Kaynakla kapandı (olumsuz): ek tetikleyici ekler, eski sır geçerli kalır; doğrusu önce `--from-github --remove`, sonra `--from-github` (`triggers.go`). `notes.md` §5 düzeltildi.

### Rollout, stratejiler ve kanarya (README 5.9–5.10, `LAB-07-05`–`LAB-07-07`)

- [x] Tetikleyicili Deployment'ta `oc set image` / farklı image'lı revizyona `undo`'nun geri yazılması. Kaynakla kapandı: geri yazılır (`openshift-controller-manager` image trigger `annotations.go`; `images-triggering-updates-imagestream-changes-kubernetes-about.adoc`).
- [x] Geri yazmanın canlıda ne kadar sürdüğü (`LAB-07-05` Challenge 1). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 2 sn'den kısa: `undo`'dan sonraki ilk okumada image zaten `latest`'in digest'iydi; `APP_VERSION` ve readiness probe kayboldu. → `challenge-solutions.md` LAB-07-05 Challenge 1
- [x] `undo` sonrası `CHANGE-CAUSE` metni. Kaynakla kapandı: hedef ReplicaSet'in annotation'ı kopyalanır → `APP_VERSION=v2` (kubectl `rollback.go`).
- [x] Pod'lardaki `deployment=<ad>` etiketi. Kaynakla kapandı (`app.go`).
- [x] Revizyon numaralarının canlı sırası (yer tutucu revizyon 1 dahil; `LAB-07-04` Adım 7, `LAB-07-05` örnek geçmişleri). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Örnek geçmişlerle birebir aynı (LAB-07-05'te bozuk sürüm revizyon 6, `v2` revizyon 7). → LAB-07-04 Adım 7, LAB-07-05
- [x] Recreate kesintisinin süresi (`STARTUP_DELAY_SECONDS=10` ile). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ~13 sn (bir `502` + on iki `503`). RollingUpdate yeniden başlatması 25 sn sürdü; `503` yok, bir `000`. → LAB-07-06 Adım 3–4
- [x] Route değişikliğinin router'a yansıma süresi (mavi-yeşil). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 1 sn içinde (geçişte ve geri dönüşte). → LAB-07-06 Adım 5
- [x] `oc create deployment`'ın dahili registry digest'li image ile sorunsuz çekmesi (`LAB-07-06`). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Sorunsuz; dört Pod da `1/1`. → LAB-07-06 Adım 1
- [x] İki etkin hedefli Route'ta varsayılan yük dengeleme. Kaynakla kapandı: annotation yoksa `roundrobin` (belge `random` der; router şablonu `release-4.22`).
- [ ] `LAB-07-06` Challenge 1: annotation yok / `random` / `source` sayımları; Sandbox'ta `source` ile tek sürüm görülüp görülmediği. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): ENV-01: annotation yok `45/5` ve `45/5`; `random` `45/5` ve `48/2`; `source` `50/0` ve `50/0`. Sandbox prova edilmedi. → `challenge-solutions.md` LAB-07-06 Challenge 1
- [ ] `LAB-07-07` Görev 6: Route'tan çıkarmadan Service silinince kısa süreli hata görülüp görülmediği (router uç noktasız Service'i ağırlık hesabından çıkarır). Sonuç: (provada metindeki sıra uygulandı; ters sıra denenmedi)
- [x] Python builder image'ında `curl` bulunması (`LAB-07-07` Görev 2). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Var; `oc exec deployment/notes-api-v2 -- curl -s http://localhost:8080/api/version` → `"version": "v2"`. → LAB-07-07 Görev 2
- [x] Build'lerde `buildconfig=` etiketi. Kaynakla kapandı: `buildconfig=<bc>` ve `openshift.io/build-config.name=<bc>` (`openshift-apiserver` `generator.go`).
- [x] Route'a 4'ten fazla hedef verildiğinde hata metni. Kaynakla kapandı: `spec.alternateBackends: Required value: cannot specify more than 3 alternate backends` (`library-go` route validation).
- [x] `agnhost` ikili dosyasının yolu ve `-- /agnhost netexec`. Kaynakla kapandı: `/agnhost` ENTRYPOINT; `oc create deployment … -- KOMUT` komutu `command` olarak yazar (agnhost `Dockerfile`).
- [x] `oc set route-backends` güncelleme satırının canlı biçimi (`route.route.openshift.io/AD backends updated`). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `route.route.openshift.io/notes backends updated`. Tek hedefte tablo yüzde yazmıyor (`100`); `--zero` sonrası `0` yüzdesiz. → LAB-07-06 Adım 6, LAB-07-07 Ön koşullar
- [x] (Provada eklendi) Route'un `spec.port.targetPort` değerinin ek hedeflere de uygulanması. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): LAB-07-04'te `oc create route edge` `oc new-app` Service'inin port adını (`8080-tcp`) Route'a yazdı. LAB-07-07 Görev 5'te `oc expose` ile açılan adsız portlu `notes-api-v3` tabloda `10 (10%)` göründü ama hiç istek almadı (`50 v2`, `100 × 200`); router yapılandırmasında `v3` sunucusu yoktu. Port adı `8080-tcp` yapılınca `90 × 200 / 10 × 500`. Resmî belgede açık ifadesi bulunamadı. → LAB-07-07 Görev 5 uyarısı, Sık hatalar, `challenge-solutions.md`
- [x] (Provada eklendi) RollingUpdate'te readiness probe'a rağmen geçişte tek bir `000`. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): LAB-07-05 `v2` geçişinde ve LAB-07-06 Adım 3'te birer istek eski Pod kapanırken 2 sn süre sınırında yanıtsız kaldı. Çözüm (`preStop`, zarif kapanma) M08. → LAB-07-05 Adım 3, LAB-07-06 Adım 3
- [x] (Provada eklendi) `oc get endpointslices` `ENDPOINTS` sütununun hazır olmayan Pod'u da listelemesi. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): LAB-07-05 Challenge 3'te `0/1` Pod'un IP'si (`10.217.0.126`) sütunda göründü; hazır olma koşulu `jsonpath` ile `ready=false` olarak okunur. → LAB-07-05, `challenge-solutions.md`

---

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Labları çalıştırdıktan sonra aşağıdaki "Örnek çıktı" bloklarının yerine (arındırılmış) gerçek çıktı konabilir. Kanıt dosyasının yolunu sağ sütuna yazın; materyal güncellenirken blok başlığı "Örnek çıktı"dan "Gerçek çıktı (ortam, tarih)" biçimine çevrilir.

| # | Yer | Blok | Kanıt dosyası |
|---|---|---|---|
| 1 | `LAB-07-01` Adım 2–6 | `oc rollout status`, UID aralığı ve `id`, `oc get endpointslices`, `curl` (cluster içi), `oc new-app` nesneleri | |
| 2 | `LAB-07-02` Adım 1–5 | `oc get route`, Route YAML, edge `curl -sI` (yönlendirme), 503 sayfası | |
| 3 | `LAB-07-02` Ek-1, Ek-2 | `oc get networkpolicy` (ENV-00), üç kaynaklı `curl` sonucu (ENV-01) | |
| 4 | `LAB-07-03` Adım 1–6 | `oc get secret tls-app-cert`, sertifika satırları, `show_cert` üç tür | |
| 5 | `LAB-07-04` Adım 2–7 | `oc new-app` çıktısı, build logu (kısaltılmış), `jsonpath` BuildConfig alanları, `oc set triggers`, `/api/version`, `oc get istag`, `oc rollout history` | |
| 6 | `LAB-07-05` Adım 1–6 | döngü çıktısı, `oc rollout history`, `oc get rs`, `CrashLoopBackOff` ve `oc logs --previous`, `undo` sonrası env | |
| 7 | `LAB-07-06` Adım 3–6 | Recreate `503` aralığı, mavi-yeşil geçiş, `oc set route-backends` tablosu ve sayımlar | |
| 8 | `LAB-07-07` | Arındırılmış yayın raporu | |
| 9 | `demo-script.md` D1–D6 | D1 root nginx logu, D3 `show_cert`, D4 build logu, D5 `ImagePullBackOff`, D6 sayım | |
