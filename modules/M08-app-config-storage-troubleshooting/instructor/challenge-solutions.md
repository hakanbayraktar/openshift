# M08 — Challenge Çözümleri ve Model Yanıtlar

Bu dosya M08 lablarının "Challenge" bölümlerinin çözümlerini, `LAB-08-06` iş yüklerinin ve `LAB-08-07` arıza senaryolarının tanımlarını ve model çözümlerini içerir. Öğrencilere dağıtılmaz; lab dosyalarında yalnızca ipuçları vardır.

> **Not — Doğrulama:** Komutlar `openshift/oc` `release-4.22`, `kubectl` 1.35 kaynağı ve `openshift-docs` `enterprise-4.22` ile doğrulandı; hiçbiri gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**. "Doğrulanmalı" işaretli yanıtlar ilk canlı provada kontrol edilip `field-notes.md`'ye yazılmalıdır.

> **Not — Altyapı için:** Bölüm "LAB-08-06 iş yüklerinin tanımı" ve "LAB-08-07 senaryo tanımları", `labs/files/lab-08-06/` manifest'lerinin ve `scripts/m08/break-and-fix.sh` betiğinin **şartnamesidir**. Betik ve manifest'ler bu tanımlarla birebir uyuşmalıdır; değişirse bu dosya da güncellenir.

## İçindekiler

