# I01 — Deployment Stratejileri: Recreate, Blue-Green, Canary

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- RollingUpdate ile Recreate stratejisini kesinti süresini ölçerek karşılaştırmak.
- Route'un hedef Service'ini değiştirerek blue-green geçiş ve geri dönüş yapmak.
- `oc set route-backends` ile trafiği iki sürüm arasında ağırlıkla bölmek (canary).

## Ön Koşullar

- B06 ve B07 tamamlanmış olmalı (Route, rollout ve rollback).
- İki terminal gerekir. OpenShift Local'da ikisi de VM'de açılır; Developer Sandbox'ta ikisi de kendi bilgisayarınızda.

## Mimari ve Çalışma Modeli

Strateji tek bir Deployment'ın Pod'larını nasıl değiştireceğini söyler: RollingUpdate yeni Pod hazır olmadan eskisini silmez, Recreate önce hepsini kapatır. Blue-green ve canary ise iki ayrı Deployment ile Route seviyesinde yapılır: Route ya tek bir Service'e (blue-green) ya da ağırlıklarla birden çok Service'e (canary) gider.

```mermaid
flowchart LR
    U["curl döngüsü"] --> R["Route web<br/>(edge TLS, port: http)"]
    R -->|"ağırlık"| SB["Service blue"] --> DB["Deployment blue<br/>APP_VERSION=v1"]
    R -->|"ağırlık"| SG["Service green"] --> DG["Deployment green<br/>APP_VERSION=v2"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Blue Sürüm

```bash
cd ~/openshift/intermediate/lab-i01-deployment-strategies
```

```bash
oc new-project i01-strategies
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/blue.yaml
```

Üç kopyalı `blue` Deployment'ı (`APP_VERSION=v1`) ve `blue` Service'i. İki ayrıntıya bakın: Service portunun adı `http`, container'da da `preStop` ile 5 saniyelik bekleme var. Bekleme, Pod kapanmadan önce router'ın ona trafik göndermeyi bırakmasına zaman tanır.

```bash
oc apply -f starter/blue.yaml
```

```bash
oc rollout status deployment/blue --timeout=120s
```

### 2. Route ve İzleme Döngüsü

```bash
oc create route edge web --service=blue --port=http
```

`--port=http`: Route, Service portunu adıyla gösterir. Bu ad, Route'un arkasındaki **bütün** Service'lerde aynı olmalıdır; yoksa canary adımında ikinci Service hiç trafik almaz. `green` Service'inin portu da `http` adını taşır.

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
version: v1
host: blue-7894546fbb-cwnfd
```

`Application is not available` sayfası gelirse birkaç saniye bekleyip tekrarlayın: router yeni Route'u birkaç saniyede yükler.

**İkinci terminali** açın ve Route adresini orada da alın:

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
```

Döngüyü başlatın. Her saniye bir istek gönderir; yanıt gelirse sürümü, gelmezse `HATA` yazar:

```bash
while true; do echo "$(date +%T) $(curl -sk -m 2 "https://$HOST/" | grep -o 'version: v[0-9]' || echo HATA)"; sleep 1; done
```

Döngü lab boyunca açık kalsın. Komutları birinci terminalde çalıştırın, sonucu ikinci terminalde izleyin.

### 3. RollingUpdate: Kesintisiz

```bash
oc get deployment blue -o jsonpath='{.spec.strategy}{"\n"}'
```

Varsayılan strateji: `{"rollingUpdate":{"maxSurge":"25%","maxUnavailable":"25%"},"type":"RollingUpdate"}`.

```bash
oc rollout restart deployment/blue
```

`rollout restart` Pod şablonuna bir zaman damgası ekler; bütün Pod'lar yeni bir sürüm gibi yeniden açılır.

```bash
oc rollout status deployment/blue --timeout=120s
```

İkinci terminalde her satır `version: v1`; hiç `HATA` yok. Yeni Pod'lar hazır olmadan eskiler kapatılmadı.

### 4. Recreate: Kesintiyi Ölçün

Stratejiyi değiştirin:

```bash
oc patch deployment/blue --type=merge -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
```

`"rollingUpdate":null` zorunludur: Recreate'te `rollingUpdate` alanı bulunamaz, API isteği reddeder.

```bash
oc rollout restart deployment/blue
```

```bash
oc rollout status deployment/blue --timeout=120s
```

İkinci terminalde birkaç saniye `HATA` görürsünüz:

```text
18:15:43 version: v1
18:15:44 HATA
...
18:15:49 HATA
18:15:50 version: v1
```

Bu çalıştırmada kesinti 6 saniye sürdü: önce üç Pod da kapandı, sonra yenileri açıldı. Recreate, eski ve yeni sürüm aynı anda çalışamıyorsa (örneğin aynı diski tek başına kullanması gerekiyorsa) seçilir. Stratejiyi geri alın:

```bash
oc patch deployment/blue --type=merge -p '{"spec":{"strategy":{"type":"RollingUpdate"}}}'
```

`maxSurge` ve `maxUnavailable` verilmediği için API varsayılanları (`25%`) yeniden yazar.

### 5. Blue-Green: Tek Hamlede Geçiş

Yeni sürümü ayrı bir Deployment olarak açın:

```bash
oc apply -f starter/green.yaml
```

```bash
oc rollout status deployment/green --timeout=120s
```

`green` çalışıyor ama henüz trafik almıyor; Route hâlâ `blue`'ya gidiyor. Route'u çevirin:

```bash
oc patch route web --type=merge -p '{"spec":{"to":{"name":"green"}}}'
```

```bash
oc get route web
```

`SERVICES` sütunu `green`. İkinci terminalde satırlar bir iki saniye içinde `version: v2` olur, arada `HATA` yoktur. Sorun çıktığını varsayın ve geri dönün:

```bash
oc patch route web --type=merge -p '{"spec":{"to":{"name":"blue"}}}'
```

Satırlar yeniden `version: v1`. Geri dönüş bir komut kadar hızlıdır; bedeli, iki sürümün kaynaklarının aynı anda ayrılmış olmasıdır (6 Pod).

İkinci terminaldeki döngüyü `Ctrl+C` ile durdurun.

### 6. Canary: Ağırlıkla Bölme

Trafiğin %10'unu `green`'e verin:

```bash
oc set route-backends web blue=90 green=10
```

İlk yazılan Service birincil hedef olur, ikincisi ek hedef (`alternateBackends`). Ağırlıklar görecelidir.

```bash
oc set route-backends web
```

Beklenen:

```text
NAME        KIND     TO     WEIGHT
routes/web  Service  blue   90 (90%)
routes/web  Service  green  10 (10%)
```

Ağırlık değişikliği router'a birkaç saniyede yansır; 10 saniye bekleyip 50 istek gönderin ve sürümleri sayın:

```bash
for i in $(seq 1 50); do curl -sk "https://$HOST/" | grep -o 'version: v[0-9]'; done | sort | uniq -c
```

Beklenen:

```text
     46 version: v1
      4 version: v2
