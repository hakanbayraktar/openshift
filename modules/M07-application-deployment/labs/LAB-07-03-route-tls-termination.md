# LAB-07-03 — Route TLS Sonlandırma Türleri

Bu labda TLS'i kendisi sunan küçük bir test uygulamasını (`tls-app`) OpenShift'in ürettiği bir service serving certificate ile çalıştırırsınız. Aynı uygulamayı passthrough ve re-encrypt Route'larıyla açar, LAB-07-02'deki edge Route ile karşılaştırırsınız. Her türde istemcinin **kimin sertifikasını** gördüğünü `openssl` ile kendiniz ölçersiniz.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | ENV-01 OpenShift Local (önerilen) · ENV-00 Developer Sandbox (passthrough, re-encrypt ve service serving certificate izinleri **doğrulanmalı**) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi OpenShift Local'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir Service'e annotation ekleyerek service serving certificate **üretebilecek** ve sertifikanın kime ait olduğunu **okuyabileceksiniz**.
- Passthrough ve re-encrypt Route'ları **oluşturabileceksiniz**.
- Edge, passthrough ve re-encrypt'te istemcinin gördüğü sertifikayı `openssl` ile **karşılaştırabilecek** ve farkı **açıklayabileceksiniz**.
- Bir senaryo için hangi TLS türünün uygun olduğunu gerekçesiyle **seçebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** ~22 dk · **Temizlik:** 5 dk · challenge (isteğe bağlı) 10 dk

## Ön Koşullar

