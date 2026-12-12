# B04 — Pod Çalıştırma ve İnceleme

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3`, `ubi10/ubi-minimal` | 18080 (port-forward, yerel) |

## Amaç

- `oc run` ile Pod çalıştırmak; `describe`, `events` ve `logs` ile incelemek.
- `oc exec`, `oc rsh` ve `oc port-forward` ile çalışan bir Pod'a erişmek.
- Pod'un kendini yenilemediğini görmek ve çekilemeyen bir image'ı olay kayıtlarından bulup düzeltmek.

## Ön Koşullar

- B01 tamamlanmış olmalı (`oc login`, proje, `oc get`).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

Pod, aynı ağı ve depolamayı paylaşan bir veya birkaç container'dır; Kubernetes'in çalıştırdığı en küçük birimdir. Scheduler Pod'a bir node seçer, o node'daki kubelet image'ı çeker ve container'ı başlatır. OpenShift her Pod'u `restricted-v2` güvenlik kısıtıyla (SCC) çalıştırır: container root olamaz, projeye ayrılmış rastgele bir kullanıcı numarası (UID) alır.

```mermaid
flowchart LR
    O["oc run"] --> A["API server"] --> S["Scheduler"]
    S --> K["kubelet (node crc)"]
    K --> I["image çek"] --> C["container başlat<br/>restricted-v2, rastgele UID"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/beginner/lab-b04-pods
```

```bash
oc new-project b04-pods
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. İlk Pod

```bash
oc run web --image=ghcr.io/hakanbayraktar/hello-web:v3 --port=8080
```

`oc run` tek bir Pod açar. `--port` container'ın dinlediği portu kayda geçirir.

```bash
oc get pods
```

`STATUS` önce `ContainerCreating` olabilir; image indikten sonra `Running` olur. Hazır olmasını bekleyin:

```bash
oc wait --for=condition=Ready pod/web --timeout=120s
```

```bash
oc get pod web -o wide
```

Beklenen:

```text
NAME   READY   STATUS    RESTARTS   AGE   IP             NODE   NOMINATED NODE   READINESS GATES
web    1/1     Running   0          1s    10.217.1.192   crc    <none>           <none>
```

`-o wide` Pod'un IP adresini ve çalıştığı node'u ekler. OpenShift Local'da tek node vardır: `crc`.

### 3. İnceleme: describe, events, logs

```bash
oc describe pod web
```

Çıktının üstünde etiketler (`run=web`), IP ve `openshift.io/scc: restricted-v2`; sonundaki `Events` bölümünde Pod'un hikâyesi vardır: `Scheduled` → `AddedInterface` → `Pulling` → `Pulled` → `Created` → `Started`. Image node'da zaten varsa `Pulling` satırı çıkmaz, `Pulled` satırı `already present on machine` yazar.

```bash
oc get events --sort-by=.lastTimestamp
```

Aynı olaylar projedeki diğer nesnelerinkilerle birlikte, zamana göre sıralı listelenir.

```bash
oc logs web
```

`hello-web v3 listening on 0.0.0.0:8080`: `oc logs` container'ın standart çıktısını gösterir.

### 4. Pod'un İçine Komut Gönderme

```bash
oc exec web -- id
```

Beklenen:

```text
uid=1002070000(1002070000) gid=0(root) groups=0(root),1002070000
```

`--` sonrası container içinde çalışır. Image `USER 1001` diyor ama OpenShift projenin aralığından rastgele bir UID verdi. Hangi güvenlik kısıtının uygulandığını Pod'un üzerinde görebilirsiniz:

```bash
oc get pod web -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
```

`restricted-v2`.

```bash
oc rsh web
```

`oc rsh` container içinde etkileşimli bir kabuk açar. Kabukta şunları deneyin, sonra `exit` ile çıkın:

```text
echo $HOSTNAME
ls /app
exit
```

`$HOSTNAME` Pod adını (`web`), `ls /app` uygulama dosyalarını gösterir. Küçük image'larda `hostname`, `ps`, `curl` gibi araçlar bulunmaz; kabuğun kendi komutlarıyla idare edersiniz.

### 5. Port-forward ile Erişim

Pod'un IP'si yalnızca cluster içinden erişilebilir. `oc port-forward` yerel bir portu Pod'a tüneller:

```bash
oc port-forward pod/web 18080:8080 &
```

`18080` bilgisayarınızdaki port, `8080` Pod'daki porttur. `&` komutu arka planda çalıştırır.

```bash
curl -s localhost:18080
```

Beklenen:

```text
Handling connection for 18080
Merhaba
version: v3
host: web
uid: 1002070000 gid: 0
visits: 1
```

`Handling connection` satırı arka plandaki port-forward'dan gelir.

```bash
oc logs web --tail=1
```

`"GET / HTTP/1.1" 200` satırı: isteğiniz Pod'un loguna düşmüştür. Pod isteği port-forward tünelinden geldiği için `127.0.0.1` görür. Tüneli kapatın:

```bash
kill %1
```

### 6. Pod Kendini Yenilemez

Önce container'ı durdurun:

```bash
oc exec web -- sh -c 'kill 1'
```

`kill` programı image'da yok; `sh -c` kabuğun kendi `kill` komutunu kullanır. PID 1 uygulamanın kendisidir.

```bash
oc get pod web
```

Beklenen:

```text
NAME   READY   STATUS    RESTARTS     AGE
web    1/1     Running   1 (9s ago)   14s
```

Kubelet aynı Pod içinde container'ı yeniden başlattı; Pod adı ve IP'si değişmedi. Şimdi Pod'un kendisini silin:

```bash
oc delete pod web
```

```bash
oc get pods
```

`No resources found in b04-pods namespace.` Silinen Pod'u geri getiren kimse yoktur. B05'te bunu Deployment yapacak.

### 7. YAML ile Pod

```bash
cat starter/pod.yaml
```

Aynı image; `GREETING=Selam` ortam değişkeni ve kaynak istekleri (requests/limits) eklenmiş.

```bash
oc apply -f starter/pod.yaml
```

```bash
oc wait --for=condition=Ready pod/hello --timeout=120s
```

```bash
oc exec hello -- printenv GREETING
```

`Selam`.

### 8. Tek Seferlik Pod

```bash
oc run once --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 --restart=Never -- cat /etc/redhat-release
```

`--restart=Never` iş bitince container'ın yeniden başlatılmamasını söyler. `--` sonrası container'ın çalıştıracağı komuttur.

```bash
oc get pod once
```

İş bitince `STATUS` `Completed` olur. Birkaç saniye bekleyip tekrar bakın.

```bash
oc logs once
```

Beklenen:

```text
Red Hat Enterprise Linux release 10.3 (Coughlan)
```

Biten Pod'un logu, Pod silinene kadar okunabilir.

### 9. Bozuk Pod

Var olmayan bir image etiketiyle Pod açın:

```bash
oc run broken --image=ghcr.io/hakanbayraktar/hello-web:v99
```

```bash
oc get pod broken
```

`STATUS` önce `ErrImagePull`, sonra `ImagePullBackOff` olur: kubelet image'ı çekemiyor ve aralarını açarak yeniden deniyor. Nedenini olaylarda arayın:

```bash
oc get events --field-selector involvedObject.name=broken
```

Beklenen:

```text
1s          Warning   Failed           pod/broken   Failed to pull image "ghcr.io/hakanbayraktar/hello-web:v99": ... manifest unknown
1s          Warning   Failed           pod/broken   Error: ErrImagePull
17s         Normal    BackOff          pod/broken   Back-off pulling image "ghcr.io/hakanbayraktar/hello-web:v99"
```

`manifest unknown`: registry bu etiketi tanımıyor. Pod'daki image alanı değiştirilebilir; doğru etiketi verin:

```bash
oc set image pod/broken broken=ghcr.io/hakanbayraktar/hello-web:v3
```

`broken=` container adıdır; `oc run` container'a Pod'un adını verir.

```bash
oc get pod broken
```

Birkaç saniye içinde `Running`.

### 10. Aynısı Web Console'da

Console'da sol menüden **Workloads → Pods**'u açın, üstten **Project: b04-pods**'u seçin. Bu labda oluşturduğunuz Pod'lar burada listelenir (temizlik öncesi):

![Pod listesi](images/01-console-pods.png)

1. `web`: `Running`, `1/1` hazır. `oc get pods` çıktısının aynısı; ek olarak bellek ve CPU kullanımı görünür.
2. `broken`: `ImagePullBackOff`. Duruma tıklayınca nedeni açılır (9. adım).
3. `once`: `Completed`. Tek seferlik Pod işini bitirdi ve yeniden başlatılmadı (8. adım).

`web`'e tıklayın. Üstteki sekmeler komutların karşılığıdır: **Logs** = `oc logs`, **Events** = `oc describe` altındaki olaylar, **Terminal** = `oc rsh`. **Terminal**'i açıp `id` ve `echo $HOSTNAME` yazın:

![Pod terminali](images/02-console-terminal.png)

1. **Logs** ve **Events** sekmeleri.
2. **Terminal** sekmesi: Pod'un içinde bir kabuk açar.
3. `id` çıktısı 4. adımdakiyle aynı: projeye ayrılmış rastgele UID, grup `0`. Image'da `ps` ve `hostname` gibi araçlar yoktur; küçük image'larda bu normaldir.

### 11. Kendiniz Deneyin

1. `ubi-minimal` image'ıyla var olmayan bir dosyayı okuyan (`cat /yok`) iki Pod açın: birini `--restart=Never` ile, diğerini bu bayrak olmadan. `STATUS` sütunları neden farklı? Container'ın çıkış kodunu (exit code) `oc describe` çıktısında bulun. Developer Sandbox'ta temizlikte bu iki Pod'u da silin.
2. `hello` Pod'una `oc port-forward` ile yanlış bir porta (Pod tarafında `9090`) tünel açıp `curl` gönderin. Hatayı hangi satır söylüyor? Doğru portu Pod'un YAML'ında hangi alandan okursunuz? Bitince tüneli kapatın.
3. `starter/pod.yaml`'ın bir kopyasında `GREETING` değerini değiştirip `oc apply` ile `hello` Pod'una uygulayın. Hata mesajı ne diyor? 9. adımda image alanı değişebilmişti; çalışan bir Pod'un ortam değişkenini değiştirmenin yolu ne?

## Temizlik

```bash
oc delete project b04-pods
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın Pod'larını silin:

```bash
oc delete pod hello once broken
```
