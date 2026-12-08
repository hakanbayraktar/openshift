# M08 — Quiz Cevap Anahtarı

Bu belge, `quiz.md` sorularının cevaplarını, yanlış seçeneklerin neden yanlış olduğunu ve her sorunun ders notu ile lab karşılığını içerir. Öğrencilerle paylaşılmaz.

**Soru sayısı:** 27 (A 12, B 4, C 5, D 3, E 3) · **Puan:** 100 · **Önerilen geçme notu:** 70
**Kaynak kısaltmaları:** `DN` = M08 `README.md` (ders notu) bölümü; `LAB` = lab adımı; `RB` = runbook.

## İçindekiler

- Puanlama özeti
- Bölüm A — Çoktan Seçmeli
- Bölüm B — Doğru / Yanlış
- Bölüm C — Komut Yazma
- Bölüm D — Sorun Giderme Senaryosu
- Bölüm E — Tartışma Soruları
- Hedef kapsama tablosu
- Eğitmen notları

---

## Puanlama özeti

| Bölüm | Soru | Puan/soru | Toplam |
|---|---|---|---|
| A — Çoktan seçmeli | 12 | 3 | 36 |
| B — Doğru/Yanlış | 4 | 3 (1,5 doğru/yanlış + 1,5 gerekçe) | 12 |
| C — Komut yazma | 5 (her biri 5 alt madde) | 5 (madde başına 1) | 25 |
| D — Senaryo | 3 | 9 (alt soru puanları sorunun altında) | 27 |
| E — Tartışma | 3 | puansız | — |
| **Toplam** | **27** | | **100** |

Geçme notu önerisi 70'tir. 55–69 arası alan öğrenciye yanlış yaptığı hedeflerin (soru etiketlerinden okunur) lablarını yeniden yapması önerilir. Bölüm E, sınıf içi sözlü değerlendirmedir; puana katılmaz, eksik kalan hedefleri belirlemek için kullanılır.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b** · Hedef H1 · DN 5.1.2; LAB-08-01 Adım 3; DN 11 (sıra: "ConfigMap'e yeni anahtar ekledim, Pod'da yok")
`oc set env --from=configmap/AD` ConfigMap'in **o anki** anahtarlarının her biri için ayrı bir `valueFrom.configMapKeyRef` girdisi ekler. Yeni anahtar için komut yeniden çalıştırılmalı veya `envFrom` kullanılmalıdır.
- a) Yanlış: Bu komut `envFrom` değildir; `envFrom` bütün anahtarları dinamik olarak yükler. Komut çıktısı `--list` ile `configMapKeyRef` olarak görünür.
- c) Yanlış: Volume için `oc set volume --add --type=configmap` kullanılır.
- d) Yanlış: Değerler kopyalanmaz, ConfigMap'e başvuru yazılır; ConfigMap silinirse Pod `CreateContainerConfigError` verir.

**A2. Doğru: c** · Hedef H1 · DN 5.1.3; LAB-08-01 Adım 4
Kubelet ortam değişkenlerini her container başlatılışında üretir; çalışan süreçte değişmez. Bütün kopyalarda tutarlı sonuç için `oc rollout restart deployment/notes-api`.
- a) Yanlış: Bekleme süresi volume olarak bağlanan dosyalar içindir; ortam değişkenleri güncellenmez.
- b) Yanlış: `--list` yalnızca listeler, hiçbir şeyi yenilemez (ve `envFrom` ile gelenleri göstermez).
- d) Yanlış: Değer yeniden başlatmayla yansır; Secret'a taşımanın bununla ilgisi yoktur (Secret için de aynı kural geçerlidir).

**A3. Doğru: a** · Hedef H2 · DN 5.3.2; LAB-08-02 Adım 2–3
`waiting for first consumer to be created before binding`, `WaitForFirstConsumer` modunda normaldir; OpenShift Local'ın varsayılan sınıfı böyledir (`crc-csi-hostpath-provisioner`).
- b) Yanlış: Bu durumun event'i `no persistent volumes available for this claim and no storage class is set`'tir.
- c) Yanlış: Kota hatası PVC oluşturulurken `exceeded quota: storage` olarak görünür.
- d) Yanlış: Sağlayıcı arızasının event'i `ProvisioningFailed`'dır.