```

Sayılar sizde biraz farklı olabilir; oran ağırlığa yakın olmalıdır. Hata yoksa payı artırın:

```bash
oc set route-backends web blue=50 green=50
```

10 saniye bekleyip sayımı tekrarlayın; bu çalıştırmada `26 v1 / 24 v2` çıktı. Son olarak bütün trafiği yeni sürüme verin:

```bash
oc set route-backends web blue=0 green=100
```

10 saniye bekleyip sayın:

```bash
for i in $(seq 1 20); do curl -sk "https://$HOST/" | grep -o 'version: v[0-9]'; done | sort | uniq -c
```

`20 version: v2`. `blue` Route'ta ağırlık `0` ile duruyor: geri dönmek için tek komut yeter (`oc set route-backends web blue=100 green=0`).

### 7. Aynısı Web Console'da

Console'da 6. adımın başındaki `blue=90 green=10` ayarını görün. Sol menüden **Networking → Routes → web**'i açın (Project: `i01-strategies`) ve sayfayı **Traffic** bölümüne kaydırın:

![web Route'unun trafik dağılımı](images/01-console-route-traffic.png)

1. **Traffic**: Route'un arkasındaki iki Service ve ağırlıkları. `oc set route-backends web` çıktısının aynısı; yüzde sütunu ağırlıklardan hesaplanır.

Ağırlıkları formla değiştirmek için **Actions → Edit Route**'u açın: Ana Service için **Service weight**, ikinci Service için **Alternate Service** ve **Alternate Service weight** alanları vardır (0–255 arası).

### 8. Kendiniz Deneyin

1. İkinci terminalde 2. adımdaki döngüyü yeniden başlatın. `green` Deployment'ının hazırlık kontrolünü var olmayan bir yola çevirin (`oc set probe ... --readiness --get-url=...`). Rollout neden ilerlemiyor, trafik neden hiç kesilmiyor? `oc rollout status` ve `oc get pods` ile gösterin, sonra `oc rollout undo` ile geri alın.
2. `starter/blue.yaml`'daki Service'i ayrı bir dosyaya kopyalayın; adını `blue2`, port adını `web` yapıp uygulayın. Trafiği `green` ile `blue2` arasında yarı yarıya bölün ve 50 isteği sayın. `version: v1` neden hiç gelmiyor? Nedeni Route'un YAML'ında gösterin (`spec.port`). Bitince `blue2` Service'ini silin.
3. Ağırlıkları `blue=50 green=50` yapın ve `green`'i 1 kopyaya indirin (`blue` 3 kopyada kalsın). 50 isteği yeniden sayın: Oran 50/50'ye mi, 3/1'e mi yakın? Sonucu, Route ağırlığının Service'e mi Pod'a mı uygulandığıyla açıklayın.

## Temizlik

```bash
oc delete project i01-strategies
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route web
```

```bash
oc delete -f starter/blue.yaml -f starter/green.yaml
```
