# LAB-04-05 — ConfigMap ve Secret

Bu labda bir web sunucusunun yapılandırmasını image'dan ayırırsınız: karşılama metnini ve sayfa içeriğini bir ConfigMap'e, veritabanı kimlik bilgilerini bir Secret'a koyar; bunları Pod'a ortam değişkeni ve dosya olarak bağlar, değiştirince ne olduğunu gözlemler ve Secret'ın neden şifreli olmadığını kendiniz görürsünüz.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` · ENV-00 Developer Sandbox · ENV-01 OpenShift Local |
| **Gerekli yetki** | Namespace düzeyi |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Buyurgan (`kubectl create configmap/secret`) ve bildirimsel yolla ConfigMap ve Secret **oluşturabileceksiniz**.
- ConfigMap ve Secret değerlerini bir Pod'a ortam değişkeni ve dosya (volume) olarak **bağlayabileceksiniz**.
- Değer değiştiğinde ortam değişkeni ile dosyanın farklı davrandığını **gözlemleyebilecek** ve `rollout restart` ile **uygulayabileceksiniz**.
- Secret değerlerinin yalnızca base64 kodlandığını **gösterebilecek** ve bunun güvenlik sonuçlarını **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 25 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Adım 6'da ConfigMap güncellemesinin dosyaya yansımasını beklerken 1–2 dakika ek bekleme olabilir.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-04` tamamlandı.
- [ ] Ders notunun 5.12 bölümünü okudunuz.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all,configmaps,secrets
```

**Açıklama:** `get all` ConfigMap ve Secret'ları içermediği için onları ayrıca istemeniz gerekir. Her namespace'te Kubernetes'in otomatik oluşturduğu `kube-root-ca.crt` ConfigMap'i bulunur; ona dokunmayın.

Beklenen: `kind-m04`, `lab04`; iş yükü yok; yalnızca `configmap/kube-root-ca.crt`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, `kind` v0.33.0 / Kubernetes v1.37.0, 2026-12-08) | Yok |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Projede OpenShift'in otomatik oluşturduğu ek ConfigMap ve Secret'lar görünür (ör. `openshift-service-ca.crt`, servis hesabı secret'ları); onlara dokunmayın. httpd container'ı rastgele UID ile çalışır (beklenen uyum, doğrulanmalı). |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | ENV-00 ile aynı not |

## Senaryo

Bir ekip aynı web sunucusu image'ını test ve üretimde kullanmak istiyor. Değişen tek şey sayfa içeriği, bir karşılama metni ve uygulamanın bağlanacağı veritabanının kullanıcı adı ile parolası. Bunları image'a gömmek yerine cluster'da tutacak ve Pod'a bağlayacaksınız. Web sunucusu olarak Red Hat'in UBI tabanlı Apache httpd image'ı kullanılır: 8080'de dinler ve `/var/www/html` dizinindeki dosyaları sunar.

Oluşturulacaklar: `web-config` ve `web-page` ConfigMap'leri; `db-secret` Secret'ı; `web` Deployment'ı (1 kopya); `~/m04/lab-04-05/` dizininde manifest'ler. Temizlikte hepsi silinir.

> **Uyarı:** Bu labdaki parola yalnızca eğitim içindir (`lab-parolasi-123`). Gerçek bir parolayı asla komut satırına, YAML dosyasına veya Git'e yazmayın. Komut satırına yazılan değerler shell geçmişinize (`~/.bash_history`) de kaydedilir.

```mermaid
flowchart LR
    CM1["ConfigMap web-config<br/>GREETING, LOG_LEVEL"] -->|env| C
    S["Secret db-secret<br/>DB_USER, DB_PASSWORD"] -->|env: DB_USER| C
    S -->|volume: /etc/db-secret/| C
    CM2["ConfigMap web-page<br/>index.html"] -->|volume: /var/www/html/| C
    subgraph P["Pod (Deployment web)"]
        C["container httpd :8080"]
    end
    U["curl localhost:18080<br/>(port-forward)"] --> C
