# B10 — PVC ile Kalıcı Veri

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- Container'ın içine yazılan verinin Pod silinince kaybolduğunu görmek.
- Kalıcı birim talebi (PersistentVolumeClaim, PVC) açıp Deployment'a bağlamak.
- Verinin Pod ve Deployment silinse bile PVC'de kaldığını doğrulamak.

## Ön Koşullar

- B05, B06 ve B09 tamamlanmış olmalı (Deployment, Route, volume).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

`hello-web` her istekte ziyaret sayacını `/app/data/visits.txt` dosyasına yazar. Bu dizin container'ın kendi katmanındaysa Pod'la birlikte silinir. PVC, depolama sınıfından (StorageClass) bir disk ister; OpenShift diski kalıcı birim (PersistentVolume, PV) olarak oluşturup PVC'ye bağlar. Pod PVC'yi bir dizine bağlar, Pod gidince disk kalır.

```mermaid
flowchart LR
    R["Route web"] --> S["Service web"] --> P["Pod web<br/>/app/data"]
    P -->|volumeMount| C["PVC web-data<br/>1Gi, RWO"]
    C -->|Bound| V["PV<br/>(otomatik)"]
    SC["StorageClass<br/>(varsayılan)"] -.->|oluşturur| V
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b10-pvc-storage
```

```bash
oc new-project b10-storage
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/deployment.yaml
```

Tek kopya ve `strategy: Recreate`: yeni Pod açılmadan önce eskisi kapanır. Diski aynı anda iki Pod'un kullanmaması için.

```bash
oc apply -f starter/deployment.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc expose deployment web --port=8080
```

