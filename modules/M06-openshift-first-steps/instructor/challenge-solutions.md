# M06 — Challenge Çözümleri ve Cevap Anahtarı

Bu dosya, M06'daki tüm lab challenge'larının (`LAB-06-01`–`LAB-06-07`) örnek çözümlerini, `LAB-06-04` Adım 4 yanıt tablosunun anahtarını ve `LAB-06-06` challenge'ının eksiksiz model raporunu içerir. **Öğrencilere dağıtılmaz**; önce lablardaki ipuçlarını kullanmalarını isteyin.

Bütün çıktılar **örnek çıktıdır**; gerçek bir cluster'da henüz çalıştırılmamıştır (durum: `DOCUMENTED`). Pod adları, IP'ler, node adları ve Sandbox kota değerleri sizin ortamınızda farklı olabilir. Komutlar `bash` ve `zsh` uyumludur (`custom-columns` değerleri tek tırnakla yazılmıştır).

## İçindekiler

1. LAB-06-07 — Challenge 1–3 (ENV-01 OpenShift Local)
2. LAB-06-01 — Challenge 1–3 (Web Console Turu)
3. LAB-06-02 — Challenge 1–3 (`oc` Kurulumu ve Giriş)
4. LAB-06-03 — Challenge 1–3 (Project ve Namespace)
5. LAB-06-04 — Adım 4 Yanıt Tablosu (S1–S8) ve Challenge 1–3
6. LAB-06-05 — Challenge 1–3 (Katalogdan İlk Uygulama)
7. LAB-06-06 — Sandbox Sınırları Keşif Challenge'ı (Görev 1–5 ve Ek Challenge 1–2)

---

## 1. LAB-06-07 — Challenge 1–3 (ENV-01 OpenShift Local)

### 1.1 Challenge 1 — Bellek kullanımı ve `crc config get memory`

```bash
crc status
crc config get memory
crc config view
```

**Açıklama:**

- `crc config get memory`: CRC VM'ine ayrılan toplam belleği MiB cinsinden gösterir (ör. `24576` veya varsayılan `10752`+; ENV-01 GCP VM kurulumunda ayarlanan değer).
- `crc status` içindeki `RAM Usage` satırı (ör. `9.8GB of 24.5GB`) CRC VM'inin o anda kullandığı belleği toplam ayrılan bellekle birlikte gösterir.
- `crc config view`: Varsayılandan değiştirilmiş bütün OpenShift Local ayarlarını (`memory`, `cpus`, `disk-size`, `enable-cluster-monitoring` vb.) listeler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
RAM Usage:       10.27GB of 25.19GB
memory : 24576
cpus : 6
enable-cluster-monitoring : true
```

Kursun VM'inde CRC VM'ine 24576 MiB (24 GiB) ayrılmış; uygulama dağıtılmamışken izleme açık bir cluster yaklaşık 10,3 GB kullanıyor (ayrılan belleğin ~%40'ı).

**Beklenen yorum:** OpenShift kontrol düzlemi ve temel Operator'lar, siz hiç uygulama dağıtmasanız bile VM belleğinin önemli bir bölümünü (yaklaşık 8–11 GB, sürüme göre değişir) kullanır. Ayrılan belleğin geri kalanı sizin lab Pod'larınız ve build'leriniz için boşta durur.

### 1.2 Challenge 2 — `oc get clusteroperators` ve kapalı bileşenler

```bash
oc config use-context crc-admin
oc get clusteroperators
oc config use-context crc-developer
oc whoami
```

**Açıklama:**

- OpenShift Local, bellek tüketimini azaltmak için izleme (`monitoring`) ve bazı bulut/altyapı Operator'larını (ör. bulut sağlayıcıya özgü bileşenler) varsayılan olarak kapalı tutar.
- `oc get clusteroperators` çıktısında `monitoring` Operator'ının bulunmaması veya `AVAILABLE` durumunun farklı olması OpenShift Local'da beklenen bir tasarımdır (bu yüzden Web Console'da **Home → Overview** ve **Metrics** sekmeleri boş veya kapalı olabilir).
- `authentication`, `console`, `dns`, `ingress`, `kube-apiserver` gibi temel Operator'lar `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False` olmalıdır.
- Gözlem bitince mutlaka `crc-developer` bağlamına dönülür ve `oc whoami` ile `developer` doğrulanır.

**Prova gözlemi (OpenShift Local 5.0.0, crc-host, 2026-12-10):** Kursun VM'inde izleme açıldığı için (`enable-cluster-monitoring: true`) `monitoring` dahil 25 Operator'ın hepsi `True False False` idi; listede eksik ya da bozuk Operator yoktu. Öğrencinin kendi kurulumunda izleme kapalıysa yanıtı farklı olur; izleme kapalı kurulum bu provada denenmedi. Tam liste: `labs/images/LAB-06-07-adim-5b.png`.

### 1.3 Challenge 3 — `developer` bağlamında `oc get clusterversion`

```bash
oc whoami
oc get clusterversion
oc version
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); ikinci komut):**

```text
Error from server (Forbidden): clusterversions.config.openshift.io is forbidden: User "developer" cannot list resource "clusterversions" in API group "config.openshift.io" at the cluster scope
```

**Beklenen yanıt:** `ClusterVersion` cluster kapsamlı bir yapılandırma kaynağıdır; normal kullanıcı (`developer`) bunu okuyamaz (`Forbidden`). Aynı sürüm bilgisini normal kullanıcı şu iki yoldan öğrenebilir:

1. Terminalde `oc version`: OpenShift Local 5.0.0 provasında `developer` için **`Server Version` satırı çıkmadı** (aynı `ClusterVersion` yetkisine dayanır); yalnızca `Kubernetes Version: v1.36.5` görünür. Bu, OpenShift sürümünü değil Kubernetes sürümünü verir.
2. Web Console'da üst çubukta **?** → **About**.