```

## Adımlar

### Adım 1 — ConfigMap: buyurgan yol

```bash
mkdir -p ~/m04/lab-04-05 && cd ~/m04/lab-04-05
kubectl create configmap web-config --from-literal=GREETING="Merhaba M04" --from-literal=LOG_LEVEL=info
kubectl get configmap web-config -o yaml
```

**Açıklama:** `--from-literal=ANAHTAR=DEĞER` her seferinde bir anahtar ekler; boşluk içeren değerler tırnak içinde yazılır. `-o yaml` çıktısında değerlerin `data` alanında **düz metin** olarak durduğunu görürsünüz.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `metadata` kısaltıldı):**

```text
configmap/web-config created
apiVersion: v1
data:
  GREETING: Merhaba M04
  LOG_LEVEL: info
kind: ConfigMap
metadata:
  creationTimestamp: "2026-12-08T08:03:58Z"
  name: web-config
  namespace: lab04
```

> **İpucu:** `--from-file=DOSYA` bir dosyanın tamamını tek anahtar olarak (anahtar adı dosya adı), `--from-env-file=DOSYA` ise `ANAHTAR=DEĞER` satırlarından oluşan bir dosyayı ConfigMap'e dönüştürür.

### Adım 2 — ConfigMap: bildirimsel yol, bir dosya içeriği

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-05/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u web-page-cm.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-05/web-page-cm.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
cat > web-page-cm.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: web-page
  labels:
    app: web
data:
  index.html: |
    <html>
      <body>
        <h1>M04 LAB-04-05</h1>
        <p>Bu sayfa bir ConfigMap'ten geliyor. Surum: 1</p>
      </body>
    </html>
EOF
kubectl apply -f web-page-cm.yaml
kubectl describe configmap web-page
```

**Açıklama:** `data` altındaki anahtar (`index.html`) bir dosya adı gibi yazılabilir. `|` işareti YAML'da "aşağıdaki girintili satırları, satır sonlarını koruyarak tek bir metin değeri olarak al" demektir; çok satırlı yapılandırma dosyaları böyle taşınır. Bu ConfigMap volume olarak bağlandığında `index.html` adında bir dosyaya dönüşür.

### Adım 3 — Secret oluşturun ve "gizli" olup olmadığına bakın

```bash
kubectl create secret generic db-secret --from-literal=DB_USER=app --from-literal=DB_PASSWORD='lab-parolasi-123'
kubectl describe secret db-secret
kubectl get secret db-secret -o yaml
```

**Açıklama:** `create secret generic` serbest anahtar–değer çiftlerinden oluşan bir Secret (`type: Opaque`) oluşturur. Parola tek tırnak içinde yazılır; böylece shell parolanın içindeki özel karakterleri yorumlamaz (M01, tırnaklar). `describe` değerleri **göstermez**, yalnızca boyutlarını yazar. `-o yaml` ise `data` alanında kodlanmış değerleri gösterir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `describe`, kısaltılmış):**

```text
Name:         db-secret
Namespace:    lab04
Labels:       <none>
Annotations:  <none>

Type:  Opaque

Data
====
DB_PASSWORD:  16 bytes
DB_USER:      3 bytes
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `-o yaml`, `metadata` çıkarıldı):**

```text
apiVersion: v1
data:
  DB_PASSWORD: bGFiLXBhcm9sYXNpLTEyMw==
  DB_USER: YXBw
kind: Secret
type: Opaque
```

Şimdi "şifreyi" çözün:

```bash
kubectl get secret db-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo
echo -n 'app' | base64
```

**Açıklama:** `jsonpath` tek bir alanı okur; `base64 -d` kodlamayı çözer (macOS'ta `base64 -D` de çalışır). İkinci komut tersini yapar: `echo -n` satır sonu eklemeden yazar, `base64` kodlar; sonuç `YXBw`, yani Secret'taki değerin aynısıdır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
lab-parolasi-123
YXBw
```

> **Uyarı — Secret şifreleme değildir:** Gördüğünüz gibi Secret'ı okuma yetkisi olan herkes değeri tek komutla görür. Base64, ikili veriyi (sertifika gibi) YAML'da taşıyabilmek için kullanılan bir **kodlamadır**. Secret'ı ConfigMap'ten daha güvenli yapan şeyler başkadır: okuma yetkisini (RBAC) ayrı kısıtlayabilmek, `describe` ve bazı araçlarda gizlenmesi ve cluster yöneticisi yapılandırırsa etcd'de şifreli saklanması. Secret manifest'lerini Git'e koymayın.

Bildirimsel yolla nasıl yazılacağını görün (bu komut bir şey oluşturmaz):