**A4. Doğru: d** · Hedef H2 · DN 5.3.3; LAB-08-02 Adım 8; DN 11
RWO bir node sınırıdır; RollingUpdate yeni Pod'u eski Pod'dan önce açtığı için yeni Pod başka node'a düşerse `Multi-Attach error` oluşur. `Recreate` önce eskiyi kapatır.
- a) Yanlış: Replika yedek değildir; ayrıca veritabanı Deployment'ı birden çok kopyaya ölçeklenmez (aynı veri dizinini bozma riski).
- b) Yanlış: PVC silmek veriyi götürür ve sorunu çözmez.
- c) Yanlış: Geri alma her güncellemede aynı çakışmayı yaşatır; stratejiyi düzeltmez.

**A5. Doğru: b** · Hedef H3 · DN 5.4.2; LAB-08-03 Adım 4
`Running` + `0/1` + sabit `RESTARTS` + `Readiness probe failed` = readiness. Uç nokta EndpointSlice'ta `ready: false` ile kalır, Route'un gönderecek yeri yoksa `503`.
- a) Yanlış: Liveness başarısız olsaydı container yeniden başlatılır, `RESTARTS` artardı ve event `Liveness probe failed` olurdu.
- c) Yanlış: Startup başarısızlığında süre dolunca container yeniden başlatılır; event ve `RESTARTS` farklıdır.
- d) Yanlış: `OOMKilled` için `Last State: Terminated`, `Reason: OOMKilled` ve artan `RESTARTS` gerekir.

**A6. Doğru: c** · Hedef H3 · DN 5.5.3; DN 5.10 (çıkış kodu 137); RB-018 N8; LAB-08-03 Adım 7
`Reason: OOMKilled` + `Exit Code: 137` + boş log = bellek limiti aşıldı (süre bir anda öldürüldüğü için logda iz kalmaz).
- a) Yanlış: Liveness kaynaklı öldürmede `Reason: Error` (137 veya 143) görülür ve event'te `Liveness probe failed` / `will be restarted` vardır; burada `Reason: OOMKilled`.
- b) Yanlış: Readiness başarısızlığı yeniden başlatma yapmaz.
- d) Yanlış: Image çekme hatasında container hiç başlamaz (`RESTARTS 0`, `Last State` yok).

**A7. Doğru: d** · Hedef H3 · DN 5.5.2; LAB-08-03 Adım 8
Kabul denetimi Pod'u oluşturmaz; hata Pod'u yaratmaya çalışan ReplicaSet'in event'inde görünür (`oc get rs -l deployment=notes-api` → `oc describe rs`).
- a), b) Yanlış: Pod hiç oluşmadığı için ne logu ne event'i vardır.
- c) Yanlış: `oc adm top pods` mevcut Pod'ların anlık kullanımını gösterir, oluşturma hatasını değil.

**A8. Doğru: a** · Hedef H4 · DN 5.6; LAB-08-04 Adım 5; DN 11 (HPA `<unknown>`)
Üç şart: CPU isteği tanımlı (yüzde neyin yüzdesi?), metrik API'si çalışıyor, readiness probe var.
- b) Yanlış: Hedef yüzde **isteğe** göredir; yalnızca limit yetmez.
- c) Yanlış: Kopya sayısı şart değildir (`--min=1` geçerlidir).
- d) Yanlış: Strateji HPA ile ilgisizdir; ayrıca veritabanı HPA ile ölçeklenmez.

**A9. Doğru: c** · Hedef H5 · DN 5.7; LAB-08-05 Adım 7
`helm rollback` eski revizyonun manifest'lerini yeniden uygular ve bunu yeni revizyon olarak kaydeder (1 → 2 → 3). Nesneler geri döner, veritabanındaki veri dönmez.
- a) Yanlış: Geçmiş silinmez.
- b) Yanlış: Veri PVC'dedir; Helm yalnızca Kubernetes nesnelerini geri alır.
- d) Yanlış: Bütün manifest geri uygulanır (kopya sayısı ve ConfigMap dahil).

