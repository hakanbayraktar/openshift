# I09 — Uygulamayı Container'a Çevirme ve Dağıtma

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `podman` (3. ve 8. adım), `curl`; `applications/notes-app/api` (Python, gunicorn) | 443 (Route, edge TLS), 18080 (yerel test) |

## Amaç

- Hazır bir Python uygulaması için Containerfile yazmak.
- Image'ı önce kendi makinenizde podman ile build edip denemek.
- Aynı Containerfile'ı OpenShift'te binary Docker build ile build etmek.
- Image'ı dağıtmak, kodu değiştirip yeni sürümü yayınlamak.
- Yerelde build ettiğiniz image'ı OpenShift'in iç registry'sine gönderip (push) yayınlamak.

## Ön Koşullar

- B08 ve B13 tamamlanmış olmalı (S2I build, ImageStream, image tetikleyicisi).
- 3. ve 8. adım için `podman`. Yoksa bu iki adımı atlayın; geri kalanı yalnız `oc` ile çalışır.

## Mimari ve Çalışma Modeli

S2I'da (B08) Containerfile'ı OpenShift yazar. Burada siz yazarsınız: taban image, bağımlılıklar, kod, kullanıcı ve başlatma komutu sizin kararınızdır. Aynı dosya iki yerde build edilebilir: kendi makinenizde podman ile ya da cluster içinde bir build Pod'unda.

```mermaid
flowchart LR
    C["Kod + Containerfile<br/>~/i09-notes-api"] -->|podman build| L["localhost/notes-api"]
    C -->|oc start-build --from-dir| B["BuildConfig notes-api<br/>Docker strategy"]
    B --> IS["ImageStream<br/>notes-api:latest"]
    L -->|podman push| IS2["notes-api:v3"]
    IS2 -->|oc tag| IS
    IS -->|tetikleyici| D["Deployment notes-api"] --> R["Route"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Kod

```bash
oc new-project i09-containerize
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cp -r ~/openshift/applications/notes-app/api ~/i09-notes-api
```

```bash
cd ~/i09-notes-api
```

```bash
rm -rf Containerfile tests
```

Depodaki hazır Containerfile'ı ve testleri siliyorsunuz; Containerfile'ı kendiniz yazacaksınız.

```bash
ls
```

Beklenen:

```text
gunicorn.conf.py
notes_api
requirements.txt
wsgi.py
```

- `requirements.txt`: Python bağımlılıkları (`gunicorn`, `psycopg`).
- `notes_api/`: Uygulama kodu.
- `wsgi.py`: gunicorn'un yüklediği giriş noktası.
- `gunicorn.conf.py`: Port (8080), işçi sayısı, loglar.

### 2. Containerfile

```bash
cat > Containerfile <<'EOF'
FROM registry.access.redhat.com/ubi9/python-312:9.9

WORKDIR /opt/app-root/src

# Dependencies first: this layer is reused when only the code changes.
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# OpenShift runs the container with a random UID in group 0.
# Give group 0 the same rights as the owner.
USER 0
COPY gunicorn.conf.py wsgi.py ./
COPY notes_api/ ./notes_api/
RUN chgrp -R 0 /opt/app-root/src && chmod -R g=u /opt/app-root/src
USER 1001

