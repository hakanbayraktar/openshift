# I05 — Bir İsteğin Yolculuğu

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (developer), `ghcr.io/hakanbayraktar/hello-web:v3` | API (6443) |

## Amaç

- `oc` komutunun API sunucusuna gönderdiği HTTP isteklerini görmek.
- Bir Pod'un oluşturulmasından çalışmasına kadar hangi bileşenin ne yaptığını event'lerden izlemek.
- Kabul denetiminin (admission) Pod'u nasıl değiştirdiğini ve gerektiğinde nasıl reddettiğini görmek.
- `401 Unauthorized` (kimlik doğrulama) ile `403 Forbidden` (yetkilendirme) hatalarını ayırt etmek.
- API'nin kabul ettiği ama scheduler'ın yerleştiremediği `Pending` bir Pod'u event'lerden teşhis etmek.

## Ön Koşullar

- I04 tamamlanmış olmalı (control plane bileşenleri).
- Developer yetkisi yeterlidir. OpenShift Local'da komutları VM'de, Developer Sandbox'ta kendi terminalinizden çalıştırın.

## Mimari ve Çalışma Modeli

`oc apply` bir HTTP isteğidir. API sunucusu isteği sırayla kimlik doğrulama (authentication), yetkilendirme (authorization) ve kabul denetiminden (admission) geçirir, sonra etcd'ye yazar. Pod henüz hiçbir node'da değildir. Scheduler API'yi izler ve Pod'a node atar; o node'daki kubelet de Pod'u görüp CRI-O'ya container'ı başlattırır. Bileşenler birbirine değil, yalnızca API'ye konuşur.

```mermaid
flowchart LR
    C["oc apply"] -->|"POST /pods"| A["kube-apiserver<br/>authn → authz → admission"]
    A --> E[(etcd)]
    S["scheduler"] -->|"izler, nodeName yazar"| A
    K["kubelet (crc)"] -->|"izler, status yazar"| A
    K --> R["CRI-O"] --> P["container"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/intermediate/lab-i05-journey-of-a-request
```

```bash
oc login -u developer https://api.crc.testing:6443
```

OpenShift Local'da developer parolası `developer`'dır.

```bash
oc new-project i05-request
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. İsteği Görmek

```bash
cat starter/pod.yaml
```

Tek container'lı bir Pod. `imagePullPolicy: Always` her seferinde image'ın çekilmesini sağlar; böylece event'lerde çekme adımını da göreceksiniz. `securityContext` alanı yoktur.

```bash
oc apply -f starter/pod.yaml -v=6 2>&1 | grep -E 'Response|created'
```

`-v=6` her HTTP isteğinin yöntemini, adresini ve yanıt kodunu yazar. Daha yüksek seviyeler başlıkları ve gövdeleri de yazar; onları kullanmayın.

Beklenen:

```text
... "Response" verb="GET" url="https://api.crc.testing:6443/api/v1/namespaces/i05-request/pods/journey" status="404 Not Found" milliseconds=9
... "Response" verb="GET" url="https://api.crc.testing:6443/api/v1/namespaces/i05-request" status="200 OK" milliseconds=4
... "Response" verb="POST" url="https://api.crc.testing:6443/api/v1/namespaces/i05-request/pods?fieldManager=kubectl-client-side-apply&fieldValidation=Ignore" status="201 Created" milliseconds=13
pod/journey created
```

`oc apply` önce Pod'u arar (`404`: yok), sonra `POST` ile oluşturur (`201 Created`). `201` döndüğünde Pod etcd'ye yazılmıştır ama henüz çalışmıyordur.

### 3. Event'leri Sırayla Okumak

```bash
oc get pod journey -o wide
```

Birkaç saniye içinde `Running` olur. `NODE` sütununda `crc` yazar.

```bash
oc get events --field-selector involvedObject.name=journey --sort-by=.lastTimestamp -o custom-columns=REASON:.reason,FROM:.source.component,MESSAGE:.message
```

`--field-selector` yalnızca bu Pod'un event'lerini, `--sort-by` zaman sırasını, `custom-columns` de olayı kimin yazdığını (`FROM`) gösterir.

Beklenen:

```text
REASON           FROM                MESSAGE
Scheduled        default-scheduler   Successfully assigned i05-request/journey to crc
AddedInterface   multus              Add eth0 [10.217.1.165/23] from ovn-kubernetes
Pulling          kubelet             Pulling image "ghcr.io/hakanbayraktar/hello-web:v3"
Pulled           kubelet             Successfully pulled image "ghcr.io/hakanbayraktar/hello-web:v3" in 1.813s ...
Created          kubelet             Container created
Started          kubelet             Container started
```

| Event | Kim | Ne yaptı |
|---|---|---|
| `Scheduled` | scheduler | Pod'a node seçti |
| `AddedInterface` | multus (ağ eklentisi) | Pod'a IP verdi |
| `Pulling`, `Pulled` | kubelet | Image'ı CRI-O üzerinden çekti |
| `Created`, `Started` | kubelet | Container'ı oluşturdu ve başlattı |

### 4. Her Bileşenin İzi

Scheduler'ın yazdığı node, ağ eklentisinin verdiği IP ve CRI-O'nun container kimliği Pod nesnesindedir:

```bash
oc get pod journey -o jsonpath='{.spec.nodeName}{"  "}{.status.podIP}{"  "}{.status.containerStatuses[0].containerID}{"\n"}'
```

Beklenen:

```text
crc  10.217.1.165  cri-o://2974d378f5a7f02f7ddb9df0ee880eb59a63c86f589523487a0ba62b87239b9e
```

`cri-o://` ile başlayan kimlik, container'ın CRI-O'daki adıdır. Bir container'ı bu kimlikle node'un içinde bulmayı I06'da göreceksiniz.