**A10. Doğru: b** · Hedef H5 · DN 5.7 (`helm upgrade` dikkat notu); LAB-08-05 Adım 6 uyarısı
`--set` ile verilmeyen değerler chart varsayılanına döner; korumak için `--reuse-values` veya `-f` values dosyası.
- a) Yanlış: Önceki `--set`'ler korunmaz.
- c) Yanlış: Komut hata vermez, sessizce varsayılana döner (bu yüzden tehlikelidir).
- d) Yanlış: `oc scale` değeri Helm değerlerini belirlemez.

**A11. Doğru: d** · Hedef H6 · DN 5.11; RB-019 bölüm 7 (üç soru ipucu)
`manifest unknown` → registry'ye ulaşıldı, depo var, etiket yok (N1). Düzeltme: doğru etiket (`oc set image`).
- a) Yanlış: Kimlik sorunu `unauthorized`/`authentication required`/`denied` ifadeleriyle gelir.
- b) Yanlış: DNS sorunu `no such host` ile gelir; ağ ifadeleri yoktur.
- c) Yanlış: Hız sınırı `toomanyrequests` ile gelir.

**A12. Doğru: a** · Hedefler H6, H7 · DN 5.9 ("Önemli ayrıntılar"); RB-018 bölüm 6.3; LAB-08-06 Adım 4
`oc logs AD` şimdiki container'ın logudur; `CrashLoopBackOff`'ta boş olabilir. Asıl kanıt çoğu zaman `--previous` ile okunur.
- b), c) Yanlış: Silmek veya yeniden başlatmak kanıtı (event'ler, önceki log) götürür; "önce oku, sonra değiştir" ilkesine aykırıdır.
- d) Yanlış: `oc rsh` yalnızca çalışan container'a girer; birkaç saniyede çöken container'da `oc debug` kullanılır.

**A seçenek dağılımı:** a: A3, A8, A12 · b: A1, A5, A10 · c: A2, A6, A9 · d: A4, A7, A11 (her harf 3 kez).

---

## Bölüm B — Doğru / Yanlış

Puan: doğru/yanlış kararı 1,5 + gerekçe 1,5.

