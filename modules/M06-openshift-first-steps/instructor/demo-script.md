# M06 — Demo Senaryosu: Web Console, `oc`, Üç Yoldan Aynı Değişiklik ve Yetki Farkı

Bu dosya, M06'daki beş eğitmen demosunun adım adım senaryosudur: açılacak sayfa, çalıştırılacak komut, ekranda gösterilecek öğe ve o sırada söylenecek söz. Demolar slayt bölümlerine göre dağıtılır: **D1** S1'de (`LAB-06-01` öncesi), **D2** S2'de (`LAB-06-02` öncesi), **D3** S4'te (`LAB-06-04` öncesi — ana demo), **D4** S5'te (`LAB-06-05` öncesi), **D5** S6'da (`LAB-06-06` öncesi, yalnızca ENV-01).

| | |
|---|---|
| **Süre** | D1 ~6 dk (+ D1-ek ~4 dk) · D2 ~7 dk · D3 ~10 dk · D4 ~5 dk · D5 ~6 dk |
| **Ortam** | Eğitmenin ENV-01 ortamı (GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0 veya 2.64.0 / OpenShift 4.22.14; Console Mac'ten SOCKS tüneliyle). Yedek ortam: eğitmenin kişisel ENV-00 Developer Sandbox hesabı (D1–D4 için) |
| **Yetki** | D1–D4: `developer` (normal kullanıcı). D1-ek ve D5: yalnızca ENV-01'de `kubeadmin` (`crc-admin` bağlamı); iş bitince hemen `developer`'a dönülür |
| **Proje** | `m06-demo` (öğrencilerin `lab06-*` projeleriyle karışmaz) |
| **Durum** | DOCUMENTED (canlı cluster'da prova edilmedi; bütün çıktılar **örnektir**) |

> **Uyarı — Sır ve ekran paylaşımı:** Demolar boyunca **Display Token** sayfasını, `oc whoami -t` çıktısını, `oc login --token=...` satırını, `crc start` sonundaki parolayı, `crc console --credentials` çıktısını, `~/.kube/config` dosyasını, `~/pull-secret.txt` içeriğini ve GCP proje kimliği / harici IP'yi **asla** ekrana yansıtmayın.

---

## Demodan önce (ders başlamadan)

- [ ] **ENV-01 VM'ini ve cluster'ı başlatın** (ENV-01 kılavuzu, Faz H.1). `crc start` dersten önce tamamlanmış olmalıdır.
- [ ] **Tarayıcıyı hazırlayın:** Ayrı bir tarayıcı profili açın (yer imleri ve geçmiş önerileri kapalı, yazı boyutu %125–150). Mac'te SOCKS tünelini açın (`ssh -N -D 127.0.0.1:1080 crc-gcp` veya `04-tunnel.sh`), tüneli kullanan tarayıcıda `https://console-openshift-console.apps-crc.testing` adresine `developer` / `developer` ile giriş yapın.
- [ ] **Terminal hazırlığı (VM'de, yazı boyutu büyük):**

```bash
crc status
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc whoami --show-server
oc get project m06-demo 2>/dev/null && echo "WARNING: m06-demo exists, clean it first" || echo "m06-demo not present"
```

  **Açıklama:** `crc status` iki satırda `Running` göstermelidir. `oc login` parola sorar (`developer`); `-p` ile yazmayın. `m06-demo` önceki dersten kaldıysa "Demodan sonra temizlik" bölümünü uygulayın.

- [ ] **D3 için demo projesini ve image önbelleğini hazırlayın** (ilk çekme derste bekletmesin):

```bash
oc new-project m06-demo --display-name="M06 Demo" --description="Instructor demo project"
mkdir -p ~/m06-demo
cat > ~/m06-demo/demo-web.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: demo-web
  labels:
    app: demo-web
    course-demo: m06
spec:
  replicas: 1
  selector:
    matchLabels:
      app: demo-web
  template:
    metadata:
      labels:
        app: demo-web
        course-demo: m06
    spec:
      containers:
      - name: httpd
        image: registry.access.redhat.com/ubi10/httpd-24:10.3
        ports:
        - containerPort: 8080
EOF
oc apply -f ~/m06-demo/demo-web.yaml
oc rollout status deployment/demo-web --timeout=180s
```

  **Açıklama:** `m06-demo` projesi ve 1 kopyalık `demo-web` Deployment'ı (LAB-06-01 ile aynı `ubi10/httpd-24:10.3` image'ı) D3'te kullanılmak üzere hazır durur. D1'de boş proje görmek istiyorsanız `oc apply` adımını D3 öncesindeki molada çalıştırın; aksi halde D1'de `demo-web` dairesi de görünür (sorun değildir).

- [ ] **D4 için kontrol:** `oc get imagestream httpd -n openshift` çıktısının geldiğini ve **Ecosystem → Software Catalog** içinde `Httpd` örneğinin göründüğünü doğrulayın.
- [ ] **D2 için `preflight.sh` kontrolü:** Kurs reposu VM'de `~/openshift` altındaysa `bash ~/openshift/scripts/m06/preflight.sh --expect-user developer` komutunu önceden bir kez deneyin.

---

## D1 — Web Console'da Yön Bulma ve Birleşik Görünüm (~6 dk, S1)

**Ne zaman:** Bölüm 5.1 anlatımından hemen sonra, `LAB-06-01`'den önce.

### D1.1 — Üst çubuk ve sürüm (2 dk)

Tarayıcıda OpenShift Web Console açık (`developer` ile girişli).

1. **?** (yardım) → **About**'a tıklayın. OpenShift ve Kubernetes sürümünü gösterip kapatın.
2. **?** menüsünü tekrar açıp **Command line tools** satırını işaret edin (tıklamadan kapatın).
3. **+** (Quick create) simgesine tıklayın: **Import YAML**, **Import from Git**, **Container images** seçeneklerini gösterip kapatın.
4. Sağ üstte `developer` kullanıcı menüsünü açın: **Copy login command**, **User preferences**, **Log out** satırlarını gösterip **hiçbirine tıklamadan** kapatın.

**Söyleyin:** "Üç menü her zaman üst çubukta. **?** altında `oc`'u indireceğiniz **Command line tools** ve sürümü göreceğiniz **About** var. **+** hızlı oluşturma menüsü. Kullanıcı menüsünde **Copy login command** var ama sınıfta projeksiyondayken ona basmıyoruz; token bir paroladır."

### D1.2 — Birleşik sol menü ve Project seçici (2,5 dk)

1. Sol menüyü yukarıdan aşağı kaydırın: **Home**, **Ecosystem**, **Workloads**, **Networking**, **Storage**, **Builds**, **Administration**.
2. **Compute** bölümünün **olmadığını** vurgulayın.
3. **Workloads → Topology** sayfasına gidin; sayfanın üstündeki **Project** seçiciyi açıp `m06-demo` projesini seçin.

**Söyleyin:** "Eski OpenShift videolarında sol üstte 'Administrator / Developer' geçişi görürsünüz. OpenShift 4.19'dan beri bu iki görünüm tek menüde birleşti; Developer görünümü varsayılan olarak kapalı. Geliştiricinin iki gözde sayfası artık burada: **Workloads → Topology** ve **Ecosystem → Software Catalog**. Sol menüde **Compute** görmüyoruz çünkü `developer` kullanıcısı node listeleyemez — Console, yetkinize göre çizilir. Ve şu üstteki **Project** seçiciye dikkat edin: 'uygulamam kayboldu' şikâyetlerinin yarısı yanlış projenin seçili olmasındandır."

### D1.3 — Arama ve API Explorer ön izlemesi (1,5 dk)

1. **Home → Search** sayfasını açıp "etiket ve türle arama" mantığını tek cümleyle gösterin.
2. **Home → API Explorer**'da arama kutusuna `Route` yazıp `route.openshift.io` grubunu gösterin.

**Söyleyin:** "Birazdan `LAB-06-01`'de kendi Deployment'ınızı **+ → Import YAML** ile oluşturacak, Topology'den, Pod loglarından, event'lerinden ve Terminal sekmesinden inceleyeceksiniz."

### D1-ek — (İsteğe bağlı, yalnızca ENV-01 `kubeadmin`, ~4 dk) Developer görünümünü açıp kapatmak

`LAB-06-01` Adım 10'u öğrencilere yaptırmak yerine burada canlı gösterip geri alabilirsiniz.

> **Uyarı — Cluster ayarı:** Bu işlem bütün cluster'ın Console yapılandırmasını değiştirir. Sadece kendi demo ENV-01'inizde yapın ve **anında** geri alın.

```bash
oc config use-context crc-admin
oc whoami
oc patch console.operator.openshift.io/cluster --type=merge -p '{"spec":{"customization":{"perspectives":[{"id":"dev","visibility":{"state":"Enabled"}}]}}}'
oc get console.operator.openshift.io/cluster -o jsonpath='{.spec.customization.perspectives}{"\n"}'
```

**Örnek çıktı:**

```text
Switched to context "crc-admin".
kubeadmin
console.operator.openshift.io/cluster patched
[{"id":"dev","visibility":{"state":"Enabled"}}]
```

**Söyleyin:** "Bu bir cluster ayarı; `developer` yapamaz (`Forbidden`). Console Pod'u yeniden başladıktan sonra tarayıcıyı yenilediğinizde sol üstte **Developer** seçeneği belirir. Eski belgelerdeki **+Add** menüsü oradadır. Şimdi ayarı varsayılana geri alıp hemen `developer`'a dönüyorum."

Geri alma (ders akışını bozmamak için yeniden başlamayı beklemeden veya gördükten hemen sonra):

```bash
oc patch console.operator.openshift.io/cluster --type=merge -p '{"spec":{"customization":{"perspectives":[{"id":"dev","visibility":{"state":"Disabled"}}]}}}'
oc config use-context crc-developer
oc whoami
```

**Örnek çıktı:**

```text
console.operator.openshift.io/cluster patched
Switched to context "crc-developer".
developer
```

---

## D2 — Güvenli `oc login`, Context Ayrımı ve `preflight.sh` (~7 dk, S2)

**Ne zaman:** Bölüm 5.2–5.3 anlatımından sonra, `LAB-06-02`'den önce.

### D2.1 — Token güvenliği kalıbı ve giriş (2,5 dk)

**Söyleyin (Sandbox için, token göstermeden):** "Sandbox'ta giriş token'la yapılır. **Copy login command** → **Display Token** sayfasından yalnızca token'ı kopyalarsınız ve terminale doğrudan `oc login --token=...` diye yapıştırmak yerine üç satırlık bu kalıbı kullanırsınız: `read -rs OC_TOKEN`, ardından `oc login --token=\"$OC_TOKEN\" --server=...`, ardından `unset OC_TOKEN`. Böylece token kabuk geçmişine yazılmaz. Şimdi ENV-01'de kullanıcı adı ve parolayla giriyorum; parolayı da `-p` ile yazmıyorum, sorulunca giriyorum."

VM terminalinde:

```bash
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
```

Parola sorulunca `developer` yazın (ekranda görünmez).

**Örnek çıktı:**

```text
Login successful.

You have one project on this server: "m06-demo"

Using project "m06-demo".
```

### D2.2 — Üç saniyelik "neredeyim?" kontrolü ve `oc version` (1,5 dk)

```bash
oc whoami
oc whoami --show-server
oc whoami --show-context
oc whoami --show-console
oc project
oc version
```

**Örnek çıktı:**

```text
developer
https://api.crc.testing:6443
m06-demo/api-crc-testing:6443/developer
https://console-openshift-console.apps-crc.testing
Using project "m06-demo" on server "https://api.crc.testing:6443".
Client Version: 5.0.0
Kustomize Version: v5.6.0
Server Version: 5.0.0
Kubernetes Version: v1.36.5
```

**Söyleyin:** "`Client Version` ve `Server Version` aynı: `5.0.0`. Her terminal açtığınızda şu üçüne bakmayı alışkanlık yapın: kim (`whoami`), hangi cluster (`--show-server`), hangi proje (`oc project`)."

### D2.3 — `oc` ve `kubectl` aynı kubeconfig'i okur (1,5 dk)

```bash
oc config get-contexts
kubectl config current-context
```

**Örnek çıktı (M04'ü aynı VM'de yaptıysanız):**

```text
CURRENT   NAME                                      CLUSTER                AUTHINFO                         NAMESPACE
          crc-admin                                 api-crc-testing:6443   kubeadmin/api-crc-testing:6443   default
          crc-developer                             api-crc-testing:6443   developer/api-crc-testing:6443
          kind-m04                                  kind-m04               kind-m04
*         m06-demo/api-crc-testing:6443/developer   api-crc-testing:6443   developer/api-crc-testing:6443   m06-demo
m06-demo/api-crc-testing:6443/developer
```

**Sınıfa sorun:** "`kubectl`'le hiç giriş yapmadık; `kubectl config current-context` neden OpenShift'i gösteriyor?" (Beklenen: ikisi de aynı `~/.kube/config` dosyasını okur.) "`kind-m04` satırında kalsaydık `oc get routes` ne derdi?" (`the server doesn't have a resource type "routes"`.)

### D2.4 — Salt okunur ön kontrol betiği: `preflight.sh` (1,5 dk)

```bash
bash ~/openshift/scripts/m06/preflight.sh --expect-user developer
```

**Örnek çıktı:**

```text
== M06 preflight ==
PASS  oc found: /home/<KULLANICI>/.crc/bin/oc/oc
INFO  oc client version: 5.0.0
PASS  logged in as: developer
INFO  API server: https://api.crc.testing:6443
INFO  context: m06-demo/api-crc-testing:6443/developer
INFO  environment: looks like ENV-01 (OpenShift Local)
PASS  route.openshift.io API group found: this is an OpenShift cluster
INFO  OpenShift server version: 5.0.0 (Kubernetes v1.36.5)
PASS  oc client 5.0 matches server 5.0
PASS  not a cluster-admin login name
PASS  user matches --expect-user developer
PASS  active project: m06-demo
PASS  you can create Deployments in m06-demo
== Summary: 8 pass, 0 warn, 0 fail ==
```

**Söyleyin:** "Bu betik salt okunurdur; hiçbir şey oluşturmaz ve token yazdırmaz. Her labdan önce 'doğru yerde miyim?' sorusunu tek komutla yanıtlar. Şimdi `LAB-06-02` sizin."

---

## D3 — Üç Yoldan Aynı Değişiklik: Console ↔ `oc scale` ↔ YAML (~10 dk, S4 — Ana Demo)

**Ne zaman:** Bölüm 5.5–5.6 anlatımından sonra, `LAB-06-04`'ten önce.
**Amaç:** Bir Deployment'ı Console'dan, `oc` ile ve YAML düzenleyerek ölçekleyip üçünün de aynı API nesnesini (`spec.replicas`) değiştirdiğini canlı kanıtlamak; ardından `oc status`, `oc get -o wide`, `oc exec`/`oc rsh` ile inceleme akışını göstermek.

> **Ekran düzeni:** Mümkünse tarayıcı (Web Console, `m06-demo` → **Workloads → Topology**) ile terminali yan yana yerleştirin; öğrenciler iki taraftaki değişimi aynı anda görsün.

### D3.0 — Başlangıç durumunu gösterin (1 dk)

Terminalde:

```bash
oc project m06-demo
oc get deployment demo-web
oc get pods -l app=demo-web -o wide
```

**Örnek çıktı:**

```text
Already on project "m06-demo" on server "https://api.crc.testing:6443".
NAME       READY   UP-TO-DATE   AVAILABLE   AGE
demo-web   1/1     1            1           5m
NAME                        READY   STATUS    RESTARTS   AGE   IP            NODE   NOMINATED NODE   READINESS GATES
demo-web-6d8f9c7b5d-8wq2l   1/1     Running   0          5m    10.217.0.42   crc    <none>           <none>
```

**Söyleyin:** "`demo-web` Deployment'ı 1 kopya. Şimdi aynı nesneyi üç farklı yoldan değiştireceğiz."

### D3.1 — Yol 1: Web Console Topology'den 1 → 2 (2 dk)

1. Tarayıcıda **Workloads → Topology** → `demo-web` dairesine tıklayın.
2. Sağ panelde **Details** sekmesinde Pod sayısının yanındaki yukarı oka bir kez tıklayın (`1` → `2`).
3. Hemen terminalde çalıştırın:

```bash
oc get deployment demo-web
oc get deployment demo-web -o jsonpath='spec.replicas={.spec.replicas} ready={.status.readyReplicas}{"\n"}'
```

**Örnek çıktı:**

```text
NAME       READY   UP-TO-DATE   AVAILABLE   AGE
demo-web   2/2     2            2           6m
spec.replicas=2 ready=2
```

**Söyleyin:** "Console'daki ok, arkada API sunucusuna bir güncelleme isteği gönderdi ve `spec.replicas`'ı `2` yaptı. Terminal hemen `2/2` görüyor."

### D3.2 — Yol 2: `oc scale` ile 2 → 3 (2 dk)

Terminalde:

```bash
oc scale deployment/demo-web --replicas=3
oc rollout status deployment/demo-web --timeout=60s
oc get pods -l app=demo-web
```

**Örnek çıktı:**

```text
deployment.apps/demo-web scaled
deployment "demo-web" successfully rolled out
NAME                        READY   STATUS    RESTARTS   AGE
demo-web-6d8f9c7b5d-8wq2l   1/1     Running   0          7m
demo-web-6d8f9c7b5d-k4p9m   1/1     Running   0          1m
demo-web-6d8f9c7b5d-x7n2v   1/1     Running   0          12s
```

**Gösterin (tarayıcıda):** Sayfayı yenilemeden Topology dairesinin **3 Pod** gösterdiğini işaret edin.

**Söyleyin:** "Sayfayı yenilemedim bile; Console API sunucusundan canlı izliyor (watch). Terminaldeki `oc scale` Console'da anında 3 Pod oldu."

### D3.3 — Yol 3: YAML düzenleyerek 3 → 2 (2 dk)

1. Tarayıcıda **Workloads → Deployments → demo-web → YAML** sekmesine gidin.
2. `spec:` altında `replicas: 3` satırını bulun, `replicas: 2` yapın ve **Save**'e tıklayın.
3. Terminalde anında kontrol edin:

```bash
oc get deployment demo-web
oc get pods -l app=demo-web
```

**Örnek çıktı:**

```text
NAME       READY   UP-TO-DATE   AVAILABLE   AGE
demo-web   2/2     2            2           8m
NAME                        READY   STATUS    RESTARTS   AGE
demo-web-6d8f9c7b5d-8wq2l   1/1     Running   0          8m
demo-web-6d8f9c7b5d-k4p9m   1/1     Running   0          2m
```

**Söyleyin:** "Üç yol — Topology oku, `oc scale` ve YAML — aynı API sunucusundaki aynı etcd kaydını değiştirdi. Aracı değiştirmek yetkinizi değiştirmez, veriyi ikiye bölmez. Tek farkı şudur: eğitimde ve üretimde kalıcı değişiklikleri dosyada (Git'te) tutar, `oc apply -f` ile uygularız."

### D3.4 — Kısa inceleme turu: `status`, `logs`, `exec`, `explain` (3 dk)

```bash
oc status
POD=$(oc get pods -l app=demo-web -o jsonpath='{.items[0].metadata.name}')
oc logs "$POD" --tail=5
oc exec "$POD" -- id
oc explain deployment.spec.replicas
```

**Örnek çıktı (kısaltılmış):**

```text
In project m06-demo on server https://api.crc.testing:6443

deployment/demo-web deploys registry.access.redhat.com/ubi10/httpd-24:10.3
  deployment #1 running for 8 minutes - 2 pods
...
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
GROUP:      apps
KIND:       Deployment
VERSION:    v1

FIELD: replicas <integer>
...
```

**Söyleyin:** "`oc status` OpenShift'e özgüdür, projenin özetini verir. `oc exec` container'da tek komut çalıştırır; etkileşimli kabuk için `oc rsh` kısayolu vardır. `oc explain` internet araması yapmadan doğrudan bağlı olduğunuz cluster'ın şemasından alanın anlamını yazar. Şimdi `LAB-06-04`'te sekiz soruyu yalnızca `oc` komutlarıyla yanıtlayacaksınız."

---

## D4 — Katalog Ön İzlemesi ve Kaynak Zinciri (~5 dk, S5)

**Ne zaman:** Bölüm 5.7 anlatımından sonra, `LAB-06-05`'ten önce.
**Amaç:** Katalog örneğinin nereden başlatıldığını göstermek ve build beklemeden kaynak zincirini (`BuildConfig` → `Build` → `ImageStream` → `Deployment` → `Service` → `Route`) `oc` ile tanıtmak.

### D4.1 — Paylaşımlı `openshift` projesindeki builder ImageStream'i (1,5 dk)

```bash
oc get imagestream httpd -n openshift
```

**Örnek çıktı:**

```text
NAME    IMAGE REPOSITORY                                                         TAGS                         UPDATED
httpd   default-route-openshift-image-registry.apps-crc.testing/openshift/httpd   2.4-ubi9,2.4-ubi8,latest,…   2 weeks ago
```

**Söyleyin:** "Katalogdaki `Httpd` örneği bu paylaşımlı `openshift` projesindeki builder ImageStream'ini kullanır. Normal kullanıcı olarak `openshift` projesindeki ImageStream'leri okuyabilirsiniz ama değiştiremezsiniz."

### D4.2 — Katalogda `Httpd` kartı (2 dk)

Tarayıcıda (`m06-demo` seçili):

1. **Ecosystem → Software Catalog** (Developer görünümü açıksa **+Add → Samples**).
2. Arama kutusuna `httpd` yazın veya tür süzgecinden **Samples**'ı seçin.
3. **Httpd** kartına tıklayın, sağ panelde açıklamayı gösterin.
4. *(Seçenek A — hız için):* **Create**'e basmadan "birazdan `LAB-06-05`'te siz bunu `hello-httpd` adıyla başlatıp build logunu `oc logs -f bc/hello-httpd` ile izleyeceksiniz" deyin.
5. *(Seçenek B — molada `demo-httpd` adıyla önceden oluşturduysanız):* Terminalde kaynak zincirini tek komutta gösterin:

```bash
oc get all -l app=demo-httpd
oc get secret | grep demo-httpd
```

**Söyleyin:** "Tek bir form arkada 8'den fazla nesne üretti: `BuildConfig`, `Build`, `ImageStream`, `Deployment`, `ReplicaSet`, `Pod`, `Service`, `Route` — ve `all` kategorisinde görünmeyen webhook Secret'ları. Temizlikte yalnızca `oc delete all` çalıştırırsanız Secret'ların kaldığını `LAB-06-05`'te kendiniz göreceksiniz."

### D4.3 — Yedek yol hatırlatması (1,5 dk)

Üst çubukta **+ → Container images** menüsünü işaret edin.

**Söyleyin:** "Katalogda `Httpd` görünmezse veya ağdan GitHub'a çıkılamazsa panik yok: `LAB-06-05` Adım 2'deki yedek yol hazır image'dan (`ubi10/httpd-24:10.3`) dağıtır; tek farkı `BuildConfig` ve `Build` oluşmaz."

---

## D5 — Yönetici Gözüyle Cluster: `developer` vs `kubeadmin` (~6 dk, S6, yalnızca ENV-01)

**Ne zaman:** Bölüm 5.8 anlatımından sonra, `LAB-06-06`'dan önce.
**Amaç:** Öğrencinin Sandbox'ta ve `developer` kullanıcısında göremediği cluster kapsamlı kaynakları `kubeadmin` ile kısa bir gözlemle göstermek ("M09–M10'da buradasınız"), `Forbidden` mesajının 5 parçasını canlı okumak ve `crc-admin` bağlamındaki `default` proje tuzağına dikkat çekmek.

> **Uyarı — cluster-admin:** Bu demoda yalnızca **okuma** komutları çalıştırılır. `kubeadmin` parolası ekrana getirilmez (`crc-admin` bağlamı kullanılır). İş bitince mutlaka `crc-developer`'a dönülür.

### D5.1 — `developer` gözüyle sınır ve "Forbidden" okuması (2 dk)

```bash
oc whoami
oc auth can-i list nodes
oc get nodes
```

**Örnek çıktı:**

```text
developer
no
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
```

**Gösterin (5 parçayı tek tek okuyun):**

1. Kim: `User "developer"`
2. Fiil: `cannot list`
3. Kaynak: `resource "nodes"`
4. API grubu: `in API group ""` (çekirdek grup)
5. Kapsam: `at the cluster scope`

**Söyleyin:** "Bu bir hata değil, yetki sınırı. Şimdi aynı cluster'a yönetici gözüyle bakıyorum."

### D5.2 — `kubeadmin` gözüyle cluster kapsamlı görünüm (3 dk)

```bash
oc config use-context crc-admin
oc whoami
oc project
oc get nodes
oc get clusterversion
oc get clusteroperators | head -n 12
oc get namespaces --no-headers | wc -l
```

**Örnek çıktı (kısaltılmış):**

```text
Switched to context "crc-admin".
kubeadmin
Using project "default" on server "https://api.crc.testing:6443".
NAME   STATUS   ROLES                         AGE   VERSION
crc    Ready    control-plane,master,worker   12d   v1.36.5
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         45m     Cluster version is 5.0.0
NAME                       VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE
authentication             5.0.0     True        False         False      43m
console                    5.0.0     True        False         False      44m
dns                        5.0.0     True        False         False      45m
ingress                    5.0.0     True        False         False      45m
...
71
```

**Söyleyin:**

- "`oc project` çıktısına bakın: **`default`**. `kubeadmin` ile unutulup iş yükü oluşturursanız sistem projesine gider; orada SCC ve kota koruması çalışmaz."
- "`oc get nodes`: tek node'lu OpenShift Local, aynı node hem `control-plane` hem `worker`."
- "`oc get clusterversion` ve `oc get clusteroperators`: OpenShift'in kendini yöneten Operator'ları. Toplam ~70 namespace var, çoğu `openshift-*` sistem projesi. M09 ve M10'da bu tarafa geçeceksiniz."

### D5.3 — Günlük kullanıcıya dönüş (1 dk)

```bash
oc config use-context crc-developer
oc project m06-demo
oc whoami
oc project -q
```

**Örnek çıktı:**

```text
Switched to context "crc-developer".
Now using project "m06-demo" on server "https://api.crc.testing:6443".
developer
m06-demo
```

**Söyleyin:** "Gözlem biter bitmez normal kullanıcıya döndüm ve `oc whoami` ile kanıtladım. Şimdi `LAB-06-06` challenge'ında kendi Sandbox ortamınızın (ve varsa ENV-01 `developer`'ın) yetki ve kota sınırlarını kanıtla haritalayacaksınız."

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| ENV-01 yanıt vermiyor (`connection refused`, VM durmuş) | D1–D4'ü kendi kişisel Sandbox'ınızda yapın (`m06-demo` yerine `<KULLANICI>-dev` projesinde, `demo-web` adıyla). D5'i `LAB-06-07` Adım 5 örnek çıktıları üzerinden "örnek çıktı" olduğunu söyleyerek anlatın. |
| Tarayıcıda Console açılmıyor (ENV-01) | Mac'te SOCKS tünelinin açık olduğunu ve Firefox'ta "Proxy DNS when using SOCKS v5" kutusunun işaretli olduğunu kontrol edin. Düzelmezse D1'i Sandbox Console'unda gösterin. |
| D1-ek sonrası Console Pod'u yeniden başlaması uzuyor | Beklemeyin; `Disabled` geri alma komutunu hemen verip `developer`'a dönün ve ders akışına devam edin. |
| D2: `oc: command not found` | `eval $(crc oc-env)` |
| D2: `preflight.sh` `WARN` veya `FAIL` veriyor | Çıktıdaki `WARN`/`FAIL` satırını sınıfla birlikte okuyun — bu da öğretici bir teşhis anıdır (ör. `HTTPS_PROXY` unutulmuşsa veya `kubeadmin`'de kalınmışsa). |
| D3: Topology panelindeki Pod sayısı hemen güncellenmiyor | Tarayıcıda sayfayı bir kez yenileyin; `oc get deployment demo-web` terminalde doğru sayıyı anında gösterir. |
| D3: `demo-web` `ImagePullBackOff` | `curl -sI https://registry.access.redhat.com/v2/ \| head -1` ile erişimi kontrol edin; eski CPU uyarısı varsa `ubi9/httpd-24:9.8` yedeğini kullanın. |
| D4: Katalogda `Httpd` yok veya GitHub erişilemiyor | **+ → Container images** yedek yolunu gösterin ve `LAB-06-05` için sınıfa bu yolu duyurun. |
| D5: `error: no context exists with the name: "crc-admin"` | `oc config get-contexts` ile gerçek bağlam adını bulun; gerekirse ekran paylaşımını duraklatıp `oc login -u kubeadmin` ile girin, sonra paylaşımı açın. |
| Yanlışlıkla ekranda sır (token / parola) göründü | Ekran paylaşımını anında durdurun; token ise `oc logout` çalıştırın; ders kaydından ilgili saniyeleri çıkarın. |

---

## Demodan sonra temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `m06-demo` projesini ve içindeki bütün demo kaynaklarını kalıcı olarak siler. Önce kullanıcıyı ve cluster'ı doğrulayın.

VM terminalinde (ENV-01):

```bash
oc config use-context crc-developer
oc whoami
oc whoami --show-server
oc delete project m06-demo
oc get projects
```

**Açıklama:**

- İlk üç komut `developer` kullanıcısında ve `https://api.crc.testing:6443` sunucusunda olduğunuzu doğrular; farklıysa durun.
- `oc delete project m06-demo` projedeki `demo-web` (ve D4 Seçenek B yapıldıysa `demo-httpd` ve webhook Secret'larını) birlikte siler.
- `oc get projects` çıktısında `m06-demo` olmamalıdır (silinme sürerken kısa süre `Terminating` görünebilir).

D1-ek'i yaptıysanız Developer görünümünün kapalı olduğunu doğrulayın (`crc-admin` ile kontrol edip hemen `crc-developer`'a dönün):

```bash
oc config use-context crc-admin
oc get console.operator.openshift.io/cluster -o jsonpath='{.spec.customization.perspectives}{"\n"}'
oc config use-context crc-developer
oc whoami
```

**Sandbox yedeği kullanıldıysa:** Projenizi **silmeyin**; yalnızca demo kaynaklarını silin:

```bash
oc delete all -l course-demo=m06
oc delete all -l app=demo-httpd
oc get secret | grep demo-httpd
```

**Tarayıcı ve gün sonu durdurma (ENV-01):**

1. Demo tarayıcı profilinde Console'dan **Log out** yapın; Firefox proxy ayarını **No proxy** yapın; Mac'te SOCKS tünelini (`Ctrl+C`) kapatın.
2. VM'de `crc stop` çalıştırın (`crc status` → `CRC VM: Stopped`).
3. Cloud Shell'de GCP VM'ini durdurun (`gcloud compute instances stop "$VM_NAME" --zone="$ZONE"`) ve durumun `TERMINATED` olduğunu doğrulayın (ENV-01 kılavuzu, Faz H.2).
4. `~/m06-demo/demo-web.yaml` dosyası sır içermez; bir sonraki ders için kalabilir.