```bash
kubectl create secret generic demo --from-literal=TOKEN=ornek --dry-run=client -o yaml
```

Çıktıda `data.TOKEN: b3JuZWs=` görürsünüz. Elle yazarken `data` yerine `stringData` alanını kullanırsanız düz metin yazabilirsiniz; API sunucusu onu kodlayıp `data`'ya taşır.

### Adım 4 — Deployment: ortam değişkeni ve volume olarak bağlama

```bash
cat > web-deploy.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 1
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
        image: registry.access.redhat.com/ubi10/httpd-24:10.3
        ports:
        - containerPort: 8080
        env:
        # A single key from a ConfigMap
        - name: GREETING
          valueFrom:
            configMapKeyRef:
              name: web-config
              key: GREETING
        # A single key from a Secret
        - name: DB_USER
          valueFrom:
            secretKeyRef:
              name: db-secret
              key: DB_USER
        # Every key of a ConfigMap, with a prefix
        envFrom:
        - configMapRef:
            name: web-config
          prefix: CFG_
        volumeMounts:
        - name: page
          mountPath: /var/www/html
          readOnly: true
        - name: db-creds
          mountPath: /etc/db-secret
          readOnly: true
      volumes:
      - name: page
        configMap:
          name: web-page
      - name: db-creds
        secret:
          secretName: db-secret
EOF
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
```

**Açıklama:**

- `env[].valueFrom.configMapKeyRef` ve `secretKeyRef` tek bir anahtarı tek bir ortam değişkenine bağlar.
- `envFrom[].configMapRef` ConfigMap'in **bütün** anahtarlarını ortam değişkeni yapar; `prefix: CFG_` her adın başına ön ek koyar (`CFG_GREETING`, `CFG_LOG_LEVEL`), böylece adlar çakışmaz.
- `volumes` Pod düzeyinde veri kaynaklarını tanımlar; `volumeMounts` onları container'da bir dizine bağlar. ConfigMap volume'unda her anahtar bir dosya olur (`/var/www/html/index.html`); Secret volume'unda da öyle (`/etc/db-secret/DB_USER`, `/etc/db-secret/DB_PASSWORD`).
- Secret volume'unda alan adı `secretName`'dir, ConfigMap volume'unda `name`; sık karıştırılır.
- httpd image'ı bu ilk çalıştırmada indirilir; birkaç dakika sürebilir (provada image indirmesi dahil `rollout status` 8 saniyede bitti).
- httpd, `/var/www/html` salt okunur (`readOnly: true`) bağlıyken sorunsuz başlar; image root olmayan UID 1001 ile çalışır (`kubectl exec deploy/web -- id` → `uid=1001(default) gid=0(root) groups=0(root)`).

### Adım 5 — Pod içinde doğrulayın

```bash
kubectl exec deploy/web -- printenv GREETING DB_USER CFG_GREETING CFG_LOG_LEVEL
kubectl exec deploy/web -- ls /etc/db-secret
kubectl exec deploy/web -- cat /etc/db-secret/DB_PASSWORD; echo
kubectl exec deploy/web -- cat /var/www/html/index.html
```

**Açıklama:** `exec deploy/web` Deployment'ın Pod'larından birini kendisi seçer; Pod adını bulmanız gerekmez. `printenv AD1 AD2...` yalnızca istenen ortam değişkenlerini basar. Secret volume'undaki dosyalarda değer **çözülmüş** (düz metin) haldedir; uygulama onu doğrudan okur.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
Merhaba M04
app
Merhaba M04
info
DB_PASSWORD
DB_USER
lab-parolasi-123
<html>
  <body>
    <h1>M04 LAB-04-05</h1>
    <p>Bu sayfa bir ConfigMap'ten geliyor. Surum: 1</p>
  </body>