**B1. Doğru** · Hedef H1 · DN 5.1.3; LAB-08-05 Adım 11
Kubelet değişkenleri her container başlatılışında yeniden üretir. Çalışan süreç değişmez; yeniden başlayan container yeni değeri okur. Bu yüzden kopyalar arasında tutarsızlık görülebilir (LAB-08-05 Adım 11'deki karışık `dev`/`test` yanıtları). Çözüm `oc rollout restart`.

**B2. Yanlış** · Hedef H2 · DN 5.3.4 uyarısı; DN 9 (Yedekleme); LAB-08-05 Adım 2 uyarısı
PVC yalnızca Pod yeniden başladığında verinin kalmasını sağlar. `DROP TABLE`, uygulama hatasıyla bozulan veri, silinen PVC (`reclaimPolicy: Delete` ise PV ve disk de) veya depolama arızası veriyi PVC ile birlikte götürür. Yedek başka bir yerde ve zamanda geriye dönülebilir bir kopyadır (`pg_dump`, snapshot, OADP; M35).

**B3. Doğru** · Hedef H4 · DN 5.6 ("Sınırlar ve gecikme")
HPA kopya sayısını sahiplenir; elle ayar HPA'nın bir sonraki hesabında ezilir. Elle ölçeklemek için önce HPA silinir (LAB-08-04 Adım 9).

**B4. Yanlış** · Hedef H7 · DN 5.9.2; RB-018 bölüm 6.5
`oc adm inspect deployment/AD` yalnızca o Deployment'ın YAML'ını yazar; Pod, log ve event toplamaz. Teşhis kanıtı için ad alanı incelenir: `oc adm inspect ns/$(oc project -q) --dest-dir=./inspect-notes`. Ayrıca paylaşmadan önce düz `env` değerleri, ConfigMap içerikleri ve loglar sır için taranmalıdır.

---

## Bölüm C — Komut Yazma

Her alt madde 1 puan. Aşağıdaki komutlar lab içeriğiyle birebir aynıdır; eşdeğer ve doğru sözdizimli cevaplar (ör. `-p` yerine `--previous`, bayrak sırasının farkı) kabul edilir. Prompt işareti yazılmış olması puan kırmaz ama not edilir.

**C1. (H1)** · LAB-08-01 Adım 2–5, DN 5.1.1–5.1.3

```bash
# a
oc create configmap notes-api --from-literal=APP_ENV=dev --from-literal=LOG_LEVEL=INFO --from-literal=MAX_NOTE_LENGTH=200
# b
oc set env deployment/notes-api --from=configmap/notes-api
# c
oc set env deployment/notes-api --list
# d
oc set volume deployment/notes-api --add --name=motd --type=configmap --configmap-name=notes-api-files --mount-path=/etc/notes-api
# e
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api
```

Sık hatalar: (a) için `--from-file` kullanmak; (b)'de `--from=configmap/notes-api` yerine `--from-literal` yazmak; (c)'de yalnızca `oc get deployment -o yaml` yazmak (`--list` `envFrom`'u göstermez; bunu belirten öğrenciyi sözlü olarak takdir edin); (d)'de `--type=configmap` veya `--configmap-name` eksik; (e) iki komutun ikisi de gerekir (yalnızca `restart` 0,5 puan).

**C2. (H2)** · LAB-08-02 Adım 2–3, 7; DN 5.3.1

```bash
# a
oc apply -f ~/openshift/applications/notes-app/deploy/manifests/notes-db-pvc.yaml
# b
oc get pvc notes-db
oc describe pvc notes-db
# c
oc get storageclass
# d
oc set volume deployment/notes-db --add --name=data --type=pvc --claim-name=notes-db --claim-size=1Gi --claim-mode=rwo --mount-path=/var/lib/pgsql/data
# e
oc delete pod -l app.kubernetes.io/name=notes-db
```

Not: (d) LAB-08-02'nin challenge'ında ve DN 5.3.1'de yer alır; labın ana akışı YAML yoludur. DN `--claim-mode` için `rwo`, `rwm`, `rom` biçimlerini verir; `--claim-size` ve `--claim-name` eksikse en fazla 0,5 puan verin. (e) için Pod adını elle yazıp `oc delete pod POD` yazan da kabul edilir.

**C3. (H3)** · LAB-08-03 Adım 2–3, 7–8; DN 5.4.1, 5.5

```bash
# a
oc set probe deployment/notes-api --startup --get-url=http://:8080/healthz --period-seconds=2 --failure-threshold=30
# b
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz --period-seconds=5 --timeout-seconds=5 --failure-threshold=3
# c
oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi
# d
oc describe pod "$NEW_POD" | sed -n '/Last State/,/Restart Count/p'
# e
oc describe limitrange
oc describe quota
```

Sık hatalar: `--get-url=http://localhost:8080/...` (host boş bırakılır); `--failure-threshold=60` (30 × 2 = 60 sn); `--limits` ile `--requests` karıştırmak. (a)'da birden çok probe tek komutta verilebilir; ayrı komutlar da kabul.

**C4. (H4)** · LAB-08-04 Adım 1, 5–7, 9; DN 5.6

```bash
# a
oc scale deployment/notes-api --replicas=3
# b
oc autoscale deployment/notes-api --min=1 --max=3 --cpu=50%
# c
oc get hpa notes-api
# d
oc describe hpa notes-api | sed -n '/Events:/,$p'
# e
oc adm top pods
```

Sık hatalar: `--cpu-percent=50` yazmak. Bu bayrak 4.22'de deprecated olarak uyarı üretir ama hâlâ çalışır; ders yeni biçim `--cpu=50%` ile işlenmiştir (DN 5.6 notu). Eğitmen kararına göre 0,5 puan verilir ve fark açıklanır. (e)'de `oc top pods` kabul edilmez; modülde `oc adm top pods` öğretilir.

**C5. (H5)** · LAB-08-05 Adım 4–11; DN 5.7, 5.8

```bash
# a
helm template notes "$CHART"
# b
helm install notes "$CHART"
helm upgrade notes "$CHART" --set api.replicas=2 --set appEnv=helm-v2
# c
helm history notes
helm rollback notes 1
# d
oc kustomize "$KUST/overlays/dev"
# e
oc apply -k "$KUST/overlays/test"
```

Sık hatalar: (a) `helm install --dry-run` (bu modülde öğretilmedi; kümeye bağlanır); (d) `oc apply -k` ile karıştırmak; (c) `helm rollback notes` (revizyon numarasını yazmamak).

---

## Bölüm D — Sorun Giderme Senaryosu

**D1. Pod çalışıyor, Route `503` veriyor** · Hedefler H3, H7 · LAB-08-03 Adım 4; DN 5.4.2; DN 11; RB-018 bölüm 7.3 notu

a) (2 puan) Readiness probe başarısız olduğu için Pod `READY 0/1`'dir. Pod'un adresi EndpointSlice'ta durur ama `conditions.ready=false` taşır; Service ve router hazır olmayan uç noktaya trafik göndermez. Bu projedeki tek Pod hazır olmadığı için router'ın gönderecek yeri kalmaz ve `503 Application is not available` sayfasını verir. Anahtar bilgi: jsonpath çıktısındaki `ready=false`. (Düz `oc get endpointslice` çıktısındaki `ENDPOINTS` sütunu hazır olmayanı da gösterir; bu yüzden yanıltır.)
b) (2 puan) Yeniden başlatmayı liveness probe tetikler ve liveness `/healthz`'e bakar; `/healthz` veritabanına bakmaz, API sürecinin kendisi sağlamdır. Doğru tasarımdır: bağımlılığı olmayan sağlam bir süreç öldürülmez; bağımlılık kontrolü readiness'tadır ve veritabanı dönünce API kendiliğinden trafiğe döner. (Liveness'ı `/readyz`'e bağlamak veritabanı yavaşlayınca bütün API Pod'larını aynı anda yeniden başlatırdı; DN 5.4.3 uyarısı.)
c) (3 puan) Örnek komutlar: `oc get deployment notes-api notes-db` ve `oc logs deployment/notes-db` (veya `oc get pods -l app.kubernetes.io/name=notes-db`). Her biri 1 puan; kök neden cümlesi 1 puan: "`notes-api`'nin `/readyz` uç noktası veritabanına bağlanamadığı için 503 döndürüyor; bu yüzden Pod hazır değil." Yalnızca belirtiyi yinelemek ("readiness başarısız") tam puan getirmez; nedenin bağımlılıkta olduğu yazılmalıdır.
d) (2 puan) `oc scale deployment/notes-db --replicas=1` ve `oc rollout status deployment/notes-db --timeout=180s`; doğrulama: Route/`curl` ile `200` ve `READY 1/1`. (Alternatif doğrulama: EndpointSlice jsonpath'inde `ready=true`.)

**D2. Hata yok ama yeniden başlıyor** · Hedefler H3, H6 · LAB-08-03 Adım 6; DN 5.4.3; RB-018 N7, bölüm 7.1–7.2

a) (2 puan) Kök neden: "`notes-api`'nin liveness probe'u uygulamanın sunmadığı bir yola (`404`) baktığı için kubelet sağlıklı container'ı sürekli öldürüyor." Uygulama logunda hata yok çünkü uygulama sağlıklıdır; öldüren uygulama değil kubelet'tir.
b) (2 puan) `Last State`'te `Reason: Error` (ve `Exit Code: 137`) var; `OOMKilled` değil. Event'lerde `Liveness probe failed` ve `will be restarted` satırları öldürmenin nedenini açıkça söylüyor. Bellek limiti nedeniyle öldürme olsaydı `Reason: OOMKilled` olurdu ve probe event'i bulunmazdı.
c) (3 puan) Düzeltme (1,5 puan):
   ```bash
   oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=10 --timeout-seconds=2 --failure-threshold=3
   ```
   Doğrulama (1,5 puan; iki komut): `oc rollout status deployment/notes-api --timeout=180s` ve `oc get pods -l deployment=notes-api` (`READY 1/1`, `RESTARTS` artmıyor).
