# B09 — ConfigMap ve Secret

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- Uygulama ayarlarını image'dan ayırıp ConfigMap ve Secret'ta tutmak.
- Ayarları ortam değişkeni (`env`, `envFrom`) ve dosya (volume) olarak vermek.
- Ayar değişince ne zaman rollout gerektiğini görmek.
- Eksik ConfigMap'in yeni Pod'u nasıl durdurduğunu ve hizmetin neden kesilmediğini görmek.
- `subPath` ile bağlanan dosyanın ConfigMap değişince güncellenmediğini görmek.
- ConfigMap'i değişmez (immutable) yapmak.

## Ön Koşullar

- B05, B06 ve B07 tamamlanmış olmalı (Deployment, Route, rollout).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

ConfigMap düz metin ayarları, Secret parola ve token gibi hassas değerleri tutar. İkisi de Pod'a ortam değişkeni ya da dosya olarak bağlanır. Ortam değişkeni Pod açılırken bir kez okunur; dosya ise ConfigMap değişince kubelet tarafından güncellenir.

```mermaid
flowchart LR
    CM["ConfigMap web-config<br/>GREETING, APP_VERSION"] -->|env / envFrom| P["Pod web"]
    SE["Secret web-secret<br/>API_TOKEN"] -->|envFrom| P
    CF["ConfigMap web-files<br/>motd.txt"] -->|volume<br/>/etc/web| P
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b09-configmap-secret
```

```bash
oc new-project b09-config
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
oc apply -f starter/deployment.yaml
```

B07'deki Deployment'ın tek kopyalı ve ortam değişkensiz hali.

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

```bash
curl -sk "https://$HOST/"
```

Beklenen:

```text
Merhaba
version: v3
host: web-5866fbd8cf-599t5
uid: 1002140000 gid: 0
visits: 1
```

`Merhaba` ve `version: v3` image'ın içine yazılmış varsayılanlardır. `Application is not available` sayfası gelirse router yeni Route'u henüz yüklememiştir; birkaç saniye sonra tekrarlayın.

### 2. Değerden ConfigMap ve `env`

```bash
oc create configmap web-config --from-literal=GREETING="Merhaba ConfigMap" --from-literal=APP_VERSION=v3-cm
```

`--from-literal=ANAHTAR=DEĞER` her seferinde bir anahtar ekler.

```bash
oc get configmap web-config -o yaml
```

İki anahtar `data:` altında düz metin olarak durur.

```bash
oc set env deployment/web --from=configmap/web-config
```

ConfigMap'in her anahtarı için Deployment'a bir ortam değişkeni ekler. Pod şablonu değiştiği için yeni bir rollout başlar.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc set env deployment/web --list
```

Beklenen:

```text
# deployments/web, container web
# APP_VERSION from configmap web-config, key APP_VERSION
# GREETING from configmap web-config, key GREETING
```

Değerler Deployment'a kopyalanmadı; ConfigMap'teki anahtara referans verildi.

```bash
curl -sk "https://$HOST/"
```

`Merhaba ConfigMap` ve `version: v3-cm`.

### 3. ConfigMap Değişince

```bash
oc set data configmap/web-config GREETING=Selam
```

```bash
curl -sk "https://$HOST/"
```

Hâlâ `Merhaba ConfigMap`: ortam değişkeni Pod açılırken okundu, çalışan süreç değişikliği görmez.

```bash
oc rollout restart deployment/web
```

Pod şablonuna bir zaman damgası yazar ve yeni Pod'lar açar.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
curl -sk "https://$HOST/"
```

Şimdi `Selam`.

### 4. Secret ve `envFrom`

```bash
oc create secret generic web-secret --from-literal=API_TOKEN=ornek-deger-123
```

`generic`: anahtar-değer çiftlerinden oluşan sıradan Secret.

```bash
oc get secret web-secret -o jsonpath='{.data.API_TOKEN}'
echo
```

`b3JuZWstZGVnZXItMTIz`: değer base64 ile kodlanmıştır, şifrelenmemiştir.

```bash
oc get secret web-secret -o jsonpath='{.data.API_TOKEN}' | base64 -d
echo
```

`ornek-deger-123`. Secret'ı okuma yetkisi olan herkes değeri görebilir; Secret'ı korumak RBAC'in işidir.

```bash
cat starter/deployment-envfrom.yaml
```