</html>
```

Sayfanın sunulduğunu görün:

```bash
kubectl port-forward deploy/web 18080:8080 > /tmp/pf-web.log 2>&1 &
sleep 2
curl -s http://localhost:18080/
kill %1
```

Beklenen: Yukarıdaki HTML (provada aynı HTML döndü; `kubectl logs deploy/web` son satırında isteğin kaydı görünür: `"GET / HTTP/1.1" 200 117 "-" "curl/8.12.1"`). (Port-forward ve `kill %1` için LAB-04-02 Adım 7.)

> **Not:** `kubectl exec deploy/web -- printenv` komutunu argümansız çalıştırırsanız `DB_USER` dahil bütün ortam değişkenlerini görürsünüz. Ortam değişkenleri `kubectl describe pod` çıktısında değerleriyle değil kaynaklarıyla görünür, ama container içinde ve bazen hata ayıklama loglarında açıkça görünebilir. Hassas değerler için dosya (volume) yolu genellikle tercih edilir.

### Adım 6 — Değer değişince ne olur?

ConfigMap'leri güncelleyin: sayfada `Surum: 1` → `Surum: 2`, karşılama metninde `Merhaba M04` → `Merhaba yeniden`.

```bash
sed -i 's/Surum: 1/Surum: 2/' web-page-cm.yaml
kubectl apply -f web-page-cm.yaml
kubectl create configmap web-config --from-literal=GREETING="Merhaba yeniden" --from-literal=LOG_LEVEL=info --dry-run=client -o yaml | kubectl apply -f -
```

**Açıklama:** İlk ConfigMap dosyadan güncellenir. İkincisi buyurgan oluşturulmuştu; aynı komut `--dry-run=client -o yaml` ile YAML'a çevrilir ve `kubectl apply -f -` ile uygulanır (`-f -`: "dosyayı standart girdiden oku"). Bu, buyurgan bir nesneyi bildirimsel olarak güncellemenin yaygın bir yoludur. macOS'ta `sed -i ''` kullanın.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
configmap/web-page configured
Warning: resource configmaps/web-config is missing the kubectl.kubernetes.io/last-applied-configuration annotation which is required by kubectl apply. kubectl apply should only be used on resources created declaratively by either kubectl create --save-config or kubectl apply. The missing annotation will be patched automatically.
configmap/web-config configured
```

Uyarı beklenen bir durumdur: `web-config` buyurgan `create` ile oluşturulduğu için `apply`'ın kullandığı "son uygulanan yapılandırma" açıklaması yoktu; `kubectl` onu bu ilk `apply`'da ekler. Bir sonraki `apply`'da uyarı çıkmaz.

Şimdi Pod'u **yeniden başlatmadan** iki değere bakın:

```bash
kubectl exec deploy/web -- printenv GREETING
kubectl exec deploy/web -- grep Surum /var/www/html/index.html
```

Büyük olasılıkla ortam değişkeni hâlâ `Merhaba M04`, dosya ise hâlâ `Surum: 1` veya çoktan `Surum: 2`'dir. Dosyanın güncellenmesini izleyin:

```bash
for i in $(seq 1 12); do kubectl exec deploy/web -- grep -o 'Surum: [0-9]' /var/www/html/index.html; sleep 10; done
```

**Açıklama:** Döngü iki dakika boyunca her 10 saniyede bir dosyadaki sürümü yazar; `Surum: 2` görünce `Ctrl+C` ile durdurabilirsiniz. kubelet volume olarak bağlanan ConfigMap'leri belirli aralıklarla eşitler; değişiklik **anında değil**, genellikle bir dakika civarında (bazen daha uzun) yansır. Provada (`kind`, Kubernetes 1.37) değişiklik `apply`'dan yaklaşık 80 saniye sonra göründü: döngünün ilk sekiz satırı `Surum: 1`, sonrakiler `Surum: 2` yazdı. Ortam değişkeni ise değişmedi (`Merhaba M04`). `subPath` ile bağlanan dosyalar hiç güncellenmez.

Ortam değişkenini güncellemek için Pod'ların yeniden oluşturulması gerekir:

```bash
kubectl rollout restart deployment/web
kubectl rollout status deployment/web
kubectl exec deploy/web -- printenv GREETING
```

**Açıklama:** `rollout restart` Pod şablonuna bir zaman damgası açıklaması ekleyerek yeni bir rollout başlatır; Pod'lar yeniden oluşturulur ve ortam değişkenleri yeni değerle gelir. Beklenen: `deployment.apps/web restarted`, ardından `Merhaba yeniden` (provada böyle).

| Bağlama yolu | ConfigMap değişince | Yeni değeri almak için |
|---|---|---|
| Ortam değişkeni | Değişmez | `kubectl rollout restart` |
| Volume (dosya) | Bir süre sonra güncellenir | Bekleyin; uygulamanın dosyayı yeniden okuması gerekebilir |

### Adım 7 — Eksik başvuru: `CreateContainerConfigError`