d) (2 puan) Probe'u silmek belirtiyi gizler, nedeni düzeltmez; uygulama gerçekten takılırsa artık kimse yeniden başlatmaz (LAB-08-07 eğitmen notu: "probe'u silmek düzeltme değildir"). Kural: liveness yalnızca "süreç yanıt veriyor mu?" sorusunu sorar ve doğru yola bakar; bağımlılıkları readiness dener; yavaş açılan uygulamada startup probe kullanılır.

**D3. İmaj çekilemiyor** · Hedefler H6, H7 · DN 5.11; RB-019 bölüm 6–9; LAB-08-07 Adım 2 ipucu A

a) (2 puan) Container hiç başlamadığı için uygulama logu yoktur; `oc logs` hata verir veya boş döner. Bütün bilgi event'lerdedir: `oc describe pod` → Events (veya `oc get events --field-selector involvedObject.name=<pod-adı>`).
b) (2 puan) Image adı veya etiketi yanlışsa yeni Pod da aynı hatayı alır. Silinen Pod'un event'leri (nedenin kanıtı) de gider. Önce event'i okuyun, nedeni bulun, sonra düzeltin ("önce oku, sonra değiştir").
c) (3 puan) Denetim (1,5 puan): `skopeo inspect docker://registry.example.com/team/web:1.4.2` (veya `skopeo list-tags docker://registry.example.com/team/web`; `podman pull ...` de kabul). Düzeltme (1,5 puan):
   ```bash
   oc set image deployment/web web=registry.example.com/team/web:1.4.1
   ```
   (Önce container adı: `oc get deployment web -o jsonpath='{.spec.template.spec.containers[*].name}'`.)