`envFrom`, ConfigMap'in ve Secret'ın bütün anahtarlarını tek tek yazmadan ortam değişkenine çevirir.

```bash
oc replace -f starter/deployment-envfrom.yaml
```

`replace`, Deployment'ı dosyadaki tanımla olduğu gibi değiştirir; 2. adımda `oc set env` ile eklenen satırlar gider. `oc apply` bu satırları birleştirerek korurdu.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc exec deployment/web -- printenv GREETING APP_VERSION API_TOKEN
```

Beklenen:

```text
Selam
v3-cm
ornek-deger-123
```

### 5. Dosyadan ConfigMap ve Volume

```bash
cat starter/motd.txt
```

```bash
oc create configmap web-files --from-file=starter/motd.txt
```

`--from-file`: anahtar dosyanın adı (`motd.txt`), değer dosyanın içeriği olur.

```bash
oc set volume deployment/web --add --name=files --type=configmap --configmap-name=web-files --mount-path=/etc/web
```

- `--name`: Pod içindeki volume adı.
- `--type=configmap --configmap-name`: kaynağı.
- `--mount-path`: container'da bağlanacağı dizin. Her anahtar bu dizinde bir dosya olur.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc exec deployment/web -- cat /etc/web/motd.txt
```

`Duyuru: sistem bu hafta normal calisiyor.`

### 6. Volume'daki Dosya Kendiliğinden Güncellenir

```bash
oc set data configmap/web-files motd.txt="Duyuru: pazar 02.00'de bakim var."
```

```bash
for i in 1 2 3 4; do sleep 15; oc exec deployment/web -- cat /etc/web/motd.txt; echo; done
```

Dört kez 15 saniye arayla dosyayı okur. Yeni metin rollout olmadan, en geç bir iki dakika içinde dosyaya yansır. Uygulama bu dosyayı her okuyuşta yeni değeri görür; ortam değişkeninde bunun için 3. adımdaki gibi yeniden başlatma gerekiyordu.

```bash
oc rollout history deployment/web
```

Beş revizyon: ConfigMap değişikliği yeni revizyon açmadı.

### 7. Eksik ConfigMap

Biri temizlik yaparken `web-config`'i sildi; bir sonraki yeniden başlatmada ne olur?

```bash
oc delete configmap web-config
```

```bash
oc rollout restart deployment/web
```

```bash
oc get pods
```

Restart'tan yaklaşık 20 saniye sonra çalıştırın.

Beklenen:

```text
NAME                   READY   STATUS                       RESTARTS   AGE
web-8654f8d9f8-cqrqz   1/1     Running                      0          24s
web-d5c946fbb-959fh    0/1     CreateContainerConfigError   0          21s
```

Yeni Pod `CreateContainerConfigError`: `envFrom` ile bağlı ConfigMap yok, container oluşturulamıyor. Eski Pod `Running` kalır; yeni Pod hazır olmadığı için Deployment onu silmez ve uygulama yanıt vermeye devam eder.

```bash
oc get events --field-selector reason=Failed -o custom-columns=OBJ:.involvedObject.name,MSG:.message
```

`--field-selector reason=Failed`: yalnızca başarısız olay (event) kayıtlarını getirir; `custom-columns` iki sütun seçer.

Beklenen (kısaltılmış):

```text
OBJ                   MSG
web-d5c946fbb-959fh   Error: configmap "web-config" not found
```

ConfigMap'i aynı değerlerle geri oluşturun:

```bash
oc create configmap web-config --from-literal=GREETING=Selam --from-literal=APP_VERSION=v3-cm
```

```bash
oc rollout status deployment/web --timeout=120s
```

Elle başka bir şey yapmadan, yaklaşık 4 saniyede `successfully rolled out` gelir: kubelet ConfigMap'i bulunca container'ı açar. Eksik ConfigMap hizmeti kesmez ama rollout'u durdurur.

### 8. subPath Tuzağı

Uygulama dosyayı `/etc/motd.txt` gibi tek bir yolda bekliyor; dizin değil, tek dosya bağlamanız gerekiyor.

```bash
oc set volume deployment/web --add --name=motd --type=configmap --configmap-name=web-files --mount-path=/etc/motd.txt --sub-path=motd.txt
```