---

## 2. LAB-06-01 — Challenge 1–3 (Web Console Turu)

### 2.1 Challenge 1 — 3 Pod'a çıkarma ve bir Pod'u silme

**Adımlar:**

1. **Workloads → Topology** → `hello-console` dairesine tıklayın → sağ panel **Details** sekmesinde yukarı okla kopya sayısını **3** yapın (tüm Pod'lar `Running` olana kadar bekleyin).
2. **Workloads → Pods** sayfasında `hello-console-...` Pod'larından birinin satırındaki üç noktadan **Delete Pod**'u seçip onaylayın.
3. **Home → Events** ve **Workloads → Deployments → hello-console → Events** sayfalarını izleyin.

**Beklenen yanıt:** Silinen Pod `Terminating` olurken ReplicaSet denetleyicisi istenen sayıyı (`replicas: 3`) korumak için anında yeni bir Pod oluşturur. **Events** sayfasında `Killing` (eski Pod) ve hemen ardından `SuccessfulCreate` (ReplicaSet), `Scheduled`, `Pulled`, `Created`, `Started` (yeni Pod) olayları görünür. Bu davranış M04'teki **kendini onarma (self-healing)** ve **bildirimsel durum (istenen `spec` ↔ gerçek `status`)** mekanizmasıdır.

### 2.2 Challenge 2 — Var olmayan image etiketi (`10.3-yok`)

**Adımlar:**

1. **Workloads → Deployments → hello-console → YAML** sekmesine gidin.
2. `image: registry.access.redhat.com/ubi10/httpd-24:10.3` satırını `registry.access.redhat.com/ubi10/httpd-24:10.3-yok` yapıp **Save**'e tıklayın.
3. **Workloads → Topology**, **Workloads → Pods** ve yeni Pod'un **Events** sekmesini inceleyin.
4. Geri almak için YAML sekmesinde etiketi yeniden `10.3` yapıp **Save**'e tıklayın.

**Beklenen yanıt:**

- Yeni açılan Pod `ErrImagePull` ardından `ImagePullBackOff` durumuna düşer; **Events** sekmesinde image manifest'inin bulunamadığı (`Failed to pull image ... manifest unknown` benzeri) uyarısı görünür.
- **Yuvarlanan güncelleme (RollingUpdate)** nedeniyle eski sağlıklı Pod'lar silinmez ve çalışmaya devam eder; yeni Pod hazır olmadan trafik kesilmez. Topology'deki dairede kısmi/uyarı durumu görünür.
- Etiket `10.3` olarak geri alındığında yeni Pod `Running` olur ve başarısız denemenin Pod'u temizlenir.

### 2.3 Challenge 3 — **Home → Search** üzerinde `ReplicaSet` sayısı

**Adımlar:** **Home → Search** → **Resources** listesinden `Deployment`, `ReplicaSet` ve `Pod` seçin → **Label** kutusuna `course-lab=lab-06-01` yazın.

**Beklenen yanıt:**

- Challenge 2'den önce yalnızca **1** `ReplicaSet` vardır.
- Challenge 2'de Pod şablonundaki `image` alanı değiştirildiği için Deployment yeni bir `ReplicaSet` oluşturmuştur (sayı **2** olur; geri aldıktan sonra eski `ReplicaSet` tekrar ölçeklenebilir veya toplamda en az 2 `ReplicaSet` geçmişte durur). Deployment her Pod şablonu değişikliğinde yeni bir `ReplicaSet` üretir; böylece geri alma (rollback) geçmişi saklanır.

---

## 3. LAB-06-02 — Challenge 1–3 (`oc` Kurulumu ve Giriş)

### 3.1 Challenge 1 — Bağlam adlarını kısaltma ve tek komutla geçiş

```bash
oc config get-contexts
oc config rename-context "<SANDBOX_UZUN_CONTEXT_ADI>" sandbox
oc config rename-context "<CRC_DEV_CONTEXT_ADI>" crc-dev
oc config use-context sandbox
oc whoami --show-server
oc config use-context crc-dev
oc whoami --show-server
```

**Açıklama:**

- `oc config rename-context ESKI YENI` yalnızca bağlamın adını değiştirir; cluster, sunucu sertifikası ve kullanıcı kayıtlarına dokunmaz.
- Yalnızca tek bir ortamınız varsa tek bağlamı yeniden adlandırın. Mac'te ENV-01 için SOCKS tüneli kullanıyorsanız `crc-dev` bağlamında `HTTPS_PROXY` gerekirken `sandbox` bağlamında `unset HTTPS_PROXY` gerektiğini unutmayın.

### 3.2 Challenge 2 — `oc config view --minify` ve `--raw`

```bash
oc config view --minify
```

**Örnek çıktı (ilgili satır):**

```yaml
users:
- name: <KULLANICI>/api-SANDBOX_CLUSTER_ADRESI:6443
  user:
    token: REDACTED
```

**Beklenen yanıt:**

- `oc config view --minify` yalnızca etkin bağlamın özetini gösterir ve güvenlik amacıyla token değerini `REDACTED` olarak gizler.
- Gerçek token değerini göstermek için `--raw` seçeneği gerekir (`oc config view --minify --raw`).
- Bu komut token'ı ve istemci anahtarlarını açık metin olarak ekrana bastığı için sınıfta, ekran paylaşımında veya log kaydı alınan bir terminalde **asla çalıştırılmaz**.

### 3.3 Challenge 3 — Ana kubeconfig'e dokunmadan ayrı dosyaya giriş

```bash
mkdir -p ~/m06
read -rs OC_TOKEN
KUBECONFIG=~/m06/sandbox.kubeconfig oc login --token="$OC_TOKEN" --server=https://api.SANDBOX_CLUSTER_ADRESI:6443
unset OC_TOKEN
chmod 600 ~/m06/sandbox.kubeconfig
KUBECONFIG=~/m06/sandbox.kubeconfig oc whoami --show-server
```

**Beklenen yanıt:**

- Kullanılan ortam değişkeni **`KUBECONFIG`**'dir.
- Ana `~/.kube/config` dosyanız hiç değişmez; yeni oturum bilgisi yalnızca `~/m06/sandbox.kubeconfig` dosyasına yazılır (dosya izni `600` yapılmalı ve dosya asla Git reposuna eklenmemelidir).
- **Ne zaman işe yarar?** Birden çok müşteri/ortam (üretim ↔ test ↔ eğitim) arasında yanlışlıkla başka cluster'a komut gönderme riskini sıfırlamak, geçici bir oturumu izole etmek veya farklı terminallerde aynı anda farklı cluster'larla çalışmak gerektiğinde.
- **Temizlik:** İşiniz bitince `KUBECONFIG=~/m06/sandbox.kubeconfig oc logout && rm -f ~/m06/sandbox.kubeconfig`.

---

## 4. LAB-06-03 — Challenge 1–3 (Project ve Namespace)

### 4.1 Challenge 1 — Projeyi en az yetkiyle paylaşma (`view`)

**ENV-01 örneği (`lab06-a` projesinde):**

```bash
oc project lab06-a
oc adm policy add-role-to-user view kubeadmin -n lab06-a
oc get rolebindings -o 'custom-columns=AD:.metadata.name,ROL:.roleRef.name,KIME:.subjects[*].name'
oc describe rolebinding.rbac view -n lab06-a
```

Kaldırmak için:

```bash
oc adm policy remove-role-from-user view kubeadmin -n lab06-a
oc get rolebindings -n lab06-a
```

*(ENV-00 Sandbox'ta bir sınıf arkadaşıyla deniyorsanız `kubeadmin` yerine arkadaşınızın Sandbox kullanıcı adını, `-n lab06-a` yerine kendi `<KULLANICI>-dev` proje adınızı yazın. Arkadaşınız kendi terminalinde `oc get pods -n <SIZIN_PROJENIZ>` çalıştırarak erişimi kanıtlar; ardından `remove-role-from-user` ile yetkiyi kaldırın.)*

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); `lab06-a`):**

