# LAB-08-01 — Uygulamada ConfigMap ve Secret

Bu labda M07'den gelen `notes-api`'nin yapılandırmasını image'ın dışına taşırsınız: bir ConfigMap'i ortam değişkeni ve dosya olarak bağlar, değeri değiştirip değişikliğin ne zaman yansıdığını kendi gözünüzle görür, veritabanı kimliğini taşıyan `notes-db` Secret'ını oluşturup dosya olarak ve doğru izinle bağlarsınız.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel kurulum ikincil) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `oc create configmap` ile `--from-literal` ve `--from-file` yollarından ConfigMap **oluşturabileceksiniz**.
- ConfigMap'i `oc set env --from` ile ortam değişkeni, `oc set volume` ile dosya olarak **bağlayabileceksiniz**.
- Bir ConfigMap değişikliğinin ortam değişkenine **yansımadığını**, dosyaya bir süre sonra **yansıdığını** gösterip `oc rollout restart` ile **uygulayabileceksiniz**.
- `notes-db` Secret'ını güvenli biçimde **oluşturabilecek**, base64'ün şifreleme olmadığını **gösterebilecek** ve Secret'ı dosya olarak doğru izinle **bağlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 5 dk (başlangıç durumu; hızlı kurulum gerekirse +5 dk build beklemesi) · **Uygulama:** ~25 dk · **Temizlik:** 2 dk · Challenge (isteğe bağlı): 10 dk

## Ön Koşullar

- [ ] Ders notunun 5.1 ve 5.2 bölümlerini okudunuz.
- [ ] `oc` ile giriş yaptınız (M06). Kurs reposu `~/openshift` dizininde (README bölüm 3).
- [ ] Ön kontrol:

```bash
oc whoami
oc whoami --show-server
oc project -q
```

### Başlangıç durumu

Bu modül M07'nin bıraktığı yerden başlar. **Beklenen durum:** projenizde `oc new-app` ile S2I'dan build edilmiş `notes-api` (Deployment, Service, BuildConfig, ImageStream; `app=notes-api` etiketli) ve edge TLS'li `notes-api` Route'u var; ConfigMap ve Secret yok; API notları bellekte tutuyor.

