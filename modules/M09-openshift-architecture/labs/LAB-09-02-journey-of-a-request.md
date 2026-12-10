# LAB-09-02 — Bir İsteğin Yolculuğu

Bu labda tek bir `oc create deployment` isteğini istemciden çalışan container'a kadar izler ve yolun **her durağı için bir kanıt satırı** toplarsınız: HTTP çağrısı, yetkilendirme, admission'ın Pod'a bıraktığı izler, event sırası, node'daki container ve Service uç noktası. Ardından iki isteği bilerek reddettirir, birini yetkilendirmeye, diğerini admission'a takarak iki `403` mesajının farkını görürsünüz.

| | |
|---|---|
| **Modül** | M09 — OpenShift Mimarisi |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` · Bölüm A ayrıca `ENV-00` Developer Sandbox |
| **Gerekli yetki** | Bölüm A: **developer** (kendi projeniz). Bölüm B ve C: **cluster-admin** (`kubeadmin`): `LimitRange` oluşturmak, başka kullanıcı adına istek denemek (`--as`) ve `oc debug node` cluster-admin ister |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı; Bölüm A için kendi Sandbox hesabı da olur |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab henüz gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**; özellikle `-v=6` log satırlarının biçimi, ret iletilerinin tam metni ve SCC seçimi ilk provada doğrulanacaktır.

> **Uyarı — Ayrıntılı log ve sırlar:** `-v=6` yalnızca istek satırını ve yanıt kodunu yazar. `-v=8` ve `-v=9` istek ve yanıt **gövdelerini** de yazar; bir Secret okuyan komutta Secret içeriği ekrana dökülür. Başlıklardaki kimlik bilgisinin maskelendiğine güvenmeyin. Bu labda `-v=6`'dan yükseğini kullanmayın; ekran görüntüsü ve `evidence/` kaydı yalnızca `-v=6` çıktısından alınır. `oc whoami -t` doğrudan token yazar; hiçbir yere kopyalamayın.

## Amaç

Bu lab sonunda:

- Bir isteğin istemci → kimlik doğrulama → yetkilendirme → admission → etcd → denetleyiciler → scheduler → kubelet → CRI-O → EndpointSlice yolunu her durak için bir kanıtla **gösterebileceksiniz** (H2).
- Admission'ın bir Pod'a eklediği alanları (SCC annotation'ı, atanmış UID, `LimitRange` varsayılanları) Pod YAML'ından **bulabileceksiniz** (H3).
- Yetkilendirme reddini admission reddinden mesajına bakarak **ayırt edebileceksiniz** (H3).
- Aynı container'ı hem API'nin (`oc`) hem node'un (`crictl`) gözünden **eşleştirebileceksiniz** (H6).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Bölüm A (Adım 1–6) ~20 dk · Bölüm B (Adım 7–9) ~12 dk · Bölüm C (Adım 10) ~6 dk · kanıt tablosu ~4 dk · isteğe bağlı Adım 11 (denetim günlüğü) ~5 dk
- **Bekleme:** İlk image çekimi (Adım 2) ve ilk `oc debug node` (Adım 10) ölçülmedi.
- Süreler tahminidir.

## Ön Koşullar

- [ ] Ders notunun 5.6 (bir isteğin yolculuğu) ve 5.7 (admission) bölümleri okundu.
- [ ] LAB-09-01 tamamlandı (önerilir; zorunlu değil).
- [ ] `ENV-01`: OpenShift Local çalışıyor; `developer` ve `kubeadmin` ile giriş yapabiliyorsunuz (M06 LAB-06-07).
- [ ] `ENV-00`: Sandbox'a `oc` ile giriş yaptınız (M06 LAB-06-02). Yalnızca Bölüm A'yı yapın.

**Ön kontrol (`ENV-01`):**

```bash
mkdir -p ~/m09/lab-09-02
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
PROJECT="m09-${USER}"
echo "$PROJECT"
```

**Açıklama:**

- `oc login -u developer …`: Bölüm A'yı sıradan bir kullanıcı gibi yaparsınız. Parola sorulunca yazın; `-p` ile komut satırına yazmayın.
- `PROJECT="m09-${USER}"`: Proje adını VM'deki Linux kullanıcı adınızdan türetir (ör. `m09-ayse`). Proje adları küçük harf, rakam ve `-` içerebilir; kullanıcı adınız buna uymuyorsa elle yazın: `PROJECT=m09-adiniz`. Yeni bir terminal açarsanız bu satırı tekrar çalıştırın.

**Ön kontrol (`ENV-00` Sandbox):**

```bash
oc whoami
PROJECT=$(oc project -q)
echo "$PROJECT"
```

**Açıklama:** Sandbox'ta yeni proje açamazsınız; size verilen `<kullanıcı>-dev` projesini kullanırsınız. `oc project -q` etkin projenin adını yazar.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor. Bütün bölümler |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | DOCUMENTED (yalnızca Bölüm A) | Yeni proje açılamaz (Adım 1 atlanır). Projede hazır bir `LimitRange` olduğu için Adım 5'te kaynak varsayılanları baştan görünür. Bölüm B ve C yapılamaz: cluster-admin yok. Sandbox'taki uzun süre boşta kalan Pod'lar durdurulabilir |

## Senaryo

Bir geliştirici size şunu soruyor: "`oc create deployment` yazıyorum, komut bir saniyede dönüyor, ama Pod'un çalışması 20 saniye sürüyor. Arada ne oluyor? Bir de Pod'uma bakınca benim yazmadığım ayarlar görüyorum; onları kim ekledi?" Bu soruyu bir sıra diyagramı ve her durak için bir kanıtla yanıtlayacaksınız. Kanıtlarınızı `~/m09/lab-09-02/evidence.md` dosyasında README 5.6'daki tabloya işleyeceksiniz.

```mermaid
flowchart LR
    A["Bölüm A (developer)<br/>istek → Pod → Service<br/>admission izleri"] --> B["Bölüm B (cluster-admin)<br/>bilerek iki ret:<br/>RBAC ↔ admission"]
    B --> C["Bölüm C (cluster-admin)<br/>aynı container node'da<br/>crictl"]