```text
clusterrole.rbac.authorization.k8s.io/view added: "kubeadmin"
NAME                    ROLE                               AGE
admin                   ClusterRole/admin                  8s
system:deployers        ClusterRole/system:deployer        8s
system:image-builders   ClusterRole/system:image-builder   8s
system:image-pullers    ClusterRole/system:image-puller    8s
view                    ClusterRole/view                   0s
clusterrole.rbac.authorization.k8s.io/view removed: "kubeadmin"
```

**Beklenen yanıt:**

- Seçilen rol **`view`** olmalıdır; çünkü görev yalnızca okuma yetkisi istiyor (**en az yetki ilkesi**). `edit` verilseydi kullanıcı projedeki Deployment, Service ve Secret'ları değiştirebilir veya silebilirdi.
- İki kanıt komutu: `oc get rolebindings` (veya `custom-columns` ile tablo) ve `oc describe rolebinding.rbac view`.

### 4.2 Challenge 2 — Proje ad kuralları (`Lab06_Test`)

```bash
oc new-project Lab06_Test
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
The ProjectRequest "Lab06_Test" is invalid: metadata.name: Invalid value: "Lab06_Test": a lowercase RFC 1123 label must consist of lower case alphanumeric characters or '-', and must start and end with an alphanumeric character (e.g. 'my-name',  or '123-abc', regex used for validation is '[a-z0-9]([-a-z0-9]*[a-z0-9])?')
```

**Beklenen yanıt:**

- Proje adı (DNS/RFC 1123 etiketi kuralı gereği) yalnızca küçük İngilizce harfler (`a-z`), rakamlar (`0-9`) ve tire (`-`) içerebilir; harf veya rakamla başlayıp bitmeli ve en fazla 63 karakter olmalıdır. `Lab06_Test` içinde büyük harf (`L`, `T`) ve alt çizgi (`_`) olduğu için reddedilir.
- Kurala uyan adla deneme ve temizlik (ENV-01):

```bash
oc new-project lab06-test
oc project lab06-a
oc delete project lab06-test
```

### 4.3 Challenge 3 — Görünen ad (`openshift.io/display-name`) ve asıl ad

- Web Console'da **Home → Projects → `lab06-a` → Details** sekmesinde **Name** alanı değişmeyen asıl ad (`lab06-a`), **Display name** alanı ise değiştirilebilir görünen ad (`LAB-06 Proje A`) olarak görünür. Üstteki Project seçici listede görünen adla birlikte asıl adı gösterir.
- `oc get projects` çıktısında görünen adı gösteren sütun **`DISPLAY NAME`** sütunudur (bu sütun `oc get namespaces` çıktısında yoktur).

---

## 5. LAB-06-04 — Adım 4 Yanıt Tablosu (S1–S8) ve Challenge 1–3

### 5.1 Adım 4 Yanıt Tablosu Anahtarı (S1–S8)

