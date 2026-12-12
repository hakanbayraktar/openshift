# I04 — Cluster Mimarisi: Node, Control Plane ve ClusterOperator

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), OpenShift Local 5.0 | API (6443) |

## Amaç

- Node'un rollerini ve control plane bileşenlerinin hangi namespace'te çalıştığını bulmak.
- ClusterOperator'ların durumunu ve koşullarını okuyarak kümenin sağlığını yorumlamak.
- ClusterVersion'ı, güncelleme kanalını ve önerilen güncellemeleri salt okunur incelemek.
- Operator'ın yönettiği bir kaynağı elle değiştirince Operator'ın değişikliği nasıl geri aldığını görmek.
- Node'un baskı koşullarını, ayrılmış kaynakları (requests), gerçek kullanımı ve aşırı taahhüdü (overcommit) ayırt etmek.
- Bir küme sorununda ilk 60 saniyede çalıştırılan üç komutluk triyaj rutinini uygulamak.

## Ön Koşullar

- I03 tamamlanmış olmalı.
- Küme yöneticisi (kubeadmin) yetkisi gerekir; lab yalnızca OpenShift Local'da yapılır. Developer Sandbox'ta yönetici yetkisi yoktur.

## Mimari ve Çalışma Modeli

OpenShift'te control plane da Pod olarak çalışır. `kube-apiserver`, `etcd`, scheduler ve controller-manager, kubelet'in node'daki dosyalardan başlattığı statik Pod'lardır (static pod). Her bileşeni bir Operator yönetir ve durumunu bir `ClusterOperator` nesnesine yazar. Hepsinin üstünde, kümenin sürümünü tutan Cluster Version Operator (CVO) vardır.

```mermaid
flowchart TB
    CV["ClusterVersion<br/>5.0.0, stable-5.0"] --> CVO["Cluster Version Operator"]
    CVO --> O1["kube-apiserver Operator"] & O2["etcd Operator"] & O3["authentication Operator"]
    O1 --> P1["kube-apiserver-crc<br/>(statik Pod)"]
    O2 --> P2["etcd-crc<br/>(statik Pod)"]
    O3 --> P3["oauth-openshift<br/>(Deployment)"]
    O1 & O2 & O3 -.->|durum| CO["ClusterOperator<br/>oc get co"]
```

## Adım Adım Uygulama Rehberi

### 1. Yönetici Girişi

```bash
cd ~/openshift/intermediate/lab-i04-cluster-architecture
```

```bash
crc console --credentials
```

`kubeadmin` kullanıcısının parolasını gösterir. Parolayı kimseyle paylaşmayın.

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

Parolayı sorduğunda yapıştırın.

```bash
oc whoami
```

`kubeadmin` yazmalı.

### 2. Node ve Roller

```bash
oc get nodes -o wide
```

Beklenen (kısaltılmış):

```text
NAME   STATUS   ROLES                         AGE   VERSION   ...   OS-IMAGE                                          CONTAINER-RUNTIME
crc    Ready    control-plane,master,worker   39d   v1.36.5   ...   Red Hat Enterprise Linux CoreOS 10.2.20261027-0   cri-o://1.36.6-...
```

OpenShift Local tek node'dur ve üç rolü birden taşır. Gerçek bir kümede en az üç control plane node'u ve ayrı worker node'ları olur. `ROLES` sütunu node'daki `node-role.kubernetes.io/<rol>` etiketlerinden gelir. İşletim sistemi RHCOS, container motoru CRI-O'dur (I06'da node'un içine gireceksiniz).

```bash
oc get --raw /readyz
```

`ok`: API sunucusu istek almaya hazır.

### 3. Control Plane Pod'ları

Her bileşen kendi namespace'inde çalışır:

```bash
oc get pods -n openshift-kube-apiserver
```

```bash
oc get pods -n openshift-etcd
```

```bash
oc get pods -n openshift-kube-scheduler
```

