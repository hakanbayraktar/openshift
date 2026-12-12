# I05 — Bir İsteğin Yolculuğu

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (developer), `ghcr.io/hakanbayraktar/hello-web:v3` | API (6443) |

## Amaç

- `oc` komutunun API sunucusuna gönderdiği HTTP isteklerini görmek.
- Bir Pod'un oluşturulmasından çalışmasına kadar hangi bileşenin ne yaptığını event'lerden izlemek.
- Kabul denetiminin (admission) Pod'u nasıl değiştirdiğini ve gerektiğinde nasıl reddettiğini görmek.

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

### 7. Aynısı Web Console'da

Console'da sol menüden **Workloads → Pods → journey**'yi açın (Project: `i05-request`) ve **Events** sekmesine geçip aşağı kaydırın. Olaylar yeniden eskiye doğru sıralıdır; 3. adımdaki yolculuğu aşağıdan yukarı okuyun:

![journey Pod'unun olayları](images/01-console-pod-events.png)

1. `default-scheduler`: Pod'u node'a (`crc`) atadı.
2. `multus`: Pod'a ağ arayüzünü (`eth0`) ve IP'yi verdi (OVN-Kubernetes).
3. `kubelet`: Image'ı çekti, container'ı oluşturdu ve başlattı (CRI-O üzerinden).

6. adımda reddedilen `privileged` Pod'u Console'da hiçbir yerde görünmez: İstek kabul denetiminde reddedildiği için ne nesne ne de olay oluştu.

## Temizlik

```bash
oc delete project i05-request
```

Silme birkaç saniye sürer. Bu sırada `oc get project i05-request` `NotFound` yerine `Forbidden` döndürebilir: proje silinirken size verilen yetki de silinir.

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın Pod'unu silin:

```bash
oc delete pod journey
```
