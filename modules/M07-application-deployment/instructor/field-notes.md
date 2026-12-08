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
| `hello-web` image yolu | Yol A (kendi registry) / Yol A' (kurs adresi) / Yol B (`ubi10/httpd-24:10.3`) |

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
| 2 | Pod'lara konan `deployment=<ad>` etiketi var mı? (`LAB-07-05`) | | | |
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

### Deployment, image ve Service (README 5.1–5.3, 5.6, `LAB-07-01`)

- [ ] `oc new-app <harici image>` ile oluşan nesneler (ImageStream, Deployment, Service) ve etiketleri; Service port adları. Sonuç:
- [ ] `restricted-v2`'nin `runAsUser`'ı container `securityContext`'ine yazması (`LAB-07-01` Adım 3). Sonuç:
- [ ] Console **+Add → Container images** formunun Route oluşturma seçeneği (README 5.6). Sonuç:
- [ ] `hello-web:v3` için herkese açık bir kurs image adresi (Yol A'; henüz yayımlanmadı — sahip onayı gerekir). Sonuç:
- [ ] Root `nginx:1.27`'nin log satırı ve OpenShift'e hazır yedek image'ın etiketi (`ubi9/nginx-124`?) (`LAB-07-01` Challenge 1). Sonuç:

### Route ve NetworkPolicy (README 5.4, `LAB-07-02`)

- [ ] `oc expose service`'in Route'a `spec.port` yazıp yazmadığı. Sonuç:
- [ ] Edge + Redirect'te HTTP yönlendirme kodu ve başlıklar. Sonuç:
- [ ] Sandbox router sertifikasının genel olarak güvenilen bir sertifika olması. Sonuç:
- [ ] Sandbox'ta `oc auth can-i create networkpolicies` sonucu ve canlı politika listesi. Sonuç:
- [ ] OpenShift Local router'ının host network kipinde olup olmadığı; `LAB-07-02` Ek-2 politikalarıyla Route'un `200` vermesi. Sonuç:
- [ ] Sandbox'ta özel host adı (`--hostname`) kısıtı. Sonuç:
- [ ] `--path=/healthz` Route'unda `/` isteğinin `503` vermesi (`LAB-07-02` Challenge 1). Sonuç:

### TLS (README 5.5, `LAB-07-03`)

- [ ] Sandbox'ta serving certificate annotation'ı, passthrough ve re-encrypt Route izni. Sonuç:
- [ ] Pod'larda `/var/run/secrets/kubernetes.io/serviceaccount/service-ca.crt` dosyasının varlığı. Sonuç:
- [ ] `-k`'sız passthrough isteğinde `curl` çıkış kodu (60?). Sonuç:
- [ ] `LAB-07-03` Challenge 1 (edge → TLS Pod: 400/502/503?), Challenge 2 (re-encrypt → HTTP Pod), Challenge 3 (passthrough + path hata metni). Sonuç:

### Build ve ImageStream (README 5.7–5.8, `LAB-07-04`)

- [ ] Sandbox build kotası, eşzamanlı build sınırı. Sonuç:
- [ ] Build log satırlarının gerçek metni (S2I aşamaları). Sonuç:
- [ ] Yeniden build'in yeni digest üretmesi. Sonuç:
- [ ] Yedek builder (`registry.access.redhat.com/ubi9/python-312:9.9`) ile BuildConfig'in `ImageChange` tetikleyicisi. Sonuç:
- [ ] `oc new-build --strategy=docker` hata metni ve YAML'lı Docker stratejili BuildConfig'in build'i; Sandbox'ta Docker stratejisi izni. Sonuç:
- [ ] Webhook'un ENV-00'da GitHub'dan erişilebilirliği. Sonuç:
- [ ] Webhook sırrı sızınca `oc set triggers bc/AD --from-github`'ın yeni sır üretmesi (`notes.md` §5). Sonuç:

### Rollout, stratejiler ve kanarya (README 5.9–5.10, `LAB-07-05`–`LAB-07-07`)

- [ ] Tetikleyicili Deployment'ta `oc set image` ve farklı image'lı revizyona `undo`'nun tetikleyici tarafından geri yazılması (`LAB-07-05` Challenge 1). Sonuç:
- [ ] `undo` sonrası `CHANGE-CAUSE` metni. Sonuç:
- [ ] Recreate kesintisinin süresi (`STARTUP_DELAY_SECONDS=10` ile). Sonuç:
- [ ] Route değişikliğinin router'a yansıma süresi (mavi-yeşil). Sonuç:
- [ ] `oc create deployment`'ın dahili registry digest'li image ile sorunsuz çekmesi (`LAB-07-06`). Sonuç:
- [ ] Python builder image'ında `curl` bulunması; build'lerde `buildconfig=` etiketi (`LAB-07-07` Görev 2). Sonuç:
- [ ] Route'a 4'ten fazla hedef verildiğinde hata metni. Sonuç:
- [ ] `agnhost` image'ında ikili dosyanın yolu (`/agnhost`) ve `netexec` komutunun `oc create deployment … -- /agnhost netexec` ile çalışması (`demo-script.md` D5, D6). Sonuç:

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