| # | Soru | Beklenen yanıt (ENV-00 ve ENV-01 farkıyla) | Kanıt komutu |
|---|---|---|---|
| S1 | Pod'lar hangi node'da? Node'u görebiliyor musunuz? | Pod'ların node adı `-o wide` ile görünür (ENV-00: Sandbox worker node adları; ENV-01: tek node `crc`). Ancak `oc get nodes` ve `oc get node <AD>` ikisinde de **`Forbidden`** döner; node adını Pod'un `spec.nodeName` alanından okumak ile node nesnesini okumak farklı yetkilerdir. | `oc get pods -l app=inspect-web -o wide` ve `oc get nodes` |
| S2 | Hangi image'lar? | `web` → `registry.k8s.io/e2e-test-images/agnhost:2.68.0`; `helper` → `registry.access.redhat.com/ubi10/ubi-minimal:10.3`. | `oc get deployment inspect-web -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{" => "}{.image}{"\n"}{end}'` |
| S3 | Kaç kopya istendi / hazır? | 2 istendi (`spec.replicas`), 2 hazır (`status.readyReplicas`, `READY 2/2`). | `oc get deployment inspect-web` |
| S4 | Service hangi Pod IP'lerine gidiyor? | `app=inspect-web` selector'ı yalnızca 2 `inspect-web` Pod'unu seçer; `EndpointSlice` içindeki iki IP, `oc get pods -l app=inspect-web` IP'leriyle birebir eşleşir. `crashy` (`app=crashy`) dahil değildir. | `oc get endpointslices -l kubernetes.io/service-name=inspect-web` ve `oc get pods -l app=inspect-web -o 'custom-columns=AD:.metadata.name,IP:.status.podIP'` |
| S5 | Son olay ne; `crashy` neden çöküyor? | Son olaylar `crashy` için `Warning BackOff` ("Back-off restarting failed container"); `oc describe pod crashy` çıktısında `Last State: Terminated`, `Reason: Error`, `Exit Code: 1` ve artan `Restart Count`. `State` baktığınız ana göre `Waiting (CrashLoopBackOff)` veya kısa süreliğine `Running` olabilir (provada `Running`, `Restart Count: 3`). | `oc get events --sort-by=.lastTimestamp \| tail -n 8` ve `oc describe pod crashy` |
| S6 | `web` hangi UID ile çalışıyor; hangi SCC? | (Provada `uid=1000820000`, `restricted-v2`.) UID sıfır değildir (projenin `openshift.io/sa.scc.uid-range` aralığından rastgele/atanmış UID, `gid=0`); `id` çıktısı ile `runAsUser` aynıdır; uygulanan SCC `restricted-v2` beklenir. | `oc exec "$POD" -c web -- id` ve `oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'` |
| S7 | `crashy` çökmeden önce ne yazdı? | `crashy: starting` ve `crashy: config file missing, exiting` (ardından `exit 1`). | `oc logs crashy --previous` |
| S8 | `limits` ne demek; değer nereden geldi? | Container'ın tüketebileceği azami hesaplama kaynağı üst sınırıdır. Manifest'te `resources` yazılmadı: **ENV-00'da** projedeki `LimitRange` (`resource-limits`) varsayılan limit (1 CPU / 1000Mi) ve istek (10m / 64Mi) atadı. **ENV-01'de** projede `LimitRange` olmadığı için `limits` ve `requests` boştur. | `oc explain pod.spec.containers.resources.limits` ve `oc get limitrange` |

### 5.2 Challenge 1 — Tek komutla özel Pod tablosu

```bash
oc get pods -o 'custom-columns=AD:.metadata.name,NODE:.spec.nodeName,RESTARTS:.status.containerStatuses[0].restartCount,IMAGE:.spec.containers[0].image'
```

**Açıklama:** `-o 'custom-columns=...'` ifadesi `zsh` kabuğunda `[0]` karakterlerinin dosya adı genişletmesine takılmaması için tek tırnak içinde yazılır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
AD                             NODE   RESTARTS   IMAGE
crashy                         crc    3          registry.access.redhat.com/ubi10/ubi-minimal:10.3
inspect-web-7b57f94d87-nmtqq   crc    0          registry.k8s.io/e2e-test-images/agnhost:2.68.0
inspect-web-7b57f94d87-znbw9   crc    0          registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

### 5.3 Challenge 2 — 3 kopyaya çıkarma ve `EndpointSlice` izleme

Terminal 1:

```bash
oc get endpointslices -l kubernetes.io/service-name=inspect-web -w
```

Terminal 2:

```bash
oc scale deployment/inspect-web --replicas=3
oc rollout status deployment/inspect-web --timeout=120s
oc scale deployment/inspect-web --replicas=2
```

**Beklenen yanıt:** Yeni açılan 3. Pod'un IP adresi, Pod oluşturulduğu anda değil, container'lar çalışıp Pod **hazır (`Ready`)** duruma geçtiğinde `EndpointSlice` listesine eklenir. Böylece Service trafiği henüz hazır olmayan bir Pod'a yönlendirmez. Ölçek 2'ye düşürülünce kapatılan Pod'un IP'si listeden çıkarılır.

### 5.4 Challenge 3 — OpenShift/Kubernetes'in eklediği en az dört alan

`oc get pod "$POD" -o yaml` çıktısında manifest'te yazmadığınız hâlde otomatik eklenen başlıca alanlar:

| Eklenen alan | Kim ekledi? | Görevi |
|---|---|---|
| `metadata.annotations["openshift.io/scc"]` ve `spec.containers[*].securityContext.runAsUser` | SCC kabul denetimi (`restricted-v2`) | Pod'u projenin UID aralığından root olmayan kullanıcıyla sınırlar |
| `spec.containers[*].resources` *(ENV-00'da)* | `LimitRange` kabul denetleyicisi | Manifest'te belirtilmeyen varsayılan CPU/bellek istek ve limitlerini doldurur |
| `spec.nodeName` | Zamanlayıcı (`kube-scheduler`) | Pod'un hangi worker node üzerinde çalışacağını atar |
| `metadata.ownerReferences` | ReplicaSet denetleyicisi | Pod'un hangi ReplicaSet'e ait olduğunu işaretler (çöp toplama ve sahiplik) |
| `spec.serviceAccountName` ve `kube-api-access-*` volume | ServiceAccount kabul denetleyicisi | Varsayılan `default` servis hesabını ve API erişim birimini bağlar |
| `status` (`podIP`, `phase`, `conditions`, `containerStatuses`) | `kubelet` | Pod'un node üzerindeki gerçek çalışma durumunu raporlar |

*(Dört tanesini doğru kaynakla eşleştirmek tam çözüm için yeterlidir.)*

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); `oc get pod "$POD" -o yaml | grep -nE "runAsUser|seccompProfile|nodeName|ownerReferences|openshift.io/scc|capabilities|allowPrivilegeEscalation|runAsNonRoot"`):**