**ENV-01:** Bu modül için yeni bir proje açın (M07'nin `lab07-notes` projesine dokunmayın):

```bash
oc new-project lab08-notes
```

**ENV-00:** Tek projenizdesiniz (`<KULLANICI>-dev`). M07'den kalanları kontrol edin:

```bash
oc get deployment,service,route,buildconfig,imagestream
oc set env deployment/notes-api --list
oc get route notes-api -o jsonpath='{.spec.alternateBackends}{"\n"}'
```

**Açıklama:** Projenizde yalnızca M07'nin `notes-api`'si olmalı. `--list` çıktısında `APP_VERSION`, `FAULT_MODE` veya `STARTUP_DELAY_SECONDS` görünüyorsa kaldırın (`oc set env deployment/notes-api APP_VERSION- FAULT_MODE- STARTUP_DELAY_SECONDS-`). Son komut boş satır yazmalıdır; doluysa Route'ta M07 kanaryasının ağırlıkları kalmıştır. Kanarya için oluşturduğunuz ikinci sürüm nesneleri (ör. `notes-api-v2`) ve diğer M07 kalıntıları varsa M07 LAB-07-07'nin Temizlik bölümünü uygulayın; emin değilseniz en kısa yol, `notes-api` nesnelerini silip aşağıdaki hızlı kurulumu yapmaktır:

```bash
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete route notes-api --ignore-not-found
```

**Hızlı kurulum (M07'yi yapmadıysanız, ENV-01'de yeni projedeyseniz veya yukarıda sildiyseniz):**

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git \
  --context-dir=applications/notes-app/api \
  --name=notes-api
oc logs -f bc/notes-api
oc create route edge notes-api --service=notes-api --insecure-policy=Redirect
oc rollout status deployment/notes-api --timeout=300s
```

**Açıklama:** `notes-app` README bölüm 7.1'in aynısıdır (M07 LAB-07-04). `oc logs -f bc/notes-api` build bitene kadar logu izler (2–5 dk). `python:3.12-ubi9` etiketi kümenizde yoksa README'deki builder image'ı doğrudan veren komutu kullanın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | ConfigMap ve Secret sayısı kotası 100'er (şablona göre; doğrulanmalı). Route internete açıktır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | `curl` VM'in içinde; Route için `--resolve` ve `-k`. Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Route adının doğrudan çözülmesi beklenir (doğrulanmalı). |

## Senaryo

Ekibiniz `notes-api`'yi `dev` ortamında kullanmaya başlayacak. Ürün sahibi iki şey istiyor: sürüm rozetinde ortam adı görünsün ve `dev`'de notlar en fazla 200 karakter olsun. Bunun için image'ı yeniden build etmeyeceksiniz; değerleri bir ConfigMap'e koyacaksınız. Bir sonraki labda veritabanı eklenecek; onun kimlik bilgilerini taşıyan Secret'ı da şimdi hazırlıyorsunuz.

```mermaid
flowchart LR
  CM1["ConfigMap notes-api<br/>APP_ENV, LOG_LEVEL, MAX_NOTE_LENGTH"] -->|"env (oc set env --from)"| P["Pod notes-api"]
  CM2["ConfigMap notes-api-files<br/>motd.txt"] -->|"volume /etc/notes-api"| P
  S["Secret notes-db<br/>database-user/-password/-name"] -->|"volume /etc/notes-db (0400)"| P
```

Oluşturulacaklar: `notes-api` ve `notes-api-files` ConfigMap'leri, `notes-db` Secret'ı, `notes-api` Deployment'ına iki volume (labın sonunda kaldırılır) ve bir ortam değişkeni kaynağı. `notes-api` ConfigMap'i ile `notes-db` Secret'ı sonraki lablarda kullanılır.

---

## Adımlar

### Adım 1 — Çalışma dizini, Route adresi ve şimdiki yapılandırma

```bash
mkdir -p ~/m08
cd ~/m08
API_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
echo "$API_HOST"
```

Ortamınıza göre `curl` ayarını **birini** çalıştırarak yapın (M07 LAB-07-02, Adım 2):

**ENV-00 (kendi bilgisayarınızda):**

```bash
CURL_OPTS=()
```

**ENV-01 (VM'in içinde):**

```bash
CURL_OPTS=(-k --resolve "$API_HOST:443:127.0.0.1")
```

Şimdi uygulamanın yapılandırmasına bakın:

```bash
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"; echo
oc set env deployment/notes-api --list
```

**Açıklama:**

- `mkdir -p ~/m08`: Bu modülde üreteceğiniz küçük dosyalar için bir çalışma dizini. Repo dizininin **dışında**dır; böylece bir dosyayı yanlışlıkla Git'e eklemezsiniz.
- `curl … /api/version`: API'nin sürüm, ortam, Pod adı ve depolama türünü yazdığı uç nokta. Sonundaki `echo` yalnızca satır sonu ekler.
- `oc set env … --list`: Deployment'taki ortam değişkenlerini ve nereden geldiklerini listeler.

**Örnek çıktı:**

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-7c9d5b6f4-x2k8q", "store": "memory"}
# deployments/notes-api, container notes-api
```

**Doğrulama:** `env` alanı `local` (koddaki varsayılan), `store` alanı `memory`. `--list` yalnızca başlık satırını yazıyor: Deployment'ta hiç ortam değişkeni yok.

### Adım 2 — İki yoldan ConfigMap oluşturun

```bash
oc create configmap notes-api \
  --from-literal=APP_ENV=dev \
  --from-literal=LOG_LEVEL=INFO \
  --from-literal=MAX_NOTE_LENGTH=200
printf 'Hos geldiniz: notes-api dev ortami (surum 1)\n' > ~/m08/motd.txt
oc create configmap notes-api-files --from-file=motd.txt=$HOME/m08/motd.txt
oc get configmap notes-api notes-api-files
oc get configmap notes-api -o yaml
```

**Açıklama:**

- İlk komut, `notes-api`'nin ortam değişkeni olarak okuyacağı üç ayarı koyar. Anahtar adları uygulamanın beklediği değişken adlarıyla **aynıdır** (`notes-app` README bölüm 4); bu bilinçli bir seçimdir, çünkü bir sonraki adımda anahtarları doğrudan değişken yapacaksınız.
- `printf … > motd.txt`: Küçük bir metin dosyası üretir. (Örnekte Türkçe karakter kullanılmamasının tek nedeni, Windows terminallerindeki kodlama farklarından kaçınmaktır; ConfigMap UTF-8'i sorunsuz taşır.)
- `--from-file=motd.txt=$HOME/m08/motd.txt`: Anahtar adı `motd.txt`, değeri dosyanın içeriği.
- `oc get configmap notes-api -o yaml`: `data` altında değerler düz metindir; ConfigMap gizli değildir.

**Örnek çıktı (ilk `get`):**

```text
NAME              DATA   AGE
notes-api         3      5s
notes-api-files   1      3s
```

**Doğrulama:** İki ConfigMap var; `notes-api`'de `DATA` 3, `notes-api-files`'ta 1.

### Adım 3 — ConfigMap'i ortam değişkeni olarak bağlayın

```bash
oc set env deployment/notes-api --from=configmap/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc set env deployment/notes-api --list
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"; echo
```

**Açıklama:**

- `oc set env --from=configmap/notes-api`: ConfigMap'in **şu anki** her anahtarı için Deployment'a ayrı bir `valueFrom.configMapKeyRef` girdisi ekler. Pod şablonu değiştiği için yeni bir rollout başlar.
- `oc rollout status`: Yeni Pod hazır olana kadar bekler.
- `--list` artık değişkenlerin bir ConfigMap'ten geldiğini yorum satırıyla gösterir.

> **Not:** `oc set env --from` anahtarları ConfigMap'in iç eşlemesini (map) dolaşarak ekler; Go'da bu dolaşmanın sırası rastgeledir. Bu yüzden sizin `--list` çıktınızda üç satırın sırası aşağıdaki örnekten farklı olabilir ve aynı komutu başka bir Deployment'ta çalıştırdığınızda yine farklı çıkabilir. Bu bir hata değildir.

**Örnek çıktı:**

```text
deployment.apps/notes-api updated
deployment "notes-api" successfully rolled out
# deployments/notes-api, container notes-api
# APP_ENV from configmap notes-api, key APP_ENV
# LOG_LEVEL from configmap notes-api, key LOG_LEVEL
# MAX_NOTE_LENGTH from configmap notes-api, key MAX_NOTE_LENGTH
{"app": "notes-api", "version": "v1", "env": "dev", "hostname": "notes-api-5f7b8d9c6-m4lpz", "store": "memory"}
```

Şimdi `MAX_NOTE_LENGTH`'in gerçekten uygulandığını gösterin: önce kısa, sonra 250 karakterlik bir not ekleyin.

```bash
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' \
  -d '{"text":"ilk yapilandirilmis not"}' "https://$API_HOST/api/notes"; echo
LONG=$(head -c 250 /dev/zero | tr '\0' 'a')
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' -X POST -H 'Content-Type: application/json' \
  -d "{\"text\":\"$LONG\"}" "https://$API_HOST/api/notes"
```

**Açıklama:** `head -c 250 /dev/zero | tr '\0' 'a'` 250 tane `a` harfi üretir (macOS ve Linux'ta aynı çalışır). İkinci istek sınırı aştığı için API `400` döndürmelidir.

**Örnek çıktı:**

```text
{"id": 1, "text": "ilk yapilandirilmis not", "created_at": "2026-12-08T10:12:31Z"}
400
```

**Doğrulama:** `/api/version` çıktısında `"env": "dev"`; 250 karakterlik not `400` ile reddedildi. Uygulama artık yapılandırmasını ConfigMap'ten alıyor.

### Adım 4 — ConfigMap'i değiştirin: ortam değişkeni ne zaman değişir?

```bash
oc set data configmap/notes-api APP_ENV=dev-2
oc get configmap notes-api -o jsonpath='{.data.APP_ENV}{"\n"}'
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"; echo
```

**Açıklama:** `oc set data` ConfigMap'teki tek bir anahtarı değiştirir. İkinci komut ConfigMap'in gerçekten değiştiğini gösterir. Üçüncü komut uygulamaya sorar.

**Örnek çıktı:**

```text
configmap/notes-api data updated
dev-2
{"app": "notes-api", "version": "v1", "env": "dev", "hostname": "notes-api-5f7b8d9c6-m4lpz", "store": "memory"}
```

**Yorum:** ConfigMap `dev-2` diyor, uygulama hâlâ `dev`. Ortam değişkenleri container başlarken oluşturulur; çalışan süreç için bir dakika, bir saat beklemeniz bir şey değiştirmez. Ama container herhangi bir nedenle yeniden başlarsa (liveness, `OOMKilled`, çökme; aynı Pod içinde bile) kubelet değişkenleri yeniden üretir ve yeni değer gelir. Bu, bazı kopyaların yeni, bazılarının eski değerle çalışmasına yol açabilir. Değişikliği bütün kopyalara bilinçli ve tutarlı biçimde uygulamak için Pod'ları yenileyin:

```bash
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"; echo
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
```

**Açıklama:** `oc rollout restart` Pod şablonuna bir zaman damgası annotation'ı ekler ve yeni Pod'lar başlatır; image aynı kalır. Son komut notları listeler.

**Örnek çıktı:**

```text
deployment.apps/notes-api restarted
deployment "notes-api" successfully rolled out
{"app": "notes-api", "version": "v1", "env": "dev-2", "hostname": "notes-api-6b8c7d5f9-q7wrt", "store": "memory"}
[]
```

**Doğrulama:** `env` artık `dev-2`, `hostname` yeni bir Pod adı. Notlar listesi **boş**: Adım 3'te eklediğiniz not, eski Pod'un belleğiyle birlikte gitti. Bu, LAB-08-02'de veritabanı eklemenizin nedenidir.

### Adım 5 — ConfigMap'i dosya olarak bağlayın ve güncellemeyi izleyin

```bash
oc set volume deployment/notes-api --add --name=motd \
  --type=configmap --configmap-name=notes-api-files \
  --mount-path=/etc/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc exec deployment/notes-api -- ls -l /etc/notes-api
oc exec deployment/notes-api -- cat /etc/notes-api/motd.txt
```

**Açıklama:**

- `oc set volume --add`: Pod şablonuna `motd` adlı, `notes-api-files` ConfigMap'inden beslenen bir volume ekler ve container'da `/etc/notes-api` dizinine bağlar. `--name`, volume'ü sonra kaldırırken kullanacağınız addır.
- `oc exec deployment/notes-api -- …`: Deployment'ın Pod'larından birinde komut çalıştırır.
- `ls -l` çıktısında `motd.txt`'nin bir sembolik bağlantı (`..data/motd.txt`) olduğunu görürsünüz: kubelet güncellemeyi bu bağlantıyı atomik olarak değiştirerek yapar.

> **Not:** `notes-api` bu dosyayı okumaz; volume'ü yalnızca güncelleme davranışını gözlemek için bağlarsınız. Gerçek uygulamalarda bu yol nginx.conf, application.properties gibi yapılandırma dosyaları içindir.

Şimdi ConfigMap'i dosyadan güncelleyin ve **Pod'u yeniden başlatmadan** bekleyin:

```bash
printf 'Hos geldiniz: notes-api dev ortami (surum 2)\n' > ~/m08/motd.txt
oc create configmap notes-api-files --from-file=motd.txt=$HOME/m08/motd.txt --dry-run=client -o yaml | oc apply -f -
oc exec deployment/notes-api -- cat /etc/notes-api/motd.txt
```

**Açıklama:** `--dry-run=client -o yaml` ConfigMap'i kümeye göndermeden YAML olarak üretir; `oc apply -f -` bu YAML'ı uygular ve var olan ConfigMap'i günceller ("already exists" hatası olmadan). Bir uyarı satırı (`missing the kubectl.kubernetes.io/last-applied-configuration annotation`) görürseniz beklenen bir durumdur: ConfigMap ilk kez `oc create` ile oluşturulmuştu.

İlk `cat` büyük olasılıkla hâlâ "surum 1" yazar. 30 saniyede bir tekrar deneyin:

```bash
for i in 1 2 3 4 5 6; do sleep 20; date +%T; oc exec deployment/notes-api -- cat /etc/notes-api/motd.txt; done
```

**Açıklama:** Döngü iki dakika boyunca 20 saniyede bir dosyayı okur. Değişiklik bir süre sonra (kubelet eşitleme aralığı + önbellek süresi; genellikle bir dakika civarı) görünür. Aynı Pod'dur: `oc get pods` ile Pod adının ve `RESTARTS`'ın değişmediğini kontrol edebilirsiniz.

**Örnek çıktı:**

```text
10:20:11
Hos geldiniz: notes-api dev ortami (surum 1)
10:20:32
Hos geldiniz: notes-api dev ortami (surum 1)
10:20:53
Hos geldiniz: notes-api dev ortami (surum 2)
...
```

**Doğrulama:** Dosya, Pod yeniden başlamadan güncellendi. Adım 4'teki ortam değişkeniyle karşılaştırın: **volume çalışan Pod'da güncellenir, ortam değişkeni çalışan süreçte güncellenmez.** Gerçek gecikmeyi `field-notes.md`'ye yazın.

### Adım 6 — `notes-db` Secret'ını oluşturun

```bash
oc create secret generic notes-db \
  --from-literal=database-user=notes \
  --from-literal=database-password="$(openssl rand -base64 18)" \
  --from-literal=database-name=notes
oc get secret notes-db
oc describe secret notes-db
```

**Açıklama:**

- `oc create secret generic`: `Opaque` türünde bir Secret oluşturur. Anahtar adları `notes-app`'in ve PostgreSQL image'ının beklediği adlardır; bir sonraki labda aynı Secret hem veritabanını hem API'yi besleyecek.
- `openssl rand -base64 18`: Güçlü bir rastgele parola üretir; `$(…)` çıktıyı yerinde kullanır, parola ekrana veya bir dosyaya yazılmaz. (Windows PowerShell'de `openssl` yoksa bu adımı Git Bash'te veya ENV-01 VM'inde çalıştırın.)
- `oc describe secret`: Anahtarları ve **bayt sayılarını** gösterir, değerleri göstermez.

**Örnek çıktı (`describe`):**

```text
Name:         notes-db
Namespace:    lab08-notes
Type:  Opaque

Data
====
database-name:      5 bytes
database-password:  24 bytes
database-user:      5 bytes
```

**Doğrulama:** Secret var, üç anahtar taşıyor, `database-password` 24 bayt.

Base64'ün şifreleme olmadığını kullanıcı adıyla gösterin (parolayla **değil**):

```bash
oc get secret notes-db -o jsonpath='{.data.database-user}'; echo
oc get secret notes-db -o jsonpath='{.data.database-user}' | base64 -d; echo
oc extract secret/notes-db --keys=database-user --to=-
```

**Açıklama:** İlk satır kaydedilmiş base64 değerini, ikincisi çözülmüş halini yazar; üçüncüsü OpenShift'in `oc extract` komutuyla aynı sonucu verir. Secret'ı okuyabilen herkes değeri görebilir; koruma RBAC'tadır.

**Örnek çıktı:**

```text
bm90ZXM=
notes
# database-user
notes
```

> **Uyarı:** Parolayı bu yolla ekrana yazdırmayın; sınıfta ekranınız yansıtılıyor olabilir ve terminal geçmişi kaydedilebilir.

### Adım 7 — Secret'ı dosya olarak doğru izinle bağlayın

```bash
oc set volume deployment/notes-api --add --name=db-secret \
  --type=secret --secret-name=notes-db \
  --mount-path=/etc/notes-db --default-mode=0400
oc rollout status deployment/notes-api --timeout=180s
oc exec deployment/notes-api -- id
oc exec deployment/notes-api -- ls -lL /etc/notes-db
oc exec deployment/notes-api -- cat /etc/notes-db/database-user; echo
```

**Açıklama:**

- `--type=secret --secret-name=notes-db`: Secret'ın her anahtarı `/etc/notes-db/` altında bir dosya olur.
- `--default-mode=0400`: Dosyalar yalnızca sahibi tarafından okunabilir olsun ister. Verilmeseydi `oc set volume` `0644` yazardı.
- `id`: Container'daki sürecin UID'sini ve gruplarını gösterir. OpenShift rastgele bir UID (ör. `1000680000`) ve projenin aralığından bir ek grup (`fsGroup`) atar.
- `ls -lL`: `-L` sembolik bağlantıları izler ve asıl dosyanın iznini gösterir.

**Örnek çıktı:**

```text
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
total 12
-r--r-----. 1 root 1000680000  5 Dec  8 10:31 database-name
-r--r-----. 1 root 1000680000 24 Dec  8 10:31 database-password
-r--r-----. 1 root 1000680000  5 Dec  8 10:31 database-user
notes
```

**Yorum:** `0400` istediniz ama `-r--r-----` (`0440`) görüyorsunuz: kubelet dosyaların grubunu Pod'un `fsGroup`'u yapar ve gruba okuma izni ekler. Süreç bu gruba üye olduğu için dosyayı okuyabilir; projedeki başka hiçbir kullanıcı kimliği okuyamaz. (Bu davranış Kubernetes'in `fsGroup` işleyişinden beklenir ve kaynak kodla uyumludur; canlı kümede henüz görülmedi. Kendi ortamınızdaki gerçek izni `field-notes.md`'ye yazın.)

**Doğrulama:** Üç dosya `/etc/notes-db/` altında, grup okunur ve başkalarına kapalı izinle duruyor; `database-user` dosyası `notes` içeriyor.

### Adım 8 — Gösterim volume'lerini kaldırın

İki volume'ü yalnızca davranışı gözlemek için bağladınız. Sonraki lablarda Deployment'ın sade kalması için kaldırın:

```bash
oc set volume deployment/notes-api --remove --name=motd
oc set volume deployment/notes-api --remove --name=db-secret
oc rollout status deployment/notes-api --timeout=180s
oc set volume deployment/notes-api
```

**Açıklama:** `--remove --name=…` hem volume'ü hem container'daki bağlama noktasını kaldırır. Argümansız `oc set volume deployment/notes-api` Deployment'taki volume'leri listeler.

**Örnek çıktı (son komut):**

```text
Deployment notes-api
```

**Açıklama:** `oc set volume` her nesne için önce `Tür Ad` biçiminde bir başlık satırı, ardından volume'leri girintili olarak yazar. Kaynak koda göre tür alanı bazı durumlarda boş gelebilir (satır yalnızca ` notes-api` olur); gerçek biçim canlı kümede henüz görülmedi.

**Doğrulama:** Başlık satırının altında volume yok; ortam değişkenleri (`oc set env deployment/notes-api --list`) hâlâ `notes-api` ConfigMap'inden geliyor. `notes-api-files` ConfigMap'i ve `notes-db` Secret'ı projede duruyor.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| ConfigMap değeri uygulamada | `curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"` | `"env": "dev-2"` |
| Not uzunluğu sınırı | Adım 3'teki 250 karakterlik istek | `400` |
| Değişkenlerin kaynağı | `oc set env deployment/notes-api --list` | Üç satır, `from configmap notes-api` |
| Volume güncellemesi | Adım 5 döngüsü | "surum 2", Pod yeniden başlamadan |
| Secret | `oc describe secret notes-db` | Üç anahtar, değerler gizli |
| Secret dosya izni | Adım 7 `ls -lL` | `-r--r-----`, grup = `fsGroup` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `error: failed to create configmap: configmaps "notes-api" already exists` | Önceki denemeden kalmış | `oc delete configmap notes-api` veya `oc set data` ile güncelleyin |
| `/api/version` hâlâ `local` | `oc set env --from` çalıştırılmadı veya rollout bitmedi | `oc set env deployment/notes-api --list`; `oc rollout status` |
| `curl: (6) Could not resolve host` (ENV-01) | `CURL_OPTS` tanımlı değil | Adım 1'deki ENV-01 satırı |
| `curl: (60) SSL certificate problem` (ENV-01) | `-k` eksik | ENV-01 `CURL_OPTS`'u |
| 250 karakterlik not `201` ile kabul edildi | `MAX_NOTE_LENGTH` uygulanmadı (Pod eski) | Adım 3'ü kontrol edin; `oc rollout restart` |
| Dosya iki dakikada güncellenmedi | Kubelet eşitleme gecikmesi beklenenden uzun veya `oc apply` hata verdi | `oc get cm notes-api-files -o yaml` ile içeriği kontrol edin; birkaç dakika daha bekleyin |
| `openssl: command not found` | Windows PowerShell | Git Bash veya ENV-01 VM'i; ya da güçlü bir parolayı `read -rs` ile değişkene alıp `--from-literal=database-password="$DB_PASS"` |
| `error: --default-mode is only available for secrets and configmaps` | `--type` yazılmamış veya yanlış | `--type=secret --secret-name=notes-db` |
| `oc exec … cat /etc/notes-db/...`: `Permission denied` | İzin beklenenden farklı | `ls -lL` ve `id` çıktısını `field-notes.md`'ye yazın; `--default-mode=0440` ile deneyin |

## Temizlik

> **LAB-08-02'ye devam edecekseniz** bu bölümü atlayın: `notes-api` ConfigMap'i ve `notes-db` Secret'ı bir sonraki labda kullanılır. Yalnızca Adım 8'in yapıldığından emin olun.

**Challenge yaptıysanız (her durumda):** Challenge 3'ün ConfigMap'ini silin ve Challenge 1'de eklediğiniz `envFrom`'u kaldırıp lab sonundaki üç `valueFrom` girdisine geri dönün. Böylece sonraki labların beklediği başlangıç durumu korunur:

```bash
oc delete configmap notes-api-static --ignore-not-found
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].envFrom}{"\n"}'
```

**Açıklama:** `--ignore-not-found` nesne yoksa hata vermez. İkinci komut boş satır yazıyorsa `envFrom` yoktur ve başka bir şey yapmanız gerekmez. `[{"configMapRef":{"name":"notes-api"}}]` gibi bir değer yazıyorsa şu iki komutu çalıştırın:

```bash
oc patch deployment/notes-api --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/envFrom"}]'
oc set env deployment/notes-api --from=configmap/notes-api
oc set env deployment/notes-api CORS_ALLOW_ORIGIN-
```

**Açıklama:** `oc patch --type=json` ile `remove` işlemi `envFrom` alanını siler. `oc set env --from` üç `valueFrom` girdisini yeniden ekler; ConfigMap'te Challenge 1'den kalan `CORS_ALLOW_ORIGIN` anahtarı da eklendiği için son komut o değişkeni Deployment'tan kaldırır (isterseniz anahtarı ConfigMap'ten de `oc set data configmap/notes-api CORS_ALLOW_ORIGIN-` ile silin). Her değişiklik bir rollout başlatır; `oc rollout status deployment/notes-api` ile bitmesini bekleyin.

Modülü burada bırakıyorsanız:

```bash
oc project -q
oc delete configmap notes-api notes-api-files
oc delete secret notes-db
oc set env deployment/notes-api APP_ENV- LOG_LEVEL- MAX_NOTE_LENGTH-
rm -f ~/m08/motd.txt
```

**Açıklama:** ConfigMap ve Secret'ı siler; Deployment'tan bu kaynaklara başvuran değişkenleri kaldırır (aksi halde yeni Pod'lar `CreateContainerConfigError` verir). `notes-api`'nin kendisini silmek için README bölüm 3.3'teki M07 durumuna dönmek yeterlidir; tamamen silmek isterseniz `oc delete deployment,service,buildconfig,imagestream -l app=notes-api` ve `oc delete route notes-api`. ENV-01'de projeyi bütünüyle bırakacaksanız `oc delete project lab08-notes`.

**Temizliği doğrulama:** `oc get configmap,secret` çıktısında `notes-api`, `notes-api-files` ve `notes-db` yok; `oc set env deployment/notes-api --list` yalnızca başlık satırını yazıyor.

## Challenge

1. **`envFrom` ile karşılaştırma:** `oc set env --from` yerine `envFrom` kullanan bir Deployment'ta ConfigMap'e yeni bir anahtar eklemek neyi değiştirir? `oc patch` ile `notes-api` Deployment'ındaki üç `valueFrom` girdisini kaldırıp yerine `envFrom.configMapRef` koyun, ConfigMap'e `CORS_ALLOW_ORIGIN` anahtarını ekleyin ve rollout sonrası değişkenin geldiğini `oc exec … env` ile gösterin.
2. **`subPath` tuzağı:** `motd.txt`'yi `--sub-path=motd.txt --mount-path=/etc/notes-api/motd.txt` ile tek dosya olarak bağlayın, ConfigMap'i güncelleyin ve iki dakika bekleyin. Dosya güncellendi mi? Neden?
3. **Değişmez ConfigMap:** `immutable: true` taşıyan `notes-api-static` adlı bir ConfigMap oluşturun ve `oc set data` ile değiştirmeyi deneyin. Hata mesajı ne diyor? Değiştirmeniz gerekseydi ne yapardınız?

**İpucu 1:** `oc set env deployment/notes-api APP_ENV- LOG_LEVEL- MAX_NOTE_LENGTH-` değişkenleri kaldırır; `envFrom` için `oc patch deployment/notes-api --type=json -p '[{"op":"add","path":"/spec/template/spec/containers/0/envFrom","value":[{"configMapRef":{"name":"notes-api"}}]}]'`. **İpucu 2:** Ders notu 5.1.3. **İpucu 3:** `oc create configmap … --dry-run=client -o yaml` çıktısına `immutable: true` satırını ekleyip `oc apply -f -`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Başlangıç durumu 5 dk (M07 kalıntısı olan Sandbox öğrencilerinde uzayabilir), Adım 1–3 10 dk, Adım 4 4 dk, Adım 5 7 dk (2 dk bekleme dahil), Adım 6–7 7 dk, Adım 8 2 dk.
- **En çok takılınan yer:** ConfigMap'i değiştirip uygulamanın kendiliğinden güncellenmesini beklemek (Adım 4). Adım 4'ün ilk `curl`'ünden önce sınıfa sorun: "Sizce şimdi ne yazacak?" Cevapları tahtaya yazın, sonra çalıştırın.
- **Vurgulanacak noktalar:** (1) `oc set env --from` bir `envFrom` değildir; değerleri kopyalamaz, ConfigMap'in **o anki anahtar listesi** için tek tek `configMapKeyRef` başvurusu yazar (sabitlenen şey anahtar listesidir; değerler her container başlangıcında ConfigMap'ten okunur). (2) Ortam değişkeni çalışan süreçte değişmez (container yeniden başlarsa yeni değer gelir), volume değişir; ikisinde de uygulama yeniden okumuyorsa restart gerekir. (3) Base64 ≠ şifreleme; parola ekrana basılmaz. (4) `fsGroup` sayesinde rastgele UID'li süreç `0400` istenen dosyayı okuyabilir.
- **Bekleme süresi:** Adım 5'teki iki dakikalık döngü sırasında ders notu 5.1.3 tablosunu ve `subPath` istisnasını anlatın.
- **Sınıfa soru:** "Parolayı ConfigMap'e koysak ne olurdu?" (Herkes okur, Console'da açık görünür, `view` rolü bile görür, Git'e girer.)
- **Sandbox:** M07'den kalan kanarya nesneleri öğrenciden öğrenciye farklıdır; en hızlısı silip hızlı kurulumu yapmaktır (build ~3 dk). Bunu bir önceki dersin sonunda ödev olarak verin.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `v1` `ConfigMap`, `Secret`; `apps/v1` `Deployment`; `oc` 4.22 |
| Kanıt | — (`evidence/LAB-08-01/` henüz yok) |
| Statik kontrol | `oc set env` (`--from`, `--list`, anahtardan değişken adı üretimi), `oc set volume` (`--add`, `--remove`, `--type`, `--configmap-name`, `--secret-name`, `--default-mode` biçimi ve `644` varsayılanı), `oc set data`, `oc extract --keys --to=-` `openshift/oc` `release-4.22` kaynağından; volume güncelleme gecikmesi ve ortam değişkenlerinin güncellenmemesi Kubernetes ConfigMap belgesinden doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. `oc set env --list` biçimi (`envFrom`'u göstermemesi dahil) kaynaktan, Sandbox ConfigMap/Secret kotası (100/100) Sandbox şablonundan doğrulandı. Canlıda doğrulanmalı: volume güncellemesinin gerçek gecikmesi; `--default-mode=0400` ile `fsGroup` altında görülen gerçek izin (`0440` bekleniyor); `oc apply` uyarı metni; `oc set volume` liste başlığının gerçek biçimi |

## Kaynaklar

- ConfigMap oluşturma ve kullanma: `openshift/openshift-docs`, `enterprise-4.22`, `nodes/pods/nodes-pods-configmaps.adoc` — 2026-12-08
- Secret'lar: `nodes/pods/nodes-pods-secrets.adoc` — 2026-12-08
- `oc set env`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/env.go> — 2026-12-08
- `oc set volume`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/volume.go> — 2026-12-08
- `oc set data`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/data.go> — 2026-12-08
- ConfigMap güncelleme davranışı: <https://kubernetes.io/docs/concepts/configuration/configmap/> — 2026-12-08
- `notes-app` ortam değişkenleri: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 4