```

## Adımlar

### Bölüm A — İsteği izlemek (developer; `ENV-00`'da da yapılır)

#### Adım 1 — Kendi projenizi açın (`ENV-01`)

```bash
oc new-project "$PROJECT"
oc get namespace "$PROJECT" -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

**Açıklama:**

- `oc new-project`: Projeyi açar ve sizi projenin `admin`'i yapar (M06).
- `{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}`: OpenShift'in bu projeye ayırdığı UID aralığı. Anahtardaki noktalar `jsonpath`'te `\.` ile kaçırılır. Bu aralığı Adım 5'te Pod'da yeniden göreceksiniz.

**Örnek çıktı:**

```text
Now using project "m09-ayse" on server "https://api.crc.testing:6443".
…
1000650000/10000
```

Aralık değeri örnektir. `ENV-00`'da bu adımı atlayın; ikinci komutu kendi projenizle çalıştırabilirsiniz (`oc get namespace` izniniz yoksa `Forbidden` normaldir).

#### Adım 2 — İsteği gönderin ve HTTP çağrısını görün

```bash
oc create deployment journey --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080 -n "$PROJECT" -v=6 2>&1 | grep -E 'POST|deployment'
```

**Açıklama:**

- `oc create deployment journey --image=… --port=8080`: `journey` adlı bir Deployment oluşturur; container port'u 8080'dir. Image kursun M04–M08 lablarında kullandığı UBI 10 httpd image'ıdır (`versions.yaml`).
- `-v=6`: `oc`'nin yaptığı her HTTP isteğini, adresini ve yanıt kodunu log olarak yazar. Bu loglar standart hataya (stderr) gider; `2>&1` onları standart çıktıya yönlendirir ki `grep` görebilsin.
- `grep -E 'POST|deployment'`: Yalnızca oluşturma isteğini ve sonuç satırını bırakır.

**Örnek çıktı:**

```text
I1208 10:15:02.123456   12345 round_trippers.go:…] "Response" verb="POST" url="https://api.crc.testing:6443/apis/apps/v1/namespaces/m09-ayse/deployments?fieldManager=kubectl-create&fieldValidation=Strict" status="201 Created" milliseconds=31
deployment.apps/journey created
```

Log satırının biçimi `oc` sürümüne göre değişir (`round_trippers.go` satırı yapılandırılmış veya düz metin olabilir); **doğrulanmalı**. Aradığınız üç bilgi her biçimde vardır: fiil (`POST`), yol (`/apis/apps/v1/namespaces/<proje>/deployments`) ve yanıt (`201 Created`).

**Doğrulama:** `evidence.md`'ye 1. durak için şu satırı yazın: fiil, API yolu, yanıt kodu. Yol hangi API grubunu ve sürümünü gösteriyor (README 5.5)? `201 Created` geldiği anda container çalışıyor muydu?

> **İpucu:** Gerçek bir sınıfta bu adımı iki terminalle yapın: birinde önceden `oc get events -n "$PROJECT" -w` çalışsın, diğerinde `oc create …`. Olayların akışını canlı görürsünüz. `-w` (watch) çıktısından `Ctrl+C` ile çıkın.

#### Adım 3 — Service ekleyin ve Pod'un hazır olmasını bekleyin

```bash
oc expose deployment journey --port=8080 -n "$PROJECT"
oc rollout status deployment/journey -n "$PROJECT" --timeout=180s
```

**Açıklama:**

- `oc expose deployment journey --port=8080`: Deployment'ın Pod'larını seçen bir `ClusterIP` Service oluşturur (M04).
- `oc rollout status … --timeout=180s`: Deployment'ın Pod'ları hazır olana kadar bekler; 180 saniyede olmazsa hata verir. İlk image çekimi bu sürenin çoğunu alır.

**Örnek çıktı:**

```text
service/journey exposed
deployment "journey" successfully rolled out
```

#### Adım 4 — Denetleyici zinciri ve event sırası