```bash
oc get pods -n openshift-kube-controller-manager
```

Beklenen:

```text
NAME                          READY   STATUS      RESTARTS   AGE
kube-controller-manager-crc   4/4     Running     0          6h
revision-pruner-7-crc         0/1     Completed   0          5h59m
```

Bileşen Pod'larının adı node adıyla (`-crc`) biter: bunlar statik Pod'lardır. `revision-pruner` gibi `Completed` Pod'lar, Operator'ın eski yapılandırma revizyonlarını temizleyen tek seferlik işleridir.

Statik Pod'u API'ye kim kaydetti?

```bash
oc get pod etcd-crc -n openshift-etcd -o jsonpath='{.metadata.annotations.kubernetes\.io/config\.source}{" "}{.metadata.ownerReferences[0].kind}{"\n"}'
```

`file Node`: Pod bir dosyadan başlatılmış, sahibi Deployment değil node'dur. API'de gördüğünüz, kubelet'in oluşturduğu bir aynadır (mirror Pod); `oc delete` ile kaldırılamaz, kubelet onu yeniden oluşturur.

OpenShift'e özgü API sunucuları ve oturum açma servisi ise normal Deployment'tır:

```bash
for ns in openshift-apiserver openshift-oauth-apiserver openshift-authentication; do oc get pods -n "$ns"; done
```

Pod adlarında ReplicaSet son eki (`apiserver-6888d675ff-74q5r`) vardır.

| Namespace | Bileşen | Görevi |
|---|---|---|
| `openshift-kube-apiserver` | kube-apiserver | Bütün isteklerin girdiği API |
| `openshift-etcd` | etcd | Küme durumunu saklayan veritabanı |
| `openshift-kube-scheduler` | scheduler | Pod'a node seçer |
| `openshift-kube-controller-manager` | controller-manager | Deployment, ReplicaSet gibi denetleyiciler |
| `openshift-apiserver` | openshift-apiserver | `Route`, `BuildConfig`, `Project` gibi OpenShift API'leri |
| `openshift-oauth-apiserver` | oauth-apiserver | Kullanıcı ve token API'leri |
| `openshift-authentication` | oauth-openshift | `oc login` ve Console girişi |

### 4. ClusterOperator

```bash
oc get co
```

Beklenen (ilk satırlar):

```text
NAME                     VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication           5.0.0     True        False         False      42m
config-operator          5.0.0     True        False         False      39d
console                  5.0.0     True        False         False      5h59m
...
```

Sağlıklı bir Operator `True False False` gösterir: çalışıyor, değişiklik yapmıyor, bozuk değil. Yapılandırması yeni değişen bir Operator (ör. kimlik sağlayıcı eklenince `authentication`) bir süre `PROGRESSING=True` gösterir ve `SINCE` sütunu sıfırlanır; bu normaldir.

```bash
oc get co --no-headers | wc -l
```

OpenShift Local 5.0.0'da `25`. Bazı bileşenler OpenShift Local'da kapalıdır; tam bir kümede liste daha uzundur.

Yalnızca sağlıksız olanları süzün:

```bash
oc get co --no-headers | awk '$3!="True" || $4!="False" || $5!="False"'
```

Çıktı boşsa bütün Operator'lar sağlıklıdır. Bir küme sorununda ilk bakılan komut budur.

Bir Operator'ın koşullarını okuyun:

```bash
oc get co kube-apiserver -o jsonpath='{range .status.conditions[*]}{.type}={.status}  {.reason}{"\n"}{end}'
```

Beklenen:

```text
Degraded=False  AsExpected
Progressing=False  AsExpected
Available=True  AsExpected
Upgradeable=True  AsExpected
EvaluationConditionsDetected=True  PodSecurityUserSCC_PSViolationsDetected
```

İlk dördü her Operator'da bulunur. `Degraded=True` olsaydı nedeni `reason` ve `message` alanlarında yazardı. Son satır bilgi amaçlı ek bir koşuldur.