`--sub-path=motd.txt`: ConfigMap'in yalnızca `motd.txt` anahtarını `--mount-path`'teki tek dosya olarak bağlar. Aynı ConfigMap artık iki yerde: `/etc/web` dizini ve `/etc/motd.txt` dosyası.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc exec deployment/web -- grep -H . /etc/web/motd.txt /etc/motd.txt
```

`grep -H .` her dosyanın içeriğini başına dosya adını yazarak gösterir. Beklenen:

```text
/etc/web/motd.txt:Duyuru: pazar 02.00'de bakim var.
/etc/motd.txt:Duyuru: pazar 02.00'de bakim var.
```

İki dosyada da 6. adımdaki duyuru var.

```bash
oc set data configmap/web-files motd.txt="Duyuru: bakim iptal."
```

```bash
for i in 1 2 3 4; do sleep 15; oc exec deployment/web -- grep -H . /etc/web/motd.txt /etc/motd.txt; done
```

Dört kez, 15 saniye arayla iki dosyayı okur. Beklenen (son tur):

```text
/etc/web/motd.txt:Duyuru: bakim iptal.
/etc/motd.txt:Duyuru: pazar 02.00'de bakim var.
```

Dizindeki dosya yaklaşık 10 saniye ile bir dakika arasında `Duyuru: bakim iptal.` olur. `subPath` ile bağlanan dosya eski metinde kalır; Pod yeniden başlatılana kadar güncellenmez. `subPath` kullanıyorsanız ConfigMap değişikliğinden sonra `oc rollout restart` gerekir.

### 9. Değişmez (immutable) ConfigMap

`web-config` üretimde hiç değişmemeli; yanlışlıkla yapılan bir `oc set data` bütün Pod'ları etkilemesin.

```bash
oc patch configmap web-config -p '{"immutable":true}'
```

`immutable: true`: ConfigMap'in `data` alanı artık değiştirilemez. Kubelet de değişmez ConfigMap'leri izlemeyi bırakır; çok sayıda ConfigMap olan kümelerde API sunucusunun yükü azalır.

```bash
oc set data configmap/web-config GREETING=Merhaba
```

Beklenen:

```text
The ConfigMap "web-config" is invalid: data: Forbidden: field is immutable when `immutable` is set
```

Değişiklik reddedildi. Bu ayar geri alınamaz: `immutable` alanını `false` yapamazsınız. Değeri değiştirmek için ConfigMap'i silip yeniden oluşturur, ardından `oc rollout restart` ile Pod'ları yenilersiniz.

### 10. Aynısı Web Console'da

Console'da sol menüden **Workloads → Deployments → web**'i açın (Project: `b09-config`) ve **Environment** sekmesine geçin:

![web Deployment'ının ortam değişkenleri](images/01-console-environment.png)

1. **Environment** sekmesi: `oc set env --list` karşılığı.
2. **All values from existing ConfigMaps or Secrets (envFrom)**: 4. adımdaki `envFrom`. `web-config` ve `web-secret`'in bütün anahtarları değişken olur.
3. **Add from ConfigMap or Secret**: Tek bir anahtarı tek bir değişkene bağlar (`env` + `valueFrom`).

Burada yapılan değişiklik **Save** ile Deployment'a yazılır ve yeni rollout başlatır, `oc set env` gibi.

Sol menüden **Workloads → ConfigMaps → web-files**'ı açıp aşağı kaydırın:

![web-files ConfigMap'i](images/02-console-configmap.png)

1. `motd.txt` anahtarı ve içeriği. Volume olarak bağlandığı için Pod'da `/etc/web/motd.txt` dosyası olarak görünür (5. adım).

### 11. Kendiniz Deneyin

1. `web-secret`'i `/etc/secret` dizinine volume olarak bağlayın ve `API_TOKEN` dosyasını okuyun. Secret'ı `oc set data` ile değiştirin; dosya güncelleniyor mu, ortam değişkeni güncelleniyor mu?
2. Değişmez `web-config`'te `GREETING` değerini `Merhaba` yapın. Yeni değerin `curl` çıktısına ulaşması için hangi komutlar gerekti?
3. Var olmayan bir ConfigMap'teki tek bir anahtarı `env` + `valueFrom.configMapKeyRef` ile, `optional: true` ekleyerek bağlayın (`oc edit deployment/web`). Pod bu sefer neden açılıyor? Değişkenin değeri ne?

## Temizlik

```bash
oc delete project b09-config
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route/web service/web deployment/web configmap/web-config configmap/web-files secret/web-secret
```