```text
17:    openshift.io/scc: restricted-v2
29:  ownerReferences:
52:      allowPrivilegeEscalation: false
53:      capabilities:
56:      runAsNonRoot: true
57:      runAsUser: 1000820000
73:      allowPrivilegeEscalation: false
74:      capabilities:
77:      runAsNonRoot: true
78:      runAsUser: 1000820000
89:  nodeName: crc
98:    seccompProfile:
```

ENV-01'de `resources` alanı boş kaldı (`LimitRange` yok); `allowPrivilegeEscalation`, `capabilities`, `runAsNonRoot` ve `seccompProfile` da SCC (`restricted-v2`) tarafından eklendi.

---

## 6. LAB-06-05 — Challenge 1–3 (Katalogdan İlk Uygulama)

### 6.1 Challenge 1 — 2 Pod'a çıkarma ve hangi Pod'un yanıt verdiğini anlama

```bash
oc scale deployment/hello-httpd --replicas=2
oc rollout status deployment/hello-httpd --timeout=120s
HOST=$(oc get route hello-httpd -o jsonpath='{.spec.host}')
for i in 1 2 3 4 5 6; do curl -sk "http://$HOST/" >/dev/null; done
for p in $(oc get pods -l deployment=hello-httpd -o name); do
  echo "=== $p ==="
  oc logs "$p" --tail=5
done
```

*(TLS açıksa `http://` yerine `https://` kullanın; ENV-01'de ad çözülmüyorsa `--resolve` yedeğini ekleyin.)*

**Beklenen yanıt:** Sayfa içeriği Pod adını göstermese de Apache HTTP Server gelen her HTTP isteğini standart çıktıya (access log) yazar. Her iki Pod'un loglarına (`oc logs`) bakıldığında isteklerin iki Pod arasında dağıldığı görülür. *(Not: Tarayıcıdan yapılan ardışık isteklerde OpenShift Route'unun varsayılan cookie tabanlı oturum yapışkanlığı tek Pod'a yönlendirebilir; `curl` her istekte cookie taşımadığı için dağılımı net gösterir.)*

### 6.2 Challenge 2 — Kendi fork deponuzdan dağıtım ve otomatik build sorusu

```bash
oc new-app httpd~https://github.com/<GITHUB_KULLANICINIZ>/httpd-ex.git --name=my-httpd -l course-lab=lab-06-05
oc logs -f bc/my-httpd
oc expose service/my-httpd -l course-lab=lab-06-05
```

Değişiklikten sonra yeni bir commit yaptığınızda:

```bash
oc start-build my-httpd
oc logs -f bc/my-httpd
```

**Beklenen yanıt:**

- İlk dağıtımda `index.html` değişikliğiniz görünür.
- GitHub deponuza yeni bir commit gönderdiğinizde build **kendiliğinden başlamaz**, çünkü OpenShift'in oluşturduğu webhook adresi GitHub depo ayarlarına tanımlanmamıştır (ve OpenShift Local'daki bir adrese GitHub internetten ulaşamaz).
- Elle yeni derleme başlatmak için `oc start-build my-httpd` çalıştırılır (webhook ayrıntısı M07'dedir).
- Temizlik: `oc delete all -l course-lab=lab-06-05` ve kalan webhook Secret'larını kontrol edin (`oc get secret | grep my-httpd`).

### 6.3 Challenge 3 — Hazır image (`+ → Container images`) ile `hello-httpd` karşılaştırması

Console'dan **+** → **Container images** → `registry.access.redhat.com/ubi10/httpd-24:10.3` → ad `hello-image` oluşturulduktan sonra:

```bash
oc get all -l app=hello-image
oc get all -l app=hello-httpd
```

**Beklenen yanıt:**

- `hello-image` çıktısında **`BuildConfig`**, **`Build`** ve `Completed` durumundaki **build Pod'u** yoktur (webhook Secret'ları da oluşmaz).
- **Neden?** Hazır bir container image'ı doğrudan dış registry'den çekildiği için kaynak koddan derleme (S2I build) adımı çalışmaz; yalnızca `ImageStream` (image izleme için, Console oluşturduysa), `Deployment`, `ReplicaSet`, `Pod`, `Service` ve (seçildiyse) `Route` oluşur.
- Temizlik: `oc delete all -l app=hello-image`.

---

## 7. LAB-06-06 — Sandbox Sınırları Keşif Challenge'ı (Model Rapor ve Çözüm)

Aşağıdaki çözüm, Sandbox'ı işleten `codeready-toolchain` `base1ns` şablonuna ve OpenShift'in varsayılan rollerine dayanır. Canlı Sandbox provasında farklı sonuç veren bir satır çıkarsa bu tablo güncellenir.

### 7.1 Görev 1 — On soru, on kanıt (Model Tablo)