Operator hangi nesnelerden sorumlu?

```bash
oc get co kube-apiserver -o jsonpath='{range .status.relatedObjects[*]}{.resource}/{.name}{"\n"}{end}'
```

`namespaces/openshift-kube-apiserver` gibi satırlar, sorun gidermede bakmanız gereken yerleri gösterir.

### 5. ClusterVersion ve Güncelleme Kanalı

```bash
oc get clusterversion
```

Beklenen:

```text
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         38d     Cluster version is 5.0.0
```

Bu nesneyi CVO yönetir:

```bash
oc get pods -n openshift-cluster-version
```

```bash
oc get clusterversion version -o jsonpath='{.spec.channel}{"\n"}'
```

`stable-5.0`: Küme güncellemeleri bu kanaldan görür.

```bash
oc adm upgrade
```

Beklenen (kısaltılmış):

```text
Cluster version is 5.0.0

Upgradeable=False

  Reason: ClusterVersionOverrides
  Message: Disabling ownership via cluster version overrides prevents updates between minor or major versions. ...

Channel: stable-5.0

Recommended updates:

  VERSION     IMAGE
  5.0.4       quay.io/openshift-release-dev/ocp-release@sha256:561d...
  5.0.3       quay.io/openshift-release-dev/ocp-release@sha256:2537...
```

Parametresiz `oc adm upgrade` yalnızca durumu okur. Önerilen sürümler zamanla değişir. `--to` veya `--to-latest` ile çalıştırmayın: bu parametreler güncellemeyi başlatır.

`Upgradeable=False` nedenini görün:

```bash
oc get clusterversion version -o jsonpath='{range .spec.overrides[*]}{.kind}/{.name}  unmanaged={.unmanaged}{"\n"}{end}'
```

Beklenen:

```text
Deployment/cloud-credential-operator  unmanaged=true
ClusterOperator/cloud-credential  unmanaged=true
Deployment/cluster-autoscaler-operator  unmanaged=true
ClusterOperator/cluster-autoscaler  unmanaged=true
Deployment/cluster-cloud-controller-manager-operator  unmanaged=true
ClusterOperator/cloud-controller-manager  unmanaged=true
```

OpenShift Local, tek node'da gereksiz olan bu bileşenleri CVO yönetiminden çıkarmıştır (override). Override'lar alt ve ana sürüm güncellemesini engeller. Gerçek bir kümede override kullanılmaz.

### 6. Bir Operator'ın Verisini Toplama

Destek talebinde istenen tanı paketinin (must-gather) tek bileşenlik hali:

```bash
oc adm inspect clusteroperator/kube-apiserver --dest-dir inspect-kube-apiserver
```

`Wrote inspect data to inspect-kube-apiserver.` ile biter (birkaç saniye). Arada çıkan `DeploymentConfig is deprecated` ve `Endpoints is deprecated` uyarıları zararsızdır. Komut yalnızca okur; veriyi bulunduğunuz klasöre yazar.

```bash
du -sh inspect-kube-apiserver
```

Yaklaşık `26M`.

```bash
ls inspect-kube-apiserver/namespaces
```

Operator'ın `relatedObjects` listesindeki namespace'ler ve bağlantılı oldukları namespace'ler toplanmıştır: Pod tanımları, loglar ve event'ler bu klasörlerdedir.

### 7. Operator İstenen Durumu Korur

Bir yönetici, Console'u "geçici olarak" kapatmak için Deployment'ını sıfıra indirir. Ne olur?

> **Uyarı:** Bu adım Console'u yaklaşık 15 saniye erişilemez yapar. Paylaşımlı bir kümede yapmayın.

```bash
oc scale deployment/console -n openshift-console --replicas=0
```

`deployment.apps/console scaled` yazar. Öncesindeki `nodeSelector ... use "node-role.kubernetes.io/control-plane" instead` uyarısı zararsızdır.