```bash
oc get deployment,replicaset,pod -l app=journey -n "$PROJECT" -o wide
POD=$(oc get pod -l app=journey -n "$PROJECT" -o jsonpath='{.items[0].metadata.name}')
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{.metadata.ownerReferences[0].kind}{"/"}{.metadata.ownerReferences[0].name}{"  node="}{.spec.nodeName}{"\n"}'
oc get events -n "$PROJECT" --field-selector involvedObject.name="$POD" --sort-by=.lastTimestamp -o custom-columns='REASON:.reason,FROM:.source.component,MESSAGE:.message'
```

**Açıklama:**

- `-l app=journey`: `oc create deployment` her nesneye `app=journey` etiketini koyar; üç türü tek komutla listelersiniz.
- `POD=$(…)`: İlk Pod'un adını değişkene alır.
- `{.metadata.ownerReferences[0]…}`: Pod'un sahibi bir ReplicaSet'tir; ReplicaSet'in sahibi de Deployment'tır. Bu zinciri kube-controller-manager kurdu (5. durak). `{.spec.nodeName}`: scheduler'ın yazdığı node (6. durak).
- `oc get events --field-selector involvedObject.name="$POD"`: Yalnızca bu Pod'un olaylarını gösterir. `FROM` sütunu olayı hangi bileşenin yazdığını söyler: `Scheduled` → scheduler; `Pulling`, `Pulled`, `Created`, `Started` → kubelet. `AddedInterface` gibi ağ olayları da görebilirsiniz.

**Örnek çıktı:**

```text
NAME                      READY   UP-TO-DATE   AVAILABLE   AGE   CONTAINERS   IMAGES                                            SELECTOR
deployment.apps/journey   1/1     1            1           60s   httpd-24     registry.access.redhat.com/ubi10/httpd-24:10.3    app=journey
NAME                                 DESIRED   CURRENT   READY   AGE
replicaset.apps/journey-6d8f7c9b5d   1         1         1       60s
NAME                           READY   STATUS    RESTARTS   AGE   IP            NODE
pod/journey-6d8f7c9b5d-x7k2p   1/1     Running   0          60s   10.217.0.85   crc
ReplicaSet/journey-6d8f7c9b5d  node=crc
REASON           FROM                MESSAGE
Scheduled        default-scheduler   Successfully assigned m09-ayse/journey-6d8f7c9b5d-x7k2p to crc
AddedInterface   multus              Add eth0 [10.217.0.85/23] from ovn-kubernetes
Pulling          kubelet             Pulling image "registry.access.redhat.com/ubi10/httpd-24:10.3"
Pulled           kubelet             Successfully pulled image …
Created          kubelet             Container created
Started          kubelet             Container started
```

Bütün değerler örnektir. `Created` ve `Started` olaylarının ileti metni Kubernetes 1.35/1.36 kubelet'inin biçimidir (`Container created`, `Container started`; eski sürümler `Created container <ad>` yazardı). `FROM` sütunundaki bileşen adları ve `AddedInterface` olayı provada gözlenecek.

**Doğrulama:** `evidence.md`'ye 5., 6. ve 7. duraklar için kanıt satırlarını yazın. `Scheduled` olayını kim yazdı, `Started` olayını kim?

#### Adım 5 — Admission'ın Pod'a bıraktığı izler

Siz yalnızca image ve port yazdınız. Pod'a başka neler eklendi?

```bash
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{"scc="}{.metadata.annotations.openshift\.io/scc}{"\nlimit-ranger="}{.metadata.annotations.kubernetes\.io/limit-ranger}{"\nrunAsUser="}{.spec.containers[0].securityContext.runAsUser}{"\nresources="}{.spec.containers[0].resources}{"\nserviceAccount="}{.spec.serviceAccountName}{"\n"}'
oc get deployment journey -n "$PROJECT" -o jsonpath='{.spec.template.spec.containers[0].securityContext}{"|"}{.spec.template.spec.containers[0].resources}{"\n"}'
```

**Açıklama:**

- İlk komut Pod'dan beş alanı okur:
  - `openshift.io/scc`: SCC admission eklentisinin Pod için seçtiği SCC. `hostUsers: false` yazmayan bu Pod `restricted-v2` alır; `restricted-v3` yalnızca `hostUsers: false` isteyen Pod'lara uygulanır (README 5.7 notu, kaynak koddan doğrulandı).
  - `kubernetes.io/limit-ranger`: Projede bir `LimitRange` varsa `LimitRanger` eklentisinin hangi değerleri eklediği. `ENV-01`'de şimdilik boş olması beklenir (projede `LimitRange` yok); Bölüm B'de dolduracaksınız. `ENV-00`'da dolu gelir.
  - `runAsUser`: SCC eklentisinin projenin UID aralığından atadığı kullanıcı kimliği. Adım 1'deki aralıkla karşılaştırın.
  - `resources`: Container'ın kaynak istekleri ve sınırları.
  - `serviceAccountName`: `ServiceAccount` eklentisinin eklediği servis hesabı (`default`).