- [ ] Ders notunun 5.5 bölümünü okudunuz.
- [ ] LAB-07-02 tamamlandı: `hello-web` Deployment/Service, `hello-web-secure` edge Route'u ve `m07-client` Pod'u duruyor. LAB-07-02 ek adımının NetworkPolicy'leri silindi.
- [ ] `openssl` komutu çalıştığınız makinede var (ENV-01'de VM'de vardır; macOS'ta vardır; Windows'ta yoksa Adım 1'deki notu okuyun).
- [ ] Kurs reposunun hazır lab dosyalarına erişiyorsunuz (`M07_FILES`; Adım 2 ve 3'teki manifest'ler buradan uygulanır).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get route hello-web-secure
oc get pod m07-client
openssl version
M07_FILES=~/openshift/modules/M07-application-deployment/labs/files
ls "$M07_FILES/lab-07-03"
```

**Açıklama:** Son iki satır `M07_FILES` değişkenini tanımlar ve `tls-app-service.yaml` ile `tls-app-deployment.yaml` dosyalarını listeler. Repo bu makinede yoksa `git clone https://github.com/hakanbayraktar/openshift.git ~/openshift` ile klonlayın; klonlayamıyorsanız `M07_FILES=https://raw.githubusercontent.com/hakanbayraktar/openshift/main/modules/M07-application-deployment/labs/files` tanımlayın (`oc apply -f` web adresini kabul eder; `ls` ve `cat` yerine `curl -s` kullanırsınız).

**Hızlı kurulum (LAB-07-02'yi yapmadıysanız):**

```bash
APP_IMAGE=ghcr.io/hakanbayraktar/hello-web:v3
oc create deployment hello-web --image="$APP_IMAGE" --port=8080
oc expose deployment hello-web --port=8080
oc create route edge hello-web-secure --service=hello-web --insecure-policy=Redirect
oc run m07-client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=m07-client --restart=Never
oc rollout status deployment/hello-web --timeout=180s
```

**Açıklama:** LAB-07-01 ve LAB-07-02'nin bu labda gereken kısmıdır (Yol A' kurs image'ıyla; `ghcr.io`'ya erişilemiyorsa ilk satırı `APP_IMAGE=registry.access.redhat.com/ubi10/httpd-24:10.3` yapın, Yol B). ENV-01'de önce `oc new-project lab07-web` (veya `oc project lab07-web`) çalıştırın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED (önerilen) | Bütün adımlar VM'in içinde. Router sertifikası kendinden imzalıdır. VM'de `openssl` hazır gelir (provada `OpenSSL 3.5.9`). Adımlar ve Challenge 1–3 GCP VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). |
| ENV-00 — Developer Sandbox | DOCUMENTED, kısmen doğrulanmalı | Service serving certificate annotation'ı, passthrough ve re-encrypt Route oluşturma izni **doğrulanmalı**. Bir adım `Forbidden` ile reddedilirse hatayı `field-notes.md`'ye yazın ve labı ENV-01'de yapın. Route'lar internetten herkese açıktır. |

> **Not:** Bu labın Sandbox'ta çalıştığına dair kayıtlı bir çıktı henüz yok. İlk kez Sandbox'ta deneyen kişi sonucu `field-notes.md`'ye yazar.

## Senaryo

Güvenlik ekibi "kullanıcı ile uygulama arasındaki trafik cluster içinde de şifreli olsun" diyor. Uygulama ekibi ise "TLS'i uygulamada mı, router'da mı sonlandıralım?" diye soruyor. Karar vermeden önce üç seçeneği aynı uygulama üzerinde yan yana kurup istemcinin gerçekte neyi gördüğünü ölçeceksiniz.

```mermaid
flowchart LR
    C["curl / openssl"] -->|"edge: router sertifikası"| R["Router"]
    C -->|"passthrough: Pod sertifikası"| R
    C -->|"re-encrypt: router sertifikası"| R
    R -->|"HTTP"| HW["hello-web :8080"]
    R -->|"aynı TLS bağlantısı"| T["tls-app :8443<br/>(service serving cert)"]
    R -->|"yeni TLS bağlantısı"| T
```

Oluşturulacaklar: `tls-app` Service'i, `tls-app-cert` Secret'ı (OpenShift üretir), `tls-app` Deployment'ı, `tls-app-passthrough` ve `tls-app-reencrypt` Route'ları. Hepsi `app=tls-app` etiketini taşır ve temizlikte silinir.

---

## Adımlar

### Adım 1 — Ortamınıza göre `curl` ve sertifika okuma ayarı

Bu labda birden fazla Route adresine istek göndereceğiniz için ENV-01'de LAB-07-02'deki `--resolve` yerine bütün adları kapsayan `--connect-to` seçeneğini kullanacaksınız. **Ortamınıza uyan bloğu** çalıştırın.

**ENV-00 (kendi bilgisayarınızda):**

```bash
CURL_OPTS=()
unset TLS_CONNECT
```

**ENV-01 (VM'in içinde):**

```bash
CURL_OPTS=(-k --connect-to ::127.0.0.1:)
TLS_CONNECT=127.0.0.1:443
```

**Açıklama:**

- `--connect-to ::127.0.0.1:`: `curl`'e "hangi ad ve port istenirse istensin, bağlantıyı `127.0.0.1`'in aynı portuna aç" der. Boş bırakılan alanlar "her ad" ve "her port" anlamına gelir. TLS'te gönderilen ad (SNI) ve `Host` başlığı değişmez; router hangi Route'a gideceğini yine adresteki addan anlar. LAB-07-02'deki `--resolve AD:PORT:IP`'nin bütün adlar için geçerli biçimidir.
- `-k`: Sertifika doğrulamasını atlar. Bu labda sertifikayı ayrıca `openssl` ile **bilerek** inceleyeceksiniz.
- `TLS_CONNECT`: Aşağıdaki `show_cert` yardımcısının bağlanacağı adres. ENV-01'de router `127.0.0.1:443`'tedir; ENV-00'da değişken tanımlı olmadığında Route adının kendisi kullanılır.

Şimdi sertifika okuma yardımcısını tanımlayın (iki ortamda aynı):

```bash
show_cert() {
  openssl s_client -connect "${TLS_CONNECT:-$1:443}" -servername "$1" </dev/null 2>/dev/null \
    | openssl x509 -noout -subject -issuer
}
```

**Açıklama:** `show_cert AD` ders notu 5.5.7'deki komutu çalıştırır: `AD` için SNI göndererek TLS bağlantısı açar (`-servername`) ve sunulan sertifikanın konusunu (`subject`) ve imzalayanını (`issuer`) yazar. `${TLS_CONNECT:-$1:443}`, "`TLS_CONNECT` tanımlıysa onu, değilse `AD:443`'ü kullan" demektir. Fonksiyon yalnızca bu terminal oturumunda yaşar; yeni bir terminal açarsanız yeniden tanımlayın.

> **Not (Windows):** PowerShell'de `openssl` yoksa sertifika adımlarını `curl.exe -vk https://AD/ 2>&1 | Select-String "subject|issuer"` ile yapabilirsiniz (çıktı biçimi `curl` sürümüne göre değişir) veya labı ENV-01 VM'inde yapın.

İlk ölçümü bilinen bir Route ile yapın:

```bash
SECURE_HOST=$(oc get route hello-web-secure -o jsonpath='{.spec.host}')
show_cert "$SECURE_HOST"
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

```text
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1793505428
```

İmzalayan adındaki sayı cluster'ın sertifikayı ürettiği andır; sizin cluster'ınızda farklı olur.

![LAB-07-03 Adım 1: edge Route'un sertifikası](images/LAB-07-03-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `show_cert "$SECURE_HOST"`: LAB-07-02'deki edge Route'un adıyla TLS bağlantısı açılıyor.
2. **2 numaralı çerçeve** — `subject=CN=*.apps-crc.testing` ve `issuer=CN=ingress-operator@…`: Router'ın joker sertifikası; imzalayan, Ingress Operator'ün kendi CA'sı.

**Doğrulama:** Bir `subject` ve bir `issuer` satırı görüyorsunuz. Konu bir joker addır (`*.apps…`): bu, router'ın varsayılan sertifikasıdır (ders notu 5.5.6). ENV-00'da imzalayanın genel olarak güvenilen bir CA olması beklenir (doğrulanmalı).

### Adım 2 — Service'i oluşturun ve sertifika isteyin

```bash
cat "$M07_FILES/lab-07-03/tls-app-service.yaml"
oc apply -f "$M07_FILES/lab-07-03/tls-app-service.yaml"
oc annotate service tls-app service.beta.openshift.io/serving-cert-secret-name=tls-app-cert
oc get secret tls-app-cert
```

**Dosya (`tls-app-service.yaml`, tamamı):**

```yaml
apiVersion: v1
kind: Service
metadata:
  name: tls-app
  labels:
    app: tls-app
spec:
  selector:
    app: tls-app
  ports:
  - name: https
    port: 8443
    targetPort: 8443
```

**Açıklama:**

- Service'i YAML dosyasıyla oluşturursunuz, çünkü portuna bir **ad** (`https`) vermeniz gerekir; Route'lar bu adla porta işaret edecek (`--port=https`). `cat` dosyayı uygulamadan önce okumanızı sağlar (`M07_FILES` bir web adresiyse `cat` yerine `curl -s`).
- `oc annotate service … serving-cert-secret-name=tls-app-cert`: OpenShift'in `service-ca` denetleyicisinden bu Service için bir sertifika ister. Denetleyici birkaç saniye içinde aynı projede `tls-app-cert` adlı bir Secret oluşturur (ders notu 5.5.5).
- `oc get secret tls-app-cert`: Secret'ın oluştuğunu gösterir. `TYPE` sütununda `kubernetes.io/tls`, `DATA` sütununda `2` (`tls.crt` ve `tls.key`) beklenir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
service/tls-app created
service/tls-app annotated
NAME           TYPE                DATA   AGE
tls-app-cert   kubernetes.io/tls   2      0s
```

Provada Secret, annotation'dan hemen sonra (`AGE 0s`) oluşmuştu. Secret hemen görünmezse birkaç saniye bekleyip son komutu tekrarlayın. `Forbidden` hatası alırsanız (ENV-00) bkz. Sık Karşılaşılan Hatalar.

Şimdi sertifikanın **kime** verildiğini okuyun. Yalnızca sertifikayı (`tls.crt`) açın; özel anahtarı (`tls.key`) asla ekrana yazdırmayın:

```bash
oc get secret tls-app-cert -o jsonpath='{.data.tls\.crt}' | base64 -d \
  | openssl x509 -noout -text | grep -E 'Issuer:|Subject:|DNS:|Not After'
oc get service tls-app -o jsonpath='{.metadata.annotations}{"\n"}'
```

**Açıklama:** `jsonpath='{.data.tls\.crt}'` Secret'tan yalnızca sertifika alanını alır (alan adındaki nokta `\.` ile kaçırılır). Secret içeriği base64 ile kodludur; `base64 -d` çözer (eski macOS sürümlerinde `base64 -D`). `openssl x509 -text` sertifikayı okunur hale getirir, `grep` ilgili satırları seçer. İkinci komut Service'e eklenen annotation'ları gösterir; sizin eklediğinize ek olarak denetleyicinin eklediği `serving-cert-signed-by` annotation'ını görürsünüz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
        Issuer: CN=openshift-service-serving-signer@1793505384
            Not After : Dec  9 14:04:29 2028 GMT
        Subject: CN=tls-app.lab07-web.svc
                DNS:tls-app.lab07-web.svc, DNS:tls-app.lab07-web.svc.cluster.local
{"kubectl.kubernetes.io/last-applied-configuration":"{…kısaltıldı…}\n","service.alpha.openshift.io/serving-cert-signed-by":"openshift-service-serving-signer@1793505384","service.beta.openshift.io/serving-cert-secret-name":"tls-app-cert","service.beta.openshift.io/serving-cert-signed-by":"openshift-service-serving-signer@1793505384"}
```

Annotation listesinde dört anahtar vardır: `oc apply`'ın sakladığı `kubectl.kubernetes.io/last-applied-configuration` (dosyanın bir kopyası; burada kısaltıldı), sizin eklediğiniz `serving-cert-secret-name` ve denetleyicinin eklediği iki `serving-cert-signed-by` (eski `alpha` ve güncel `beta` adıyla). Sertifika iki yıl geçerlidir; süresi dolmadan denetleyici yeniler.

![LAB-07-03 Adım 2: service serving certificate](images/LAB-07-03-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `service/tls-app annotated`: Sertifika isteği Service'e yazıldı.
2. **2 numaralı çerçeve** — `kubernetes.io/tls`, `DATA 2`, `AGE 0s`: Denetleyici Secret'ı hemen üretti (`tls.crt` ve `tls.key`).
3. **3 numaralı çerçeve** — `Issuer: CN=openshift-service-serving-signer@…`: Sertifikayı OpenShift'in service CA'sı imzaladı.
4. **4 numaralı çerçeve** — `Subject` ve `DNS:` satırları: Sertifika yalnızca iç adlar (`tls-app.lab07-web.svc`, `…svc.cluster.local`) için geçerli; Route adı yok.

**Doğrulama:** Sertifika `tls-app.<proje>.svc` iç adı için verilmiş ve OpenShift'in service CA'sı tarafından imzalanmış. Route'un dış adı (`…apps…`) sertifikada **yok**. Bunu aklınızda tutun.

> **Uyarı:** `oc get secret tls-app-cert -o yaml` özel anahtarı (base64 kodlu ama şifresiz) ekrana basar. Ekran paylaşırken, not alırken veya `evidence/`'a çıktı koyarken bu komutu kullanmayın.

### Adım 3 — TLS sunan uygulamayı başlatın

```bash
cat "$M07_FILES/lab-07-03/tls-app-deployment.yaml"
oc apply -f "$M07_FILES/lab-07-03/tls-app-deployment.yaml"
oc rollout status deployment/tls-app --timeout=120s
```

**Dosyadan alıntı (`tls-app-deployment.yaml`, container ve volume bölümü):**

```yaml
      containers:
      - name: tls-app
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args:
        - netexec
        - --http-port=8443
        - --tls-cert-file=/etc/tls/tls.crt
        - --tls-private-key-file=/etc/tls/tls.key
        ports:
        - name: https
          containerPort: 8443
        readinessProbe:
          httpGet:
            path: /hostname
            port: 8443
            scheme: HTTPS
          periodSeconds: 5
        securityContext:
          allowPrivilegeEscalation: false
          capabilities:
            drop: ["ALL"]
          runAsNonRoot: true
          seccompProfile:
            type: RuntimeDefault
        volumeMounts:
        - name: tls
          mountPath: /etc/tls
          readOnly: true
      volumes:
      - name: tls
        secret:
          secretName: tls-app-cert
```

**Açıklama:**

- Dosyanın başı (alıntıda yok): `apps/v1` `Deployment`, adı `tls-app`, `replicas: 1`; Deployment, seçici (`matchLabels`) ve Pod şablonu `app: tls-app` etiketini taşır. Tamamını `cat` çıktısında görürsünüz.

- `agnhost netexec`: Kubernetes'in test image'ındaki küçük bir HTTP sunucusu. `--tls-cert-file` ve `--tls-private-key-file` verildiğinde `--http-port`'ta HTTPS sunar. `/hostname` yolu Pod'un adını döndürür.
- `volumes` / `volumeMounts`: `tls-app-cert` Secret'ını container'da `/etc/tls` klasörüne dosya olarak bağlar: `/etc/tls/tls.crt` ve `/etc/tls/tls.key`. Secret volume'ları M08'de ayrıntılı işlenecek.
- `readinessProbe`: Pod, `https://<pod>:8443/hostname` yanıt verene kadar "hazır" sayılmaz ve Service'e eklenmez. `scheme: HTTPS` kontrolün TLS ile yapılmasını sağlar (kubelet sertifikayı doğrulamaz).
- `securityContext`: OpenShift'in `restricted-v2` kuralının beklediği ayarları açıkça yazar; böylece Pod Security uyarısı çıkmaz (ders notu 5.2).

Cluster içinden deneyin:

```bash
oc exec m07-client -- curl -sk https://tls-app:8443/hostname; echo
oc exec m07-client -- curl -s --cacert /var/run/secrets/kubernetes.io/serviceaccount/service-ca.crt "https://tls-app.$(oc project -q).svc:8443/hostname"; echo
```

**Açıklama:** Birinci komut doğrulamasız (`-k`) bağlanır ve Pod adını alır. İkinci komut sertifikayı gerçekten doğrular: `--cacert` ile OpenShift'in her Pod'a koyduğu service CA paketini (`service-ca.crt`) kullanır ve sertifikadaki adla aynı adı (`tls-app.<proje>.svc`) ister. `$(oc project -q)` sizin makinenizde çalışır ve proje adını komuta yerleştirir. `echo` yalnızca çıktıdan sonra satır başı ekler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
tls-app-84c9c8648-8bt9h
tls-app-84c9c8648-8bt9h
```

![LAB-07-03 Adım 3: TLS sunan tls-app](images/LAB-07-03-adim-3.png)

**Görüntüde neye bakmalısınız?** (Provada `rollout status` 2 saniyede bitti; image önceden çekilmişti.)

1. **1 numaralı çerçeve** — `successfully rolled out`: Pod HTTPS readiness kontrolünü geçti.
2. **2 numaralı çerçeve** — Doğrulamasız (`-k`) istek Pod adını döndürdü.
3. **3 numaralı çerçeve** — Doğrulamalı istek: `--cacert` ile service CA paketi ve sertifikadaki iç ad.
4. **4 numaralı çerçeve** — Aynı Pod adı: Sertifika service CA ile doğrulandı.

**Doğrulama:** İki komut da Pod adını yazar. İkincisi başarılıysa uygulama, service CA'nın imzaladığı geçerli bir sertifika sunuyor demektir. (`service-ca.crt` dosyası, OpenShift'in her Pod'a bağladığı service account birimine (projected volume) `openshift-service-ca.crt` ConfigMap'inden eklenir; kaynak: `openshift/kubernetes` `release-4.22`, `plugin/pkg/admission/serviceaccount/admission.go`.)

### Adım 4 — Passthrough Route

```bash
oc create route passthrough tls-app-passthrough --service=tls-app --port=https
PT_HOST=$(oc get route tls-app-passthrough -o jsonpath='{.spec.host}')
echo "$PT_HOST"
curl "${CURL_OPTS[@]}" -sk "https://$PT_HOST/hostname"; echo
show_cert "$PT_HOST"
```

**Açıklama:**

- `oc create route passthrough AD --service=tls-app --port=https`: Router'ın TLS'i çözmeden bağlantıyı Pod'a geçirdiği bir Route oluşturur. Route'a sertifika verilmez. `--port=https` Service'in `https` adlı portunu seçer.
- `curl … -sk`: Bu adımda `-k` seçeneğini her iki ortamda da açıkça eklersiniz, çünkü sunulan sertifika Pod'unkidir ve dış ad için geçerli değildir.
- `show_cert`: Bu kez gördüğünüz sertifika router'ın joker sertifikası **değil**, Adım 2'de okuduğunuz Pod sertifikasıdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
tls-app-passthrough-lab07-web.apps-crc.testing
tls-app-84c9c8648-8bt9h
subject=CN=tls-app.lab07-web.svc
issuer=CN=openshift-service-serving-signer@1793505384
```

Şimdi `-k` olmadan deneyin:

```bash
curl -s -o /dev/null -w '%{http_code}\n' --connect-to ::127.0.0.1: "https://$PT_HOST/hostname"; echo "exit=$?"
```

ENV-00'da `--connect-to ::127.0.0.1:` kısmını silerek çalıştırın.

**Açıklama:** `curl` sertifikayı doğrulamaya çalışır ve başarısız olur: sertifikayı imzalayan service CA bilgisayarınızın güvendiği bir CA değildir ve sertifikadaki ad (`tls-app.<proje>.svc`) istediğiniz adla (`tls-app-passthrough-…`) uyuşmaz. `curl` çıkış kodu `60`'tır (sertifika doğrulanamadı). Durum kodu `000` olur, çünkü HTTP isteği hiç gönderilmedi.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
000
exit=60
```

![LAB-07-03 Adım 4: passthrough, istemci Pod'un sertifikasını görür](images/LAB-07-03-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Pod adı: Passthrough Route bağlantıyı Pod'a ulaştırdı.
2. **2 numaralı çerçeve** — `subject=CN=tls-app.lab07-web.svc`: İstemci router'ın değil, **Pod'un** sertifikasını görüyor.
3. **3 numaralı çerçeve** — `000` ve `exit=60`: `-k` olmadan `curl` sertifikayı doğrulayamadı.

**Doğrulama:** `-k` ile Pod adı geliyor; `show_cert` Pod sertifikasını gösteriyor; `-k` olmadan sertifika hatası. Ders notundaki "passthrough'da istemci Pod'un sertifikasını görür" cümlesini kendiniz ölçtünüz.

### Adım 5 — Re-encrypt Route

```bash
oc create route reencrypt tls-app-reencrypt --service=tls-app --port=https
RE_HOST=$(oc get route tls-app-reencrypt -o jsonpath='{.spec.host}')
echo "$RE_HOST"
curl "${CURL_OPTS[@]}" -s "https://$RE_HOST/hostname"; echo
show_cert "$RE_HOST"
```

**Açıklama:**

- `oc create route reencrypt`: Router istemciyle kendi sertifikasıyla TLS konuşur, isteği çözer ve Pod'a **yeni** bir TLS bağlantısı açar.
- `--dest-ca-cert` vermedik. Bu durumda router Pod'un sertifikasını service CA ile doğrular; Pod'un sertifikası bir service serving certificate olduğu için ek bir şey gerekmez (ders notu 5.5.4).
- `curl` komutunda `-k` yok: ENV-00'da router sertifikası güvenilir olduğu için doğrulama geçmelidir (doğrulanmalı); ENV-01'de `-k` zaten `CURL_OPTS` içinde.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

```text
tls-app-reencrypt-lab07-web.apps-crc.testing
tls-app-84c9c8648-8bt9h
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1793505428
```

![LAB-07-03 Adım 5: re-encrypt, istemci router'ın sertifikasını görür](images/LAB-07-03-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Aynı Pod adı: Re-encrypt Route da Pod'a ulaşıyor (`--dest-ca-cert` vermeden).
2. **2 numaralı çerçeve** — `subject=CN=*.apps-crc.testing`: İstemci bu kez router'ın joker sertifikasını görüyor.

**Doğrulama:** Aynı Pod'a ulaşıyorsunuz ama istemci bu kez **router'ın** joker sertifikasını görüyor. Router → Pod arası yine şifreli.

### Adım 6 — Üç türü yan yana koyun

```bash
oc get routes -o custom-columns=NAME:.metadata.name,HOST:.spec.host,TERMINATION:.spec.tls.termination,INSECURE:.spec.tls.insecureEdgeTerminationPolicy,SERVICE:.spec.to.name
for h in "$SECURE_HOST" "$PT_HOST" "$RE_HOST"; do echo "== $h"; show_cert "$h"; done
```

**Açıklama:** `-o custom-columns=` istediğiniz alanlardan bir tablo yapar; `<none>` alanın boş olduğu anlamına gelir. Döngü üç Route'un sertifikasını art arda yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                  HOST                                             TERMINATION   INSECURE   SERVICE
hello-web             hello-web-lab07-web.apps-crc.testing             <none>        <none>     hello-web
hello-web-secure      hello-web-secure-lab07-web.apps-crc.testing      edge          Redirect   hello-web
tls-app-passthrough   tls-app-passthrough-lab07-web.apps-crc.testing   passthrough   <none>     tls-app
tls-app-reencrypt     tls-app-reencrypt-lab07-web.apps-crc.testing     reencrypt     <none>     tls-app
== hello-web-secure-lab07-web.apps-crc.testing
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1793505428
== tls-app-passthrough-lab07-web.apps-crc.testing
subject=CN=tls-app.lab07-web.svc
issuer=CN=openshift-service-serving-signer@1793505384
== tls-app-reencrypt-lab07-web.apps-crc.testing
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1793505428
```

![LAB-07-03 Adım 6: üç tür yan yana](images/LAB-07-03-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Üç TLS türü: `edge` (`Redirect` ile), `passthrough` ve `reencrypt`; ilk ikisi `hello-web`'e, son ikisi `tls-app`'e gidiyor. İlk satırdaki `hello-web` Route'u şifresizdir (`<none>`).
2. **2 numaralı çerçeve** — Üç sertifikadan yalnızca passthrough'unki farklı: `CN=tls-app.lab07-web.svc`. Edge ve re-encrypt aynı joker sertifikayı gösteriyor.

Ölçtüklerinizle aşağıdaki tabloyu notlarınıza doldurun:

| Tür | Route | İstemcinin gördüğü sertifika (subject) | Router → Pod | Pod TLS sunuyor mu? |
|---|---|---|---|---|
| edge | `hello-web-secure` | | | |
| passthrough | `tls-app-passthrough` | | | |
| re-encrypt | `tls-app-reencrypt` | | | |

**Doğrulama:** Tablo dolu. Edge ve re-encrypt'te aynı joker sertifika, passthrough'da Pod sertifikası.

**Karar sorusu (notlarınıza bir cümleyle yanıtlayın):** "Uygulama istemci sertifikası (mTLS) ile kimlik doğrulaması yapacak" ve "Uçtan uca şifreleme zorunlu ama yol tabanlı yönlendirme de lazım" senaryoları için hangi türü seçersiniz?

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Sertifika Secret'ı | `oc get secret tls-app-cert` | `kubernetes.io/tls`, `DATA 2` |
| Uygulama | `oc exec m07-client -- curl -sk https://tls-app:8443/hostname` | Pod adı |
| Passthrough | `show_cert "$PT_HOST"` | `subject=CN=tls-app.<proje>.svc` |
| Re-encrypt | `curl "${CURL_OPTS[@]}" -s "https://$RE_HOST/hostname"` ve `show_cert "$RE_HOST"` | Pod adı; router'ın joker sertifikası |
| Karşılaştırma | Adım 6 tablosu | Üç satır dolu, karar sorusu yanıtlandı |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `tls-app-cert` Secret'ı oluşmuyor | Annotation yanlış yazıldı veya henüz işlenmedi | `oc get svc tls-app -o jsonpath='{.metadata.annotations}'`; anahtar tam olarak `service.beta.openshift.io/serving-cert-secret-name` olmalı |
| `oc annotate` veya `oc create route passthrough/reencrypt` → `Forbidden` (ENV-00) | Sandbox bu işlemi kısıtlıyor olabilir (doğrulanmalı) | Hatayı `field-notes.md`'ye yazın; labı ENV-01'de yapın |
| `tls-app` Pod'u `ContainerCreating`'de kalıyor; olaylarda `secret "tls-app-cert" not found` | Secret henüz yok | Adım 2'yi kontrol edin; Secret oluşunca Pod kendiliğinden başlar |
| `tls-app` Pod'u `0/1 Running`, hazır olmuyor | Sertifika dosyaları okunamadı veya port yanlış | `oc logs deployment/tls-app`; `args` ve `mountPath`'i kontrol edin |
| Passthrough Route'ta `curl: (35)` veya bağlantı hemen kapanıyor | `--port=https` unutuldu veya Service port adı farklı | `oc get route tls-app-passthrough -o jsonpath='{.spec.port}'`; Route'u silip `--port=https` ile yeniden oluşturun |
| Re-encrypt Route `503` veriyor | Router Pod sertifikasını doğrulayamıyor (Pod service serving certificate kullanmıyor) veya hazır Pod yok | `oc get endpointslices -l kubernetes.io/service-name=tls-app`; Pod'un `tls-app-cert`'i bağladığını kontrol edin |
| `show_cert` hiçbir şey yazmıyor veya `unable to load certificate` | Bağlantı kurulamadı (ENV-01'de `TLS_CONNECT` tanımlı değil, ad yanlış) | `echo "$TLS_CONNECT"`; ENV-01'de `127.0.0.1:443` olmalı |
| `show_cert: command not found` | Yeni terminal açtınız | Adım 1'deki fonksiyonu yeniden tanımlayın |
| `oc apply -f` → `the path "/lab-07-03/…" does not exist` | `M07_FILES` tanımlı değil (yeni terminal) veya repo klonlanmamış | Ön Koşullar'daki `M07_FILES=…` satırını yeniden çalıştırın; `ls "$M07_FILES/lab-07-03"` |
| `base64: invalid option -- 'd'` | Eski macOS | `base64 -D` |
| Temizlikte `oc delete secret tls-app-cert --ignore-not-found` hiçbir şey yazmıyor | Secret, Service silinince sahip referansı yüzünden kendiliğinden silindi (provada görüldü) | Hata değil; `oc get secret tls-app-cert` → `NotFound` yeterli |
| Annotation listesinde uzun bir `last-applied-configuration` | `oc apply` dosyanın kopyasını annotation olarak saklar | Hata değil; aradığınız anahtarlar `serving-cert-…` ile başlayanlar |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

**Bu labın nesneleri:**

```bash
oc whoami
oc project -q
oc delete all -l app=tls-app
oc delete secret tls-app-cert --ignore-not-found
oc get all,secret -l app=tls-app
oc get secret tls-app-cert
```

**Açıklama:** `tls-app` Route'ları Service'in `app=tls-app` etiketini taşır; `oc delete all -l app=tls-app` Deployment, ReplicaSet, Pod, Service ve Route'ları siler. Sertifika Secret'ı bu etiketi taşımaz; ama denetleyici onu Service'e bağlı olarak (sahip referansı, owner reference) oluşturur, bu yüzden Service silinince Kubernetes Secret'ı da kendiliğinden siler. Provada `oc delete secret … --ignore-not-found` satırı bu nedenle hiçbir şey yazmadı. Satır yine de kalır: Service'i başka yoldan sildiyseniz veya çöp toplayıcı henüz çalışmadıysa Secret'ı garantiyle kaldırır. Son iki komut `No resources found` ve `NotFound` döndürmelidir.

![LAB-07-03 Temizlik](images/LAB-07-03-temizlik.png)

**Görüntüde neye bakmalısınız?** (OpenShift Local 5.0.0, crc-host, 2026-12-10)

1. **1 numaralı çerçeve** — Pod, Service ve Deployment silindi.
2. **2 numaralı çerçeve** — İki Route da etiket sayesinde silindi.
3. **3 numaralı çerçeve** — `No resources found`: `app=tls-app` etiketli nesne kalmadı. Hemen üstteki `oc delete secret` satırı sessiz: Secret Service'le birlikte zaten silinmişti.
4. **4 numaralı çerçeve** — `NotFound`: Sertifika Secret'ı yok.

**Bütün M07 web lablarını bitirdiyseniz** (`hello-web`, Route'ları, `m07-client`): LAB-07-01'in Temizlik bölümünü uygulayın. ENV-01'de projeyi de silebilirsiniz:

```bash
oc whoami --show-server
oc delete project lab07-web
```

**Açıklama:** İlk komut doğru cluster'da olduğunuzu gösterir (ENV-01'de `https://api.crc.testing:6443`). Proje silmek içindeki her şeyi kaldırır; ENV-00'da projenizi **silmeyin** (silemezsiniz de).

**Terminal yardımcılarını kaldırmak (isteğe bağlı):**

```bash
unset -f show_cert
unset CURL_OPTS TLS_CONNECT SECURE_HOST PT_HOST RE_HOST M07_FILES
```

## Challenge

1. `tls-app`'i **edge** Route ile açın (`oc create route edge tls-app-edge --service=tls-app --port=https`). İstek ne döndürüyor? Router Pod'a hangi protokolle konuşuyor, Pod ne bekliyor?
2. `hello-web`'i (düz HTTP) **re-encrypt** Route ile açmayı deneyin. Ne oluyor? Neden?
3. `tls-app-passthrough` Route'una bir yol ekleyin: `oc patch route tls-app-passthrough --type=merge -p '{"spec":{"path":"/hostname"}}'`. API ne diyor? Neden?
4. (Düşünme) Adım 3'te `--cacert` ile yaptığınız doğrulamayı, passthrough Route'un dış adı için yapabilir misiniz? Pod'un sertifikası dış adı da kapsasaydı ne değişirdi?

**İpucu 1:** Router → Pod arasında edge'de TLS yoktur. **İpucu 2:** Router Pod'la TLS el sıkışması yapmaya çalışır. **İpucu 3:** Router passthrough'da isteğin içini görmez. **İpucu 4:** Sertifikadaki `DNS:` satırları.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1 ~5 dk, Adım 2 ~5 dk, Adım 3 ~5 dk, Adım 4 ~5 dk, Adım 5 ~3 dk, Adım 6 ~4 dk, temizlik ~3 dk.
- **Ortam seçimi:** Sınıfta bu labı ENV-01 üzerinden yürütün. Sandbox'ta bir öğrenci önceden denesin ve sonucu not etsin; izin yoksa Sandbox'taki öğrenciler eğitmenin ENV-01 ekranını izleyip tabloyu doldurur.
- **En çok takılınan yer:** `show_cert` fonksiyonunu tanımlamadan çalıştırmak ve ENV-01'de `TLS_CONNECT`'i unutmak. Adım 1'i sınıfla birlikte yazın.
- **Vurgulanacak noktalar:** (1) Asıl soru "TLS nerede çözülüyor, istemci kimin sertifikasını görüyor?" (2) Service serving certificate iç ad içindir; dış ad için değil. (3) Passthrough'da router HTTP özelliklerini (yol, çerez) kullanamaz. (4) `tls.key` gizlidir; `-o yaml` ile ekrana basmayın.
- **Sınıfa sorular:** "Re-encrypt'te router Pod'un sertifikasına neden güveniyor?" "Passthrough'da router hangi bilgiyle doğru Pod'u buluyor?" Yanıtlar: `instructor/notes.md` bölüm 4.
- **Provadan:** ENV-01'de bütün adımlar ilk denemede çalıştı; Secret annotation'dan hemen sonra oluştu, `tls-app` 2 saniyede hazır oldu. `-k`'sız passthrough isteği `000` / `exit=60` verdi. Challenge 1 → `400` ve "Client sent an HTTP request to an HTTPS server.", Challenge 2 → `503`.
- **Kapsam notu:** Özel sertifika, cert-manager ve mTLS ayrıntısı M14'te.
- Ayrıntılı zaman planı ve demo (D3): `instructor/notes.md`, `instructor/demo-script.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (Adım 1–6, temizlik; Challenge 1–3 de çalıştırıldı, Challenge 4 düşünme sorusudur). ENV-00 (Sandbox) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer`, OpenSSL 3.5.9 |
| Ürün sürümleri | `route.openshift.io/v1`, `apps/v1`, `v1`, `agnhost:2.68.0` |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-07-03-*.png`; özet: [`../evidence/README.md`](../evidence/README.md). Lab sırasında üretilen anahtarlar repoya alınmadı; görüntülerde yalnızca sertifika alanları var |
| Statik kontrol | `oc create route passthrough/reencrypt` bayrakları ve `--dest-ca-cert` varsayılanı `openshift/oc` `release-4.22` kaynağından; serving certificate annotation'ı, Secret anahtarları ve geçerli ad `customize-certificates-add-service-serving.adoc`'tan; `agnhost netexec` TLS bayrakları ve `/hostname` kaynak koddan; `curl --connect-to` boş alan davranışı `curl` kılavuzundan. Pod'larda `service-ca.crt` yolu (`openshift/kubernetes` admission) ve Challenge 3'ün hata metni (`library-go` route validation) kaynakla, ardından provada doğrulandı |
| Provada kapanan maddeler | `-k`'sız passthrough isteği: `000`, `curl` çıkış kodu `60`; Challenge 1 (edge → TLS Pod): `400` "Client sent an HTTP request to an HTTPS server."; Challenge 2 (re-encrypt → HTTP Pod): `503`; Challenge 3: "spec.path: Invalid value: "/hostname": passthrough termination does not support paths"; `service-ca.crt` ile iç adın doğrulanması |
| Provada farklı çıkan | Service annotation'larında ek olarak `last-applied-configuration` ve `service.alpha.openshift.io/serving-cert-signed-by` var; Secret, Service silinince sahip referansı yüzünden kendiliğinden silindi (temizlikteki `oc delete secret` sessiz kaldı). Metin buna göre güncellendi |
| Açık engeller | Doğrulanmalı (ENV-00): Sandbox'ta annotation, passthrough ve re-encrypt izinleri; Sandbox router sertifikasının güvenilirliği (`-k`'sız re-encrypt isteği) |

## Kaynaklar

- TLS türleri: `openshift/openshift-docs`, `enterprise-4.22`, `networking/ingress_load_balancing/routes/securing-routes.adoc`, `modules/nw-ingress-creating-a-passthrough-route.adoc`, `modules/nw-ingress-creating-a-reencrypt-route-with-a-custom-certificate.adoc` — 2026-12-08
- Route API (`termination`, `destinationCACertificate`, `insecureEdgeTerminationPolicy`): `rest_api/network_apis/route-route-openshift-io-v1.adoc` — 2026-12-08
- Service serving certificate: `modules/customize-certificates-add-service-serving.adoc`, `modules/customize-certificates-understanding-service-serving.adoc` — 2026-12-08
- `oc create route passthrough/reencrypt`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/create/routepassthrough.go>, <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/create/routereenecrypt.go> — 2026-12-08
- `agnhost netexec`: <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/netexec/netexec.go> — 2026-12-08
- `curl --connect-to`: <https://curl.se/docs/manpage.html#--connect-to> — 2026-12-08
