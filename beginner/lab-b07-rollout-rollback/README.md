# B07 — Rollout, Ölçekleme ve Geri Alma

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- Deployment'ı ölçeklemek ve yeni sürümü kesintisiz yayınlamak.
- Bozuk bir sürümün eski Pod'ları neden bozmadığını görmek.
- `oc rollout undo` ile önceki sürüme dönmek.
- Değişikliğin nedenini `kubernetes.io/change-cause` notuyla geçmişe yazmak.
- İlerleme süresi sınırıyla (progress deadline) takılan rollout'u hata koduyla bitirmek.
- `--to-revision` ile önceki değil, istediğiniz revizyona dönmek.
- `oc rollout pause` ve `resume` ile iki değişikliği tek rollout'ta yayınlamak.

## Ön Koşullar

- B05 ve B06 tamamlanmış olmalı (Deployment, Service ve Route).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

Deployment Pod'ları doğrudan yönetmez. Her sürüm için bir ReplicaSet açar; yeni ReplicaSet büyürken eskisi küçülür. Eski ReplicaSet silinmez, 0 Pod ile saklanır ve geri alma onu yeniden büyütür.

```mermaid
flowchart LR
    U["curl"] --> R["Route web<br/>(edge TLS)"] --> S["Service web"]
    S --> P1[Pod] & P2[Pod] & P3[Pod]
    D["Deployment web"] --> RS2["ReplicaSet v2<br/>3 Pod"]
    D --> RS1["ReplicaSet v1<br/>0 Pod"]
    RS2 --> P1 & P2 & P3
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b07-rollout-rollback
```

```bash
oc new-project b07-rollout
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/deployment.yaml
```

Üç kopya, `APP_VERSION=v1` ortam değişkeni ve `/healthz` adresine bakan bir hazırlık kontrolü (readiness probe) tanımlıdır.

```bash
oc apply -f starter/deployment.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

`successfully rolled out` yazınca hazırdır.

```bash
oc get deployment,replicaset,pods
```

Deployment `READY 3/3`; tek bir ReplicaSet ve adları onunla başlayan üç Pod görürsünüz.

### 2. Service ve Route

```bash
oc expose deployment web --port=8080
```

```bash
oc create route edge web --service=web
```

`edge`: TLS router'da sonlanır; tarayıcı HTTPS ile bağlanır, router Pod'a HTTP ile gider.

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
host: web-65f75f7784-xkc7p
```

`host` satırı yanıtı veren Pod'dur; komutu birkaç kez çalıştırırsanız farklı Pod adları görebilirsiniz.

### 3. Ölçekleme

```bash
oc scale deployment/web --replicas=5
```

```bash
oc get pods
```

İki yeni Pod `Pending` veya `ContainerCreating` ile başlar, birkaç saniyede `Running` olur. Ölçekleme yeni ReplicaSet açmaz; aynı ReplicaSet büyür. Tekrar üçe indirin:

```bash
oc scale deployment/web --replicas=3
```

### 4. Yeni Sürüm (Rollout)

Pod şablonundaki her değişiklik yeni bir sürümdür. Ortam değişkenini değiştirin:

```bash
oc set env deployment/web APP_VERSION=v2
```

```bash
oc rollout status deployment/web --timeout=120s
```

Pod'lar birer birer değişir: yeni Pod hazır olmadan eskisi silinmez.

```bash
curl -sk "https://$HOST/"
```

`version: v2` görünür.

```bash
oc get replicaset -o wide
```

İki ReplicaSet vardır: eskisi `DESIRED 0`, yenisi `DESIRED 3`.

```bash
oc rollout history deployment/web
```

`REVISION` 1 ve 2. `CHANGE-CAUSE` `<none>` kalır; nedeni 7. adımda yazacaksınız, burada yalnızca numaralara bakın.

### 5. Bozuk Sürüm

Var olmayan bir image etiketi verin:

```bash
oc set image deployment/web web=ghcr.io/hakanbayraktar/hello-web:v9
```

```bash
oc rollout status deployment/web --timeout=30s
```

30 saniye sonra `error: timed out waiting for the condition`: rollout ilerlemiyor.

```bash
oc get pods
```

Yeni Pod `ImagePullBackOff`; eski üç Pod `Running`. Deployment, yeni Pod hazır olmadığı için eskileri silmez.

