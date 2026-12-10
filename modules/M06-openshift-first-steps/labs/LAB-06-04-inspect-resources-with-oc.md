# LAB-06-04 — `oc` ile Kaynakları İnceleme

Bu labda küçük bir uygulamayı (iki container'lı bir Deployment, bir Service, bir ConfigMap ve sürekli çöken bir Pod) projenize koyar, sonra sekiz soruyu yalnızca `oc` komutlarıyla yanıtlarsınız: Pod nerede çalışıyor, hangi image, kaç kopya hazır, Service kime gidiyor, son olay ne, container hangi kullanıcıyla çalışıyor, çöken container ne yazdı, bir alanın anlamı ne?

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox'ı veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `oc get` (`-o wide`, `-o yaml`, `-o jsonpath`, `-o custom-columns`, `-l`, `-w`), `oc describe`, `oc logs` (`-c`, `--previous`, `-f`), `oc exec`, `oc rsh`, `oc explain`, `oc api-resources`, `oc get events` ve `oc status` ile bir projenin durumunu **inceleyebileceksiniz**.
- `oc get all`'ın hangi türleri kapsamadığını **gösterebileceksiniz**.
- Bir Pod'un çalıştığı node'u görebildiğiniz hâlde node'un kendisini neden göremediğinizi **açıklayabileceksiniz** (Sandbox).

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 5 dk (image'ların ilk çekilmesi dahil) · **Uygulama:** 25 dk · **Temizlik:** 3 dk · challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.5 (`oc` ile `kubectl`) ve 5.6 (kaynakları inceleme) bölümlerini okudunuz.
- [ ] LAB-06-02: `oc` kurulu ve girişlisiniz. LAB-06-03: proje kavramı.
- [ ] M04'teki teşhis sırası: get → describe → logs → events.
- [ ] Ön kontrol:

```bash
oc whoami
oc whoami --show-server
oc project -q
```

**Açıklama:** ENV-00'da Sandbox kullanıcınızı, Sandbox API adresini ve `<KULLANICI>-dev` projesini; ENV-01'de `developer`'ı ve `https://api.crc.testing:6443`'ü görmelisiniz.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | `oc get nodes` reddedilir (bilerek sorulur, S1). Projede `LimitRange` olduğu için Pod'lar varsayılan istek/limit alır (S8). Image'lar `registry.k8s.io` ve `registry.access.redhat.com`'dan çekilir. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Adım 0'da `lab06-inspect` projesi oluşturulur ve temizlikte silinir. Projede `LimitRange` yoktur; S8'in yanıtı Sandbox'tan farklıdır. Node adı `crc`. VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Aynı. |

## Senaryo

Bir projeye bakmanız istendi. İçinde bir web uygulaması (`inspect-web`), onun Service'i, bir yapılandırma ConfigMap'i ve "bir türlü ayakta kalmayan" bir Pod (`crashy`) var. Önce bunları kendiniz oluşturacak, sonra hiçbir şey bilmiyormuş gibi yalnızca `oc` ile soruşturacaksınız.

```mermaid
flowchart LR
    S["Service inspect-web<br/>:80 → 8080"] --> P1["Pod inspect-web-…<br/>web (agnhost) + helper (ubi-minimal)"]
    S --> P2["Pod inspect-web-…"]
    D["Deployment inspect-web<br/>replicas 2"] --> P1
    D --> P2
    CM["ConfigMap inspect-config"]
    C["Pod crashy<br/>20 sn sonra çıkar → CrashLoopBackOff"]
```

Oluşturulacaklar (hepsinde `course-lab=lab-06-04` etiketi): `inspect-web` Deployment'ı (2 kopya, 2 container), `inspect-web` Service'i, `inspect-config` ConfigMap'i, `crashy` Pod'u; ENV-01'de `lab06-inspect` projesi; yerelde `~/m06/lab-06-04/inspect.yaml`. Temizlikte hepsi silinir.

---

## Adımlar

### Adım 0 — Projeyi hazırlayın

**ENV-00:** Kendi projenizde kalın; `inspect-web`, `crashy` veya `inspect-config` adlı nesne olmadığını kontrol edin:

```bash
oc get deployment,service,pod,configmap -l course-lab=lab-06-04
```

**ENV-01:**

```bash
oc new-project lab06-inspect --display-name="LAB-06-04 Inspect"
oc project -q
```

**Açıklama:** ENV-00'da komut `No resources found` yazmalıdır; yazmıyorsa önce bu labın Temizlik bölümünü uygulayın. ENV-01'de yeni proje oluşturur ve sizi oraya geçirir.


![LAB-06-04 Adım 0: lab06-inspect projesini oluşturmak](images/LAB-06-04-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `developer`: Doğru kullanıcı (görüntüde `oc whoami` ve `--show-server` ön kontrolü de var).
2. **2 numaralı çerçeve** — `Now using project "lab06-inspect"`: Proje açıldı ve etkin oldu.
3. **3 numaralı çerçeve** — `oc project -q` → `lab06-inspect`: Sonraki komutlar bu projede çalışır.

**Doğrulama:** ENV-00: `No resources found`. ENV-01: `lab06-inspect`.

### Adım 1 — Uygulamayı oluşturun

```bash
mkdir -p ~/m06/lab-06-04
cd ~/m06/lab-06-04
cat > inspect.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: inspect-config
  labels:
    course-lab: lab-06-04
data:
  GREETING: "hello from M06"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: inspect-web
  labels:
    app: inspect-web
    course-lab: lab-06-04
spec:
  replicas: 2
  selector:
    matchLabels:
      app: inspect-web
  template:
    metadata:
      labels:
        app: inspect-web
        course-lab: lab-06-04
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
      - name: helper
        image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
        command: ["sh", "-c", "while true; do echo \"helper alive $(date -u +%H:%M:%S)\"; sleep 30; done"]
---
apiVersion: v1
kind: Service
metadata:
  name: inspect-web
  labels:
    app: inspect-web
    course-lab: lab-06-04
spec:
  selector:
    app: inspect-web
  ports:
  - name: http
    port: 80
    targetPort: 8080
---
apiVersion: v1
kind: Pod
metadata:
  name: crashy
  labels:
    app: crashy
    course-lab: lab-06-04
spec:
  containers:
  - name: main
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sh", "-c", "echo 'crashy: starting'; sleep 20; echo 'crashy: config file missing, exiting'; exit 1"]
EOF
oc apply -f inspect.yaml
```

**Açıklama:**

- `mkdir -p` ve `cd`: Lab dosyaları için bir dizin oluşturur ve oraya geçer.
- `cat > inspect.yaml <<'EOF' ... EOF`: Aradaki metni dosyaya yazar. `'EOF'` tırnaklı olduğu için `$(date ...)` gibi ifadeler kabukta **değil**, container'ın içinde çalışır.
- Dosya `---` ile ayrılmış dört nesne içerir:
  - `ConfigMap inspect-config`: Bir yapılandırma değeri. Kimse kullanmıyor; `oc get all`'ın kapsamını göstermek için var.
  - `Deployment inspect-web`: İki kopya; her Pod'da iki container: `web` (M04/M05'teki `agnhost`, 8080'de kendi Pod adını döndürür) ve `helper` (30 saniyede bir log satırı yazan küçük bir döngü).
  - `Service inspect-web`: 80 portunu Pod'ların 8080 portuna yönlendirir.
  - `Pod crashy`: 20 saniye sonra hata koduyla çıkan tek bir Pod. `restartPolicy` varsayılan olarak `Always` olduğu için kubelet onu yeniden başlatır ve bir süre sonra `CrashLoopBackOff` durumuna geçer.
- `oc apply -f inspect.yaml`: Dört nesneyi etkin projeye oluşturur.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
configmap/inspect-config created
deployment.apps/inspect-web created
service/inspect-web created
pod/crashy created
```

Sarı bir `would violate PodSecurity "restricted:latest"` uyarısı görebilirsiniz; hata değildir (M05). OpenShift Local 5.0.0 provasında bu uyarı çıkmadı.

Bir dakika bekleyip durumu izleyin:

```bash
oc get pods -l course-lab=lab-06-04 -w
```

**Açıklama:** `-w` değişiklikleri canlı yazar. `inspect-web` Pod'larının `2/2 Running` olmasını ve `crashy`'nin önce `Running`, sonra `Error`, sonra `CrashLoopBackOff` olmasını izleyin. Yaklaşık bir dakika sonra `Ctrl+C` ile çıkın. (Provada komut `timeout 100` ile 100 saniye sonra kendiliğinden durduruldu.)

![LAB-06-04 Adım 1: oc apply ve Pod'ları izlemek](images/LAB-06-04-adim-1.png)

**Görüntüde neye bakmalısınız?** (Görüntüde `oc apply` ve `-w` çıktısı birlikte.)

1. **1 numaralı çerçeve** — Dört nesne `created`.
2. **2 numaralı çerçeve** — İki `inspect-web` Pod'u yaklaşık 9 saniyede `2/2 Running`; hemen altında `crashy` 28. saniyede `Error` (20 saniyelik `sleep` ve `exit 1`).
3. **3 numaralı çerçeve** — `CrashLoopBackOff`: kubelet yeniden başlatmalar arasına artan bekleme koyuyor. Sonraki satırlarda `crashy`'nin `Running` ↔ `Error` arasında gidip geldiğini ve `RESTARTS`'ın arttığını görürsünüz.


**Doğrulama:** İki `inspect-web` Pod'u `2/2 Running`; `crashy` `RESTARTS` sütunu 1 veya daha fazla.

### Adım 2 — Genel resim ve `oc get all`'ın sınırı

```bash
oc status
oc get all -l course-lab=lab-06-04
oc get configmap -l course-lab=lab-06-04
```

**Açıklama:**

- `oc status`: Projenin özeti: Service'in hangi Deployment'a gittiği, kaç Pod'un hazır olduğu, sorunlu Pod'lar. `oc status --suggest` öneri ekler.
- `oc get all -l ...`: Etiketli Pod, Service, Deployment ve ReplicaSet'leri listeler. **ConfigMap listede yoktur.**
- `oc get configmap -l ...`: ConfigMap'in gerçekten var olduğunu gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Warning: apps.openshift.io/v1 DeploymentConfig is deprecated in v4.14+, unavailable no sooner than v6.0+
In project LAB-06-04 Inspect (lab06-inspect) on server https://api.crc.testing:6443

svc/inspect-web - 10.217.4.170:80 -> 8080
  deployment/inspect-web deploys registry.k8s.io/e2e-test-images/agnhost:2.68.0,registry.access.redhat.com/ubi10/ubi-minimal:10.3
    deployment #1 running for 2 minutes - 2 pods

pod/crashy runs registry.access.redhat.com/ubi10/ubi-minimal:10.3


1 warning, 1 info identified, use 'oc status --suggest' to see details.
Warning: apps.openshift.io/v1 DeploymentConfig is deprecated in v4.14+, unavailable no sooner than v6.0+
NAME                               READY   STATUS    RESTARTS      AGE
pod/crashy                         1/1     Running   3 (36s ago)   2m
pod/inspect-web-7b57f94d87-nmtqq   2/2     Running   0             2m
pod/inspect-web-7b57f94d87-znbw9   2/2     Running   0             2m

NAME                  TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
service/inspect-web   ClusterIP   10.217.4.170   <none>        80/TCP    2m

NAME                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/inspect-web   2/2     2            2           2m

NAME                                     DESIRED   CURRENT   READY   AGE
replicaset.apps/inspect-web-7b57f94d87   2         2         2       2m
NAME             DATA   AGE
inspect-config   1      2m
```

![LAB-06-04 Adım 2: oc status ve oc get all](images/LAB-06-04-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `DeploymentConfig is deprecated` uyarısı: `oc status` ve `oc get all`, eski `DeploymentConfig` türünü de sorguladığı için bu uyarıyı yazar. Sizin projenizle ilgili değildir; bu labda `DeploymentConfig` kullanılmıyor.
2. **2 numaralı çerçeve** — `svc/inspect-web - 10.217.4.170:80 -> 8080`: Service'in cluster içi adresi ve hedef portu; altında hangi Deployment'a gittiği ve kaç Pod çalıştığı.
3. **3 numaralı çerçeve** — `1 warning, 1 info identified`: `oc status` bulduğu sorunları özetler; ayrıntı için `oc status --suggest`.
4. **4 numaralı çerçeve** — `oc get all` aynı uyarıyla başlar. Bu anda `crashy` yeniden başlatılmış ve `Running` görünüyor; `RESTARTS 3` çöktüğünü ele veriyor.
5. **5 numaralı çerçeve** — `inspect-config` ConfigMap'i yalnızca ayrı komutla görünüyor: `oc get all` listesinde yok.

**Not — Zamanlama:** `crashy` 20 saniye çalışıp çöktüğü için baktığınız anda `Running`, `Error` veya `CrashLoopBackOff` görebilirsiniz. Bu provada `oc status` ana çıktısında "crash-looping" satırı görünmedi; ayrıntılar `oc status --suggest` ile alınır.

**Yorum:** `all` bir kaynak türü değil, bir kategoridir. ConfigMap, Secret ve PVC bu kategoride değildir (ders notu 5.6.1). Temizlikte bunu hatırlayacaksınız.

> **Uyarı — Yalnızca uyarı:** `Warning: apps.openshift.io/v1 DeploymentConfig is deprecated ...` satırı OpenShift 5.0'da `oc get all`, `oc status` ve `oc delete all` komutlarında her seferinde çıkar. Hata değildir; komut çalışmıştır.

**Doğrulama:** `oc get all` çıktısında ConfigMap yok; ayrı komutta var.

### Adım 3 — Sekiz soru

Aşağıdaki her soru için önce komutu çalıştırın, sonra yanıtı kendi cümlenizle **yanıt tablosuna** (Adım 4) yazın. Pod adları sizde farklıdır; komutlar Pod adını kendisi bulur.

Önce bir `inspect-web` Pod'unun adını değişkene alın:

```bash
POD=$(oc get pods -l app=inspect-web -o jsonpath='{.items[0].metadata.name}')
echo "$POD"
```

**Açıklama:** `-l app=inspect-web` yalnızca Deployment'ın Pod'larını seçer; `jsonpath='{.items[0].metadata.name}'` ilk Pod'un adını yazar; `POD=$(...)` bu adı değişkene koyar. Provada değer `inspect-web-7b57f94d87-nmtqq` idi; sizde farklıdır.

#### S1 — Pod'lar hangi node'da çalışıyor? O node'u görebiliyor musunuz?

```bash
oc get pods -l app=inspect-web -o wide
oc get pod "$POD" -o jsonpath='{.spec.nodeName}{"\n"}'
oc get nodes
oc get node "$(oc get pod "$POD" -o jsonpath='{.spec.nodeName}')"
```

**Açıklama:** `-o wide` `NODE` sütununu ekler; `jsonpath='{.spec.nodeName}'` yalnızca node adını yazar. Son iki komut node'un kendisini okumaya çalışır.

**Beklenen:** ENV-01'de tek node (`crc`) ve iki node komutu da çalışmaz, çünkü `developer` node okuyamaz. ENV-00'da Pod'lar Sandbox'ın worker node'larından birinde (ad `ip-10-0-...` benzeri olabilir) ve son iki komut `Forbidden`. Node adını Pod'un `spec` alanından öğrenmek ile node nesnesini okumak farklı yetkilerdir.

**Örnek çıktı (ENV-00, kısaltılmış):**

```text
NAME                           READY   STATUS    RESTARTS   AGE   IP            NODE                          NOMINATED NODE   READINESS GATES
inspect-web-5c9f7d8b6d-8wq2l   2/2     Running   0          3m    10.128.4.37   ip-10-0-151-23.ec2.internal   <none>           <none>
inspect-web-5c9f7d8b6d-vm4nz   2/2     Running   0          3m    10.131.2.18   ip-10-0-160-94.ec2.internal   <none>           <none>
ip-10-0-151-23.ec2.internal
Error from server (Forbidden): nodes is forbidden: User "<KULLANICI>" cannot list resource "nodes" in API group "" at the cluster scope
Error from server (Forbidden): nodes "ip-10-0-151-23.ec2.internal" is forbidden: User "<KULLANICI>" cannot get resource "nodes" in API group "" at the cluster scope
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); ENV-01):**

```text
NAME                           READY   STATUS    RESTARTS   AGE    IP            NODE   NOMINATED NODE   READINESS GATES
inspect-web-7b57f94d87-nmtqq   2/2     Running   0          2m1s   10.217.0.84   crc    <none>           <none>
inspect-web-7b57f94d87-znbw9   2/2     Running   0          2m1s   10.217.0.86   crc    <none>           <none>
crc
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
Error from server (Forbidden): nodes "crc" is forbidden: User "developer" cannot get resource "nodes" in API group "" at the cluster scope
```

![LAB-06-04 S1: Pod'un node'u ve node okuma yetkisi](images/LAB-06-04-adim-3-s1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki Pod'un satırları: `NODE` sütunu `crc`, `IP` sütununda Pod IP'leri (S4'te tekrar göreceksiniz).
2. **2 numaralı çerçeve** — `crc`: Node adını Pod'un `spec.nodeName` alanından okudunuz; bunun için node yetkisi gerekmez.
3. **3 numaralı çerçeve** — İki `Forbidden`: Listeleme (`list`) de tek node'u okuma (`get`) da reddedildi. Node adını bilmek, node nesnesini okuma yetkisi vermez.


#### S2 — Deployment hangi image'ları kullanıyor?

```bash
oc get deployment inspect-web -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{" => "}{.image}{"\n"}{end}'
```

**Açıklama:** `{range ...}{end}` listedeki her container için tekrar eder; her satıra container adını ve image'ını yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
web => registry.k8s.io/e2e-test-images/agnhost:2.68.0
helper => registry.access.redhat.com/ubi10/ubi-minimal:10.3
```

#### S3 — Kaç kopya isteniyor, kaçı hazır?

```bash
oc get deployment inspect-web
oc get deployment inspect-web -o jsonpath='{.spec.replicas} istendi, {.status.readyReplicas} hazır{"\n"}'
oc describe deployment inspect-web
```

**Açıklama:** `READY 2/2` hazır/istenen sayısıdır. jsonpath aynı bilgiyi `spec` (istenen) ve `status` (gerçek) alanlarından ayrı ayrı okur. `oc describe` `Replicas:` satırında `desired | updated | total | available | unavailable` dağılımını ve en altta Deployment olaylarını gösterir.

![LAB-06-04 S2 ve S3: image'lar ve kopya sayısı](images/LAB-06-04-adim-3-s2-s3.png)

**Görüntüde neye bakmalısınız?** (`oc describe` çıktısı kısaltıldı.)

1. **1 numaralı çerçeve** — `web => ...agnhost:2.68.0` ve `helper => ...ubi-minimal:10.3`: S2'nin yanıtı; her container'ın image'ı.
2. **2 numaralı çerçeve** — `inspect-web 2/2`: İki kopya istendi, ikisi hazır.
3. **3 numaralı çerçeve** — `2 istendi, 2 hazır`: Aynı bilgi `spec.replicas` ve `status.readyReplicas` alanlarından.
4. **4 numaralı çerçeve** — `Replicas: 2 desired | 2 updated | 2 total | 2 available | 0 unavailable`: `oc describe`'ın ayrıntılı dağılımı.


#### S4 — Service trafiği hangi Pod'lara gönderiyor?

```bash
oc get service inspect-web -o jsonpath='{.spec.selector}{"\n"}'
oc get endpointslices -l kubernetes.io/service-name=inspect-web
oc get pods -l app=inspect-web -o custom-columns=AD:.metadata.name,IP:.status.podIP
```

**Açıklama:** Service'in `selector`'ı hangi etiketli Pod'ları seçtiğini; `EndpointSlice` o anda hazır olan Pod IP'lerini gösterir (M04). Üçüncü komuttaki Pod IP'leri `EndpointSlice` listesindekilerle aynı olmalıdır. `crashy`'nin etiketi `app=crashy` olduğu için Service onu seçmez.

![LAB-06-04 S4: Service selector'ı, EndpointSlice ve Pod IP'leri](images/LAB-06-04-adim-3-s4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `{"app":"inspect-web"}`: Service yalnızca bu etiketi taşıyan Pod'ları seçer.
2. **2 numaralı çerçeve** — `EndpointSlice` `ENDPOINTS` sütunu `10.217.0.86,10.217.0.84`: Trafiğin gittiği hazır Pod IP'leri, port 8080.
3. **3 numaralı çerçeve** — Pod IP'leri: 2 numaralı çerçevedeki iki adresle aynı. `crashy` (`10.217.0.85`) listede yok.


#### S5 — Projedeki en son olay ne? `crashy` neden çöküyor?

```bash
oc get events --sort-by=.lastTimestamp | tail -n 8
oc describe pod crashy
```

**Açıklama:** `oc get events --sort-by=.lastTimestamp` olayları eskiden yeniye sıralar; `tail -n 8` son sekiz satırı gösterir. `crashy` için `BackOff` ("Back-off restarting failed container") olayları beklenir. `oc describe pod crashy` çıktısında `State`, `Last State: Terminated`, `Reason: Error`, `Exit Code: 1` ve `Restart Count` satırlarına bakın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); `oc describe pod crashy`, ilgili kısım):**

```text
    State:          Running
      Started:      Thu, 10 Dec 2026 12:32:55 +0000
    Last State:     Terminated
      Reason:       Error
      Exit Code:    1
    Ready:          True
    Restart Count:  3
...
Events:
  Type     Reason          Age                 From               Message
  ----     ------          ----                ----               -------
  Normal   Scheduled       2m2s                default-scheduler  Successfully assigned lab06-inspect/crashy to crc
  ...
  Warning  BackOff         38s (x2 over 73s)   kubelet            spec.containers{main}: Back-off restarting failed container main in pod crashy_lab06-inspect(<POD_UID>)
  Normal   Created         11s (x4 over 114s)  kubelet            spec.containers{main}: Container created
  Normal   Started         11s (x4 over 114s)  kubelet            spec.containers{main}: Container started
```

Provada `oc describe` tam bir yeniden başlatmanın hemen ardından çalıştığı için `State: Running` ve `Ready: True` göründü. Birkaç saniye sonra bakarsanız `State: Waiting`, `Reason: CrashLoopBackOff` görürsünüz. Asıl ipucu her iki durumda da `Last State: Terminated`, `Exit Code: 1` ve artan `Restart Count`'tur.

![LAB-06-04 S5: son olaylar ve crashy'nin describe çıktısı](images/LAB-06-04-adim-3-s5.png)

**Görüntüde neye bakmalısınız?** (Pod UID'si `<POD_UID>` ile maskelendi; `describe` çıktısı kısaltıldı.)

1. **1 numaralı çerçeve** — `Warning BackOff ... pod/crashy`: Projedeki son uyarı olayı; kubelet çöken container'ı bekleterek yeniden başlatıyor.
2. **2 numaralı çerçeve** — `Last State: Terminated`, `Reason: Error`, `Exit Code: 1`: Bir önceki container hata koduyla çıktı.
3. **3 numaralı çerçeve** — `Restart Count: 3`: Pod iki dakikada üç kez yeniden başlatıldı.
4. **4 numaralı çerçeve** — Pod olaylarında aynı `BackOff` (`x2 over 73s`: 73 saniyede iki kez).


#### S6 — `web` container'ı içeride hangi kullanıcıyla çalışıyor?

```bash
oc exec "$POD" -c web -- id
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
```

Ardından etkileşimli bir kabuk açıp birkaç komut deneyin:

```bash
oc rsh -c web "$POD"
```

Açılan kabukta:

```bash
id
hostname
ls /
exit
```

**Açıklama:**

- `oc exec "$POD" -c web -- id`: `web` container'ında tek bir komut çalıştırır. Pod'da iki container olduğu için `-c` vermezseniz `oc` varsayılan container'ı seçer ve bunu bir uyarıyla söyler.
- `runAsUser` ve `openshift.io/scc` annotation'ı: UID'yi kimin, hangi kuralla atadığını gösterir (M05: `restricted-v2` beklenir).
- `oc rsh -c web POD`: Container'da etkileşimli kabuk; `exit` ile çıkılır. `oc exec -it POD -c web -- sh` ile aynıdır.

**Beklenen:** `uid` sıfır değil; `runAsUser` ile aynı.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10); ilk üç komut):**

```text
uid=1000820000(1000820000) gid=0(root) groups=0(root),1000820000
1000820000
restricted-v2
```

![LAB-06-04 S6: web container'ının kullanıcısı ve oc rsh oturumu](images/LAB-06-04-adim-3-s6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `oc exec ... -- id`: `uid=1000820000`, root değil.
2. **2 numaralı çerçeve** — `runAsUser` = `1000820000`: 1 numaralı çerçevedeki UID ile aynı; değeri SCC atadı.
3. **3 numaralı çerçeve** — `restricted-v2`: Pod'a uygulanan SCC.
4. **4 numaralı çerçeve** — `oc rsh` içindeki `id`: Etkileşimli kabukta da aynı kullanıcı. İstem (`~ $`) `agnhost` image'ının kabuğudur; `ls /` bu image'ın dosya sistemini gösterir.
5. **5 numaralı çerçeve** — `exit`: Kabuktan çıkıp kendi terminalinize döndünüz.


#### S7 — `helper` container'ı ne yazıyor? `crashy` çökmeden önce ne yazdı?

```bash
oc logs "$POD"
oc logs "$POD" -c helper --tail=3
oc logs crashy
oc logs crashy --previous
```

**Açıklama:**

- `oc logs "$POD"` (container belirtmeden): İki container'lı Pod'da önce `Defaulted container "web" out of: web, helper` satırını yazar, sonra varsayılan (ilk) container olan `web`'in logunu gösterir.
- `-c helper --tail=3`: `helper` container'ının son üç satırı.
- `oc logs crashy`: O anki (bekleyen veya yeni başlamış) container'ın logu; boş veya yalnızca "starting" olabilir.
- `oc logs crashy --previous`: **Bir önceki**, çökmüş container'ın logu. Çökme nedeni ("config file missing") burada görünür. `CrashLoopBackOff` teşhisinde asıl bilgi buradadır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Defaulted container "web" out of: web, helper
I1210 12:31:11.410960       1 log.go:244] Serving on port 8080.
helper alive 12:31:43
helper alive 12:32:13
helper alive 12:32:43
crashy: starting
crashy: starting
crashy: config file missing, exiting
```

![LAB-06-04 S7: helper ve crashy logları](images/LAB-06-04-adim-3-s7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Defaulted container "web"`: `-c` vermediğiniz için `oc` ilk container'ı seçti ve bunu söyledi; altında `agnhost`'un tek log satırı.
2. **2 numaralı çerçeve** — `helper alive ...`: `-c helper --tail=3` son üç satır; 30 saniye arayla. `date -u +%H:%M:%S` `ubi-minimal` içinde çalışıyor.
3. **3 numaralı çerçeve** — `--previous` çıktısındaki `config file missing, exiting`: Çökme nedeni yalnızca bir önceki container'ın logunda. Üstteki `oc logs crashy` yeni başlamış container'ın logudur ve yalnızca `starting` içerir.


#### S8 — `resources.limits` alanı ne demek? Bu Pod'un gerçek limiti ne ve nereden geldi?

```bash
oc explain pod.spec.containers.resources.limits
oc get pod "$POD" -o jsonpath='{range .spec.containers[*]}{.name}{" limits="}{.resources.limits}{" requests="}{.resources.requests}{"\n"}{end}'
oc get limitrange
```

**Açıklama:**

- `oc explain ...`: Alanın tanımını cluster'ın kendi şemasından yazar.
- jsonpath: Her container'ın gerçek `limits` ve `requests` değerleri. Manifest'te `resources` yazmadık.
- `oc get limitrange`: Projede varsayılan değer veren bir `LimitRange` var mı?

**Beklenen (ENV-01 gerçek sonucu altta):** ENV-00'da her container için limit ve istek değerleri doludur (Sandbox şablonuna göre limit 1 CPU / 1000Mi, istek 10m / 64Mi) ve `resource-limits` adlı bir `LimitRange` listelenir: değerler oradan gelmiştir. ENV-01'de projede `LimitRange` yoktur; `limits` ve `requests` boştur. Aynı manifest, iki projede farklı Pod'lar üretti.

![LAB-06-04 S8: limits alanı ve LimitRange](images/LAB-06-04-adim-3-s8.png)

**Görüntüde neye bakmalısınız?** (`oc explain` çıktısı kısaltıldı.)

1. **1 numaralı çerçeve** — `FIELD: limits <map[string]Quantity>`: Alanın türü; açıklaması "izin verilen en fazla hesaplama kaynağı".
2. **2 numaralı çerçeve** — `limits= requests=`: ENV-01'de iki container için de boş; manifest'te yazmadınız, kimse de doldurmadı.
3. **3 numaralı çerçeve** — `No resources found`: Projede `LimitRange` yok; varsayılan değer gelmemesinin nedeni bu.


### Adım 4 — Yanıt tablosu

Aşağıdaki tabloyu bir dosyaya (`~/m06/lab-06-04/answers.md`) veya kâğıda kopyalayıp doldurun. Her satıra yanıtı ve onu kanıtlayan komutu yazın.

| # | Soru | Yanıtım | Kanıt komutu |
|---|---|---|---|
| S1 | Pod'lar hangi node'da? Node'u görebiliyor musunuz? | | |
| S2 | Hangi image'lar? | | |
| S3 | Kaç kopya istendi / hazır? | | |
| S4 | Service hangi Pod IP'lerine gidiyor? | | |
| S5 | Son olay ne; `crashy` neden çöküyor? | | |
| S6 | `web` hangi UID ile çalışıyor; hangi SCC? | | |
| S7 | `crashy` çökmeden önce ne yazdı? | | |
| S8 | `limits` ne demek; değer nereden geldi? | | |

> **Not:** Yanıt dosyasına Sandbox kullanıcı adınız yerine `<KULLANICI>` yazın. Token veya kubeconfig içeriği bu dosyaya girmez.

### Adım 5 — API türlerini keşfedin

```bash
oc api-resources --api-group=route.openshift.io
oc api-resources --api-group=project.openshift.io
oc api-resources --namespaced=false | head -n 15
oc explain route.spec.to
```

**Açıklama:** İlk iki komut OpenShift'e özgü iki API grubundaki türleri listeler (`routes`, `projects`, `projectrequests`). Üçüncü komut cluster kapsamlı türlerin ilk satırlarını gösterir; bunların çoğunu (ör. `nodes`, `namespaces`, `clusterroles`) normal kullanıcı olarak okuyamazsınız. Son komut M07'de kullanacağınız `Route` türünün `spec.to` alanını açıklar.


![LAB-06-04 Adım 5: API türleri](images/LAB-06-04-adim-5.png)

**Görüntüde neye bakmalısınız?** (`oc explain` çıktısı kısaltıldı.)

1. **1 numaralı çerçeve** — `routes  route.openshift.io/v1  true  Route`: OpenShift'e özgü, proje kapsamlı (`NAMESPACED true`) tür.
2. **2 numaralı çerçeve** — `projectrequests` ve `projects`: İkisi de `NAMESPACED false`; proje cluster kapsamlı bir türdür.
3. **3 numaralı çerçeve** — `namespaces` ve `nodes`: Cluster kapsamlı; `developer` okuyamaz (S1).
4. **4 numaralı çerçeve** — `FIELD: to <RouteTargetReference>`: M07'de kullanacağınız alan.

**Doğrulama:** `route.openshift.io` grubunda `routes` türünü gördünüz.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Uygulama çalışıyor | `oc get deployment inspect-web` | `READY 2/2` |
| Çöken Pod teşhisi | `oc logs crashy --previous` | `config file missing` satırı |
| `all` kapsamı | `oc get all -l course-lab=lab-06-04` ve `oc get cm -l course-lab=lab-06-04` | ConfigMap yalnızca ikinci komutta |
| Node yetkisi (ENV-00) | `oc auth can-i list nodes` | `no` |
| Yanıt tablosu | `answers.md` | Sekiz satır dolu, her satırda bir komut |

Eğitmen kontrolü için yanıt anahtarı: `instructor/challenge-solutions.md`, LAB-06-04 bölümü.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `error: You must provide one or more resources by argument or filename` | `POD` değişkeni boş (Pod'lar henüz oluşmadı veya etiket yanlış) | `echo "$POD"`; Pod'lar oluşunca `POD=$(...)` satırını yeniden çalıştırın |
| `Defaulted container "web" out of: web, helper` | İki container'lı Pod'da `-c` verilmedi | Uyarıdır; istediğiniz container'ı `-c` ile seçin |
| `unable to retrieve container logs` / `previous terminated container "main" not found` | `crashy` henüz bir kez bile çökmedi | 20–30 saniye bekleyip `--previous`'ı tekrar deneyin |
| `inspect-web` Pod'ları `ImagePullBackOff` | Registry erişimi veya image adı | `oc describe pod "$POD"` → Events; image adını karakter karakter kontrol edin |
| `ubi-minimal` container'ı CPU uyumsuzluğu nedeniyle hemen çöküyor | UBI 10, x86-64-v3 ister | `inspect.yaml`'da `ubi10/ubi-minimal:10.3` yerine `ubi9/ubi-minimal:9.8` yazıp `oc apply` (`versions.yaml` yedeği) |
| `oc rsh`: `exec: "/bin/sh": stat /bin/sh: no such file or directory` | Image'da kabuk yok | Bu labdaki image'larda kabuk var; başka bir Pod'u seçtiyseniz `-c web` ile deneyin |
| `exceeded quota` (Sandbox) | Proje kotası dolu | `oc describe quota`; eski uygulamaları silin |
| `oc get events --sort-by` boş | Olaylar süresi dolup silindi veya yanlış projedesiniz | `oc project -q`; bir Pod'u yeniden oluşturup tekrar bakın |
| `error: the server doesn't have a resource type "endpointslices"` | Çok eski istemci veya yanlış bağlam | `oc version`; `oc whoami --show-server` |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

```bash
oc whoami
oc project -q
oc delete all -l course-lab=lab-06-04
oc delete configmap -l course-lab=lab-06-04
oc get all,configmap -l course-lab=lab-06-04
```

**Açıklama:**

- `oc delete all -l ...`: Etiketli Deployment, ReplicaSet, Pod ve Service'i siler.
- `oc delete configmap -l ...`: `all` kategorisinde olmayan ConfigMap'i ayrıca siler. Bu satırı atlarsanız ConfigMap projede kalır (Adım 2'deki ders).
- Son komut hiçbir şey kalmadığını gösterir: `No resources found`.

**ENV-01'de ek olarak:**

```bash
oc whoami --show-server
oc delete project lab06-inspect
```

**Açıklama:** `lab06-inspect` projesini (ve içinde kalmış olabilecek her şeyi) siler.

Yerel dosyalar (`~/m06/lab-06-04/`) sır içermez; isterseniz saklayın.


![LAB-06-04 Temizlik](images/LAB-06-04-temizlik.png)

**Görüntüde neye bakmalısınız?** (`oc delete` mesajları OpenShift 5.0'da `deleted from lab06-inspect namespace` biçimindedir; `DeploymentConfig` uyarısı burada da çıkar.)

1. **1 numaralı çerçeve** — `lab06-inspect`: Doğru projedesiniz.
2. **2 numaralı çerçeve** — `configmap "inspect-config" deleted`: `oc delete all` ConfigMap'i silmedi; ayrı komut gerekti.
3. **3 numaralı çerçeve** — `No resources found in lab06-inspect namespace.`: Etiketli hiçbir şey kalmadı.
4. **4 numaralı çerçeve** — Proje silindi.
5. **5 numaralı çerçeve** — `No resources found`: `developer`'ın projesi kalmadı.

**Temizliği doğrulama:** `oc get all,configmap -l course-lab=lab-06-04` → `No resources found`. ENV-01'de `oc get projects` listesinde `lab06-inspect` yok.

## Challenge

1. Projedeki bütün Pod'lar için tek bir tablo üretin: Pod adı, node, yeniden başlama sayısı (ilk container) ve ilk container'ın image'ı. Tek komut olmalı.
2. `inspect-web` Deployment'ını 3 kopyaya çıkarın ve aynı anda başka bir terminalde `oc get endpointslices -l kubernetes.io/service-name=inspect-web -w` ile izleyin. Yeni Pod'un IP'si ne zaman listeye giriyor? Sonra 2'ye geri indirin.
3. `oc get pod "$POD" -o yaml` çıktısında sizin yazmadığınız ama OpenShift'in eklediği en az **dört** alan bulun ve her birini kimin eklediğini (SCC, LimitRange, zamanlayıcı, denetleyici…) yazın.

**İpucu 1:** `-o custom-columns`, `.status.containerStatuses[0].restartCount`. **İpucu 2:** `oc scale`; hazır olma (readiness). **İpucu 3:** `securityContext`, `resources`, `nodeName`, `ownerReferences`, `openshift.io/scc` annotation'ı.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 0–1 ~6 dk (image çekme), Adım 2 ~4 dk, Adım 3 ~18 dk (soru başına ~2 dk), Adım 4 tablo doldurma ~3 dk, Adım 5 ~3 dk, temizlik ~3 dk. Atlanamaz bir labdır.
- **Bilinçli tasarım:** S1 Sandbox'ta node adını gösterir ama node'u göstermez: LAB-06-06'daki yetki keşfine köprüdür. S8, aynı manifest'in Sandbox ile OpenShift Local'da farklı Pod'lar ürettiğini gösterir: `LimitRange` etkisi.
- **Sınıf düzeni:** İki ortamdan öğrencileri eşleştirip S1 ve S8 yanıtlarını karşılaştırtın.
- **Vurgulanacak noktalar:** (1) `oc get all` her şeyi göstermez. (2) `CrashLoopBackOff`'ta `--previous`. (3) `spec` istenen, `status` gerçek. (4) `oc` ile `kubectl` aynı komutlar; `rsh` ve `status` `oc`'a özgü.
- **Sınıfa sorular:** "Bu projede bir uygulamanın çöktüğünü duydunuz. İlk üç komutunuz ne?" (`oc get pods`, `oc describe pod`, `oc logs --previous`). "`oc get all` ile temizlik yaptıktan sonra projede ne kalabilir?"
- **Takılma noktaları:** `POD` değişkeni yeni terminalde kaybolur. `--previous`'ı `crashy` ilk kez çökmeden çalıştıran öğrenci hata alır. İki container'lı Pod'da `-c` unutulur.
- **Mini projeye köprü:** Bu labdaki sekiz soru, mini projedeki "proje keşif raporu"nun iskeletidir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (Adım 0–5, temizlik; Challenge 1 ve 3 de denendi). ENV-00 (Sandbox) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` |
| Ürün sürümleri | `agnhost` 2.68.0, `ubi10/ubi-minimal:10.3` (`versions.yaml`) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-06-04-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Manifest yalnızca `v1` ve `apps/v1` türleri kullanır. `oc status`, `oc api-resources` komutları `openshift-docs` CLI modülleriyle; `all` kategorisinin kapsamı `openshift-apiserver` kaynak koduyla doğrulandı |
| Provada kapanan maddeler | OpenShift Local node adı `crc`; container belirtilmeden `oc logs`'un `Defaulted container "web"` satırıyla ilk container'ı seçmesi; `ubi-minimal`'da `date -u +%H:%M:%S`'in çalışması; `oc status` çıktı biçimi (`1 warning, 1 info identified`; "crash-looping" satırı bu anda görünmedi); OpenShift 5.0'da `oc get all`/`oc status`/`oc delete all` komutlarındaki `DeploymentConfig is deprecated` uyarısı; PodSecurity uyarısının çıkmaması |
| Açık engeller | Doğrulanmalı (ENV-00 Sandbox): Sandbox node ad biçimi; gerçek `LimitRange` adı ve değerleri |

## Kaynaklar

- `oc status`, `oc api-resources`, `oc project`: `openshift/openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`, `modules/cli-using-cli-project-status.adoc`, `modules/cli-using-cli-list-api-resources.adoc`, `modules/cli-using-cli-current-project.adoc` — 2026-12-08
- `oc` ve `kubectl` ilişkisi: `modules/oc-usage-oc.adoc` — 2026-12-08
- `all` kategorisine giren OpenShift türleri: <https://github.com/openshift/openshift-apiserver/tree/release-4.22/pkg> (`route`, `image`, `build` kayıt dosyaları) — 2026-12-08
- Sandbox `LimitRange` ve kotaları: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml> — 2026-12-08
- `kubectl` komut başvurusu (jsonpath, custom-columns, logs, exec): <https://kubernetes.io/docs/reference/kubectl/> — M04 ile aynı kaynak
- Image'lar: `versions.yaml` → `m04_lab_images` — 2026-12-07