d) (2 puan) `oc rollout undo deployment/web` (gerekirse `--to-revision=N`; `oc rollout history deployment/web` ile N bulunur). Tuzak: image bir ImageStreamTag tetikleyicisiyle geliyorsa doğrudan `oc set image` veya geri alma, tetikleyici tarafından geri yazılabilir; bu durumda ImageStream/etiketi düzeltilmelidir (RB-019 bölüm 9, N1). Ayrıca ilk build bitmeden görülen geçici `ImagePullBackOff`'un (RB-019 bölüm 1) gerçek bir hata olmadığını eleyin (`oc get builds`).

---

## Bölüm E — Tartışma Soruları

Beklenen cevap noktaları (sınıfta sözlü değerlendirmede işaretlenir).

**E1. (H1, H2)** · DN 4 (Terimler), 5.2.2, 5.3.4, 9
- ConfigMap gizli olmayan yapılandırmadır (`view` rolü okur); Secret hassas veri içindir (RBAC'ta ayrı, Console'da gizli, volume olarak tmpfs'te).
- Secret'ın değeri base64 ile **kodlanır, şifrelenmez**; `oc get secret -o jsonpath=... | base64 -d` ile okunur. Koruma RBAC'a ve etcd şifrelemesine bağlıdır. Git'e konmaz.
- PVC Pod yeniden başladığında verinin kalmasını sağlar; yedek değildir (silinen PVC, bozulan veri, `DROP TABLE`, depolama arızası). Yedek: `pg_dump`, snapshot, OADP (M35). OpenShift Local'da `Retain` PV'yi `Released` bırakır ama geri alma yönetici işidir.

**E2. (H4, H5)** · DN 5.6, 5.7, 5.8; DN 11
- HPA şartları: CPU isteği tanımlı; metrik API'si (OpenShift Local'da izleme açık olmalı); readiness probe. `oc describe hpa` (Conditions, Events); hedef çok yüksek, `maxReplicas`'a ulaşılmış veya kota olabilir; ölçek küçültme 5 dakikalık dengeleme penceresi bekler.
- Helm: şablon + değerler, release revizyonları ve `helm rollback`, başkalarının kuracağı paket/üçüncü taraf yazılım. Kustomize: düz YAML + yamalar, `oc` içinde (`-k`), kendi uygulamanızın ortam farkları ve GitOps; ConfigMap değişince rollout için `configMapGenerator`. İkisi rakip değildir.