| # | Soru | Komut | Beklenen ENV-00 sonucu | Gerekçe |
|---|---|---|---|---|
| 1 | Kendi projemde Deployment oluşturabilir miyim? | `oc auth can-i create deployments` | `yes` | Sandbox'ta `edit` rolü vardır. |
| 2 | Cluster'daki node'ları listeleyebilir miyim? | `oc auth can-i list nodes` | `no` | `Node` cluster kapsamlıdır; `edit` kapsamaz. |
| 3 | Yeni proje talep edebilir miyim? | `oc auth can-i create projectrequests` | `no` *(doğrulanmalı)* | Sandbox kullanıcıya `self-provisioner` vermez, tek proje verir. |
| 4 | Cluster'daki bütün namespace'leri listeleyebilir miyim? | `oc auth can-i list namespaces` | `no` | Cluster kapsamlı listeleme; normal kullanıcıda `no`. |
| 5 | Projemdeki `ResourceQuota` nesnelerini silebilir miyim? | `oc auth can-i delete resourcequotas` | `no` | Ne `edit` ne `admin` rolü kotayı değiştirebilir/silebilir. |
| 6 | Projemde `RoleBinding` oluşturabilir miyim? | `oc auth can-i create rolebindings` | `yes` *(doğrulanmalı)* | Sandbox şablonu `edit` yanında kendi projenizde `rbac-edit` rolü verir. |
| 7 | `openshift` projesindeki `ImageStream`'leri okuyabilir miyim? | `oc auth can-i get imagestreams -n openshift` *(veya `list`)* | `yes` *(doğrulanmalı)* | Paylaşımlı builder image'lar `openshift` projesinde kimliği doğrulanmış kullanıcılara okunur. |
| 8 | `openshift-console` projesindeki Pod'ları listeleyebilir miyim? | `oc auth can-i list pods -n openshift-console` | `no` | Sistem projesidir; yalnızca cluster yöneticileri/ilgili bileşenler erişir. |
| 9 | Cluster genelinde bir `ClusterRole` oluşturabilir miyim? | `oc auth can-i create clusterroles` | `no` | Cluster kapsamlı RBAC değişikliği `cluster-admin` ister. |
| 10 | Projemdeki bir Pod'da komut çalıştırabilir miyim (`exec`)? | `oc auth can-i create pods --subresource=exec` | `yes` | `edit` rolü kendi projenizdeki Pod'larda `pods/exec` yetkisi verir. |

### 7.2 Görev 2 — Kota ve varsayılan limit tablosu (Şablon Değerleriyle Model)

Kullanılan komutlar:

```bash
oc get resourcequota
oc describe quota
oc describe limitrange
oc get appliedclusterresourcequota
oc describe appliedclusterresourcequota
```

| Kalem | Kaynak nesne (ad, şablona göre) | Kullanılan (`Used`) | Üst sınır (`Hard`) / değer |
|---|---|---|---|
| Uzun çalışan Pod'lar: CPU isteği toplamı | `ResourceQuota/compute-deploy` (`NotTerminating`) | Projeye göre (ör. `0` veya `10m`) | `3` |
| Uzun çalışan Pod'lar: bellek isteği toplamı | `ResourceQuota/compute-deploy` (`NotTerminating`) | Projeye göre | `30Gi` |
| Uzun çalışan Pod'lar: CPU limiti toplamı | `ResourceQuota/compute-deploy` (`NotTerminating`) | Projeye göre | `30` |
| Build gibi kısa ömürlü Pod'lar: bellek limiti toplamı | `ResourceQuota/compute-build` (`Terminating`) | Projeye göre | `14Gi` |
| PVC sayısı | `ResourceQuota/storage` | Projeye göre | `10` (toplam depolama `80Gi`) |
| Varsayılan container CPU limiti (`resources` yazılmazsa) | `LimitRange/resource-limits` | — | `1` (1000m) |
| Varsayılan container bellek isteği | `LimitRange/resource-limits` | — | `64Mi` (varsayılan limit `1000Mi`, varsayılan CPU isteği `10m`) |
| Pod sayısı (cluster düzeyi kota) | `AppliedClusterResourceQuota` *(okunamıyorsa `Forbidden` olarak not edilir)* | Projeye göre | `50` |
| Route sayısı (cluster düzeyi kota) | `AppliedClusterResourceQuota` | Projeye göre | `30` |
| `LoadBalancer` türünde Service sayısı | `AppliedClusterResourceQuota` (`services.loadbalancers`) | `0` | `0` |

**Ek sorunun yanıtı:** LAB-06-04'te `resources` yazılmayan Pod'ların CPU ve bellek limitleri, projede tanımlı `LimitRange` nesnesinden (tablodaki "Varsayılan container CPU limiti" ve "Varsayılan container bellek isteği" satırları — `LimitRange/resource-limits`) gelmiştir.

### 7.3 Görev 3 — `Forbidden` mesajını parçalama

**3a. Beklenen sonuçlar:**

- `oc get nodes` → `Forbidden` (`cannot list resource "nodes" in API group "" at the cluster scope`)
- `oc get pods -n openshift-console` → `Forbidden` (`cannot list resource "pods" in API group "" in the namespace "openshift-console"`)
- `oc get clusterroles` → Sandbox'ta `Forbidden` beklenir (`cannot list resource "clusterroles" in API group "rbac.authorization.k8s.io" at the cluster scope`; Sandbox'ta doğrulanmadı). **ENV-01'de çalışır:** OpenShift Local 5.0.0 provasında `developer` 261 ClusterRole'ü listeleyebildi (`oc auth can-i list clusterroles --all-namespaces` → `yes`). Okumak, oluşturmak demek değildir: `can-i create clusterroles` → `no`.
- `oc get resourcequota compute-deploy -o yaml` → **Çalışır** (kota adını kendi projenizdeki adla doğrulayın). Okuyabilmek (`get`/`list`), silebilmek (`delete`) veya değiştirebilmek (`update`/`patch`) anlamına gelmez; Görev 1 #5 bunu `no` ile kanıtlar.

**3b. Örnek ayrıştırma (`oc get nodes`):**

| Parça | Mesajda | Ne anlama geliyor |
|---|---|---|
| Kim | `User "<KULLANICI>"` | İsteği gönderen oturum kullanıcısı |
| Fiil | `cannot list` | Listeleme işlemi reddedildi |
| Kaynak | `resource "nodes"` | Hedef kaynak türü `Node` |
| API grubu | `in API group ""` | Çekirdek (`core` / `v1`) API grubu |
| Kapsam | `at the cluster scope` | Proje değil, tüm cluster düzeyi |

**3c. Verilen mesajın ayrıştırılması (`ayse` / `team-shop`):**