ENV PORT=8080
EXPOSE 8080
CMD ["gunicorn", "--config", "gunicorn.conf.py"]
EOF
```

- `FROM`: Red Hat'in Python 3.12 image'ı; S2I'ın kullandığı taban ile aynı.
- Önce `requirements.txt` kopyalanıp bağımlılıklar kurulur, kod sonra gelir. Yalnız kod değişirse `pip install` katmanı yeniden kullanılır.
- `chgrp -R 0` ve `chmod -R g=u`: OpenShift container'ı 1001 ile değil, projeye özel rastgele bir UID ile çalıştırır; bu UID'nin grubu her zaman `0`'dır. Grup 0'a sahibin haklarını vermek, uygulamanın kendi klasörüne yazabilmesini sağlar.
- `USER 1001`: Image root olmadan çalışır.
- `EXPOSE 8080`: 1024'ün altındaki portlar root ister; OpenShift'te uygulamalar 8080 gibi yüksek port kullanır.

### 3. Yerelde Build ve Deneme (podman)

```bash
podman build -t localhost/notes-api:v1 .
```

Beklenen (son satırlar):

```text
COMMIT localhost/notes-api:v1
--> 09c6a8201f03
Successfully tagged localhost/notes-api:v1
```

```bash
podman run -d --name notes-api -p 18080:8080 localhost/notes-api:v1
```

```bash
curl -s --retry 10 --retry-connrefused --retry-delay 1 http://127.0.0.1:18080/api/version
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "fcd45dcf1136", "store": "memory"}
```

`localhost` yerine `127.0.0.1` yazın: `localhost` önce IPv6 adresine (`::1`) gider ve rootless podman'ın port yönlendirmesi bunu `Connection reset by peer` ile keser.

```bash
podman rm -f notes-api
```

### 4. OpenShift'te Build

```bash
oc new-build --name=notes-api --binary --strategy=docker
```

- `--binary`: Kaynak Git'ten değil, sizin göndereceğiniz klasörden gelir.
- `--strategy=docker`: Build, klasördeki Containerfile'a göre yapılır.

Beklenen (son satırlar):

```text
--> Creating resources with label build=notes-api ...
    imagestream.image.openshift.io "notes-api" created
    buildconfig.build.openshift.io "notes-api" created