```bash
oc get deployment console -n openshift-console -w
```

`-w` (watch) değişiklikleri geldikçe yazar. Yaklaşık 15 saniye bekleyin, sonra `Ctrl+C` ile çıkın.

Beklenen (kısaltılmış):

```text
NAME      READY   UP-TO-DATE   AVAILABLE   AGE
console   0/0     0            0           41d
console   0/1     0            0           41d
console   0/1     1            0           41d
console   1/1     1            1           41d
```

İlk satır sizin verdiğiniz `0/0`. Hemen ardından istenen kopya `1`'e döner (`0/1`): Console Operator, Deployment'ı birkaç saniye içinde kendi istediği değere geri yazdı (uzlaştırma, reconcile). Yeni Pod hazır olunca `READY` `1/1` olur.

Operator'ın yönettiği bir kaynağı (Deployment, ConfigMap, Secret) elle değiştirmeyin; değişikliğiniz geri alınır. Kalıcı bir ayar için Operator'ın yapılandırma kaynağını değiştirin; Console için bu `consoles.operator.openshift.io` türündeki `cluster` nesnesidir.

### 8. Node Kapasitesi

Yeni bir Pod `Pending` kalıyor; önce node'un dolu olup olmadığına bakarsınız.

```bash
oc describe node crc | sed -n '/^Conditions:/,/^Addresses:/p'
```

`sed -n '/A/,/B/p'` uzun `describe` çıktısından yalnızca iki başlık arasını yazdırır.

Beklenen (kısaltılmış):

```text
Conditions:
  Type             Status  ...   Reason                       Message
  MemoryPressure   False   ...   KubeletHasSufficientMemory   kubelet has sufficient memory available
  DiskPressure     False   ...   KubeletHasNoDiskPressure     kubelet has no disk pressure
  PIDPressure      False   ...   KubeletHasSufficientPID      kubelet has sufficient PID available
  Ready            True    ...   KubeletReady                 kubelet is posting ready status
```

Üç baskı (pressure) koşulu `False`, `Ready` `True` olmalı. Bellek veya disk baskısında kubelet Pod'ları node'dan çıkarmaya (eviction) başlar.

```bash
oc describe node crc | sed -n '/^Allocated resources:/,/^Events:/p'
```

Beklenen (kısaltılmış):

```text
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests       Limits
  --------           --------       ------
  cpu                5188m (89%)    9510m (163%)
  memory             15261Mi (64%)  13480Mi (57%)
```

```bash
oc adm top nodes
```

Beklenen:

```text
NAME   CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)
crc    4831m        83%      14911Mi         63%
```

Değerler makineye ve çalışan Pod'lara göre değişir. Üç sayıyı ayırın:

| Sayı | Nereden | Anlamı |
|---|---|---|
| Requests (`89%`) | Pod tanımlarındaki `requests` toplamı | Scheduler bu ayrılmış payı sayar. Yüzde 100'e yaklaşınca yeni Pod sığmaz. |
| Gerçek kullanım (`83%`) | `oc adm top`, izleme verisi | O anki tüketim. Scheduler buna bakmaz. |
| Limits (`163%`) | Pod tanımlarındaki `limits` toplamı | Yüzde 100'ü aşabilir (aşırı taahhüt, overcommit). Herkes aynı anda limitine çıkarsa node yetmez. |

Kalan ayrılabilir pay yeni Pod'un isteğinden azsa Pod `Pending` kalır ve event'inde `Insufficient cpu` yazar; bunu I05'te kendiniz göreceksiniz.

### 9. İlk 60 Saniye Triyajı

"Küme bozuldu" mesajı geldiğinde her seferinde aynı üç komutla başlayın.

```bash
oc get co --no-headers | awk '$3!="True" || $4!="False" || $5!="False"'
```