- İkinci komut aynı alanları **Deployment'ın şablonunda** okur. Şablonda boş olup Pod'da dolu olan her alan, Pod oluşturulurken admission tarafından eklenmiştir.

**Örnek çıktı (`ENV-01`):**

```text
scc=restricted-v2
limit-ranger=
runAsUser=1000650000
resources={}
serviceAccount=default
|{}
```

**Örnek çıktı (`ENV-00` Sandbox):**

```text
scc=restricted-v2
limit-ranger=LimitRanger plugin set: cpu, memory request for container httpd-24; cpu, memory limit for container httpd-24
runAsUser=1001234567
resources={"limits":{"cpu":"…","memory":"…"},"requests":{"cpu":"…","memory":"…"}}
serviceAccount=default
|{}
```

Değerler örnektir. `kubernetes.io/limit-ranger` annotation'ının adı ve `LimitRanger plugin set:` ön eki Kubernetes kaynak kodundan doğrulandı; listenin tam metni **doğrulanmalı**.

**Doğrulama:** `evidence.md`'ye 3. durak (admission) için en az iki iz yazın: hangi alan, hangi eklenti ekledi, mutating mi validating mi (README 5.7)?

#### Adım 6 — Servis keşfi: Pod IP'si EndpointSlice'ta

```bash
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{.status.podIP}{"\n"}'
oc get endpointslices -n "$PROJECT" -l kubernetes.io/service-name=journey
```

**Açıklama:**

- `{.status.podIP}`: CNI'ın (OVN-Kubernetes) Pod sandbox oluşturulurken verdiği IP.
- `-l kubernetes.io/service-name=journey`: Service'e ait `EndpointSlice`'ları seçer. `ENDPOINTS` sütununda Pod'un IP'si görünmelidir; görünmesi Pod'un `Ready` olduğunu ve trafiğin artık ona gidebileceğini gösterir (son durak).

**Örnek çıktı:**

```text
10.217.0.85
NAME            ADDRESSTYPE   PORTS   ENDPOINTS     AGE
journey-abcde   IPv4          8080    10.217.0.85   2m
```

**Doğrulama:** `evidence.md`'ye 8. durağı yazın. `ENV-00`'da çalışıyorsanız Bölüm A burada biter; Temizlik bölümündeki Sandbox komutlarına geçin.

### Bölüm B — İki ret, iki farklı 403 (cluster-admin)

#### Adım 7 — `kubeadmin`'e geçin ve yetkilendirmeyi sorgulayın

```bash
oc login -u kubeadmin https://api.crc.testing:6443
oc auth can-i create deployments -n "$PROJECT" --as=developer
oc auth can-i list secrets -n openshift-etcd --as=developer
oc get secrets -n openshift-etcd --as=developer
```

**Açıklama:**

- `oc login -u kubeadmin …`: Parolayı `crc console --credentials` ile görün ve sorulduğunda yazın.
- `oc auth can-i FİİL KAYNAK -n NS`: "Bu işlemi yapabilir miyim?" sorusunu API sunucusunun yetkilendirme katmanına sorar; `yes` veya `no` yazar. İşlemi yapmaz.
- `--as=developer`: İsteği `developer` kullanıcısı **adına** yapar (kimliğe bürünme, impersonation). Bunu yalnızca cluster-admin gibi yetkili kullanıcılar yapabilir; başka bir kullanıcının ne görebildiğini sınamanın güvenli yoludur.
- `oc get secrets -n openshift-etcd --as=developer`: İsteği gerçekten gönderir; yetkilendirme (2. durak) reddeder ve istek admission'a hiç ulaşmaz.

**Örnek çıktı:**

```text
yes
no
Error from server (Forbidden): secrets is forbidden: User "developer" cannot list resource "secrets" in API group "" in the namespace "openshift-etcd"
```

İleti biçimi Kubernetes RBAC reddinin standart biçimidir; tam metin örnektir.

**Doğrulama:** `evidence.md`'ye 2. durak (yetkilendirme) için `can-i` çıktılarını ve ret iletisini yazın. İletide hangi kelimeler "bu bir RBAC reddidir" diyor?

#### Adım 8 — Admission kuralı değişince Pod değişir (mutating)

Projenize bir `LimitRange` ekleyeceksiniz. Bu tür proje kurallarını cluster yöneticisi koyar: belgeye göre proje `admin`'i projedeki her kaynağı değiştirebilir ama kotayı değiştiremez (`rbac-overview.adoc`). `LimitRange` için de durum aynıdır: Kubernetes'in varsayılan rolleri `limitranges` ve `resourcequotas`'ı proje rollerine yalnızca okuma izniyle verir, OpenShift'in ek rolleri de yazma izni eklemez (Kubernetes `release-1.35` ve `openshift-apiserver` `release-4.22` bootstrap politikası). Bu yüzden `kubeadmin` kullanırsınız. `LimitRange`'in ayrıntıları M10-A'dadır; burada yalnızca admission'daki etkisini görürsünüz.