```bash
curl -sk "https://$HOST/"
```

Uygulama hâlâ `version: v2` ile yanıt verir: bozuk sürüm kullanıcıya ulaşmadı.

### 6. Geri Alma (Rollback)

```bash
oc rollout undo deployment/web
```

`previously managed with 'oc apply'` uyarısı beklenir: geri alma YAML dosyanızı değiştirmez. Kalıcı düzeltme dosyada yapılıp `oc apply` ile uygulanır.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get pods
```

`ImagePullBackOff` Pod'u `Terminating` olur ve listeden çıkar; üç `Running` Pod kalır.

```bash
oc rollout history deployment/web
```

Revizyon 2 listeden çıktı ve aynı şablon `4` numarasıyla geri geldi. `3` bozuk sürümdür.

```bash
curl -sk "https://$HOST/"
```

`version: v2`.

### 7. Değişikliğin Nedenini Yazmak

Gece bir sürüm geri alındı; sabah ekip `oc rollout history`'ye bakıp nedenini görebilmeli.

```bash
oc annotate deployment/web kubernetes.io/change-cause="rollback to APP_VERSION v2"
```

`kubernetes.io/change-cause` notu (annotation) Deployment'a yazılır; Deployment bunu o anki revizyona kopyalar.

```bash
oc rollout history deployment/web
```

En yeni revizyonun (4) `CHANGE-CAUSE` sütununda yazdığınız metin görünür; diğerleri `<none>` kalır.

> **Not:** Bu not Deployment'ın üzerinde kalır. Sonraki değişiklikte yenilemezseniz yeni revizyon da eski nedeni taşır ve geçmiş yanıltıcı olur. Her değişiklikten sonra notu `--overwrite` ile yeniden yazın.

### 8. İlerleme Süresi Sınırı (progressDeadlineSeconds)

Bozuk bir sürüm yayınlanınca CI hattı (pipeline) bunu Deployment'ın kendisinden öğrenmeli; her komuta ayrı `--timeout` yazmak gerekmemeli.

```bash
oc patch deployment web -p '{"spec":{"progressDeadlineSeconds":30}}'
```

İlerleme süresi sınırı (progress deadline) varsayılan olarak 600 saniyedir; burada 30 saniyeye indirilir. Bu alan Pod şablonunda olmadığı için yeni revizyon açmaz.

```bash
oc set image deployment/web web=ghcr.io/hakanbayraktar/hello-web:v9
```

```bash
oc annotate deployment/web kubernetes.io/change-cause="image v9" --overwrite
```

`--overwrite`: var olan notun üzerine yazar; olmadan `oc` hata verir.

```bash
oc rollout status deployment/web
echo "exit=$?"
```

Bu sefer `--timeout` yok. `echo "exit=$?"` komutun çıkış kodunu yazdırır.

Beklenen:

```text
Waiting for deployment "web" rollout to finish: 1 out of 3 new replicas have been updated...
error: deployment "web" exceeded its progress deadline
exit=1
```

Yaklaşık 30 saniye sonra komut kendiliğinden biter. 5. adımda süreyi `oc` sayıyordu; şimdi hatayı Deployment'ın kendisi verir ve çıkış kodu 1 olur. CI hatları bu kodla işi başarısız sayar.

```bash
oc get deployment web -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

`jsonpath` Deployment'ın durum koşullarını (conditions) satır satır yazdırır.

Beklenen:

```text
Available=True MinimumReplicasAvailable
Progressing=False ProgressDeadlineExceeded
```

`Progressing=False`: rollout takıldı. `Available=True`: eski Pod'lar hâlâ hizmet veriyor; `curl -sk "https://$HOST/"` `version: v2` döner. Deployment kendiliğinden geri dönmez, yalnızca durumu bildirir.

> **Not:** Bu şablon 5. adımdakiyle aynı olduğu için Deployment yeni ReplicaSet açmaz; bozuk sürümün eski ReplicaSet'ini yeni bir numarayla yeniden kullanır, 6. adımdaki geri almada olduğu gibi. Geçmişte en yeni revizyon `image v9` olur.

### 9. Belirli Revizyona Dönüş

Sorun `v2`'de de varmış; bir önceki revizyona değil, daha eskisine, `v1`'e dönmeniz gerekiyor.