```bash
oc get pod journey -o jsonpath='{range .status.conditions[*]}{.type}={.status}  {.lastTransitionTime}{"\n"}{end}'
```

`PodScheduled`, `Initialized`, `PodReadyToStartContainers`, `ContainersReady` ve `Ready` koşulları event'lerle aynı sırada `True` olmuştur.

### 5. Kabul Denetimi: Pod Nasıl Değişti?

Siz `securityContext` yazmadınız. Etcd'ye yazılmadan önce Pod'u güvenlik bağlamı kısıtı (SecurityContextConstraints, SCC) denetledi:

```bash
oc get pod journey -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
```

`restricted-v2`: Pod'u kabul eden SCC.

```bash
oc get pod journey -o jsonpath='{.spec.containers[0].securityContext}{"\n"}'
```

Beklenen:

```text
{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]},"runAsNonRoot":true,"runAsUser":1001970000}
```

Bu alanları SCC ekledi. `runAsUser` projenize ayrılmış kullanıcı kimliği aralığından gelir:

```bash
oc get namespace i05-request -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

`1001970000/10000`: Aralığın ilk değeri Pod'a verildi. Sayılar her projede farklıdır.

SCC'den sonra Kubernetes'in Pod güvenlik standartları (PodSecurity) da denetler. Hangi seviyenin uygulandığı namespace etiketlerindedir:

```bash
oc get namespace i05-request --show-labels
```

`pod-security.kubernetes.io/warn=restricted` ve `audit=restricted`: En sıkı seviyeyi ihlal eden Pod için uyarı ve denetim kaydı üretilir. SCC'nin eklediği alanlar sayesinde `journey` bu seviyeye uyar ve uyarı çıkmaz.

### 6. Kabul Denetimi: Reddedilen İstek

```bash
cat starter/privileged-pod.yaml
```

`privileged: true`: Container node üzerinde tam yetki ister.

```bash
oc apply -f starter/privileged-pod.yaml
```

Beklenen (kısaltılmış):

```text
Error from server (Forbidden): error when creating "starter/privileged-pod.yaml": pods "privileged" is forbidden: unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, provider restricted-v2: .containers[0].privileged: Invalid value: true: Privileged containers are not allowed, ...]
```

Kimlik doğrulama ve yetkilendirme geçti (Pod oluşturma yetkiniz var), ama hiçbir SCC Pod'u kabul etmedi. İstek etcd'ye ulaşmadan reddedildi:

```bash
oc get pod privileged
```

`NotFound`: Scheduler ve kubelet bu Pod'u hiç görmedi.

### 7. 401 mi 403 mü?

Bir betik (script) API'den hata alıyor; önce isteğin hangi kapıda durduğunu ayırmanız gerekir.

```bash
oc get pods --token=invalid -v=6 2>&1 | grep -E 'Response|error'
```

`--token=invalid` oturumunuzun token'ı yerine geçersiz bir token gönderir.

Beklenen:

```text
... "Response" verb="GET" url="https://api.crc.testing:6443/api/v1/namespaces/i05-request/pods?limit=500" status="401 Unauthorized" milliseconds=1578
error: You must be logged in to the server (Unauthorized)
```

`401 Unauthorized`: Kimlik doğrulama başarısız. API sunucusu sizin kim olduğunuzu bilmiyor.

```bash
oc get nodes -v=6 2>&1 | grep -E 'Response|Error'
```

Bu sefer geçerli token'ınızla, developer'ın yetkisi olmayan bir kaynağı isteyin.

Beklenen:

```text
... "Response" verb="GET" url="https://api.crc.testing:6443/api/v1/nodes?limit=500" status="403 Forbidden" milliseconds=176
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
```

`403 Forbidden`: Kimliğiniz doğrulandı (`User "developer"`), ama yetkilendirme reddetti.

```bash
oc auth can-i list nodes
```

Beklenen:

```text
Warning: resource 'nodes' is not namespace scoped