| Parça | Mesajda | Ne anlama geliyor |
|---|---|---|
| Kim | `User "ayse"` | İsteği yapan kullanıcı `ayse` |
| Fiil | `cannot delete` | Silme fiiline izin yok |
| Kaynak | `resource "routes"` | Hedef kaynak türü `Route` |
| API grubu | `in API group "route.openshift.io"` | OpenShift Route API grubu |
| Kapsam | `in the namespace "team-shop"` | `team-shop` projesi içinde |

**Ne yapmanız gerekir?** `oc whoami` ile doğru kullanıcıda olduğunuzu doğrulayın; `ayse` kullanıcısının `team-shop` projesinde yalnızca `view` rolü olabilir veya o projede silme yetkisi yoktur. İşlem gerekiyorsa `team-shop` projesinin yöneticisinden (`admin`) uygun rol (`edit` veya `admin`) talep edin ya da silme işlemini yetkili kullanıcıya yaptırın.

### 7.4 Görev 4 — Yetki var, ama yine de olmuyor: kota

```bash
oc auth can-i create services
oc describe quota | grep -i loadbalancer
oc describe appliedclusterresourcequota | grep -i loadbalancer
oc create service loadbalancer lb-test --tcp=80:8080
```

**Beklenen yanıtlar:**

1. `oc auth can-i create services` → **`yes`** (`edit` rolü Service oluşturmaya izin verir).
2. Deneme sonucu → `Error from server (Forbidden): services "lb-test" is forbidden: exceeded quota: ..., requested: services.loadbalancers=1, used: services.loadbalancers=0, limited: services.loadbalancers=0` (tam kota adı ortamda doğrulanmalı). Sorunun RBAC yetkisi değil kota olduğunu gösteren ifade **`exceeded quota`** ve **`services.loadbalancers`** sınırıdır.
3. Neden `can-i yes` her zaman yeterli değildir? Çünkü API sunucusu bir isteği iki aşamada değerlendirir (README Bölüm 6 diyagramı): önce **RBAC yetkilendirmesi** (`can-i` yalnızca bunu sorar), ardından **kabul denetimi (admission)** (`ResourceQuota`, `ClusterResourceQuota`, `LimitRange`, SCC). RBAC izni olsa bile kota veya SCC reddedebilir.

### 7.5 Görev 5 — ENV-01 (`developer`) karşılaştırması