```bash
oc apply -n "$PROJECT" -f - <<'EOF'
apiVersion: v1
kind: LimitRange
metadata:
  name: m09-limits
spec:
  limits:
  - type: Container
    defaultRequest:        # added to containers that set no requests
      cpu: 50m
      memory: 64Mi
    default:               # added to containers that set no limits
      cpu: 200m
      memory: 256Mi
    max:                   # validating: larger limits are rejected
      cpu: 500m
      memory: 512Mi
EOF
oc rollout restart deployment/journey -n "$PROJECT"
oc rollout status deployment/journey -n "$PROJECT" --timeout=180s
POD=$(oc get pod -l app=journey -n "$PROJECT" --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{"limit-ranger="}{.metadata.annotations.kubernetes\.io/limit-ranger}{"\nresources="}{.spec.containers[0].resources}{"\n"}'
oc get deployment journey -n "$PROJECT" -o jsonpath='{"template resources="}{.spec.template.spec.containers[0].resources}{"\n"}'
```

**Açıklama:**

- `oc apply -n … -f - <<'EOF' … EOF`: YAML'ı dosya yerine doğrudan komut satırından (standart girdiden, `-f -`) uygular. `'EOF'` tırnaklı yazıldığı için kabuk YAML içindeki karakterleri değiştirmez.
- `apiVersion: v1`, `kind: LimitRange`: `LimitRange` çekirdek API grubundadır.
  - `defaultRequest` / `default`: Kaynak yazmayan container'lara **eklenecek** istek ve sınır (mutating evre).
  - `max`: Container'ın sınırı bundan büyük olamaz (validating evre; Adım 9).
- `oc rollout restart`: Deployment'ın Pod'larını yeniden oluşturur. **Deployment'ı değiştirmedik**; yalnızca yeni Pod'lar admission'dan yeniden geçecek.
- `--sort-by=.metadata.creationTimestamp` ve `{.items[-1:].metadata.name}`: Pod'ları oluşturulma zamanına göre sıralar ve **en yenisini** (listenin son elemanını) seçer. Eski Pod kapanırken (`Terminating`) listede birkaç saniye daha görünebilir ve container'ları durana kadar `status.phase` değeri hâlâ `Running`'dir; bu yüzden `--field-selector=status.phase=Running` eski Pod'u dışlamaz ve `limit-ranger` alanı boş görünebilir.
- Son iki komut yeni Pod'daki ve Deployment şablonundaki `resources` alanlarını karşılaştırır.

**Örnek çıktı:**

```text
limitrange/m09-limits created
deployment.apps/journey restarted
deployment "journey" successfully rolled out
limit-ranger=LimitRanger plugin set: cpu, memory request for container httpd-24; cpu, memory limit for container httpd-24
resources={"limits":{"cpu":"200m","memory":"256Mi"},"requests":{"cpu":"50m","memory":"64Mi"}}
template resources={}
```

**Doğrulama:** `evidence.md`'ye yazın: Deployment şablonu aynı kaldı (`{}`), Pod değişti. Bunu hangi admission eklentisi, hangi evrede yaptı?

#### Adım 9 — Admission reddi (validating)

`max` sınırını aşan bir Pod oluşturmayı deneyin. İsteği `developer` **adına** gönderirsiniz; nedeni için aşağıdaki açıklamaya bakın.

```bash
oc apply -n "$PROJECT" --as=developer -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: too-big
spec:
  containers:
  - name: app
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sleep", "3600"]
    resources:
      limits:
        cpu: "1"           # above the LimitRange max of 500m
        memory: 128Mi
EOF
oc get pod too-big -n "$PROJECT"
```

**Açıklama:**

- İstek yetkilendirmeden geçer (`developer` projesinin `admin`'idir; Adım 7'deki `yes`) ama admission'ın validating evresinde `LimitRanger` reddeder. Nesne etcd'ye **yazılmaz**; ikinci komut `NotFound` döner.
- `--as=developer`: SCC eklentisi Pod'u isteği yapan kullanıcıya göre değerlendirir. Belgeye göre cluster-admin'in SCC kümesinde `anyuid` önceliklidir; `kubeadmin` ile doğrudan oluşturulan ve `runAsUser` vermeyen bir Pod bu yüzden `anyuid` alır ve sıradan bir kullanıcının Pod'u gibi davranmaz (README 5.7 notu; provada gözlenecek). Bu adımda ret `LimitRanger`'dan geldiği için sonuç değişmez, ama alışkanlık olarak doğrudan Pod denemelerini gerçek kullanıcı adına yapın.

**Örnek çıktı:**

```text
Error from server (Forbidden): error when creating "STDIN": pods "too-big" is forbidden: maximum cpu usage per Container is 500m, but limit is 1
Error from server (NotFound): pods "too-big" not found
```

İletinin `maximum cpu usage per Container is …, but limit is …` kısmı Kubernetes `LimitRanger` kaynak kodundaki şablondur; tam metin örnektir.

**Doğrulama:** `evidence.md`'ye iki 403 iletisini alt alta yazın ve tabloyu doldurun:

| | Adım 7 | Adım 9 |
|---|---|---|
| Durak | | |
| İletideki ayırt edici ifade | | |
| Nesne etcd'ye yazıldı mı? | | |

> **İpucu — Admission'ı nesne oluşturmadan sınamak:** `oc apply --dry-run=server -f …` isteği admission dahil bütün yoldan geçirir ama etcd'ye yazmaz. Bir manifest'in reddedilip reddedilmeyeceğini önceden görmenin güvenli yoludur (M04).

### Bölüm C — Aynı container, node'un gözünden (cluster-admin)

#### Adım 10 — `crictl` ile container'ı bulun

```bash
NODE=$(oc get pod "$POD" -n "$PROJECT" -o jsonpath='{.spec.nodeName}')
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{.metadata.uid}{"\n"}{.status.containerStatuses[0].containerID}{"\n"}'
oc debug node/"$NODE" -- chroot /host sh -c "crictl pods --namespace $PROJECT --name journey; crictl ps --namespace $PROJECT"
```

**Açıklama:**

- `NODE=$(…)`: Pod'un çalıştığı node (OpenShift Local'da tek node).
- `{.metadata.uid}`: Pod'un API'deki benzersiz kimliği. `{.status.containerStatuses[0].containerID}`: kubelet'in API'ye bildirdiği container kimliği, `cri-o://<64 karakter>` biçiminde.
- `oc debug node/"$NODE" -- chroot /host sh -c "…"`: Node'da `crictl`'i çalıştırır. Dış tırnak çift tırnak olduğu için `$PROJECT` sizin terminalinizde açılır ve node'a proje adı olarak gider.
  - `crictl pods --namespace … --name journey`: Bu projedeki ve adı `journey` içeren **Pod sandbox**'larını listeler.
  - `crictl ps --namespace …`: Bu projedeki çalışan **container**'ları listeler. `CONTAINER` sütunu kimliğin ilk 13 karakteridir; `POD ID` sütunu sandbox kimliğidir.

**Örnek çıktı:**

```text
3f9c2b1e-7a4d-4c8e-9b2f-1d6e5a4c3b2a
cri-o://8e1f0a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f
Temporary namespace openshift-debug-xxxxx is created for debugging node...
Starting pod/crc-debug-xxxxx, command was: chroot /host sh -c crictl pods --namespace m09-ayse --name journey; crictl ps --namespace m09-ayse
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
POD ID          CREATED         STATE   NAME                       NAMESPACE   ATTEMPT   RUNTIME
a1b2c3d4e5f6a   3 minutes ago   Ready   journey-7f9d8c6b4e-q2w3e   m09-ayse    0         (default)
CONTAINER       IMAGE           CREATED         STATE     NAME       ATTEMPT   POD ID          POD                        NAMESPACE
8e1f0a2b3c4d5   …               3 minutes ago   Running   httpd-24   0         a1b2c3d4e5f6a   journey-7f9d8c6b4e-q2w3e   m09-ayse

Removing debug pod ...
Temporary namespace openshift-debug-xxxxx was removed.
```

Sütunlar `crictl` sürümüne göre değişebilir; değerler örnektir. `Temporary namespace …` satırları yalnızca etkin projede Pod Security `enforce=privileged` etiketi yoksa görünür; `oc`'nin kendi iletileri standart hataya (stderr) gider.

**Doğrulama:** `evidence.md`'ye 7. durak için node kanıtını yazın: `oc`'nin `containerID`'sinin ilk 13 karakteri `crictl ps`'teki `CONTAINER` ile aynı mı? Sandbox satırı (`crictl pods`) ile container satırı (`crictl ps`) neden ayrı listeleniyor (README 5.10)?

#### Adım 11 (isteğe bağlı) — Denetim günlüğünde isteğiniz

Adım 2'deki oluşturma isteği API sunucusunun denetim günlüğüne (audit log) yazıldı. Ona tek bir bakış atın. Denetim günlüğünün ayrıntısı M33-A'dadır.

```bash
oc adm node-logs "$NODE" --path=kube-apiserver/audit.log | grep '"resource":"deployments"' | grep "\"namespace\":\"$PROJECT\"" | grep '"verb":"create"' | head -1 | cut -c1-400
```

**Açıklama:**

- `oc adm node-logs NODE --path=kube-apiserver/audit.log`: Node'daki `/var/log/kube-apiserver/audit.log` dosyasını API üzerinden okur. Dosya **çok büyüktür**; çıktıyı mutlaka filtreleyin.
- `grep … | grep … | grep …`: Yalnızca bu projedeki `deployments` kaynağına yapılan `create` isteklerini bırakır. `head -1` ilkini, `cut -c1-400` satırın ilk 400 karakterini gösterir.
- Kaydın `user.username` alanı isteği kimin yaptığını, `annotations` içindeki `authorization.k8s.io/decision` yetkilendirme kararını gösterir.

**Örnek çıktı:**

```text
{"kind":"Event","apiVersion":"audit.k8s.io/v1","level":"Metadata","auditID":"…","stage":"ResponseComplete","requestURI":"/apis/apps/v1/namespaces/m09-ayse/deployments?fieldManager=kubectl-create…","verb":"create","user":{"username":"developer",…
```