no
```

`oc auth can-i` aynı yetki kararını isteği göndermeden sorar. Uyarı, node'un bir namespace'e ait olmadığını hatırlatır; zararsızdır. Kısacası `401` "sizi tanımıyorum", `403` "sizi tanıyorum ama izniniz yok" demektir. 6. adımdaki SCC reddi de `Forbidden` döner, ama mesajı yetkiden değil kabul denetiminden geldiğini söyler.

### 8. Kabul Edildi Ama Çalışmıyor

`oc apply` başarılı oldu, ama Pod dakikalardır başlamıyor.

```bash
cat starter/too-big-pod.yaml
```

`toobig` Pod'u 64 CPU ister; bu, OpenShift Local node'unun kapasitesinden çok fazladır.

```bash
oc apply -f starter/too-big-pod.yaml -v=6 2>&1 | grep -E 'POST|created'
```

Beklenen:

```text
... "Response" verb="POST" url="https://api.crc.testing:6443/api/v1/namespaces/i05-request/pods?fieldManager=kubectl-client-side-apply&fieldValidation=Ignore" status="201 Created" milliseconds=99
pod/toobig created
```

`201 Created`: Kimlik doğrulama, yetkilendirme ve kabul denetimi geçti; Pod etcd'ye yazıldı.

```bash
oc get pod toobig -o wide
```

Beklenen:

```text
NAME     READY   STATUS    RESTARTS   AGE   IP       NODE     NOMINATED NODE   READINESS GATES
toobig   0/1     Pending   0          10s   <none>   <none>   <none>           <none>
```

`NODE` `<none>`: Scheduler Pod'a node atayamadı.

```bash
oc get pod toobig -o jsonpath='{range .status.conditions[*]}{.type}={.status}  {.reason}{"\n"}{end}'
```

`PodScheduled=False  Unschedulable`: 4. adımdaki koşulların ilki bile `True` olmadı.

```bash
oc get events --field-selector involvedObject.name=toobig --sort-by=.lastTimestamp -o custom-columns=REASON:.reason,FROM:.source.component,MESSAGE:.message
```

Beklenen:

```text
REASON             FROM                MESSAGE
FailedScheduling   default-scheduler   0/1 nodes are available: 1 Insufficient cpu. no new claims to deallocate, preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
```

Tek event scheduler'dan gelir: `Insufficient cpu`, node'da bu kadar ayrılabilir CPU (requests) kalmadığını söyler. Kubelet event'i yoktur, çünkü Pod hiçbir node'a atanmadı; kubelet onu hiç görmedi. Node'un ayrılmış kaynaklarını I04'te `oc describe node` ile okumuştunuz.

> **Not:** Developer Sandbox'ta projenizde kaynak kotası (ResourceQuota) vardır. Bu Pod orada büyük olasılıkla `Pending` kalmaz, kabul denetiminde kota aşıldığı için `Forbidden` ile reddedilir.

Pod'u silin:

```bash
oc delete pod toobig
```

### 9. Aynısı Web Console'da

Console'da sol menüden **Workloads → Pods → journey**'yi açın (Project: `i05-request`) ve **Events** sekmesine geçip aşağı kaydırın. Olaylar yeniden eskiye doğru sıralıdır; 3. adımdaki yolculuğu aşağıdan yukarı okuyun:

![journey Pod'unun olayları](images/01-console-pod-events.png)

1. `default-scheduler`: Pod'u node'a (`crc`) atadı.
2. `multus`: Pod'a ağ arayüzünü (`eth0`) ve IP'yi verdi (OVN-Kubernetes).
3. `kubelet`: Image'ı çekti, container'ı oluşturdu ve başlattı (CRI-O üzerinden).

Reddedilen `privileged` Pod'u (6. adım) Console'da hiçbir yerde görünmez: İstek kabul denetiminde reddedildiği için ne nesne ne de olay oluştu.

### 10. Kendiniz Deneyin

1. Aşağıdaki tabloyu kendi defterinizde doldurun. Her satır için isteği hangi bileşenin (veya hangi aşamanın) durdurduğunu ve bunu kanıtlayan komutu yazın:

   | Belirti | İsteği kim durdurdu? | Kanıtlayan komut |
   |---|---|---|
   | `401 Unauthorized` | | |
   | `403 Forbidden` (yetki) | | |
   | `Forbidden: unable to validate against any security context constraint` | | |
   | Pod `Pending`, `NODE` `<none>` | | |

2. `starter/too-big-pod.yaml` dosyasının bir kopyasında CPU isteğini ve sınırını `100m` yapın, Pod'u yeniden oluşturun. Event listesinde artık hangi bileşenler görünüyor?
3. `oc get pods -n openshift-etcd -v=6` çalıştırın. Hangi yanıt kodunu alırsınız ve bu tablonun hangi satırına denk gelir?

## Temizlik

```bash
oc delete project i05-request
```

Silme birkaç saniye sürer. Bu sırada `oc get project i05-request` `NotFound` yerine `Forbidden` döndürebilir: proje silinirken size verilen yetki de silinir.

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın Pod'larını silin:

```bash
oc delete pod journey toobig --ignore-not-found
```

`--ignore-not-found`, 8. adımda zaten sildiğiniz `toobig` için hata vermez.