```bash
oc create route edge web --service=web
```

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
echo "$HOST"
```

### 2. Volume Yokken

```bash
for i in 1 2 3; do curl -sk "https://$HOST/" | grep visits; done
```

`visits: 1`, `visits: 2`, `visits: 3`. `Application is not available` sayfası gelirse router Route'u henüz yüklememiştir; birkaç saniye sonra tekrarlayın.

```bash
oc delete pod -l app=web
```

Deployment yerine yeni bir Pod açar. Komut eski Pod tamamen silinene kadar bekler.

```bash
oc wait pod -l app=web --for=condition=Ready --timeout=120s
```

Yeni Pod hazır olana kadar bekler.

```bash
curl -sk "https://$HOST/" | grep visits
```

`visits: 1`: sayaç sıfırlandı, dosya eski Pod'la birlikte gitti.

### 3. PVC

```bash
oc get storageclass
```

Beklenen:

```text
NAME                                     PROVISIONER                        RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
crc-csi-hostpath-provisioner (default)   kubevirt.io.hostpath-provisioner   Retain          WaitForFirstConsumer   false                  38d
```

`(default)` yazan sınıf, `storageClassName` vermeyen PVC'lere disk sağlar. OpenShift Local'da diskler node'un kendi diskinde bir dizindir (hostpath).

```bash
cat starter/pvc.yaml
```

- `ReadWriteOnce` (RWO): disk aynı anda tek bir node'a bağlanabilir.
- `storage: 1Gi`: istenen boyut.

```bash
oc apply -f starter/pvc.yaml
```

```bash
oc get pvc
```

Beklenen:

```text
NAME       STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
web-data   Pending                                      crc-csi-hostpath-provisioner   <unset>                 5s
```

`Pending` hata değildir: bu sınıf diski, PVC'yi kullanan ilk Pod açılınca oluşturur (`WaitForFirstConsumer`).

### 4. PVC'yi Bağlama

```bash
cat starter/deployment-pvc.yaml
```

`volumes` PVC'yi Pod'a tanıtır, `volumeMounts` onu container'da `/app/data` dizinine bağlar.

```bash
oc apply -f starter/deployment-pvc.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get pvc
```

Beklenen:

```text
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
web-data   Bound    pvc-bc311930-e4e1-4440-89a8-747c2e58b0a0   79Gi       RWO            crc-csi-hostpath-provisioner   <unset>                 26s
```

`VOLUME` sütununda otomatik oluşturulan PV'nin adı var. `CAPACITY` 1Gi değil: hostpath sağlayıcısı boyut sınırı koymaz ve node diskinin tamamını yazar.

```bash
for i in 1 2 3; do curl -sk "https://$HOST/" | grep visits; done
```

`visits: 1`, `2`, `3`: yeni disk boş başladı.

### 5. Pod Silinince

```bash
oc delete pod -l app=web
```

```bash
oc wait pod -l app=web --for=condition=Ready --timeout=120s
```

```bash
curl -sk "https://$HOST/" | grep visits
```

`visits: 4`: yeni Pod aynı diski bağladı ve sayaç kaldığı yerden devam etti.

```bash
oc exec deployment/web -- cat /app/data/visits.txt
echo
```

`4`: dosya diskte duruyor.

### 6. Deployment Silinince

```bash
oc delete deployment web
```

```bash
oc get pvc
```

PVC hâlâ `Bound`: Deployment'ı silmek diski silmez. PVC'yi ancak siz silersiniz.

```bash
oc apply -f starter/deployment-pvc.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
curl -sk "https://$HOST/" | grep visits
```

`visits: 5`.

### 7. Aynısı Web Console'da

Console'da sol menüden **Storage → PersistentVolumeClaims → web-data**'yı açın (Project: `b10-storage`):

![web-data PVC'si](images/01-console-pvc.png)

1. **Bound**: PVC bir PV'ye bağlandı. Pod çalışmadan önce `Pending`'di (3. adım, `WaitForFirstConsumer`).
2. **Requested capacity** `1 GiB`, **Capacity** `79 GiB`: 3. adımda açıklanan hostpath davranışı. Gerçek depolama sağlayıcılarında ikisi eşittir.
3. **Access modes** `ReadWriteOnce`: Disk aynı anda tek node'a bağlanabilir.

**Storage → PersistentVolumeClaims → Create PersistentVolumeClaim** formu `starter/pvc.yaml`'ın karşılığıdır: StorageClass, ad, erişim modu ve boyut seçilir.

### 8. Kendiniz Deneyin

1. `starter/deployment-pvc.yaml`'ın bir kopyasında `claimName`'i yanlış yazın (`web-dat`) ve uygulayın. Yeni Pod hangi durumda kalıyor ve nedeni hangi olayda yazıyor? `strategy: Recreate` yüzünden uygulamaya `curl` gönderince ne görüyorsunuz? Doğru dosyayı yeniden uygulayarak düzeltin.
2. Deployment'ın `strategy` alanını `RollingUpdate` yapın ve `oc rollout restart` ile yeni bir rollout başlatın. Bir süre iki Pod aynı PVC'yi aynı anda bağlıyor mu? Tek node'lu OpenShift Local'da bu neden çalışıyor, çok node'lu bir kümede ne olabilirdi?
3. Bu görev veriyi siler, en son yapın: Pod çalışırken `web-data` PVC'sini silin; komut takılıp kalmasın diye `--wait=false` ekleyin. PVC hangi durumda kalıyor? PVC'nin YAML'ındaki `finalizers` alanı neyi koruyor? Ardından Deployment'ı silin ve PVC'nin ne olduğuna bakın. Temizlik'teki PV silme komutu bu durumda da çalışır; Developer Sandbox'ta temizlik komutuna `--ignore-not-found` ekleyin.

## Temizlik

```bash
oc delete project b10-storage
```

Proje silinince PVC de silinir, ama OpenShift Local'da PV kalır: depolama sınıfının geri kazanma politikası (reclaim policy) `Retain` olduğu için PV `Released` durumuna geçer. PV küme genelinde bir nesnedir; yönetici kimliğiyle (`crc-admin` bağlamı) bakın:

```bash
oc --context crc-admin get pv -o jsonpath='{range .items[?(@.spec.claimRef.namespace=="b10-storage")]}{.metadata.name}{" "}{.status.phase}{"\n"}{end}'
```

Bu labın PV'si `Released` olarak listelenir (hâlâ `Bound` yazıyorsa birkaç saniye sonra tekrarlayın). Silin:

```bash
oc --context crc-admin delete pv $(oc --context crc-admin get pv -o jsonpath='{.items[?(@.spec.claimRef.namespace=="b10-storage")].metadata.name}')
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route/web service/web deployment/web pvc/web-data
```