Sağlıksız ClusterOperator var mı? Bu, 4. adımdaki süzgeçtir.

```bash
oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
```

Bütün namespace'lerde (`-A`) çalışmayan ve başarıyla bitmemiş Pod'lar.

```bash
oc get events -A --field-selector type=Warning --sort-by=.lastTimestamp | tail
```

Son uyarı event'leri; en yenisi en alttadır.

Beklenen (iki komutun çıktısı, kısaltılmış; içerik kümeye ve o anki duruma göre tamamen değişir):

```text
NAMESPACE       NAME                            READY   STATUS   RESTARTS   AGE
i10-pipelines   notes-api-run-9cxbx-fetch-pod   0/1     Error    0          5h37m
...
openshift-console   3s   Warning   ProbeError   pod/downloads-788cf488b-qcfjl    Liveness probe error: Get "http://10.217.0.76:8080/": context deadline exceeded ...
a11-monitoring      2s   Warning   Unhealthy    pod/notes-api-64df6d74d-r876x    Readiness probe failed: Get "http://10.217.1.38:8080/readyz": context deadline exceeded ...
```

İlk komut boşsa sorun platformda değil, iş yükündedir. İkinci ve üçüncü komut, hangi namespace'e ve hangi Pod'a bakacağınızı söyler.

### 10. Aynısı Web Console'da

Console'a `kubeadmin` ile girip **Compute → Nodes**'u açın:

![Nodes listesi](images/01-console-nodes.png)

1. Tek node `crc`, durumu `Ready`. Pod sayısı, bellek ve CPU sütunları izleme (monitoring) verisinden gelir. **Machine set** sütunu boştur: OpenShift Local'da MachineSet yoktur. Roller bu tabloda görünmez; node'a tıklayıp **Details** sekmesindeki etiketlere bakın (I06).

**Administration → Cluster Settings**:

![Cluster Settings](images/02-console-cluster-settings.png)

1. **Current version** `5.0.0`, **Channel** `stable-5.0` ve kanaldaki güncellemeler: 5. adımdaki `oc adm upgrade` çıktısının karşılığıdır. **Select a version** güncellemeye giden düğmedir; bu labda tıklamayın.
2. Sarı uyarı `Upgradeable=False` koşuludur: override'lar alt ve ana sürüm güncellemesini engeller (5. adım).

**ClusterOperators** sekmesi:

![ClusterOperators](images/03-console-clusteroperators.png)

1. **Status** sütunu 4. adımdaki üç koşulu tek kelimede toplar; sağlıklı Operator `Available` gösterir. Sorunlu bir Operator'da **Message** sütunu nedeni yazar.
2. `1 - 25 of 25`: `oc get co --no-headers | wc -l` çıktısı.

Bir Operator'a tıklayınca **Conditions** tablosu `oc get co <ad> -o jsonpath=...` ile okuduğunuz koşulları gösterir.

### 11. Kendiniz Deneyin

1. `openshift-console` namespace'indeki `downloads` Deployment'ını sıfıra indirin. Geri geliyor mu, ne kadar sürede? `relatedObjects` listesinde `openshift-console` namespace'i bulunan ClusterOperator'ları bulun.
2. `oc describe node crc` çıktısının `Non-terminated Pods` bölümünde en çok CPU isteyen (`CPU Requests`) Pod'u bulun. Hangi namespace'te, hangi bileşen?
3. Triyaj komutlarını çalıştırın ve bir uyarı event'i seçin. Bu event'i hangi bileşen yazmış, sorun platformda mı iş yükünde mi?

## Temizlik

```bash
rm -rf inspect-kube-apiserver
```

Sıfıra indirdiğiniz Console'u (7. adım) Operator kendisi geri getirdi. Kontrol edin:

```bash
oc get deployment console -n openshift-console
```

`READY` `1/1` olmalı. Lab kümede başka bir nesne oluşturmadı; silinecek başka bir şey yoktur.