Kayıt biçimi OpenShift'in denetim günlüğü belgesindeki örnekle aynıdır; değerler örnektir. `--path=kube-apiserver/<dosya>` yolu belgeyle doğrulandı (`nodes-nodes-audit-log-basic-viewing.adoc`); tek node'da çıktının başına node adı eklenmez. OpenShift Local'daki denetim profili **doğrulanmalı**.

> **Uyarı:** Denetim günlüğü kullanıcı adları, kaynak IP'leri ve istek yolları içerir. `evidence/` altına kaydetmeden önce IP adreslerini ve kişisel adları yer tutucuyla değiştirin.

## Sonuç Doğrulaması

`~/m09/lab-09-02/evidence.md` dosyanızda README 5.6'daki kanıt tablosunun 8 satırı dolu olmalı:

| # | Durak | Kanıt (komut → ilgili satır) | Adım |
|---|---|---|---|
| 1 | İstemci → API | `-v=6` `POST … 201 Created` | 2 |
| 2 | Yetkilendirme | `oc auth can-i` `yes`/`no` + RBAC reddi | 7 |
| 3 | Admission | `openshift.io/scc`, `runAsUser`, `kubernetes.io/limit-ranger` + `LimitRanger` reddi | 5, 8, 9 |
| 4 | etcd'ye yazma | `201 Created`; Adım 9'da `NotFound` (yazılmadı) | 2, 9 |
| 5 | Denetleyiciler | Pod → ReplicaSet sahipliği | 4 |
| 6 | Scheduler | `Scheduled` event'i, `nodeName` | 4 |
| 7 | kubelet + CRI-O | `Pulled → Created → Started`; `crictl ps` ile aynı container kimliği | 4, 10 |
| 8 | Servis keşfi | `EndpointSlice`'ta Pod IP'si | 6 |