```bash
oc rollout history deployment/web --revision=1
```

`--revision=1`: yalnızca 1 numaralı revizyonun Pod şablonunu yazdırır. `Image` satırında `hello-web:v3`, ortam değişkenlerinde `APP_VERSION` için `v1` görürsünüz.

```bash
oc rollout undo deployment/web --to-revision=1
```

`--to-revision` olmadan `undo` bir önceki revizyona (`v2`) dönerdi. 6. adımdaki `oc apply` uyarısı yine gelir.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
curl -sk "https://$HOST/"
```

`version: v1`.

Geri alma, hedef revizyonun notunu da Deployment'a geri yazar. Nedeni kendiniz yazın:

```bash
oc annotate deployment/web kubernetes.io/change-cause="rollback to revision 1" --overwrite
```

```bash
oc rollout history deployment/web
```

Revizyon 1 listeden çıktı ve en yeni numarayla, yazdığınız nedenle geri geldi.

### 10. Tek Rollout'ta İki Değişiklik

Hem sürümü hem CPU isteğini değiştireceksiniz; Pod'ların iki kez yenilenmesini istemiyorsunuz.

```bash
oc rollout pause deployment/web
```

`deployment.apps/web paused`: bundan sonraki şablon değişiklikleri rollout başlatmaz, birikir.

```bash
oc set env deployment/web APP_VERSION=v5
```

```bash
oc set resources deployment/web --requests=cpu=20m
```

`--requests=cpu=20m`: container'ın CPU isteğini (request) 10m'den 20m'ye çıkarır.

```bash
oc get rs
```

Yeni ReplicaSet yok: `DESIRED 3` olan ReplicaSet aynıdır, diğerleri `0`. İki değişiklik de beklemede.

```bash
oc annotate deployment/web kubernetes.io/change-cause="APP_VERSION v5, cpu request 20m" --overwrite
```

```bash
oc rollout resume deployment/web
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get rs
```

Tek bir yeni ReplicaSet `DESIRED 3` oldu; geri kalanların hepsi `0`.

```bash
oc rollout history deployment/web
```

İki değişiklik için tek bir yeni revizyon açıldı. `curl -sk "https://$HOST/"` `version: v5` döner.

### 11. Aynısı Web Console'da

Console'da sol menüden **Workloads → Deployments → web**'i açın (Project: `b07-rollout`) ve **ReplicaSets** sekmesine geçin. Görüntü 6. adımdaki geri almadan sonraki durumu gösterir; siz 7–10. adımları da yaptığınız için listede daha çok ReplicaSet görürsünüz:

![web Deployment'ının ReplicaSet'leri](images/01-console-replicasets.png)

1. Her rollout yeni bir ReplicaSet oluşturur; eski ReplicaSet'ler 0 Pod'la saklanır. Geri alma, `v2` ReplicaSet'ini yeniden `3 of 3`'e çıkardı. Bozuk `v9` ReplicaSet'i `0 of 0`'da kaldı.
2. Satırın sonundaki menüde **Rollback**: `oc rollout undo --to-revision` (9. adım) karşılığı. Seçtiğiniz ReplicaSet'in şablonu Deployment'a geri yazılır.

**Pods** sekmesi aynı anda çalışan Pod'ları gösterir; 5. adımdaki `ImagePullBackOff` Pod'u da rollout sürerken burada görünür.

### 12. Kendiniz Deneyin

1. `spec.strategy.rollingUpdate` alanını `maxSurge: 0` ve `maxUnavailable: 1` yapın. Yeni bir `APP_VERSION` yayınlarken `oc get pods -w` ile Pod sayısının hiç 3'ü aşmadığını gösterin. Varsayılan ayarla fark nedir?
2. `spec.revisionHistoryLimit` değerini 2 yapın ve iki yeni sürüm yayınlayın. `oc get rs` ve `oc rollout history` ile kaç eski revizyon kaldığını sayın. Artık hangi revizyona dönemezsiniz?
3. `progressDeadlineSeconds` değerini 600'e geri alın. Bozuk bir image etiketi yayınlayıp, `oc rollout status` beklerken başka bir terminalden düzeltin. Komut hata mı verir, başarı mı?

## Temizlik

```bash
oc delete project b07-rollout
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route,service,deployment web
```