--> Success
```

```bash
oc start-build notes-api --from-dir=. --follow
```

`--from-dir=.`: Bu klasörü arşivleyip build Pod'una yükler.

Beklenen:

```text
Uploading directory "." as binary input for the build ...
Uploading finished
```

Build hemen biter. Durumuna bakın:

```bash
oc get build
```

Beklenen:

```text
NAME          TYPE     FROM     STATUS                            STARTED         DURATION
notes-api-1   Docker   Binary   Failed (ManageDockerfileFailed)   4 seconds ago   1s
```

```bash
oc logs build/notes-api-1
```

Beklenen (son satır):

```text
error: open /tmp/build/inputs/Dockerfile: no such file or directory
```

Docker stratejisi varsayılan olarak `Dockerfile` adlı dosyayı arar. Dosyanın adını BuildConfig'e söyleyin:

```bash
oc patch bc/notes-api -p '{"spec":{"strategy":{"dockerStrategy":{"dockerfilePath":"Containerfile"}}}}'
```

```bash
oc start-build notes-api --from-dir=. --follow
```

Beklenen (seçilmiş satırlar):

```text
STEP 1/14: FROM registry.access.redhat.com/ubi9/python-312:9.9
STEP 4/14: RUN pip install --no-cache-dir -r requirements.txt
STEP 8/14: RUN chgrp -R 0 /opt/app-root/src && chmod -R g=u /opt/app-root/src
STEP 13/14: ENV "OPENSHIFT_BUILD_NAME"="notes-api-2" "OPENSHIFT_BUILD_NAMESPACE"="i09-containerize"
STEP 14/14: LABEL "io.openshift.build.name"="notes-api-2" "io.openshift.build.namespace"="i09-containerize"
Push successful
```

Sizin 12 satırınıza OpenShift iki satır ekledi (13 ve 14): image'ın hangi build'den geldiği.

```bash
oc get istag
```

Beklenen:

```text
NAME               IMAGE REFERENCE                                                                                                                                       UPDATED
notes-api:latest   image-registry.openshift-image-registry.svc:5000/i09-containerize/notes-api@sha256:66b321cb43b30cce923de85ada2e6f6a30fc2dbef8d37237505b1f074b5ffb73   1 second ago
```

Image cluster'ın iç registry'sinde.

### 5. Dağıtım

```bash
oc new-app notes-api:latest --name=notes-api
```

ImageStream etiketinden Deployment ve Service oluşturur; Deployment'a image tetikleyicisi koyar (B13).

```bash
oc rollout status deployment/notes-api --timeout=180s
```

```bash
oc create route edge notes-api --service=notes-api
```

```bash
HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
```

```bash
curl -sk --retry 10 --retry-delay 2 --retry-all-errors -f https://$HOST/api/version
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-597d68f674-x4kbb", "store": "memory"}
```

```bash
oc exec deploy/notes-api -- id
```

Beklenen:

```text
uid=1000780000(1000780000) gid=0(root) groups=0(root),1000780000
```

Containerfile'da `USER 1001` yazdınız, ama OpenShift Pod'u projeye ayrılmış aralıktan bir UID ile açtı. Grup `0`: 2. adımdaki `chgrp 0` bu yüzden gerekli.

### 6. Kodu Değiştirip Yeniden Yayınlama

```bash
sed -i 's/DEFAULT_APP_VERSION = "v1"/DEFAULT_APP_VERSION = "v2"/' notes_api/__init__.py
```

macOS'ta `sed -i ''` yazın.

```bash
grep DEFAULT_APP_VERSION notes_api/__init__.py
```

Beklenen:

```text
DEFAULT_APP_VERSION = "v2"
```

```bash
oc start-build notes-api --from-dir=. --follow
```

Build yaklaşık 1 dakika sürer: cluster içindeki build her seferinde boş başlar, `pip install` dahil bütün adımları yeniden çalıştırır.

```bash
oc rollout status deployment/notes-api --timeout=180s
```

Deployment'a dokunmadınız: build `notes-api:latest`'i güncelledi, tetikleyici rollout başlattı.

```bash
curl -sk --retry 10 --retry-delay 2 --retry-all-errors -f https://$HOST/api/version
```

Beklenen:

```text
{"app": "notes-api", "version": "v2", "env": "local", "hostname": "notes-api-74658f55db-hv2bc", "store": "memory"}
```

```bash
oc get build
```

Beklenen:

```text
NAME          TYPE     FROM     STATUS                            STARTED              DURATION
notes-api-1   Docker   Binary   Failed (ManageDockerfileFailed)   3 minutes ago        1s
notes-api-2   Docker   Binary   Complete                          3 minutes ago        1m1s
notes-api-3   Docker   Binary   Complete                          About a minute ago   1m1s
```

### 7. Aynısı Web Console'da

Console'da sol menüden **Builds → BuildConfigs**'i açın, üstten **Project: i09-containerize**'ı seçin. `notes-api`'ye tıklayıp **Builds** sekmesine geçin:

![notes-api build'leri](images/01-console-builds.png)

1. `notes-api-1`: `Containerfile` adı verilmeden başlatılan, başarısız build.
2. `notes-api-2` (v1) ve `notes-api-3` (v2): `oc start-build` ile başlatılan, tamamlanan build'ler.

`notes-api-1`'e tıklayın ve **Logs** sekmesini açın:

![Başarısız build'in günlüğü](images/02-console-build-log.png)

1. **Logs** sekmesi: `oc logs build/notes-api-1` karşılığı.
2. 4. adımda komut satırında gördüğünüz hata: build `Dockerfile` adlı dosyayı aradı.

Sol menüden **Builds → ImageStreams → notes-api**'yi açın ve sayfayı aşağı kaydırın:

![notes-api ImageStream'i](images/03-console-imagestream.png)

1. **Image repository**: Cluster içindeki registry adresi. Pod'lar image'ı buradan çeker.
2. **Public image repository**: Aynı registry'nin dışarıya açık Route'u. 8. adımda podman bu adrese push edecek.
3. `notes-api:latest` etiketi ve gösterdiği image'ın özeti (digest). Her başarılı build bu özeti değiştirir; değişiklik Deployment'taki tetikleyiciyi çalıştırır.

### 8. Yerel Image'ı İç Registry'ye Gönderme (podman)

Developer Sandbox'ta bu adımı atlayın.

```bash
REG=$(oc registry info --public)
```

```bash
echo $REG
```

Beklenen:

```text
default-route-openshift-image-registry.apps-crc.testing
```

İç registry'nin cluster dışından erişilen adresi. `info is deprecated` uyarısı görebilirsiniz; komut çalışır.

```bash
sed -i 's/DEFAULT_APP_VERSION = "v2"/DEFAULT_APP_VERSION = "v3"/' notes_api/__init__.py
```

```bash
podman build -t localhost/notes-api:v3 .
```

Beklenen (seçilmiş satırlar):

```text
STEP 4/12: RUN pip install --no-cache-dir -r requirements.txt
--> Using cache 1d529863546becf8095b96e3d61498f3d5d5c19d31f6b7f966dbfeebcc31137a
Successfully tagged localhost/notes-api:v3
```

Yerelde `pip install` katmanı önbellekten geldi; yalnız kod katmanları yeniden build edildi.

```bash
oc whoami -t | podman login -u $(oc whoami) --password-stdin --tls-verify=false $REG
```

- `oc whoami -t`: Oturumunuzun token'ı; registry'ye parola yerine bu verilir. Ekrana basılmaz, doğrudan podman'a gider.
- `--tls-verify=false`: OpenShift Local'ın registry sertifikası kendi imzalıdır. Gerçek kümelerde bunun yerine kümenin CA sertifikasına güvenilir.

Beklenen:

```text
Login Succeeded!
```

```bash
podman push --tls-verify=false localhost/notes-api:v3 $REG/i09-containerize/notes-api:v3
```

Hedef adres: `<registry>/<proje>/<ImageStream>:<etiket>`.

```bash
oc get istag
```

Beklenen:

```text
NAME               IMAGE REFERENCE                                                                                                                                       UPDATED
notes-api:latest   image-registry.openshift-image-registry.svc:5000/i09-containerize/notes-api@sha256:2e36553be5adff2c5daa390f595d77081d10c39a1e35ea2dab3217d44e7c6ee2   40 seconds ago
notes-api:v3       image-registry.openshift-image-registry.svc:5000/i09-containerize/notes-api@sha256:e931d5333a99f88c1a601cbab17f917dc16f96ff368131f40c8828164b81076e   Less than a second ago
```

Push edilen image `notes-api:v3` etiketi oldu. Yayına almak için `latest`'i ona taşıyın:

```bash
oc tag notes-api:v3 notes-api:latest
```

```bash
oc rollout status deployment/notes-api --timeout=180s
```

```bash
curl -sk --retry 10 --retry-delay 2 --retry-all-errors -f https://$HOST/api/version
```

Beklenen:

```text
{"app": "notes-api", "version": "v3", "env": "local", "hostname": "notes-api-84ffdc5df8-pz592", "store": "memory"}
```

```bash
podman logout $REG
```

### 9. Kendiniz Deneyin

1. Yayındaki `v3`'ten `v2`'ye geri dönün: Deployment'ı düzenlemeden, yalnız ImageStream etiketini taşıyarak. `v2`'nin özetini `oc describe is notes-api` çıktısındaki geçmişte bulun (`oc tag notes-api@sha256:...`). `curl` ile doğrulayın.
2. `oc set env` ile `notes-api`'ye `PORT=9090` verin. Pod `1/1 Running` görünürken `curl` neden hata alıyor? Nedeni `oc logs` ve Service'in `targetPort`'u ile gösterin. Deployment'ta bir hazırlık kontrolü (readiness probe) olsaydı ne değişirdi? Bitince değişkeni kaldırın (`PORT-`).
3. `requirements.txt`'te `gunicorn` sürümünü var olmayan bir sürüme çevirin (`gunicorn==0.0.0`) ve `oc start-build` çalıştırın. Build hangi adımda düşüyor? Çalışan uygulamanın sürümü değişti mi, neden? Bitince `requirements.txt`'i eski hâline getirin.

## Temizlik

```bash
oc delete project i09-containerize
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route/notes-api service/notes-api deployment/notes-api bc/notes-api is/notes-api --ignore-not-found
```

```bash
podman rmi localhost/notes-api:v1 localhost/notes-api:v3
```

```bash
cd ~ && rm -rf ~/i09-notes-api
```