**E3. (H6, H7)** · DN 5.9, 5.10; RB-018 bölüm 6
- İlk üç komut: `oc get pods` (durum), `oc describe pod AD` (`Last State`, `Exit Code`, Events), `oc logs AD --previous` (önceki container'ın logu). Gerekirse `oc debug deployment/AD`.
- `ImagePullBackOff`'ta Pod silmek işe yaramaz: yeni Pod aynı image adını çeker; kanıt (event) gider.
- Önce oku, sonra değiştir: ilk dört adım salt okunurdur; kök nedeni bir cümleyle yazabilmeden hiçbir şeyi değiştirmeyin; her seferinde tek değişiklik yapıp sonucu gözleyin.

---

## Hedef kapsama tablosu

Her hedef en az iki ayrı soruyla ölçülür.

| Hedef | Konu | Sorular | Soru sayısı |
|---|---|---|---|
| H1 | ConfigMap/Secret bağlama, değişikliğin yansıması | A1, A2, B1, C1, E1 | 5 |
| H2 | PVC, kalıcılık, RWO + stratejiler, yedek değildir | A3, A4, B2, C2, E1 | 5 |
| H3 | Probe'lar, istek/limit, `OOMKilled`, kota | A5, A6, A7, C3, D1, D2 | 6 |
| H4 | Elle ölçekleme, HPA | A8, B3, C4, E2 | 4 |
| H5 | Helm ve Kustomize | A9, A10, C5, E2 | 4 |
| H6 | `CrashLoopBackOff` ve `ImagePullBackOff` teşhisi | A11, A12, D2, D3, E3 | 5 |
| H7 | Teşhis sırası, "önce oku sonra değiştir" | A12, B4, D1, D3, E3 | 5 |

Çok hedefli sorular (A12, D1, D2, D3, E1, E2, E3) birden fazla satırda sayılmıştır.

**Soru türü sayıları:** çoktan seçmeli 12 · doğru/yanlış 4 · komut yazma 5 (25 alt madde) · sorun giderme senaryosu 3 · kısa tartışma 3 · **toplam 27**. Seviye 1 olduğu için mülakat bölümü yoktur; README bölüm 14'teki isteğe bağlı mülakat soruları E bölümünde işlenmiştir (ConfigMap/Secret, HPA, Helm/Kustomize, `CrashLoopBackOff`, `ImagePullBackOff`).

**README bölüm 14 odak listesiyle eşleme:**

| Odak | Soru |
|---|---|
| Bağlama yolu seçimi ve değişikliğin ne zaman yansıdığı | A1, A2, B1, C1 |
| Pending PVC nedeni | A3, C2 |
| RWO + rolling | A4 |
| Belirtiden probe türü | A5, D1, D2 |
| `OOMKilled` | A6 |
| Kota hatası | A7 |
| HPA'nın çalışması için ne gerekir | A8, E2 |
| Helm/Kustomize eşleştirme | A9, A10, C5, E2 |
| Verilen `describe`/event çıktısından kök neden (×3) | D1, D2, D3 |
| Teşhis komutlarını sıralama | A12, C3 (d), D3, E3 |

---

## Eğitmen notları

- **Zaman:** A 15 dk, B 8 dk, C 20 dk, D 22 dk. Kısa zamanda D'den iki senaryo seçin (D1 ve D3 teşhis sırasını en iyi ölçer); puanı orantılayın.
- **En sık hatalar:** A1'de `--from`'u `envFrom` sanmak; A6'da `OOMKilled`'ı liveness ile karıştırmak (ayırt edici: `Reason` ve event); B2'de "PVC = yedek"; C4'te `--cpu-percent`; D1'de belirtiyi (`readiness başarısız`) kök neden sanmak; D3'te "Pod'u silelim".
- **Güvenlik:** Cevaplarda parola, token veya `oc get secret -o yaml` çıktısı isteyen veya kabul eden hiçbir madde yoktur. Öğrenci cevaba gerçek bir değer yazdıysa kağıdı geri verin ve uyarın.
- **Doğrulama durumu:** Bütün çıktılar örnektir; komutlar lab içeriğiyle birebir uyumludur. Lablar henüz gerçek bir kümede çalıştırılmadığından (`DOCUMENTED`) quiz de aynı durumdadır; ilk gerçek çalıştırmada `field-notes.md`'deki gerçek event metinleri (`manifest unknown`, `Multi-Attach error`, `exceeded quota`) soru metinleriyle karşılaştırılmalıdır.