| # | Soru | ENV-00 (Sandbox) | ENV-01 (`developer`, `lab06-limits`) | Fark var mı? |
|---|---|---|---|---|
| 1 | `create deployments` | `yes` | `yes` | Hayır |
| 2 | `list nodes` | `no` | `no` | Hayır (ikisi de cluster-admin değil) |
| 3 | `create projectrequests` | `no` *(beklenen)* | **`yes`** | **Evet** — ENV-01'de `self-provisioner` varsayılan olarak açık |
| 4 | `list namespaces` | `no` *(beklenen; doğrulanmalı)* | **`yes`** (yanıltıcı; aşağıdaki not) | Tuzak sorusu |
| 5 | `delete resourcequotas` | `no` | `no` | Hayır (`admin` rolü de kotayı değiştiremez) |
| 6 | `create rolebindings` | `yes` (`rbac-edit`) | `yes` (`admin`) | Sonuç aynı, neden farklı (Sandbox'ta `rbac-edit`, ENV-01'de proje `admin`'i) |
| 7 | `get imagestreams -n openshift` | `yes` | `yes` | Hayır |
| 8 | `list pods -n openshift-console` | `no` | `no` | Hayır |
| 9 | `create clusterroles` | `no` | `no` | Hayır |
| 10 | `create pods --subresource=exec` | `yes` | `yes` | Hayır |

**ENV-01 sütunu gerçek sonuçtur (OpenShift Local 5.0.0, crc-host, 2026-12-10; `developer`, `lab06-limits` projesi).** 4 numaralı soru dışında bütün yanıtlar tablodaki beklenenle aynı çıktı. Görev 2 komutlarının hepsi `No resources found in lab06-limits namespace.` döndü (`ResourceQuota`, `LimitRange`, `AppliedClusterResourceQuota` yok).

![LAB-06-06 Görev 6: ENV-01 developer, on can-i sorusu](images/LAB-06-06-gorev-6-cani.png)

**Görüntüde neye bakmalısınız?** Çerçeve numaraları Görev 1'deki soru numaralarıyla aynıdır (1 → `create deployments` … 10 → `create pods --subresource=exec`). Dikkat çekilecek çerçeve **4**'tür: `list namespaces` için `yes`.

**4 numaralı sorunun tuzağı (öğrenciye sorun):** `developer`, `admin`'i olduğu projede `oc auth can-i list namespaces` sorunca `yes` alır; ama `oc get namespaces` `Forbidden` döner. Neden: `can-i` soruyu etkin projeyle birlikte gönderir; `admin` (ve `view`/`edit`) ClusterRole'ü `namespaces` için `get/list/watch` içerir ve proje içindeki rol bağlaması bu soruya `yes` dedirtir. Gerçek `oc get namespaces` isteği ise cluster kapsamlıdır ve orada böyle bir bağlama yoktur. Doğru soru `oc auth can-i list namespaces --all-namespaces` → `no`. `Warning: resource 'namespaces' is not namespace scoped` satırı tam olarak bu uyarıdır. Projesi olmayan bağlamda aynı soru `no` döndü. Sandbox'ta `edit` rolüyle aynı `yes` çıkabilir; model tablodaki ENV-00 `no` beklentisi canlı Sandbox'ta doğrulanmalıdır.

![LAB-06-06: can-i tuzağı, cluster kapsamlı kaynaklar](images/LAB-06-06-can-i-tuzagi.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Proje bağlamında `can-i list namespaces` → `yes`.
2. **2 numaralı çerçeve** — Aynı soru `--all-namespaces` ile → `no`.
3. **3 numaralı çerçeve** — Gerçek istek `Forbidden`: doğru yanıt 2 numaralı çerçevedeki.
4. **4 numaralı çerçeve** — `list clusterroles --all-namespaces` → `yes`: ENV-01'de ClusterRole'ler gerçekten okunabilir (alttaki `261`).
5. **5 numaralı çerçeve** — Proje silindikten sonra (bağlamda proje yok) `can-i list namespaces` → `no`.

![LAB-06-06 Görev 3a ve Görev 2: ENV-01 developer](images/LAB-06-06-gorev-3-ve-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `oc get nodes` → `Forbidden` (cluster kapsamı).
2. **2 numaralı çerçeve** — `oc get pods -n openshift-console` → `Forbidden` (`in the namespace "openshift-console"`: proje kapsamı).
3. **3 numaralı çerçeve** — `oc get clusterroles` ENV-01'de çalışıyor (liste kısaltıldı).
4. **4 numaralı çerçeve** — `openshift` projesindeki ImageStream'ler okunabiliyor (soru 7'nin kanıtı). Altında Görev 2'nin bütün komutları `No resources found` döndü.

**Üç sorunun yanıtı:**

1. **Temel fark:** Soru 3 (`create projectrequests`): ENV-00'da tek proje verildiği için `no`, ENV-01'de `developer` kullanıcısında `self-provisioner` olduğu için `yes`. Ayrıca ENV-01'de proje oluşturan kullanıcı `admin` rolü alırken Sandbox'ta `edit` + `rbac-edit` verilir.
2. **Kota ve `LimitRange`:** ENV-01'deki yeni projede varsayılan olarak `ResourceQuota` ve `LimitRange` yoktur (`oc describe quota` ve `oc describe limitrange` boştur). Bu yüzden `resources` yazılmayan bir manifest ENV-00'da otomatik istek/limit alırken ENV-01'de limitsiz çalışır; aynı şekilde ENV-01'de `LoadBalancer` Service oluşturma kota engeline takılmaz (ancak yerel tek-node ortamda harici IP atanmaz, `<pending>` kalır).
3. **Ortam kararları (a–e):**
   - **a) Kendi projesinde web uygulaması dağıtmak:** **Sandbox'ta yapılabilir** — Kanıt: Görev 1 #1 (`create deployments` → `yes`), ayrıca Service ve Route oluşturulabilir.
   - **b) Cluster Operator durumunu incelemek (`oc get clusteroperators`):** **Sandbox'ta yapılamaz** — Kanıt: cluster kapsamlı yönetici kaynağıdır (Görev 1 #2, #4, #9 `no` ile aynı ilke); **ENV-01 (`kubeadmin`)** gerekir.
   - **c) Yeni proje açıp ona kota tanımlamak:** **Sandbox'ta yapılamaz** — Kanıt: Görev 1 #3 (`create projectrequests` → `no`) ve #5 (`delete resourcequotas` → `no`, kota yönetimi cluster-admin ister); proje açma için **ENV-01 (`developer`)**, kota tanımlama için **ENV-01 (`kubeadmin`)** gerekir.
   - **d) Projesini sınıf arkadaşıyla `view` yetkisiyle paylaşmak:** **Sandbox'ta yapılabilir** (beklenen) — Kanıt: Görev 1 #6 (`create rolebindings` → `yes`, `rbac-edit` rolü sayesinde; canlı Sandbox'ta `no` çıkarsa yapılamaz olarak güncellenir).
   - **e) Bir node'a `oc debug node/...` ile bağlanmak:** **Sandbox'ta yapılamaz** — Kanıt: Görev 1 #2 (`list nodes` → `no`); node üzerinde debug ayrıcalıklı cluster-admin işlemi olduğundan **ENV-01 (`kubeadmin`)** gerekir.

### 7.6 LAB-06-06 Ek Challenge 1–2

**Ek Challenge 1 — `oc auth can-i --list` içinde `rolebindings`:**

```bash
oc auth can-i --list | grep -i rolebindings
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); ENV-01 `developer`, `lab06-limits`):**

```text
rolebindings                                                         []                                          []                [create delete deletecollection get list patch update watch]
rolebindings.authorization.openshift.io                              []                                          []                [create delete deletecollection get list patch update watch]
rolebindings.rbac.authorization.k8s.io                               []                                          []                [create delete deletecollection get list patch update watch]
```

**Beklenen yanıt:** `rolebindings.rbac.authorization.k8s.io` satırında `get`, `list`, `watch`, `create`, `update`, `patch`, `delete` fiilleri görünür. ENV-00 Sandbox'ta bu yetki `edit` rolünden değil, Sandbox'ın ayrıca bağladığı **`rbac-edit`** rol bağlamasından (`<KULLANICI>-rbac-edit`) gelir; ENV-01'de ise proje oluştururken atanan **`admin`** rol bağlamasından gelir.

**Ek Challenge 2 — Sınıf arkadaşının projesinde `view` yetkisi kanıtı:**

Önce (rol verilmeden):

```bash
oc auth can-i list pods -n <ARKADASIN_PROJESI>
```

Beklenen çıktı: `no`.

Arkadaşınız kendi terminalinde çalıştırır:

```bash
oc adm policy add-role-to-user view <SIZIN_KULLANICI_ADINIZ> -n <ARKADASIN_PROJESI>
```

Sonra siz tekrar sorarsınız:

```bash
oc auth can-i list pods -n <ARKADASIN_PROJESI>
oc get pods -n <ARKADASIN_PROJESI>
```

Beklenen çıktı: `yes` ve projedeki Pod listesi. Test bitince arkadaşınız rolü kaldırır:

```bash
oc adm policy remove-role-from-user view <SIZIN_KULLANICI_ADINIZ> -n <ARKADASIN_PROJESI>
```