- [LAB-08-01 — Uygulamada ConfigMap ve Secret](#lab-08-01--uygulamada-configmap-ve-secret)
- [LAB-08-02 — PVC ile Kalıcı Veri](#lab-08-02--pvc-ile-kalıcı-veri)
- [LAB-08-03 — Probe'lar, İstekler ve Limitler](#lab-08-03--probelar-istekler-ve-limitler)
- [LAB-08-04 — Elle Ölçekleme ve HPA'ya Giriş](#lab-08-04--elle-ölçekleme-ve-hpaya-giriş)
- [LAB-08-05 — Helm ve Kustomize'a Giriş](#lab-08-05--helm-ve-kustomizea-giriş)
- [LAB-08-06 — İlk Teşhis](#lab-08-06--ilk-teşhis)
- [LAB-08-07 — Challenge: model çözüm ve senaryo tanımları](#lab-08-07--challenge-model-çözüm-ve-senaryo-tanımları)

---

## LAB-08-01 — Uygulamada ConfigMap ve Secret

### Challenge 1 — `envFrom` ile karşılaştırma

```bash
oc set env deployment/notes-api APP_ENV- LOG_LEVEL- MAX_NOTE_LENGTH-
oc patch deployment/notes-api --type=json -p '[{"op":"add","path":"/spec/template/spec/containers/0/envFrom","value":[{"configMapRef":{"name":"notes-api"}}]}]'
oc rollout status deployment/notes-api --timeout=180s
oc set data configmap/notes-api CORS_ALLOW_ORIGIN=https://example.com
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc exec deployment/notes-api -- env | grep -E 'APP_ENV|LOG_LEVEL|MAX_NOTE_LENGTH|CORS_ALLOW_ORIGIN'
oc set env deployment/notes-api --list
```

**Beklenen:** Dört değişken de ortamda. `--list` çıktısında artık bu değişkenler **görünmez**: `oc set env --list` yalnızca `env` listesini yazar, `envFrom`'u göstermez (`openshift/oc` `release-4.22`, `pkg/cli/set/env.go`). Kaynağı görmek için `oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].envFrom}'` veya `oc describe pod` → `Environment Variables from:`.

**Model yanıt:** `oc set env --from` ConfigMap'in **o anki anahtar listesini** tek tek `valueFrom.configMapKeyRef` başvurularına çevirir (değerleri kopyalamaz; değerler her container başlangıcında ConfigMap'ten okunur); ConfigMap'e sonradan eklenen anahtar Deployment'a girmez, komutu yeniden çalıştırmak gerekir. `envFrom` ise ConfigMap'in bütün anahtarlarını Pod başlarken okur: yeni anahtar bir sonraki Pod'da kendiliğinden gelir (yine de restart gerekir). Bedeli: ConfigMap'teki her anahtar, geçersiz değişken adları dışında, ortama girer; hangi değişkenin nereden geldiği Deployment'a bakarak görülmez.

**Geri alma:** Lab sırasına dönmek için `oc patch deployment/notes-api --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/envFrom"}]'` ve `oc set env deployment/notes-api --from=configmap/notes-api`. `CORS_ALLOW_ORIGIN`'i ConfigMap'ten silin (`oc set data configmap/notes-api CORS_ALLOW_ORIGIN-`).

### Challenge 2 — `subPath` tuzağı

```bash
oc set volume deployment/notes-api --add --name=motd-file --type=configmap --configmap-name=notes-api-files --sub-path=motd.txt --mount-path=/etc/notes-api/motd.txt
oc rollout status deployment/notes-api --timeout=180s
oc set data configmap/notes-api-files --from-file=motd.txt=<(echo "subPath deneme")
sleep 120
oc exec deployment/notes-api -- cat /etc/notes-api/motd.txt
```

**Beklenen:** Dosya **güncellenmez**. (Not: Adım 5'teki `motd` volume'ü hâlâ `/etc/notes-api`'ye bağlıysa aynı yola iki bağlama çakışır; önce `oc set volume deployment/notes-api --remove --name=motd`.)

**Model yanıt:** `subPath` ile bağlanan dosya, kubelet'in ConfigMap volume'lerini güncellemek için kullandığı `..data` sembolik bağlantı düzeninin dışındadır. Kubelet, container başlarken `motd.txt` yolunu o anki gerçek dosyaya çözümler ve container'a **o dosyanın bind mount'unu** bağlar (dosya kopyalanmaz). Kubelet sonra yeni içeriği yeni bir zaman damgalı dizine yazıp `..data` bağlantısını oraya çevirir; bind mount ise eski dosyayı göstermeye devam eder. Güncel değeri görmek için Pod'u yeniden başlatmak gerekir (ders notu 5.1.3, Kubernetes ConfigMap belgesi).

**Temizlik:** `oc set volume deployment/notes-api --remove --name=motd-file`.

### Challenge 3 — Değişmez ConfigMap

```bash
oc create configmap notes-api-static --from-literal=FEATURE_FLAGS=none --dry-run=client -o yaml | sed '/^kind:/i immutable: true' | oc apply -f -
oc get configmap notes-api-static -o jsonpath='{.immutable}{"\n"}'
oc set data configmap/notes-api-static FEATURE_FLAGS=beta
```

**Açıklama:** `sed '/^kind:/i immutable: true'` YAML'da `kind:` satırının önüne `immutable: true` ekler (en üst düzey alan; GNU sed sözdizimi, macOS'te `sed` yerine dosyayı elle düzenleyin).

**Beklenen hata (örnek):**

```text
error: configmaps "notes-api-static" is invalid: data: Forbidden: field is immutable when `immutable` is set
```

**Model yanıt:** Değişmez bir ConfigMap'in verisi ve `immutable` alanı değiştirilemez; tek yol silip yeniden oluşturmak (veya yeni adla oluşturup Deployment'ı yeni ada yönlendirmek). Yararı: kubelet bu ConfigMap'i izlemez (API sunucusunda yük azalır) ve yanlışlıkla değiştirilmesi engellenir. Kustomize `configMapGenerator`'ın içerik özetli adlarıyla birlikte kullanılınca her değişiklik yeni bir ConfigMap ve rollout demektir.

**Temizlik:** `oc delete configmap notes-api-static`.

---

## LAB-08-02 — PVC ile Kalıcı Veri

### Challenge 1 — `oc set volume` ile PVC

```bash
oc create deployment notes-db-scratch --image=registry.access.redhat.com/ubi10/httpd-24:10.3
oc set volume deployment/notes-db-scratch --add --name=scratch --type=pvc --claim-size=100Mi --claim-mode=rwo --mount-path=/scratch
oc get pvc
oc get pvc -o custom-columns=NAME:.metadata.name,CLASS:.spec.storageClassName,MODES:.spec.accessModes,SIZE:.spec.resources.requests.storage
```

**Beklenen:** `pvc-` önekli, rastgele sonekli bir PVC; sınıf boş bırakıldığı için varsayılan sınıf (ENV-01'de `crc-csi-hostpath-provisioner`); erişim modu `ReadWriteOnce`; istek `100Mi`. `oc set volume` çıktısında `info: Generated volume name: …` satırı da görünebilir (volume adı verilmezse).

**Model yanıt:** `oc set volume --type=pvc --claim-size` hem PVC'yi oluşturur hem Deployment'a bağlar; `--claim-name` verilmezse adı üretir. Gerçek projelerde ad her zaman verilmelidir: temizlikte ve yedeklemede PVC'yi adından tanımak gerekir.

**Temizlik (yıkıcı):** `oc delete deployment notes-db-scratch` ve `oc delete pvc <üretilen-ad>`.

### Challenge 2 — RollingUpdate deneyi

**Model yanıt:** Çok node'lu bir cluster'da `oc rollout restart` yeni Pod'u (RollingUpdate gereği) eskisi kapanmadan oluşturur. Zamanlayıcı yeni Pod'u başka bir node'a yerleştirirse, RWO volume eski node'a bağlı olduğu için yeni Pod `ContainerCreating`'de kalır; event: `Multi-Attach error for volume "pvc-…" Volume is already used by pod(s) …`. Yeni Pod hazır olmadığı için eski Pod kapanmaz → rollout kilitlenir (`progress deadline exceeded`). Tek node'lu OpenShift Local'da iki Pod aynı node'da olduğu için RWO (node düzeyinde tek yazar) bağlanabilir; bu kez **iki PostgreSQL süreci aynı veri dizinini** açmaya çalışır. PostgreSQL'in kilit dosyası (`postmaster.pid`) ikincisini çoğu zaman durdurur, ama bu bir güvenlik ağıdır, tasarım değil; başka uygulamalarda veri bozulur. Doğru seçim `Recreate` (veya `ReadWriteOncePod` erişim modu ile bir StatefulSet / Operator).

### Challenge 3 — Parolayı değiştirmek

**Model yanıt:** `registry.redhat.io/rhel9/postgresql-16` image'ında veritabanı kullanıcısının parolası ortam değişkeniyle (`POSTGRESQL_PASSWORD`) yönetilir ve **her container başlangıcında** yeniden uygulanır: image'ın başlangıç kancası `set_passwords.sh` her açılışta `ALTER USER … PASSWORD` çalıştırır. Parolayı değiştirmenin desteklenen yolu değişkeni (burada Secret'ı) değiştirip container'ı yeniden başlatmaktır (sclorg `postgresql-container` README, "Changing passwords"; `src/root/usr/share/container-scripts/postgresql/start/set_passwords.sh`; kaynaktan doğrulandı, canlı provada görülmedi). Yani "yalnızca ilk açılışta mı?" sorusunun cevabı **hayır**dır; parola uyuşmazlığı yalnızca Secret değişip `notes-db` yeniden başlatılmadıysa olur. Bu yüzden:

```bash
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes" -o ~/m08/notes-backup.json
oc create secret generic notes-db --from-literal=database-user=notes --from-literal=database-password="$(openssl rand -base64 18)" --from-literal=database-name=notes --dry-run=client -o yaml | oc apply -f -
oc rollout restart deployment/notes-db
oc rollout status deployment/notes-db --timeout=180s
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
```

**Beklenen:** Notlar durur (veri PVC'de), API yeni parolayla bağlanır. Sıra önemlidir: API önce yeniden başlarsa veritabanı eski parolayı kullandığı sürece `/readyz` `503` döner (readiness sayesinde trafik eski Pod'da kalır), veritabanı yeniden başlayınca düzelir. Kullanıcı adını (`database-user`) değiştirmek ise yeni bir kullanıcı **oluşturmaz**; kullanıcı yalnızca boş veri dizininde (ilk kurulumda) oluşturulur. Dolu PVC ile açılışta aynı başlangıç kancası var olmayan rol için `ALTER USER` çalıştırır; betik `ON_ERROR_STOP=1` ve `set -e` altında çalıştığı için hata container'ı durdurur. Sonuç: **`notes-db` `CrashLoopBackOff`'a girer**; `oc logs deployment/notes-db --previous` içinde `role "<yeni-ad>" does not exist` görülür (tam log metni canlı provada `field-notes.md`'ye yazılmalı). API'nin `/readyz`'i de `503` döner. Geri almak için Secret'taki kullanıcı adını eski değerine döndürüp `oc rollout restart deployment/notes-db`. Bu, LAB-08-07 dışında sınıfta kullanılabilecek iyi bir teşhis örneğidir: belirti veritabanında, neden Secret'ta.

**Not:** `oc apply` ilk kez `oc create` ile oluşturulmuş bir Secret'a uygulanınca `last-applied-configuration` uyarısı verir; beklenen bir durumdur.

---

## LAB-08-03 — Probe'lar, İstekler ve Limitler

### Challenge 1 — Startup probe olmadan

```bash
oc set env deployment/notes-api STARTUP_DELAY_SECONDS=45
oc rollout status deployment/notes-api --timeout=180s
oc get pods -l deployment=notes-api -w
```

**Beklenen:** Yeni Pod ~45 sn `0/1 Running` kalır, sonra `1/1` olur; `RESTARTS` 0.

**Model yanıt:** `STARTUP_DELAY_SECONDS` yalnızca `/readyz`'i etkiler (uygulama koduna göre ısınma süresince `503` döndürür); `/healthz` baştan `200` döner. Bu yüzden bu uygulamada startup probe olmasa bile liveness (`/healthz`) yavaş açılışta başarısız olmaz; readiness Pod'u trafiğe almaz, eski Pod hizmete devam eder. Liveness `/readyz`'e bakıyor olsaydı ve startup probe olmasaydı: ilk `period × failureThreshold` (10 × 3 = 30 sn) içinde hazır olamayan Pod kubelet tarafından öldürülür, her açılışta yeniden 45 sn ısınma gerekir → sonsuz yeniden başlatma döngüsü (`CrashLoopBackOff`). Startup probe'un asıl işi, gerçekten süreç düzeyinde yavaş açılan (HTTP'ye geç yanıt veren) uygulamalarda liveness'ı açılış süresince devre dışı tutmaktır.

**Geri alma:** `oc set env deployment/notes-api STARTUP_DELAY_SECONDS-` (startup probe'u kaldırdıysanız LAB-08-03 Adım 3'teki komutla geri ekleyin).

### Challenge 2 — CPU kısılması

```bash
oc set resources deployment/notes-api --limits=cpu=20m --requests=cpu=20m
oc rollout status deployment/notes-api --timeout=180s
for i in $(seq 1 5); do curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{time_total}\n' "https://$API_HOST/api/notes"; done
```

**Beklenen:** `RESTARTS` artmaz; yanıt süreleri yük altında belirgin uzar (bir `curl` döngüsü veya LAB-08-04'teki yük Pod'uyla). Değerler ortama göre değişir.

**Model yanıt:** CPU **sıkıştırılabilir** bir kaynaktır: limitine ulaşan süreç öldürülmez, CFS kotasıyla kısılır (throttling) → yavaşlık. Bellek sıkıştırılamaz: limiti aşan süreç `OOMKilled` olur. Kısılma `oc adm top`'ta "limitte duran" kullanım olarak, izleme yığınında `container_cpu_cfs_throttled_periods_total` metriğiyle görülür (M24). Gecikmeye duyarlı uygulamalarda CPU limiti dikkatle verilir.

**Geri alma:** `oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi`.

### Challenge 3 — `/readyz`'i elle okuyun

```bash
oc scale deployment/notes-db --replicas=0
oc exec deployment/notes-api -- python3 -c "import urllib.request,urllib.error
try:
    print(urllib.request.urlopen('http://localhost:8080/readyz').read().decode())
except urllib.error.HTTPError as e:
    print(e.code, e.read().decode())"
oc scale deployment/notes-db --replicas=1
```

**Beklenen (örnek):** `503 {"status": "not ready", "store": "postgresql", "reason": "..."}`; `reason` alanında veritabanı bağlantı hatasının metni.

**Model yanıt:** Readiness'ın gövdesi **neden** hazır olmadığını söyler (ısınma, `FAULT_MODE`, veritabanı hatası). Kubelet yalnızca durum koduna bakar, ama teşhiste gövde ve uygulamanın `readiness check failed` log satırı doğrudan kök nedeni gösterir. (`curl` Python S2I image'ında varsa `oc exec deployment/notes-api -- curl -s localhost:8080/readyz` de olur; doğrulanmalı.) Not: `oc exec` hazır olmayan ama `Running` bir Pod'da çalışır.

**Prova (VM, OpenShift Local 5.0.0, 2026-12-10):** `notes-api` image'ında `curl` var (`/usr/bin/curl`); öğrenci labdaki kısa komutu doğrudan kullanabilir. Veritabanı kapalıyken gövde:

![LAB-08-03 Challenge 3: /readyz gövdesi](images/LAB-08-03-challenge-3.png)

`reason` alanı bağlantı hatasının kendisini söylüyor (`server closed the connection unexpectedly`); veritabanı Service'inin IP'si de görünüyor. `curl -s` durum kodunu yazmaz; kodu görmek için `-w '%{http_code}'` ekleyin.

---

## LAB-08-04 — Elle Ölçekleme ve HPA'ya Giriş

### Challenge 1 — Yükü ayarlayın

```bash
oc run m08-load-2 --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --restart=Never --labels=app=m08-load --command -- sh -c 'while true; do curl -s -o /dev/null http://notes-api:8080/api/notes; done'
oc get hpa notes-api -w
```

**Model yanıt:** Sonuç ortama bağlıdır (node CPU'su, gunicorn işçi sayısı, veritabanı gecikmesi); kayıtlı bir değer yoktur, öğrencinin ölçümü kabul edilir. Değerlendirmede aranan: HPA formülünü (`tavan(şimdiki × kullanım / hedef)`) kullanarak gözlemi açıklaması ve `maxReplicas`'a ulaşınca `ScalingLimited` koşulunu okuması. Temizlik: `oc delete pod -l app=m08-load`.

### Challenge 2 — Bildirimsel HPA

```bash
cat > ~/m08/notes-api-hpa.yaml <<'EOF'
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: notes-api
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: notes-api
  minReplicas: 1
  maxReplicas: 2
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 60
EOF
oc apply --dry-run=server -f ~/m08/notes-api-hpa.yaml
oc apply -f ~/m08/notes-api-hpa.yaml
oc describe hpa notes-api
```

**Model yanıt:** `--dry-run=server` nesneyi API sunucusunda doğrular (şema, kabul denetimleri) ama kaydetmez. Yük kesildikten sonra küçülme ~1 dakika sonra başlar (varsayılan 300 sn yerine 60 sn). Kısa pencere maliyeti düşürür ama yük dalgalıysa Pod'ların sık açılıp kapanmasına (flapping) yol açar. Temizlik: `oc delete -f ~/m08/notes-api-hpa.yaml` ve `oc scale deployment/notes-api --replicas=1`.

### Challenge 3 — Bellek hedefi

**Model yanıt:** Python (ve JVM gibi çalışma zamanları) yük bitince belleği işletim sistemine çoğu zaman geri vermez; bellek kullanımı yükle birlikte düşmez. Bellek hedefli HPA ölçek büyütür ama küçültmez (veya geç küçültür), kopyalar boşta kalır. Bellek hedefi, kullanımı yükle doğru orantılı olan ve belleği geri veren uygulamalarda anlamlıdır; çoğu web uygulamasında CPU veya istek sayısı (özel metrik, M32) daha iyi bir sinyaldir.

---

## LAB-08-05 — Helm ve Kustomize'a Giriş

### Challenge 1 — Kendi overlay'iniz ve `configMapGenerator`

```bash
mkdir -p ~/m08/kustomize/prod
cat > ~/m08/kustomize/prod/kustomization.yaml <<'EOF'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../../openshift/applications/notes-app/deploy/kustomize/base
replicas:
  - name: notes-api
    count: 2
  - name: notes-frontend
    count: 2
configMapGenerator:
  - name: notes-api
    behavior: merge
    literals:
      - APP_ENV=prod
      - LOG_LEVEL=WARNING
EOF
oc kustomize ~/m08/kustomize/prod | grep -n -A12 '^kind: ConfigMap' | grep -E 'name:|APP_ENV|LOG_LEVEL'
oc kustomize ~/m08/kustomize/prod | grep -n 'configMapRef' -A1
```

**Beklenen:** `notes-api` ConfigMap'inin adı içerik özetinden bir sonek alır (ör. `notes-api-5g8f9k2m7c`) ve `notes-api` Deployment'ındaki `envFrom.configMapRef.name` aynı sonekli adla güncellenir. Bir değeri (ör. `LOG_LEVEL=ERROR`) değiştirip `oc apply -k ~/m08/kustomize/prod` → ad değişir → Pod şablonu değişir → rollout kendiliğinden başlar; `oc rollout restart` gerekmez.

**Kaynaktan doğrulandı (Kustomize `api/v0.20.1`, `api/resmap/reswrangler.go` ve `api/resource/resource.go`):** `behavior: merge`, generator'ın "ada özet ekle" işaretini birleşen nesneye taşır; base'deki ConfigMap düz dosyayla tanımlanmış olsa bile birleşen ConfigMap sonek alır ve Deployment'taki başvuru güncellenir. Ayrı bir `notes-api-prod` generator'ı ve yönlendirme yaması **gerekmez**. Canlı çıktıdaki gerçek sonekli adı `field-notes.md`'ye yazın.

**Model yanıt (neden):** Kustomize, generator ile ürettiği ConfigMap'in adına içeriğin özetini ekler ve bu ada başvuran bütün alanları (`envFrom`, `volumes`) aynı geçişte günceller. Böylece "ConfigMap değişti ama Pod eski değerle çalışıyor" sorunu (5.1.3, LAB-08-05 Adım 11) ortadan kalkar. Eski ConfigMap'ler kümede kalır; `oc apply --prune` veya GitOps aracı temizler (M29).

> **Not:** Göreli yol `../../../openshift/…`, overlay'in `~/m08/kustomize/prod` içinde ve reponun `~/openshift`'te olduğunu varsayar. Kustomize, `resources` altındaki dizinlerin overlay kökünün dışında olmasına izin verir; generator ve yama **dosyaları** ise kök içinde olmalıdır.

### Challenge 2 — Values dosyası

> **Not:** Bölüm C'den (Kustomize) kalan nesneler projede duruyorsa `helm install`, `... exists and cannot be imported into the current release` hatasıyla durur. Önce notları dışa aktarın (Adım 2'deki gibi), sonra `oc delete -k ~/openshift/applications/notes-app/deploy/kustomize/overlays/test` (yıkıcı: PVC'yi de siler) çalıştırın ve `oc get deployment,service,route,configmap,pvc` ile projenin boşaldığını görün.

```bash
cat > ~/m08/values-dev.yaml <<'EOF'
appEnv: dev-helm
api:
  replicas: 2
  maxNoteLength: 300
EOF
helm install notes ~/openshift/applications/notes-app/deploy/helm/notes-app -f ~/m08/values-dev.yaml
helm get values notes
helm get manifest notes | grep -E '^kind:|replicas:|APP_ENV|MAX_NOTE_LENGTH'
helm upgrade notes ~/openshift/applications/notes-app/deploy/helm/notes-app --set appEnv=dev-helm-2
oc get deployment notes-api -o jsonpath='{.spec.replicas}{"\n"}'
helm upgrade notes ~/openshift/applications/notes-app/deploy/helm/notes-app -f ~/m08/values-dev.yaml
helm upgrade notes ~/openshift/applications/notes-app/deploy/helm/notes-app --reuse-values --set appEnv=dev-helm-3
oc get deployment notes-api -o jsonpath='{.spec.replicas}{"\n"}'
```

**Beklenen:** `--reuse-values` olmadan yapılan upgrade sonrası kopya sayısı `1` (chart varsayılanı); values dosyasıyla geri dönüp `--reuse-values` ile yapılan upgrade sonrası `2`.

**Model yanıt:** Helm her upgrade'de değerleri chart varsayılanları + o komutta verilen `-f`/`--set` olarak yeniden hesaplar. `--reuse-values` önceki release'in kullanıcı değerlerini temel alır. Ekip pratiği: değerleri Git'teki values dosyasında tutup her seferinde `-f` ile vermek; `--reuse-values` chart sürümü yükseltmelerinde yeni varsayılanları gizleyebilir.

**Temizlik:** `helm uninstall notes` ve (yıkıcı) `oc delete pvc notes-db`.

### Challenge 3 — Dökümü geri yükleyin

```bash
python3 - "$HOME/m08/notes-export.json" <<'EOF' > ~/m08/notes-texts.txt
import json, sys
for note in json.load(open(sys.argv[1])):
    print(json.dumps({"text": note["text"]}))
EOF
while IFS= read -r body; do
  curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' -d "$body" "https://$FRONT_HOST/api/notes"; echo
done < ~/m08/notes-texts.txt
```

**Açıklama:** Python betiği her notun yalnızca metnini, API'nin beklediği `{"text": "..."}` biçiminde bir satıra yazar; kabuk döngüsü her satırı bir POST isteği olarak gönderir. (`jq` kuruluysa `jq -c '.[] | {text}'` aynı işi yapar.)

**Model yanıt:** Kimlikler (`id`) veritabanının sırasından (`BIGSERIAL`) yeniden üretilir, `created_at` geri yükleme anının zamanıdır. Döküm yalnızca uygulamanın dışa verdiği alanları taşır; şemayı, sıra sayaçlarını, ilişkileri ve tutarlılığı taşımaz. Gerçek yedek veritabanı düzeyinde (`pg_dump`/`pg_restore`) veya depolama/proje düzeyinde (snapshot, OADP; M35) alınır ve geri yükleme **prova edilir**.

---

## LAB-08-06 — İlk Teşhis

### Challenge 1 — Yalnızca Console ile

**Model yanıt:** Topology → `m08-diag-api` → Pod → **Events** (`BackOff`) ve **Logs**. Logs sekmesinde container yeniden başladıysa önceki container'ın logunu gösteren bir seçenek beklenir (sürümde menü adı doğrulanmalı). Log: `FAULT_MODE=crash: exiting on purpose to simulate a broken release`. Değerlendirme: öğrencinin CLI ile Console arasında karşılaştırma yapması (Console: görsel durum ve event'ler hızlı; CLI: `--previous`, `oc debug`, metin olarak kopyalanabilir kanıt). Geri alma: `oc set env deployment/m08-diag-api FAULT_MODE-`.

### Challenge 2 — Yavaş açılış mı, arıza mı?

**Beklenen:** Pod ~90 sn `0/1 Running`; `RESTARTS` 0; event'lerde `Readiness probe failed: HTTP probe failed with statuscode: 503`; uygulama logunda açılış satırı ve hata yok.

**Model yanıt:** Arıza değildir: süreç çalışıyor, liveness (`/healthz`) başarılı, yalnızca readiness bekletiyor; ısınma süresi dolunca Pod hazır olur. Kanıt: `RESTARTS` 0, `/readyz` gövdesi `warming up, N s left`, açılış logu. `m08-diag-api`'nin probe'ları `notes-api` manifest'iyle aynıdır (startup `/healthz`, liveness `/healthz`, readiness `/readyz`; bkz. aşağıdaki iş yükü tanımı). Geri alma: `oc set env deployment/m08-diag-api STARTUP_DELAY_SECONDS-`.

### Challenge 3 — Hatayı canlı görmek

```bash
oc set data configmap/m08-diag-api LOG_LEVEL=TRACE
oc rollout restart deployment/m08-diag-api
oc debug deployment/m08-diag-api
```

Kabukta:

```bash
cd /opt/app-root/src
python3 -c 'import wsgi'
exit
```

**Beklenen:** Yığın izi ve son satır `notes_api.config.ConfigError: LOG_LEVEL must be one of DEBUG, INFO, WARNING, ERROR, got 'TRACE'`.

**Model yanıt:** `oc debug` kabuğu uygulamayla aynı ortamı (ConfigMap'ten gelen değişkenler dahil) taşır; uygulamanın açılış kodunu elle çalıştırmak hatayı etkileşimli olarak üretir. `--previous`'tan daha kullanışlı olduğu durumlar: log çok kısa veya kesik (süreç çıktıyı yazamadan ölüyor), container çok hızlı çöktüğü için log hiç toplanamıyor, ya da düzeltmeyi (ör. farklı bir değişken değeri: `LOG_LEVEL=INFO python3 -c 'import wsgi'`) değişiklik yapmadan önce denemek istiyorsunuz. Geri alma: `oc set data configmap/m08-diag-api LOG_LEVEL=INFO` ve `oc rollout restart deployment/m08-diag-api`.

**Prova (VM, OpenShift Local 5.0.0, 2026-12-10):** Etkileşimli kabuk yerine aynı şey tek komutla denendi:

```bash
oc debug deployment/m08-diag-api -- sh -c 'cd /opt/app-root/src && python3 -c "import wsgi"' 2>&1 | tail -n 8
```

![LAB-08-06 Challenge 3: oc debug ile ConfigError'ı canlı üretmek](images/LAB-08-06-challenge-3.png)

Son satır beklenen hatayı veriyor; `oc debug` komut sıfırdan farklı kodla bittiği için `error: non-zero exit code from debug container` da yazar. Bu, yöntemin çalıştığının kanıtıdır, ayrı bir hata değildir.

### LAB-08-06 iş yüklerinin tanımı (altyapı şartnamesi)

Dosyalar: `modules/M08-app-config-storage-troubleshooting/labs/files/lab-08-06/m08-diag-api.yaml` ve `m08-diag-worker.yaml`. Bütün nesneler `course-lab: lab-08-06` ve `app: <ad>` etiketlerini taşır. Service ve Route **yoktur**.

**`m08-diag-api.yaml`:**

| Nesne | Ayrıntı |
|---|---|
| `ConfigMap` `m08-diag-api` | `APP_ENV: diag`, `LOG_LEVEL: VERBOSE` (**arıza**), `MAX_NOTE_LENGTH: "200"` |
| `Deployment` `m08-diag-api` | 1 kopya; seçici `app: m08-diag-api`; annotation `image.openshift.io/triggers` → `ImageStreamTag` `notes-api:latest`, `fieldPath` `spec.template.spec.containers[?(@.name=="m08-diag-api")].image`; container adı `m08-diag-api`, `image: notes-api:latest` (tetikleyici doldurur); port 8080; `envFrom.configMapRef: m08-diag-api`; `enableServiceLinks: false`; probe'lar `notes-api` manifest'iyle aynı (startup `/healthz` 2 sn × 30, liveness `/healthz` 10 sn/2 sn/3, readiness `/readyz` 5 sn/5 sn/3); kaynaklar istek 50m/128Mi, limit 500m/256Mi |

**Beklenen arıza:** Gunicorn işçisi `ConfigError: LOG_LEVEL must be one of DEBUG, INFO, WARNING, ERROR, got 'VERBOSE'` ile başlatılamaz, ana süreç `Worker failed to boot` ile 3 koduyla çıkar → `CrashLoopBackOff`. **Çözüm:** `oc set data configmap/m08-diag-api LOG_LEVEL=INFO` + `oc rollout restart deployment/m08-diag-api`.

**`m08-diag-worker.yaml`:**

| Nesne | Ayrıntı |
|---|---|
| `ConfigMap` `m08-diag-worker-script` | Anahtar `worker.py`: 8080'de basit bir HTTP sunucusu açan (GET → `200 ok`), açılışta `m08-diag-worker started; listening on :8080`, sonra her 30 sn'de `m08-diag-worker heartbeat` yazan, standart kütüphaneden başka bağımlılığı olmayan Python betiği; çıktıyı tamponsuz yazmalı (`print(..., flush=True)`) |
| `Deployment` `m08-diag-worker` | 1 kopya; seçici `app: m08-diag-worker`; container adı `m08-diag-worker`; image `registry.access.redhat.com/ubi9/python-312:9.9`; `command: ["python3", "/opt/worker/worker.py"]`; volume `worker-script` (ConfigMap `m08-diag-worker-script`) **`/opt/app-scripts`'e** bağlı, `readOnly: true` (**arıza**); readiness `tcpSocket` 8080; liveness yok; kaynaklar istek 10m/32Mi, limit 200m/128Mi |

**Beklenen arıza:** `python3: can't open file '/opt/worker/worker.py': [Errno 2] No such file or directory`, çıkış kodu 2 → `CrashLoopBackOff`. **Çözüm:** `oc set volume deployment/m08-diag-worker --add --overwrite --name=worker-script --mount-path=/opt/worker` (veya komutu `/opt/app-scripts/worker.py` yapmak; ikisi de kabul).

---

## LAB-08-07 — Challenge: model çözüm ve senaryo tanımları

> **Uyarı:** Bu bölüm sınavın cevap anahtarıdır. Öğrencilerle paylaşmayın, ekranda açmayın.

### Ortak kurallar (altyapı şartnamesi)

- Betik: `scripts/m08/break-and-fix.sh`. Seçenekler: (seçeneksiz) ön izleme; `--apply`; `--status`; `--delete` (onay sorar, `--yes` ile sormaz); `--help`. Etkin projeye kurar; sistem projelerini (`default`, `openshift-*`, `kube-*`) ve `cluster-admin` oturumunu reddeder (`scripts/m06/seed-mini-project.sh` ile aynı korumalar).
- Bütün nesneler `course-lab: lab-08-07` ve `app: <ad>` etiketlerini taşır. Her senaryoda `Deployment` (1 kopya), `Service` (port 8080) ve edge TLS'li, `insecureEdgeTerminationPolicy: Redirect` bir `Route` vardır.
- Yalnızca herkese açık image'lar; Secret oluşturulmaz; gerçek kimlik bilgisi kullanılmaz.
- Kaynaklar küçük: httpd senaryolarında istek 10m/32Mi, limit 200m/128Mi; Python senaryosunda istek 10m/32Mi, limit 200m/128Mi. Beş senaryo Sandbox `compute-deploy` kotasına sığmalıdır.
- `--status` tablo yazar: `APP`, `READY` (hazır/istenen), `RESTARTS` (Pod'ların toplamı), `HTTP` (Route'a `curl` ile, `-k`; host `*.apps-crc.testing` ise `--resolve HOST:443:<IP>`, IP varsayılan `127.0.0.1`, `--resolve-ip IP` ile değişir). Neden yazmaz. Tablonun üstünde koruma denetimlerinin `PASS` satırları, altında `== Summary: N of 5 workloads READY with HTTP 200 ==` satırı vardır; beşi de sağlıklıysa çıkış kodu 0'dır.
- `--apply` hiçbir senaryonun nedenini ekrana yazmaz.

### Senaryo tablosu

| Ticket | Uygulama | Arıza (kurulan hali) | Belirti | Kanıt | Kök neden | Düzeltme |
|---|---|---|---|---|---|---|
| T1 | `m08-catalog` | Image `registry.access.redhat.com/ubi10/httpd-24:10.3.1` (var olmayan etiket); container `httpd`; ConfigMap `m08-catalog-site` (`index.html`) `/var/www/html`'e bağlı; readiness `GET /` 8080 | `ErrImagePull`/`ImagePullBackOff`, `RESTARTS` 0, Route `503` | `oc describe pod` → `Failed to pull image "…:10.3.1": … reading manifest 10.3.1 in registry.access.redhat.com/ubi10/httpd-24: manifest unknown` (ENV-01 provasında görüldü); `skopeo list-tags` (veya `podman search --list-tags --limit 1000`) → `10.3` var, `10.3.1` yok | Image etiketi yanlış: `10.3.1` registry'de yok | `oc set image deployment/m08-catalog httpd=registry.access.redhat.com/ubi10/httpd-24:10.3` |
| T2 | `m08-billing` | Image `quay.io/m08-course-example/billing@sha256:<sabit, rastgele 64 hex>` (var olmayan özel depo, digest ile sabitlenmiş); container `httpd`; ConfigMap `m08-billing-site`; readiness `GET /` 8080 | `ImagePullBackOff`, `RESTARTS` 0, Route `503` | Event'te `unauthorized` / `access to the requested resource is not authorized` (ENV-01 provasında event: `reading manifest sha256:… in quay.io/m08-course-example/billing: unauthorized: access to the requested resource is not authorized`, CRI-O'nun uzun `unable to pull image or OCI artifact: …` sarmalamasıyla) | Image özel bir depodan çekilmeye çalışılıyor ve projede bu registry için kimlik (pull secret) yok | Ticket'taki ekip kararı: `oc set image deployment/m08-billing httpd=registry.access.redhat.com/ubi10/httpd-24:10.3` |
| T3 | `m08-orders` | Image `registry.access.redhat.com/ubi9/python-312:9.9`; `command: ["python3", "/opt/orders/app.py"]`; ConfigMap `m08-orders-app` (`app.py`) `/opt/orders`'a bağlı; `envFrom` ConfigMap `m08-orders-config` = `ORDER_API_URL: http://inventory.example.invalid/api` (**anahtar adı eksik `S`**); readiness `GET /` 8080 | `CrashLoopBackOff` (arada kısa süre `Error`), `RESTARTS` artıyor, `Exit Code: 1` | `oc logs --previous` → `ERROR: ORDERS_API_URL is not set; refusing to start` (Pod `Error` durumundayken `--previous` hata verebilir; o an `oc logs` aynı satırı gösterir); `oc get cm m08-orders-config -o yaml` → `ORDER_API_URL` | Uygulama `ORDERS_API_URL` bekliyor; ConfigMap'teki anahtar `ORDER_API_URL` | `oc set data configmap/m08-orders-config ORDERS_API_URL=http://inventory.example.invalid/api ORDER_API_URL-` + `oc rollout restart deployment/m08-orders` |
| T4 | `m08-legacy` | Image `mirror.gcr.io/library/httpd:2.4` (root bekleyen resmî image; yedek `docker.io/library/httpd:2.4`); container `httpd`; container portu 80; Service `port: 8080`, `targetPort: 80`; ConfigMap `m08-legacy-site` (`index.html`) `/var/www/html`'e bağlı (resmî image bunu kullanmaz); readiness `tcpSocket` 8080 (düzeltilmiş image'ın portu; kırık halde zaten çalışmaz) | `CrashLoopBackOff`, `Exit Code: 1` | `oc logs --previous` → `(13)Permission denied: AH00072: make_sock: could not bind to address [::]:80` … `no listening sockets available, shutting down` | Image root olarak 80 portunu açmayı bekliyor; OpenShift rastgele, root olmayan UID ile çalıştırıyor | (1) `oc set image deployment/m08-legacy httpd=registry.access.redhat.com/ubi10/httpd-24:10.3`; (2) image 8080'i dinlediği için `oc patch service m08-legacy -p '{"spec":{"ports":[{"port":8080,"targetPort":8080}]}}'` |
| T5 | `m08-reports` | Image `registry.access.redhat.com/ubi10/httpd-24:10.3`; ConfigMap `m08-reports-site` (`index.html`, `health` = `ok`) `/var/www/html`'e bağlı; readiness `GET /` 8080; liveness `GET /healthz` 8080, `periodSeconds: 20`, `failureThreshold: 3` (**yanlış yol**) | İlk ~1 dk `1/1`, sonra yeniden başlatma (provada ilk öldürme ~1 dk'da, 2. dakikada `RESTARTS 2`, 3. dakikada `3`); her yeniden başlatmadan sonra kısa süre `0/1`; Route aralıklı `200`/`503` | Event'ler: `Liveness probe failed: HTTP probe failed with statuscode: 404`, `will be restarted`; logda hata yok; `oc rsh`/`oc debug` → `ls /var/www/html` → `health` | Liveness, var olmayan `/healthz`'e bakıyor; sağlık sayfası `/health` | `oc set probe deployment/m08-reports --liveness --get-url=http://:8080/health --period-seconds=20 --failure-threshold=3` |

**T3 `app.py` davranışı (altyapı):** Açılışta `ORDERS_API_URL` ortam değişkenini okur; yoksa standart hataya `ERROR: ORDERS_API_URL is not set; refusing to start` yazıp 1 ile çıkar. Varsa 8080'de bir HTTP sunucusu açar, `GET /` → `200` ve `{"service": "orders", "upstream": "<değer>"}`; başlangıçta `m08-orders started; upstream=<değer>` yazar. Upstream'e hiçbir istek göndermez (`.invalid` alan adı bilerek çözülemez).

**T2 digest notu (güvenlik):** Var olmayan bir quay.io deposu ileride biri tarafından oluşturulabilir. Image'ı **etiketle değil, sabit ve rastgele bir digest'le** vermek, o depo oluşturulsa bile bu digest'e sahip bir image yüklenemeyeceği için öğrenci kümelerine beklenmedik bir image çekilmesini engeller. Betik bu digest'i sabit olarak içermelidir.

**T4 notu:** Docker Hub anonim çekme hız sınırı nedeniyle `mirror.gcr.io` (Docker Hub resmî image'larının aynası) tercih edilmiştir; betik yorumuna göre 2026-12-08'de anonim çekilebilirliği HTTP düzeyinde denetlendi; 2026-12-10 ENV-01 provasında kümeden çekildi ve tablodaki log metni birebir görüldü (Sandbox'tan çekme denenmedi). Kurum ağı `mirror.gcr.io`'yu engelliyorsa betik `--legacy-image docker.io/library/httpd:2.4` seçeneğiyle Docker Hub'daki aynı image'ı kullanır (hız sınırına dikkat). Sınıfta "katmanlı arıza" örneğidir: image düzelince Route hâlâ `503` döner (Service `targetPort` 80); öğrenci EndpointSlice'a bakarak ikinci nedeni bulmalıdır.

### Prova (VM, OpenShift Local 5.0.0, 2026-12-10)

Betik `developer` kullanıcısıyla `lab08-notes` projesinde `--apply` ile kuruldu; iki dakika sonra teşhis komutları çalıştırıldı, ardından tablodaki düzeltmeler uygulandı. T3 ayrıca ikinci bir turda (betik yeniden kurulup) `--previous` davranışı için tekrarlandı. Bütün görüntüler gerçek çıktıdır; uzun CRI-O sarmalamaları ve digest'in ortası kısaltılmıştır.

**Düzeltmeden önce `--status` (yaklaşık 3. dakika):** catalog `0/1 0 503`, billing `0/1 0 503`, orders `0/1 5 503`, legacy `0/1 5 503`, reports `1/1 3 200` (`1 of 5`). İlk ölçümde (2. dakika) reports `0/1 2 503` idi: T5 iki ölçüm arasında `200`'e dönüp yine düşüyor.

![LAB-08-07 T1: manifest unknown ve gerçek etiket listesi](images/LAB-08-07-t1.png)

**Görüntüde neye bakmalısınız?**

1. `ErrImagePull`, `RESTARTS 0`: container hiç başlamadı.
2. Event: `reading manifest 10.3.1 in registry.access.redhat.com/ubi10/httpd-24: manifest unknown`. Registry'ye ulaşıldı, depo var, etiket yok.
3. VM'de `skopeo` kurulu değildi; etiketler `podman search --list-tags --limit 1000 … | grep` ile listelendi: `10.3` var, `10.3.1` yok. `--limit` verilmezse liste ilk etiketlerde kesilir ve `10.3` görünmez.
4. Container adı `httpd` (`oc set image` için gerekli).

![LAB-08-07 T2: unauthorized](images/LAB-08-07-t2.png)

**Görüntüde neye bakmalısınız?**

1. `ImagePullBackOff`, `RESTARTS 0`.
2. Event'te `unauthorized: access to the requested resource is not authorized`. `manifest unknown`'dan farkı budur: registry kimlik istiyor (ya da depo anonim kullanıcıya görünmüyor).

![LAB-08-07 T3: Error, --previous ve ConfigMap anahtarı](images/LAB-08-07-t3.png)

**Görüntüde neye bakmalısınız?**

1. İlk turda Pod `Error` durumunda (`CrashLoopBackOff` ile `Error` arasında gidip gelir).
2. `Exit Code: 1`: uygulama kendisi çıktı.
3. Bu anda `oc logs --previous` `unable to retrieve container logs for cri-o://…` hatası verdi. Öğrenci bunu "log yok" diye yorumlayabilir; `--previous`'suz `oc logs`'u veya birkaç saniye sonra tekrar denemesini önerin.
4. ConfigMap'teki anahtar `ORDER_API_URL` (`S` eksik).
5. İkinci turda Pod `CrashLoopBackOff` durumundayken
6. `oc logs` ve
7. `oc logs --previous` aynı satırı gösterdi: `ERROR: ORDERS_API_URL is not set; refusing to start`.

![LAB-08-07 T4: Permission denied ve restricted-v2](images/LAB-08-07-t4.png)

**Görüntüde neye bakmalısınız?**

1. `Exit Code: 1`.
2. `(13)Permission denied: AH00072: make_sock: could not bind to address [::]:80` ve `0.0.0.0:80`, ardından `no listening sockets available, shutting down`. Image `mirror.gcr.io/library/httpd:2.4` kümeden sorunsuz çekildi.
3. SCC `restricted-v2`: çözüm SCC değiştirmek değil, image değiştirmektir.

![LAB-08-07 T5: liveness 404, logda hata yok, health dosyası](images/LAB-08-07-t5.png)

**Görüntüde neye bakmalısınız?**

1. `Liveness probe failed: HTTP probe failed with statuscode: 404` ve `Container httpd failed liveness probe, will be restarted`. Pod yaşı 3 dk iken öldürme sayısı 3 (`x3 over 2m10s`).
2. Uygulama logu hatasız: `resuming normal operations`.
3. `oc debug` içinde `/var/www/html/` listesi: `health` ve `index.html` (ConfigMap'ten gelen bağlantılar).
4. Probe'un yolu `/healthz`.

Event listesindeki `Readiness probe failed: … connect: connection refused` satırı yeniden başlatmanın yan etkisidir (httpd daha açılmamıştır); kök neden değildir.

![LAB-08-07 T1-T3 düzeltmeleri](images/LAB-08-07-fix-1-3.png)

**Görüntüde neye bakmalısınız?**

1. – 3. Üç rollout da bitti.
4. `oc logs deployment/m08-orders` yeni Pod'dan `m08-orders started; upstream=…` yazdı. Rollout'tan hemen sonra `Found 2 pods, using pod/…` satırı çıkabilir: eski Pod henüz kapanmadıysa komut onu seçebilir.

![LAB-08-07 T4-T5 düzeltmeleri: katmanlı arıza](images/LAB-08-07-fix-4-5.png)

**Görüntüde neye bakmalısınız?**

1. Image düzeldikten sonra Route hâlâ `503`.
2. EndpointSlice portu `80`.
3. Service `targetPort: 80`.
4. `oc patch` sonrası EndpointSlice portu `8080`.
5. Route `200`.
6. T5 probe düzeltmesinin rollout'u bitti.

**Düzeltmeden sonra:** `--status` `5 of 5 workloads READY with HTTP 200`, çıkış kodu 0; 5 dakika sonra ikinci `--status` aynı ve `RESTARTS` hepsinde 0 (K3). K4: beş Pod da `restricted-v2`. K5: Deployment `AGE` 4m35s (betikten beri geçen süre). Öğrenci görüntüsü: `labs/images/LAB-08-07-dogrulama.png`.

**Temizlikte:** `--delete --yes` biter bitmez ve 11 saniye sonraki kontrolde düzeltilmiş `m08-orders` Pod'u hâlâ `Terminating` idi (betikteki `app.py` `SIGTERM` işleyicisi tanımlamıyor; container'da PID 1 olarak çalışan bir süreç işleyicisi olmayan `SIGTERM`'i yok sayar ve kubelet varsayılan 30 sn bekleme süresinin sonunda süreci öldürür; bu bir çıkarımdır, süre ölçülmedi). İkinci turda 10 saniye sonra `No resources found`.

### Model rapor (örnek)

| Ticket | Belirti | Kanıt | Kök neden | Düzeltme | Doğrulama |
|---|---|---|---|---|---|
| T1 | `0/1 ImagePullBackOff`, `RESTARTS 0`, HTTP 503 | `oc describe pod` → `Failed to pull image "registry.access.redhat.com/ubi10/httpd-24:10.3.1": … manifest unknown` | `httpd-24` deposunda `10.3.1` etiketi yok | `oc set image deployment/m08-catalog httpd=registry.access.redhat.com/ubi10/httpd-24:10.3` | `--status`: `1/1`, `200` |
| T2 | `0/1 ImagePullBackOff`, HTTP 503 | Event: `unauthorized: access to the requested resource is not authorized` | Özel depo, projede kimlik yok | Ekip kararıyla herkese açık image: `oc set image deployment/m08-billing httpd=registry.access.redhat.com/ubi10/httpd-24:10.3` | `1/1`, `200` |
| T3 | `CrashLoopBackOff`, `RESTARTS` artıyor, `Exit Code: 1` | `oc logs --previous` → `ERROR: ORDERS_API_URL is not set` | ConfigMap anahtarı `ORDER_API_URL` (yazım hatası) | `oc set data configmap/m08-orders-config ORDERS_API_URL=… ORDER_API_URL-`; `oc rollout restart deployment/m08-orders` | `1/1`, `200`; log `m08-orders started` |
| T4 | `CrashLoopBackOff`, `Exit Code: 1` | `oc logs --previous` → `Permission denied … could not bind to address [::]:80` | Root ve 80 portu bekleyen image, rastgele UID | `oc set image … ubi10/httpd-24:10.3`; ardından `oc patch service m08-legacy … targetPort 8080` | `1/1`, `200`; `openshift.io/scc: restricted-v2` (kullanıcı ad alanı kullanan kümelerde `restricted-v3` de kabul) |
| T5 | Aralıklı `200/503`, `RESTARTS` artıyor | Event: `Liveness probe failed: … statuscode: 404` | Liveness yolu `/healthz`, sağlık sayfası `/health` | `oc set probe deployment/m08-reports --liveness --get-url=http://:8080/health …` | 10 dk `RESTARTS` sabit, `200` |

**T2 kalıcı çözüm paragrafı (model):** "Kimlik geldiğinde: `podman login --authfile <DOSYA> quay.io` ile robot hesabının token'ıyla bir kimlik dosyası oluştururum (komut satırına parola yazmam), `oc create secret generic quay-billing-pull --from-file=.dockerconfigjson=<DOSYA> --type=kubernetes.io/dockerconfigjson` ile Secret'ı oluşturup dosyayı silerim, `oc secrets link default quay-billing-pull --for=pull` ile servis hesabına bağlarım (Deployment başka bir servis hesabı kullanıyorsa onu), sonra `oc set image deployment/m08-billing httpd=quay.io/<KURUM>/billing:<SÜRÜM>` ile özgün image'a dönerim ve `oc rollout status` ile doğrularım." (RB-019, bölüm 9.)

**Önleme paragrafı (model örnekleri):** T1: Yayın hattında `skopeo inspect` ile image'ın varlığını denetlemek; etiket yerine digest. T3: ConfigMap'i Kustomize overlay'iyle Git'te yönetmek ve uygulamanın açılışta eksik değişkeni anlaşılır biçimde yazması (zaten yazıyordu); bir test ortamında yayın öncesi deneme. T4: Yalnızca rastgele UID ile çalışan image'lara izin veren bir image politikası ve yayın öncesi `podman run --user 1000680000` ile yerel deneme. T5: Probe yollarını uygulama ekibiyle sözleşmeye bağlamak, yayın öncesi `curl` ile probe yolunu denemek.

### Ek challenge'lar

**1 — Altıncı arıza:** Kabul edilecek örnek: `notes-api`'nin `POSTGRESQL_PASSWORD`'ünü `secretKeyRef` ile `database-pass` (var olmayan anahtar) üzerinden almak → `CreateContainerConfigError`, event'te `couldn't find key database-pass in Secret …`. Değerlendirme: ticket metninde nedeni ele vermemesi; arıza tek bir değişiklikle düzeltilebilir olması; sır kullanmaması.

**2 — Uyarı kuralı düşünce deneyi:** `kube_pod_container_status_waiting_reason{reason="CrashLoopBackOff", namespace="PROJE"}` veya `increase(kube_pod_container_status_restarts_total{namespace="PROJE"}[15m]) > 0`; kullanıcı iş yükü izlemesi açık olmalı ve projede bir `PrometheusRule` yazılmalı (RB-018 bölüm 13; M24).