- [ ] 8 satırın her biri kendi çıktınızdan bir satır içeriyor (`ENV-00`'da yalnızca 1, 3, 5, 6, 7 (event), 8).
- [ ] İki 403 iletisinin farkı tabloda yazılı.
- [ ] Dosyada token, parola yok; `-v=6`'dan yüksek log yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Adım 2'de `grep` hiçbir şey göstermiyor | `-v=6` logları stderr'e gidiyor, `2>&1` unutuldu | Komutu `2>&1` ile birlikte aynen kopyalayın |
| `Error from server (AlreadyExists)` | Lab daha önce yarıda kaldı | Temizlik bölümünü uygulayıp baştan başlayın veya `oc delete deployment,service journey -n "$PROJECT"` |
| `oc rollout status` zaman aşımı | Image çekilemiyor (`ErrImagePull`) veya UBI 10 için işlemci desteği yok | `oc describe pod -l app=journey -n "$PROJECT"`; image `x86-64-v3` ister, eski işlemcide `registry.access.redhat.com/ubi9/httpd-24:9.8` kullanın (`versions.yaml`) |
| Adım 8'de `limitranges is forbidden` | `developer` ile çalıştırıldı | `oc login -u kubeadmin …` |
| Adım 9'da Pod **oluşturuldu** | `LimitRange` uygulanmadı veya yanlış projede | `oc get limitrange -n "$PROJECT"`; sonra `oc delete pod too-big -n "$PROJECT"` |
| Adım 9'da `cannot impersonate` | `kubeadmin` değil `developer` ile çalıştırıldı | `oc whoami` → `kubeadmin` olmalı (gerçek kurulumda `kube:admin`) |
| Adım 10'da `crictl` boş liste | `PROJECT` veya `NODE` değişkeni boş | `echo "$PROJECT $NODE"`; ön kontroldeki satırları tekrar çalıştırın |
| Adım 10'da `crictl: command not found` | `chroot /host` yazılmadı | Komutu `-- chroot /host sh -c "…"` ile aynen kullanın |
| Sandbox'ta `Forbidden` | Bölüm B/C Sandbox'ta yapılamaz | Yalnızca Bölüm A |

## Temizlik

**`ENV-01`:** Projeyi (içindeki Deployment, Service, `LimitRange` ile birlikte) silin ve silindiğini doğrulayın.

```bash
oc delete project "$PROJECT"
oc get project "$PROJECT" 2>&1 | grep -E 'NotFound|not found|Terminating' || echo "project still exists"
oc get namespaces | grep openshift-debug || echo "no debug namespaces left"
```

**Açıklama:**

- `oc delete project`: Projeyi ve içindeki bütün nesneleri siler. Silme birkaç saniye `Terminating` durumunda kalabilir.
- İkinci satır `NotFound` veya `Terminating` görürse silmenin başladığını kabul eder; birkaç saniye sonra tekrar çalıştırdığınızda `NotFound` görmelisiniz.
- Üçüncü satır `oc debug`'ın açmış olabileceği geçici namespace'lerin kalmadığını denetler.
- Bu lab cluster kapsamlı hiçbir nesne oluşturmadı.

**`ENV-00` Sandbox:** Projeyi silemezsiniz; yalnızca oluşturduğunuz nesneleri silin:

```bash
oc delete deployment,service journey -n "$PROJECT"
oc get all -l app=journey -n "$PROJECT"
```

**Açıklama:** İkinci komut `No resources found` yazmalıdır.

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge

1. **Kota da bir admission eklentisidir:** Projenize `pods: "1"` sınırlı bir `ResourceQuota` ekleyin (cluster-admin) ve `oc scale deployment/journey --replicas=2` çalıştırın. İkinci Pod neden oluşmadı? Hata iletisini **nerede** buldunuz (komut çıktısında mı, bir nesnenin event'lerinde mi)? Bu, Adım 9'daki doğrudan Pod reddinden neden farklı görünüyor?
2. **`--dry-run=server` ile `--dry-run=client` farkı:** Adım 9'daki manifest'i iki kipte de deneyin. Hangisi reddedildi, neden?
3. **4.22'de farklı mı?** İki sürümde de cluster'ınız varsa Adım 5'i tekrarlayın: seçilen SCC ve Pod'un `securityContext` alanları aynı mı?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Bölüm A ~20 dk (image çekimi dahil değil), Bölüm B ~12 dk, Bölüm C ~6 dk, kanıt tablosu ~4 dk. Adım 11 atlanabilir.
- **Demo D3 ile birleştirin:** Bölüm A'dan önce iki terminalli demo (`oc get events -w` + `oc create … -v=6`) yapılırsa öğrenciler Adım 2–4'ü daha hızlı tamamlar.
- **Vurgulanacak noktalar:** (1) `201 Created` geldiğinde henüz hiçbir container çalışmıyor. (2) Deployment şablonu boşken Pod'un dolu olması = admission. (3) İki 403'ün farkı iletide: `cannot … resource` (RBAC) ↔ `maximum … usage` (admission). (4) Aynı container, iki göz: `oc` ve `crictl`.
- **Takılma noktaları:** `-v=6` çıktısının stderr'e gitmesi; `PROJECT`/`NODE`/`POD` değişkenlerinin yeni terminalde kaybolması; Adım 8'i `developer` ile çalıştırmak; `crictl pods` satırını container sanmak.
- **Güvenlik:** Öğrencilerin `-v=8` veya `-v=9` denemesini ve `oc whoami -t` çıktısını ekran görüntüsüne almasını engelleyin. `evidence/` kaydında IP'ler yer tutucuyla değiştirilmeli.
- **Sınıf ortamı:** Bölüm A paylaşımlı bir cluster'da her öğrencinin kendi projesinde yapılabilir; Bölüm B ve C cluster-admin istediği için paylaşımlı cluster'da yalnızca eğitmen demosudur. Sandbox kullanan öğrenciler Bölüm B ve C'yi eğitmenin ekranından izler.
- Model kanıt tablosu ve challenge yanıtları: `instructor/challenge-solutions.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14; Bölüm A için `ENV-00`) |
| Kanıt | — (`evidence/LAB-09-02/` henüz yok) |
| Statik kontrol | `LimitRange` manifest'i `v1` API'sine göre yazıldı; `--dry-run=server` ile denenmedi |
| Gözlenmeli | `-v=6` log biçimi; event `FROM` değerleri; `kubernetes.io/limit-ranger` tam metni; `kubeadmin`'in doğrudan oluşturduğu Pod'a seçilen SCC (belgeye göre `anyuid`); `crictl pods/ps --namespace` çıktı sütunları; OpenShift Local'da denetim profili; Sandbox'taki `LimitRange` değerleri. Kaynaktan kapatıldı (2026-12-08): `restricted-v2` seçimi; kubelet olay metinleri; proje `admin`'inin `LimitRange` yazamaması; `--path=kube-apiserver/audit.log` yolu |

## Kaynaklar

- İstek yolu (authn → authz → admission): <https://kubernetes.io/docs/concepts/security/controlling-access/> — 2026-12-08
- Admission evreleri: <https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/> — 2026-12-08
- OpenShift varsayılan admission eklentileri: `openshift-docs` `enterprise-5.0` → `modules/admission-plug-ins-default.adoc` (4.22 aynı) — 2026-12-08
- `LimitRanger` annotation'ı ve ileti şablonları: `kubernetes/kubernetes` `release-1.35` → `plugin/pkg/admission/limitranger/admission.go` — 2026-12-08
- Denetim günlüğü okuma ve filtreleme: `security/audit-log-view.adoc`, `modules/nodes-nodes-audit-log-basic-viewing.adoc`, `modules/security-audit-log-filtering.adoc` — 2026-12-08
- `crictl pods/ps` bayrakları (`--namespace`, `--name`, `--pod`): `kubernetes-sigs/cri-tools` → `cmd/crictl/sandbox.go`, `cmd/crictl/container.go` — 2026-12-08
- `oc debug` iletileri: `openshift/oc` `release-4.22` → `pkg/cli/debug/debug.go` — 2026-12-08