Var olmayan bir ConfigMap'e başvuran bir Pod ne olur?

```bash
kubectl create -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: broken
spec:
  containers:
  - name: web
    image: registry.access.redhat.com/ubi10/httpd-24:10.3
    envFrom:
    - configMapRef:
        name: web-settings
EOF
sleep 10
kubectl get pod broken
kubectl describe pod broken | tail -n 4
```

**Açıklama:** `kubectl create -f -` YAML'ı standart girdiden okur; burada here-document ile doğrudan verirsiniz. `web-settings` adında bir ConfigMap yok (`web-config` var).

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME     READY   STATUS                       RESTARTS   AGE
broken   0/1     CreateContainerConfigError   0          10s
  ----     ------     ----              ----               -------
  Normal   Scheduled  10s               default-scheduler  Successfully assigned lab04/broken to m04-control-plane
  Normal   Pulled     9s (x2 over 10s)  kubelet            spec.containers{web}: Container image "registry.access.redhat.com/ubi10/httpd-24:10.3" already present on machine and can be accessed by the pod
  Warning  Failed     9s (x2 over 10s)  kubelet            spec.containers{web}: Error: configmap "web-settings" not found
```

Bu, LAB-04-09'da karşılaşacağınız hatalardan biridir: Pod zamanlanır, image çekilir, ama kubelet container'ı başlatmak için gereken yapılandırmayı bulamaz. ConfigMap'i oluşturduğunuz anda Pod kendiliğinden başlar. Pod'u silin:

```bash
kubectl delete pod broken
```

> **İpucu:** Bir başvurunun isteğe bağlı olmasını istiyorsanız `configMapRef` veya `configMapKeyRef` altına `optional: true` yazabilirsiniz; o zaman eksik ConfigMap Pod'un başlamasını engellemez.

## Doğrulama

```bash
kubectl exec deploy/web -- printenv GREETING
kubectl exec deploy/web -- cat /etc/db-secret/DB_USER; echo
kubectl exec deploy/web -- grep -o 'Surum: [0-9]' /var/www/html/index.html
kubectl get secret db-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo
```

| Kontrol | Beklenen |
|---|---|
| Ortam değişkeni (restart sonrası) | `Merhaba yeniden` |
| Secret dosyası | `app` |
| ConfigMap dosyası | `Surum: 2` |
| Secret çözümü | `lab-parolasi-123` (şifreleme değil, kodlama) |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `CreateContainerConfigError`, Events: `configmap "x" not found` / `secret "x" not found` | Başvurulan nesne yok veya adı yanlış | `kubectl get cm,secret`; adı düzeltin veya nesneyi oluşturun |
| `Error: couldn't find key GREETING in ConfigMap lab04/web-config` | Anahtar adı yanlış (büyük/küçük harf duyarlı) | `kubectl get cm web-config -o yaml` ile anahtarları kontrol edin |
| `error: failed to create configmap: configmaps "web-config" already exists` | Buyurgan `create` ikinci kez çalıştırıldı | Adım 6'daki `--dry-run=client -o yaml \| kubectl apply -f -` yöntemi |
| `strict decoding error: unknown field "spec.template.spec.volumes[1].secret.name"` (provada, mevcut Deployment'a `apply` edilince uzun bir `The request is invalid: patch: ...` metninin sonunda) | Secret volume'unda `name` yerine `secretName` gerekir | `secretName: db-secret` |
| Ortam değişkeni güncellenmiyor | Ortam değişkenleri yalnızca container başlarken okunur | `kubectl rollout restart deployment/web` |
| Dosya güncellenmiyor | Henüz eşitlenmedi veya `subPath` ile bağlandı | 1–2 dk bekleyin; `subPath` kullanıyorsanız Pod'u yeniden başlatın |
| `base64: invalid input` | Değerin sonunda satır sonu var veya yanlış alan okundu | `-o jsonpath='{.data.ANAHTAR}'` ile tam olarak tek alanı okuyun |
| Secret'taki değerde fazladan satır sonu var | `echo` ile `-n` olmadan kodlandı | `echo -n 'deger' \| base64` veya `stringData` kullanın |
| `curl` 403 veya Red Hat test sayfası döndürüyor | `index.html` bağlanmadı (volume adı veya `mountPath` hatalı) | `kubectl exec deploy/web -- ls /var/www/html` |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce context'i kontrol edin.

```bash
kubectl config current-context
cd ~/m04/lab-04-05
kubectl delete -f web-deploy.yaml -f web-page-cm.yaml
kubectl delete configmap web-config
kubectl delete secret db-secret
kubectl delete pod broken --ignore-not-found
kubectl get all,configmaps,secrets
```

Beklenen: İş yükü yok; yalnızca `configmap/kube-root-ca.crt` (provada böyle).

Shell geçmişinizden lab parolasını içeren satırları temizlemek isterseniz `history | grep lab-parolasi` ile satır numaralarını bulup `history -d NUMARA` ile silebilirsiniz. Gerçek parolalar için bu adım bir alışkanlık olmalıdır.

## Challenge

1. `/etc/web-config/` dizinine `web-config` ConfigMap'inin yalnızca `GREETING` anahtarını, dosya adı `greeting.txt` olacak şekilde bağlayın.
2. Secret volume'undaki dosyaların izinlerini `0400` yapın ve `ls -l` ile gösterin. Neden dosyalar sembolik bağ (symlink) olarak görünüyor? Bu labdaki httpd container'ı root dışı UID 1001 ile çalışır; `0400` ile dosyayı okuyabiliyor mu? Okuyamıyorsa Pod düzeyinde `securityContext.fsGroup` deneyin ve `ls -lL` çıktısındaki grup ve izinlerin nasıl değiştiğine bakın.
3. `--from-env-file` ile bir dosyadan (`app.env`: üç satır `ANAHTAR=DEĞER`) ConfigMap oluşturun ve bütün anahtarları `envFrom` ile bir Pod'a verin.

**İpucu 1:** `kubectl explain deployment.spec.template.spec.volumes.configMap.items`
**İpucu 2:** `kubectl explain ...volumes.secret.defaultMode`; `ls -la /etc/db-secret` çıktısındaki `..data` dizini. kubelet dosyaları neden "atomik" günceller?
**İpucu 3:** Adım 1'deki ipucu kutusu.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~8 dk, Adım 4–5 ~8 dk (httpd image indirmesi dahil), Adım 6 ~6 dk (bekleme süresinde soru-cevap yapın), Adım 7 ~3 dk.
- **Vurgu (atlanamaz):** Adım 3'teki `base64 -d` anı. Sınıfa sorun: "Bu Secret'ı GitHub'a koysanız ne olur?" Ardından bekleyen veri şifrelemesinden (encryption at rest) ve harici sır yönetiminin (Vault, External Secrets, Sealed Secrets) varlığından söz edin; ayrıntı ileri modüllerde.
- **Adım 6 beklemesi:** Dosyanın güncellenmesi ortama göre bir dakikadan uzun sürebilir (provada ~80 saniye). Bu süreyi "env ile volume farkı" tartışmasına kullanın: hangi uygulamalar yapılandırma dosyasını çalışırken yeniden okur?
- **Takılma noktaları:** `secretName` / `name`; `envFrom` altında `prefix`'in girintisi (`configMapRef` ile aynı düzeyde); macOS `sed -i`; `kubectl exec deploy/web` sözdizimi.
- **OpenShift köprüsü:** OpenShift web console'unda ConfigMap ve Secret'ları formla oluşturabilir ve bir Deployment'a "Add Secret to workload" ile bağlayabilirsiniz (M08).
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0 |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, `ubi10/httpd-24:10.3` (Apache 2.4.63) |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-05.md` dosyası yok); ConfigMap volume güncellemesi ~80 sn |
| Açık engeller | ENV-00/ENV-01'de httpd'nin rastgele UID ile çalışması — doğrulanmalı |

## Kaynaklar

- ConfigMap (env, volume, güncelleme davranışı, `optional`): <https://kubernetes.io/docs/concepts/configuration/configmap/> (2026-12-07)
- Secret (base64, `stringData`, güvenlik önerileri): <https://kubernetes.io/docs/concepts/configuration/secret/> (2026-12-07)
- Secret'lar için iyi uygulamalar: <https://kubernetes.io/docs/concepts/security/secrets-good-practices/> (2026-12-07)
- Pod'u ConfigMap ile yapılandırma: <https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/> (2026-12-07)
- Red Hat httpd container image (`/var/www`, port 8080): <https://github.com/sclorg/httpd-container> (2026-12-07)
