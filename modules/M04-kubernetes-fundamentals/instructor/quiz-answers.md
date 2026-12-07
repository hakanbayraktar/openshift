# M04 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular | Adet |
|---|---|---|
| H1 — Orkestrasyon, cluster parçaları, bildirimsel model, uzlaştırma döngüsü | A1, A2, B1, C1, C2, H1 | 6 |
| H2 — Manifest dört alanı, `kubectl` ile oluşturma/inceleme/silme | A3, B6, D1, D5, E1, E2, F1, H8 | 8 |
| H3 — Pod / ReplicaSet / Deployment; dağıtma, ölçekleme, güncelleme | A4, A5, B2, B6, C3, D1, E3, F1, H2 | 9 |
| H4 — Label, selector, Service türleri, Ingress'in yeri | A6, A7, B3, C4, D2, E4, F2, G1, H3, H7 | 10 |
| H5 — ConfigMap, Secret, probe, istek/limit, QoS | A8, A9, A10, A11, B4, C5, D3, E5, F2, F3, G2, H4, H5 | 13 |
| H6 — Job, CronJob, PVC | A12, A13, B5, C6, D5, E7, F4, H6 | 8 |
| H7 — `get` / `describe` / `logs` / events ile teşhis | A14, A15, D2, D4, E6, F3, G1, G2 | 8 |

Her hedef en az iki soruyla ölçülür (en az 6). Toplam 53 soru: A 15, B 6, C 6, D 5, E 7, F 4, G 2, H 8.

**Puanlama önerisi (toplam 100 puan):** A ve B soru başına 1 puan (B'de gerekçe dahil; 21); C soru başına 3 (18); D soru başına 3 (15); E soru başına 2 (14); F görev başına 5 (20); G soru başına 4 (8); H soru başına 0,5 (4) — mülakat soruları puanlanmak yerine değerlendirme görüşmesinde kullanılabilir. Toplam: 21 + 18 + 15 + 14 + 20 + 8 + 4 = 100. Geçme notu önerisi: 70.

> **Not:** Çıktılar ve olay metinleri temsilidir. Eğitmen, sınıfa vermeden önce D, F ve G sorularındaki komutları kendi `kind-m04` cluster'ında bir kez çalıştırıp hata metinlerini ve sürümlerini kontrol etmelidir (modül durumu `DOCUMENTED`; lablar henüz gerçek cluster'da çalıştırılmadı).

> **Not (bölüm 14 ile uyum):** Ders notu 14. bölüm quiz'i 15 soru olarak anar; bu belge 53 soru içerir. Süre kısıtlıysa A, B, D4 ve E bölümleri (15 + 6 + 1 + 7 = yaklaşık 30 soru) çekirdek set olarak kullanılabilir.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** kube-scheduler, henüz node'a atanmamış Pod'ları görür ve kaynak durumuna göre her biri için node seçer.
Çeldiriciler: a) kubelet, kendisine atanmış Pod'ların container'larını çalıştırır, atama yapmaz; c) kube-proxy Service kurallarını node'da yazar; d) etcd yalnızca durumu saklar.
Hedef: H1 · Ders notu 5.2 · LAB-04-01 adım 7 (control plane Pod'ları).

**A2. Doğru: c)** İstenen durum 3, gerçek durum 2: ReplicaSet denetleyicisi farkı görür ve yeni bir Pod oluşturur. Yeni Pod'un adı ve IP'si farklıdır.
Çeldiriciler: a) denetleyici `spec`'i değiştirmez, `spec` sizin yazdığınız istenen durumdur; b) kendini onarma için `apply` gerekmez; d) kubelet silinmiş Pod'u geri getirmez, Pod geçicidir ve yeni Pod yeni ad/IP alır.
Hedef: H1 · Ders notu 5.3 ("Uzlaştırma döngüsü") · LAB-04-03 adım 3 (kendini onarma).

**A3. Doğru: d)** Bildirimsel `apply` idempotenttir: nesne zaten dosyadaki durumdaysa `unchanged` yazılır.
Çeldiriciler: a) `already exists` hatası buyurgan `kubectl create` içindir; b) `apply` silip yeniden oluşturmaz; c) tekrar çalıştırmak için silmek gerekmez.
Hedef: H2 · Ders notu 5.3 (buyurgan–bildirimsel tablosu).

**A4. Doğru: d)** `spec.selector.matchLabels`, `spec.template.metadata.labels` ile eşleşmek zorundadır; eşleşmezse API sunucusu nesneyi `selector does not match template labels` ile reddeder (nesne hiç oluşmaz).
Çeldiriciler: a), b), c) nesnenin oluştuğunu varsayar; oluşmaz. Bu, LAB-04-09'daki "API sunucusu reddeder" katmanının (A) benzeridir.
Hedef: H3 · Ders notu 5.9 ("Okuma") ve bölüm 11 belirti tablosu.

**A5. Doğru: b)** `kubectl rollout undo deployment/web` bir önceki sürüme (ReplicaSet'e) döner.
Çeldiriciler: a) `rollout restart` aynı şablonla Pod'ları yeniden oluşturur, eski sürüme dönmez; c) `rollout history` yalnızca geçmişi listeler; d) 0 kopya uygulamayı kapatır.
Hedef: H3 · Ders notu 5.9 ("Günlük işlemler") · LAB-04-03 (`rollout undo`).

**A6. Doğru: c)** `port` istemcilerin Service'e bağlandığı porttur (`http://web:80`); `targetPort` trafiğin iletildiği container portudur.
Çeldiriciler: a) container'ın dinlediği port `targetPort`'tur (8080); b) istemci 80'e bağlanır; d) NodePort ayrı bir alandır (`nodePort`), `port` ClusterIP portudur.
Hedef: H4 · Ders notu 5.10 ("`port` ile `targetPort`") · LAB-04-04.

**A7. Doğru: a)** Yerel `kind` cluster'ında bulut sağlayıcısı yoktur; `EXTERNAL-IP` `<pending>` kalır. `kind` bunun için ayrı bir araç (`cloud-provider-kind`) önerir; bu modülde yalnızca LAB-04-08'in isteğe bağlı Ingress adımında geçer.
Çeldiriciler: b) ve c) endpoint sorunlarıdır, `EXTERNAL-IP`'yi etkilemez; d) sürüm uyumsuzluğu bu belirtiyi üretmez.
Hedef: H4 · Ders notu 5.10 (Not — `kind`'da LoadBalancer) · LAB-04-04 (LoadBalancer adımı).

**A8. Doğru: d)** Secret değerleri varsayılan olarak yalnızca base64 kodlanır; bu şifreleme değildir (`kubectl get secret db-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d`).
Çeldiriciler: a) varsayılan şifreleme yoktur (etcd'de şifreleme yönetici yapılandırmasıdır); b) Secret ortam değişkeni (`secretKeyRef`) ve dosya olarak kullanılabilir; c) Secret değerlerini Git'e koymayın.
Hedef: H5 · Ders notu 5.12 (Uyarı — Secret şifreli değildir) · LAB-04-05.

**A9. Doğru: c)** Ortam değişkenleri container başlarken sabitlenir; ConfigMap değişince çalışan container'da değişmez. Pod yeniden oluşturulunca (ör. `kubectl rollout restart deployment/web`) yeni değer gelir.
Çeldiriciler: a) anında güncellenmez; b) Pod'u otomatik silen bir mekanizma yoktur; d) "bir süre sonra güncelleme" yalnızca **volume olarak bağlanan** dosyalar için geçerlidir (ve `subPath` ile bağlananlar güncellenmez).
Hedef: H5 · Ders notu 5.12 (iki yol tablosu) · LAB-04-05 (`rollout restart`).

**A10. Doğru: b)** Readiness başarısız olursa Pod Service endpoint'lerinden çıkarılır, `READY 0/1` olur; yeniden başlatılmaz. Hazır olunca geri eklenir.
Çeldiriciler: a) yeniden başlatma liveness probe'un işidir (`RESTARTS` artar); c) ve d) böyle bir davranış yoktur.
Hedef: H5 · Ders notu 5.13 · LAB-04-06 (ready-web).

**A11. Doğru: d)** Bellek sıkıştırılamaz: limit aşılınca çekirdek container'ı öldürür (`OOMKilled`, çıkış kodu 137). CPU'da ise container kısılır (throttling).
Çeldiriciler: a) kısılma yalnızca CPU için geçerlidir; b) `Pending` zamanlama aşamasıdır (istek karşılanamadığında); c) `Completed` başarıyla bitmiş container içindir.
Hedef: H5 · Ders notu 5.14 · LAB-04-06 (memhog).

**A12. Doğru: a)** Job'da `restartPolicy` `Never` veya `OnFailure` olmalıdır; `Always` kabul edilmez.
Çeldiriciler: b) ve c) `Always` içerir; d) API sunucusu geçersiz değeri reddeder. (`Always` yalnızca Deployment gibi sürekli çalışan iş yükleri içindir.)
Hedef: H6 · Ders notu 5.15 (alan tablosu) · LAB-04-07.

**A13. Doğru: c)** `kind`'ın varsayılan StorageClass'ı `standard` `volumeBindingMode: WaitForFirstConsumer` kullanır; PVC, onu kullanan bir Pod oluşturulana kadar `Pending` görünür. Hata değildir.
Çeldiriciler: a) disk dolulukla ilgisi yoktur; b) `standard` StorageClass hazır gelir; d) bu belirtiyi `accessModes` yazım hatası üretmez (`kubectl describe pvc` çıktısında `waiting for first consumer` yazar).
Hedef: H6 · Ders notu 5.16 (Not — `kind`'daki depolama), bölüm 11 tablosu · LAB-04-08 adım 1–5.

**A14. Doğru: b)** Önce `kubectl logs POD --previous` (uygulama neden çıktı?), sonra `kubectl describe pod POD` (`Last State`, `Reason`, `Exit Code`, Events'te `Liveness probe failed`).
Çeldiriciler: a) Pod'u silmek kök nedeni gizler, denetleyici aynı Pod'u yeniden oluşturur; c) kopya artırmak sorunu çoğaltır; d) node sayısı CrashLoopBackOff'u açıklamaz.
Hedef: H7 · Ders notu bölüm 11 ("`CrashLoopBackOff`" akışı) · LAB-04-02 (crash Pod'u), LAB-04-06.

**A15. Doğru: d)** `CreateContainerConfigError`, Pod'un başvurduğu ConfigMap/Secret veya anahtarın bulunamadığını gösterir; Events'te `not found` yazar.
Çeldiriciler: a) image sorunu `ImagePullBackOff` verir; b) readiness `READY 0/1` verir, container başlamış olur; c) bellek yetersizliği `Pending`/`OOMKilled` verir.
Hedef: H7 · Ders notu bölüm 11 belirti tablosu · LAB-04-05 (broken-pod).

---

## Bölüm B — Doğru / Yanlış

**B1. Yanlış.** `kubectl` yalnızca API sunucusuyla (HTTPS) konuşur; etcd'ye yalnızca API sunucusu yazar. API sunucusu tek doğruluk kaynağıdır.
Hedef: H1 · Ders notu 5.2, bölüm 6 (sıra diyagramı).

**B2. Yanlış.** Pod geçicidir; silindiğinde ReplicaSet onu **şablondaki** haliyle yeniden oluşturur, elle yapılan düzenleme kaybolur. Kalıcı değişiklik Deployment'ta (dosyada) yapılmalıdır.
Hedef: H3 · Ders notu 5.9 (Not).

**B3. Yanlış.** Service yalnızca selector'a uyan **ve hazır (Ready)** Pod'lara trafik gönderir. Readiness probe başarısız olan Pod EndpointSlice'tan çıkarılır.
Hedef: H4 · Ders notu 5.8, 5.10, 5.13 · LAB-04-04, LAB-04-06.

**B4. Yanlış.** Liveness probe dış bağımlılıklara bağlanmamalıdır: veritabanı yavaşlayınca bütün Pod'lar aynı anda yeniden başlar ve sorun büyür. Liveness "kendimi yeniden başlatmadan düzelemeyecek kadar bozuk muyum?" sorusudur.
Hedef: H5 · Ders notu 5.13 (Uyarı).

**B5. Yanlış.** `kind`'ın varsayılan StorageClass'ı `WaitForFirstConsumer` kullanır; PVC, onu kullanan Pod oluşturulana kadar `Pending` kalır. Bu beklenen davranıştır.
Hedef: H6 · Ders notu 5.16 · LAB-04-08.

**B6. Yanlış.** `scale` buyurgan bir değişikliktir ve dosyada yoktur. Eski dosya (`replicas: 3`) yeniden uygulanınca dosyadaki değer geri gelir; kalıcı değişiklik dosyada yapılmalıdır.
Hedef: H2, H3 · Ders notu 5.9 (Uyarı — bildirimsel tutarlılık) · LAB-04-03.

---

## Bölüm C — Kısa Cevap

**C1.** İstenen durum `spec` altında (sizin yazdığınız hedef, ör. `replicas: 3`), gerçek durum `status` altında (cluster'ın yazdığı, ör. kaç Pod hazır) bulunur. Denetleyici sürekli "gerçek = istenen mi?" diye bakar; farklıysa eylem yapar (eksik Pod'u oluşturur, fazlasını siler), eşitse izlemeye devam eder. Pod silinince kendini onarma ayrı bir özellik olmadan, yalnızca bu farkın kapatılmasıyla gerçekleşir.
Puan ipucu: `spec`/`status` ayrımı (1), döngü mantığı (1), kendini onarma bağı (1).
Hedef: H1 · Ders notu 5.3.

**C2.**

| Bileşen | Görev | Konum |
|---|---|---|
| API sunucusu | Bütün isteklerin girdiği kapı; kimlik/yetki denetler, nesneyi doğrular, etcd'ye yazar | control plane |
| etcd | Cluster durumunun (her nesnenin `spec` ve `status`'u) veritabanı | control plane |
| kube-scheduler | Atanmamış Pod'lara node seçer | control plane |
| kube-controller-manager | ReplicaSet, Deployment, Job vb. denetleyicilerini çalıştırır | control plane |
| kubelet | Node'a atanan Pod'ların container'larını başlatır, probe'ları çalıştırır, durumu bildirir | node |
| kube-proxy | Service sanal IP'lerine gelen trafik için node üzerinde kural kurar (`nftables` veya `iptables`) | node |

Puan: 6 bileşenin 5'i doğruysa tam puan.
Hedef: H1 · Ders notu 5.2 · LAB-04-01 adım 7 (tablo).

**C3.** Pod → ReplicaSet (`web-7c9f8d6b5c`) → Deployment (`web`); `metadata.ownerReferences` ile kurulur, üstteki silinince alttakiler de silinir. Image değişince Deployment **yeni bir ReplicaSet** oluşturur (yeni şablon özeti), yeni Pod'ları kademeli artırır, eskileri azaltır (yuvarlanan güncelleme); eski ReplicaSet 0 kopyayla saklanır ve `rollout undo` ile geri dönüşe imkân verir.
Hedef: H3 · Ders notu 5.9, bölüm 6 · LAB-04-03 (adım 2 ve `ownerReferences`).

**C4.**

| Tür | Kim erişir | Kullanım |
|---|---|---|
| `ClusterIP` (varsayılan) | Yalnızca cluster içi | Uygulamalar arası iletişim |
| `NodePort` | Cluster dışı; her node'da 30000–32767 portu | Basit test, kendi yük dengeleyicinizin arkası |
| `LoadBalancer` | Dışarıdan, ayrı bir IP ile (NodePort'un üstüne harici yük dengeleyici) | Bulutta TCP/HTTP uygulamasını dışa açma |
| `ExternalName` | — (Pod seçmez, DNS CNAME verir) | Cluster dışındaki bir adı cluster içi adla kullanma |

Ingress, Service'lerin **önünde** durur; HTTP katmanında (7. katman) host ve yola göre farklı Service'lere yönlendirir. Service türleri 4. katmandadır. Ingress'in çalışması için bir Ingress denetleyicisi gerekir.
Hedef: H4 · Ders notu 5.10, 5.11.

**C5.**

- Pod X: `BestEffort` (hiç istek/limit yok); bellek daralınca **ilk** çıkarılır.
- Pod Y: `Burstable` (istek var ama istek ≠ limit); ortada.
- Pod Z: `Guaranteed` (her container'da istek = limit); **son** çıkarılır.

Görmek için: `kubectl get pod NAME -o jsonpath='{.status.qosClass}'`.
Hedef: H5 · Ders notu 5.14 (QoS) · LAB-04-06 (memhog: `Guaranteed`).

**C6.** `completions`: kaç başarılı Pod tamamlanınca Job biter (varsayılan 1). `parallelism`: aynı anda en çok kaç Pod çalışır (varsayılan 1). `backoffLimit`: Job başarısız sayılmadan önce kaç yeniden deneme yapılacağı (varsayılan 6). `0 2 * * *`: her gece 02:00'de (dakika 0, saat 2, her gün, her ay, haftanın her günü).
Hedef: H6 · Ders notu 5.15 · LAB-04-07.

---

## Bölüm D — YAML ve Çıktı Okuma

**D1.** İki hata:

1. `apiVersion: v1` yanlış; Deployment `apps/v1` ailesindedir (`kubectl api-resources` / `kubectl explain deployment`).
2. `spec.selector.matchLabels` (`app: web`) ile `spec.template.metadata.labels` (`app: webapp`) eşleşmiyor; ikisi aynı olmalı.

Düzeltilmiş: `apiVersion: apps/v1`, şablon label'ı `app: web`.
Hedef: H2, H3 · Ders notu 5.5 (dört alan, `api-resources`), 5.9.

**D2.**
a) Selector doğru: endpoint'ler dolu, yani Service Pod'ları buluyor (label'lar eşleşiyor).
b) `targetPort: 80`, uygulama 8080'i dinliyor. Endpoint'ler `:80` ile oluşuyor ama orada kimse dinlemiyor, bağlantı reddediliyor. Düzeltme Service manifest'inde (`03-service.yaml`): `targetPort: 8080`; sonra `kubectl apply -f`.
c) Müşterilerin bağlandığı `port` (80) değişmeden kalmalı; sorun Service'in **Pod'a ilettiği** porttadır. `port`'u değiştirmek istemci adresini bozar ve hatayı çözmez (LAB-04-09 eğitmen notundaki bilinen takılma noktası).
Hedef: H4, H7 · Ders notu 5.10, bölüm 11 ("Service'e erişilemiyor" akışı) · LAB-04-04, LAB-04-09 (hata 5).

**D3.** (1) `memory: 128m` — küçük `m` bellekte "mili" demektir (neredeyse sıfır bayt); `128Mi` yazılmalıydı. (2) `limits.cpu` (250m), `requests.cpu` (500m) değerinden küçük; limit istekten küçük olamaz, API sunucusu böyle bir Pod'u reddeder.
Hedef: H5 · Ders notu 5.14 (Birimler, Uyarı).

**D4.**

| Pod | Sonraki komut | Kök neden | Çözüm yönü |
|---|---|---|---|
| `api-...` `CreateContainerConfigError` | `kubectl describe pod` (Events: `not found`), `kubectl get configmaps` / `secrets` | Başvurulan ConfigMap/Secret veya anahtarı yok | Kaynağı oluşturun veya adı düzeltin |
| `web-...` `ImagePullBackOff` | `kubectl describe pod` (Events: tam hata) | Yanlış ad/tag (`not found`), özel registry (`unauthorized`), hız sınırı veya ağ | Image'ı düzeltin; `podman pull` ile ana makinede sınayın |
| `bad-probe` `CrashLoopBackOff`, `RESTARTS 5` | `kubectl logs bad-probe --previous`, `kubectl describe pod bad-probe` (`Liveness probe failed`) | Yanlış yol/port: liveness probe sağlıklı container'ı öldürüyor | Probe yolunu/portunu düzeltin (ör. `tcpSocket`) |
| `ready-web-1` `Running`, `READY 0/1`, `RESTARTS 0` | `kubectl describe pod` (`Readiness probe failed`) | Readiness probe başarısız: uygulama hazır değil (restart yok) | Probe yolunu veya uygulamayı düzeltin; `kubectl get endpointslices` ile Service'ten düştüğünü doğrulayın |

Hedef: H7 · Ders notu bölüm 11 · LAB-04-05, 04-06, 04-09.

**D5.** Üç hata: (1) `batch/v1beta1` artık yok; CronJob `batch/v1` kullanır. (2) `schedule: "*/5 * * *"` dört alan; beş alan gerekir (`*/5 * * * *`). (3) `restartPolicy: Always` Job/CronJob Pod'unda geçersiz; `Never` veya `OnFailure` olmalı.
Hedef: H6, H2 · Ders notu 5.15, bölüm 7 (sürüm uyumu: eski API'ler yok).

---

## Bölüm E — Komut Yazma

Seçenekler eşdeğer biçimde yazılabilir; kabul ölçütü, komutun lab sözdizimiyle aynı sonucu vermesidir.

**E1.**

```bash
kubectl config current-context
kubectl config set-context --current --namespace=lab04
```

Hedef: H2 · Ders notu 5.4 · LAB-04-01 adım 8.

**E2.**

```bash
kubectl create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --replicas=3 --dry-run=client -o yaml > web.yaml
```

`--dry-run=client` nesneyi API sunucusuna göndermez; `-o yaml` YAML basar. Hedef: H2 · Ders notu 5.4 ("`--dry-run=client -o yaml`") · LAB-04-02, LAB-04-03.

**E3.**

```bash
kubectl scale deployment web --replicas=5
kubectl set image deployment/web web=registry.k8s.io/e2e-test-images/agnhost:2.67.0
kubectl rollout status deployment/web
kubectl rollout history deployment/web
```

Hedef: H3 · Ders notu 5.9 · LAB-04-03.

**E4.**

```bash
kubectl get pods -l app=web --show-labels
kubectl get endpointslices -l kubernetes.io/service-name=web
kubectl describe service web
```

Hedef: H4 · Ders notu 5.8, 5.10 · LAB-04-04.

**E5.**

```bash
kubectl create configmap web-config --from-literal=GREETING="Merhaba M04"
kubectl create secret generic db-secret --from-literal=DB_USER=app --from-literal=DB_PASSWORD='lab-parolasi-123'
kubectl get secret db-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d
```

Hedef: H5 · Ders notu 5.12 · LAB-04-05.

**E6.**

```bash
kubectl logs bad-probe --previous
kubectl describe pod bad-probe
kubectl get events --sort-by=.lastTimestamp
```

Hedef: H7 · Ders notu bölüm 11 (teşhis sırası) · LAB-04-06.

**E7.**

```bash
kubectl create job tick-manual --from=cronjob/tick
kubectl patch cronjob tick -p '{"spec":{"suspend":true}}'
```

Hedef: H6 · Ders notu 5.15 (`suspend`) · LAB-04-07.

---

## Bölüm F — Uygulamalı Görevler

Her görevde puan: dosya/komut doğruluğu (2), doğrulama çıktısı (2), temizlik (1). Kontrol komutlarını öğrencinin cluster'ında çalıştırarak da değerlendirebilirsiniz.

**F1. Referans çözüm.**

```bash
mkdir -p ~/m04/quiz-f1 && cd ~/m04/quiz-f1
cat > 01-deploy.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: quiz-web
  labels:
    app: quiz-web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: quiz-web
  template:
    metadata:
      labels:
        app: quiz-web
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
EOF
kubectl apply -f ~/m04/quiz-f1/
kubectl get deploy,rs,pods -l app=quiz-web
POD=$(kubectl get pods -l app=quiz-web -o jsonpath='{.items[0].metadata.name}')
kubectl delete pod "$POD"
kubectl get pods -l app=quiz-web
```

(İkinci terminalde `kubectl get pods -w` izlemesi de uygundur.) Beklenen: Pod sayısı 2'ye geri döner, adlar farklıdır. Sonra dosyada `replicas: 3` yapılıp `kubectl apply -f ~/m04/quiz-f1/` çalıştırılır; `kubectl get deploy quiz-web` 3/3 gösterir. Temizlik:

```bash
kubectl delete -f ~/m04/quiz-f1/
```

Dikkat edilecekler: `kubectl scale` ile 3'e çıkarmak "dosyada" kuralını ihlal eder (puan kırılır). Selector–şablon label tutarlılığı.
Hedef: H2, H3 · LAB-04-02, LAB-04-03.

**F2. Referans çözüm.**

```bash
kubectl create configmap quiz-cm --from-literal=TITLE=Quiz
cat > ~/m04/quiz-f2.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: quiz-app
  labels:
    app: quiz-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: quiz-app
  template:
    metadata:
      labels:
        app: quiz-app
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
        env:
        - name: TITLE
          valueFrom:
            configMapKeyRef:
              name: quiz-cm
              key: TITLE
        resources:
          requests:
            cpu: 50m
            memory: 32Mi
          limits:
            cpu: 100m
            memory: 64Mi
---
apiVersion: v1
kind: Service
metadata:
  name: quiz-app
  labels:
    app: quiz-app
spec:
  selector:
    app: quiz-app
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
kubectl apply -f ~/m04/quiz-f2.yaml
kubectl rollout status deployment/quiz-app
kubectl run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait --for=condition=Ready pod/client --timeout=60s
kubectl exec client -- curl -s http://quiz-app; echo
kubectl exec deploy/quiz-app -- printenv TITLE
```

Değer değişimi: ConfigMap'i `Quiz2` yapma (ör. `kubectl patch configmap quiz-cm -p '{"data":{"TITLE":"Quiz2"}}'` veya `kubectl create configmap quiz-cm --from-literal=TITLE=Quiz2 --dry-run=client -o yaml | kubectl apply -f -`); `printenv TITLE` hâlâ `Quiz` verir (ortam değişkeni sabitlenmiş). `kubectl rollout restart deployment/quiz-app` ve `rollout status` sonrası `Quiz2` görülür. Temizlik:

```bash
kubectl delete -f ~/m04/quiz-f2.yaml
kubectl delete configmap quiz-cm
kubectl delete pod client
```

Dikkat: `targetPort` 8080 olmalı; `limits >= requests`. Selector, Deployment şablon label'larıyla aynı olmalı (öğrenci `describe svc` ile `Endpoints:` doluluğunu kontrol etmelidir).
Hedef: H4, H5 · LAB-04-04, 04-05, 04-06.

**F3. Referans çözüm.**
Bölüm 1:

```bash
kubectl apply -f memhog.yaml
kubectl get pod memhog -o jsonpath='{.status.containerStatuses[0].state.terminated.reason} {.status.containerStatuses[0].state.terminated.exitCode} {.status.qosClass}{"\n"}'
```

Beklenen: `OOMKilled 137 Guaranteed` (istek = limit olduğundan `Guaranteed`; bellek 64Mi aşıldığı için çekirdek öldürür). (Pod hemen bitmişse çıktı birkaç saniye bekleyince görünür.)
Bölüm 2:

```bash
kubectl apply -f bad-probe.yaml
kubectl get pod bad-probe
kubectl describe pod bad-probe
kubectl logs bad-probe --previous | tail -n 3
```

Beklenen: `RESTARTS` artar, Events'te `Liveness probe failed` görülür (probe, image'ın sunmadığı `/healthz` yoluna bakıyor; eğitmen dersten önce bunu kendi cluster'ında doğrulamalıdır); container sağlıklı olduğu halde kubelet onu öldürür. Düzeltme: `bad-probe` Pod'unu silip `livenessProbe` altını `tcpSocket: {port: 8080}` ile değiştirerek yeniden oluşturmak (Pod'un probe alanı yerinde değiştirilemez). Temizlik:

```bash
kubectl delete pod memhog bad-probe
```

Dikkat: öğrenci `kubectl logs --previous` ve `describe` Events'i kanıt olarak göstermeli; çıkış kodu 137 ve `OOMKilled` birlikte yazılmalı.
Hedef: H5, H7 · LAB-04-06.

**F4. Referans çözüm.**

```bash
cat > ~/m04/quiz-pvc.yaml <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: quiz-data
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 100Mi
EOF
cat > ~/m04/quiz-writer.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: quiz-writer
spec:
  containers:
  - name: writer
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sleep", "infinity"]
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: quiz-data
EOF
kubectl apply -f ~/m04/quiz-pvc.yaml
kubectl get pvc quiz-data
kubectl apply -f ~/m04/quiz-writer.yaml
kubectl wait --for=condition=Ready pod/quiz-writer --timeout=90s
kubectl get pvc quiz-data
kubectl exec quiz-writer -- sh -c 'echo "kalici veri" > /data/index.html; echo "gecici" > /tmp/gecici.txt'
kubectl delete pod quiz-writer
kubectl apply -f ~/m04/quiz-writer.yaml
kubectl wait --for=condition=Ready pod/quiz-writer --timeout=90s
kubectl exec quiz-writer -- cat /data/index.html
kubectl exec quiz-writer -- cat /tmp/gecici.txt
```

Beklenen: ilk `get pvc` → `Pending` (`WaitForFirstConsumer`: onu kullanan Pod yok; hata değil); Pod'dan sonra `Bound`. Yeniden oluşturulan Pod'da `/data/index.html` var; `/tmp/gecici.txt` yok (`No such file`): `/tmp` container dosya sistemidir ve Pod ile birlikte silinir, `/data` ise PVC'ye bağlıdır. Temizlik:

```bash
kubectl delete -f ~/m04/quiz-writer.yaml
kubectl delete -f ~/m04/quiz-pvc.yaml
```

(`reclaimPolicy: Delete` olduğundan PVC silinince veri de silinir.)
Hedef: H6 · LAB-04-08 adım 1–5.

---

## Bölüm G — Sorun Giderme Senaryosu

**G1.**
a) İlerleme: (1) Pod'lar `Ready` mi → evet (`1/1 Running`). (2) Service'in endpoint'i var mı → `kubectl describe svc shop`: `Endpoints: <none>`; `kubectl get endpointslices -l kubernetes.io/service-name=shop` boş. (3) Selector ile Pod label'larını yan yana koyun: Service `app=shop-web`, Pod'lar `app=shop`. Sonuç: Service hiçbir Pod'u seçmiyor.
b) Kök neden: Service `selector`'ı Pod label'larıyla eşleşmiyor (`shop-web` ≠ `shop`). Çözüm `03-service.yaml` dosyasında `selector: app: shop` yazıp `kubectl apply -f`. Kontrol: `kubectl describe svc shop` Endpoints'te iki Pod IP'si ve `8080`; `kubectl exec client -- curl -s -m 3 http://shop` Pod adını döndürür. Çıktıda `TargetPort 8080` doğru görünüyor; ikinci olası sorun (port) bu örnekte yok.
c) Pod'un `Running` ve `Ready` olması yalnızca Pod'un sağlığını gösterir; Service'in o Pod'u **seçtiğini** göstermez. Trafik zinciri (Ingress → Service → Pod) label ve selector ile kurulur; bağlantı koptuğunda Pod'lara bakmak yetmez.
Puan: akış (1), kök neden ve dosya (2), yanıltıcılık açıklaması (1).
Hedef: H7, H4 · Ders notu bölüm 11 ("Service'e erişilemiyor") · LAB-04-04, LAB-04-09 (hata 4).

**G2.**
a) `FailedScheduling`: zamanlayıcı, Pod'un `requests` değerini karşılayacak boş kapasiteli node bulamıyor; Pod hiçbir node'a atanmadığı için `Pending` kalıyor. Container hiç başlamamıştır, loglar boştur.
b) `100` yüz çekirdek, `100m` 0,1 çekirdektir (yüz milicore). Büyük olasılıkla `100m` yazılmak istenmişti (birim `m` unutulmuş). (LAB-04-06'da bu durum kasıtlı yaratılır.)
c) Düzeltme **dosyada** (manifest) yapılmalı ve `kubectl apply -f` ile uygulanmalıdır; canlı nesne elle düzeltilirse dosya bozuk kalır, bir sonraki `apply` hatayı geri getirir (bildirimsel çalışma).
Hedef: H7, H5 · Ders notu bölüm 11 ("Pod `Pending`"), 5.14 · LAB-04-06 (greedy Pod'u).

---

## Bölüm H — Mülakat Tarzı Sorular

Bu bölüm puanlanmak yerine sözlü değerlendirmede veya eğitmenle birebir görüşmede kullanılabilir. Beklenen anahtar noktalar aşağıdadır. Seviye 0 modüllerinde mülakat sorusu zorunlu değildir; bu sorular modülün kavramsal özetidir ve yedi hedefi ileride gelen mülakat sorularına bağlar.

**H1.** Bildirimsel: "ne istediğinizi" yazarsınız (`replicas: 3`), "nasıl"ı denetleyiciler halleder; buyurgan yaklaşımda adımları siz verirsiniz. İstenen durum `spec`'tedir (etcd'de saklanır); gerçek durum `status`'ta. Denetleyici sürekli ikisini karşılaştırır; fark varsa kapatır. Pod'u silince "istenen 3, gerçek 2" farkını görüp yenisini oluşturur: kendini onarma bu döngünün sonucudur; `apply`'ın tekrarlanabilir (idempotent) olmasının nedeni de budur. İyi cevap ek olarak: bileşenler birbirine emir vermez, hepsi API sunucusunu izler; parça geçici düşse de istenen durum etcd'de kalır. `systemd` benzetmesi ek puandır.
Hedef: H1 · Ders notu 5.3, bölüm 6.

**H2.** Çıplak Pod kendini onarmaz: node bozulursa veya Pod silinirse kimse yeniden oluşturmaz, ölçekleme ve güncelleme yoktur. Deployment, ReplicaSet'i yönetir; ReplicaSet "N özdeş Pod" garantisini verir; Deployment sürüm yönetimi ekler (yuvarlanan güncelleme, `rollout undo`, eski ReplicaSet'in saklanması). Zincir: Deployment → ReplicaSet → Pod (`ownerReferences`). İyi cevap: Pod geçicidir (yeni ad, yeni IP, dosyalar kaybolur), Pod'a değil Service'e güveniriz; kalıcı veri için PVC.
Hedef: H3 · Ders notu 5.6, 5.9 · LAB-04-03.

**H3.** Service, `selector`'ı ile **label'ı uyan ve hazır** Pod'ları seçer; hazır Pod IP'leri EndpointSlice nesnelerinde tutulur. `Endpoints: <none>` ise: `kubectl get pods --show-labels` ile Pod label'larını, `kubectl get svc NAME -o jsonpath='{.spec.selector}'` ile selector'ı karşılaştırın; Pod'lar `Ready` mi (readiness)?; endpoint doluysa `targetPort` container'ın dinlediği portla aynı mı? Eski `Endpoints` API'si Kubernetes 1.33'te kullanımdan kaldırıldı olarak işaretlendi (`kubectl get endpoints` uyarı yazdırır); yenisi `EndpointSlice`'tır.
Hedef: H4 · Ders notu 5.8, 5.10, bölüm 11 · LAB-04-04.

**H4.** Readiness: "trafik almaya hazır mısın?" — başarısızsa Pod endpoint'lerden çıkar, yeniden başlatılmaz. Liveness: "kilitlendin mi?" — başarısızsa container yeniden başlatılır. Startup: açılış bitene kadar diğer ikisini bekletir (yavaş açılan uygulamalar). Yanlış yol/port/çok kısa zaman aşımıyla liveness sağlıklı container'ı sürekli öldürür → `CrashLoopBackOff`; liveness'ı veritabanı gibi dış bağımlılığa bağlarsanız bağımlılık yavaşlayınca bütün Pod'lar aynı anda yeniden başlar. LAB-04-06'daki `bad-probe` örneği verilebilir.
Hedef: H5 · Ders notu 5.13 · LAB-04-06.

**H5.** `requests`: zamanlamada kullanılan asgari ayırma (tabanı); `limits`: üst sınır. CPU limiti aşılınca container kısılır (yavaşlar), bellek limiti aşılınca `OOMKilled` (çıkış kodu 137). `limits` `requests`'ten küçük olamaz; yalnızca `limits` yazılırsa `requests` ona eşitlenir. QoS: `Guaranteed` (her container'da istek = limit), `Burstable` (en az bir istek veya limit var), `BestEffort` (hiçbiri yok); bellek daralınca ilk `BestEffort`, en son `Guaranteed` çıkarılır. İyi cevap: `Pending` + `Insufficient cpu` olayı; birimler (`m`, `Mi`; `128m` bellek tuzağı); OpenShift projelerinde ResourceQuota/LimitRange (M08, M10).
Hedef: H5 · Ders notu 5.14 · LAB-04-06.

**H6.** `kubectl describe pvc` Events/`waiting for first consumer` yazıyorsa ve `kind`'ın varsayılan `standard` StorageClass'ı `WaitForFirstConsumer` kipindeyse hata değildir: PVC, onu kullanan Pod oluşturulana kadar bağlanmaz (disk, Pod'un zamanlandığı node'a göre sağlanır); `Immediate` kipinde hemen bağlanırdı. `reclaimPolicy: Delete`: PVC silinince PV ve veri de silinir. `kind`'ın sağlayıcısı `rancher.io/local-path` yalnızca `ReadWriteOnce` destekler; veri node container'ının içindedir (öğrenme ortamı, üretim değil). Bağlanmıyorsa bakılacaklar: Pod var mı, StorageClass, kapasite/erişim modu. Derinlik M15.
Hedef: H6 · Ders notu 5.16 · LAB-04-08.

**H7.** Ingress, cluster içi bir HTTP yönlendirme kaynağıdır (host ve yola göre Service'e); çalışması için ayrı bir Ingress denetleyicisi gerekir (cluster yöneticisi kurar). Denetleyici yoksa nesne oluşur ama `ADDRESS` boş kalır, trafik akmaz (LAB-04-08'de görülür). Route, OpenShift'in kendi HTTP dışa açma kaynağıdır (Ingress'ten önce vardır); OpenShift router'ı (HAProxy tabanlı) hazır kurulu gelir; TLS türü `route.openshift.io/termination` açıklamasıyla seçilir (M07). OpenShift'te Ingress oluşturulursa ondan otomatik bir Route üretilir; `spec.rules[].host` zorunludur. İyi cevap: Ingress API'si dondurulmuş (yeni özellikler Gateway API'ye gelir); Ingress NGINX Mart 2026'da emekliye ayrıldı.
Hedef: H4 · Ders notu 5.11 (OpenShift bağlantısı — Route) · LAB-04-08 adım 6–9.

**H8.** `kubectl`, API sunucusundan en fazla **bir alt sürüm (minor)** eski veya yeni olabilir. Kursun `kubectl`'i v1.37.3: v1.36, v1.37 ve v1.38 sunucularla desteklenir. OpenShift 5.0 Kubernetes 1.36'ya dayanır → fark 1, **desteklenir**. OpenShift 4.22 Kubernetes 1.35'e dayanır → fark 2, **desteklenmez** (uyarı ve beklenmedik davranış). Yapılacak: OpenShift'e bağlanırken cluster'la eşleşen istemciyi kullanmak (web console → **?** → **Command Line Tools**; `oc`, aynı sayfadaki arşivde eşleşen `kubectl` bulunur, doğrulanmalı) veya `kubectl` yerine `oc` yazmak. Yerel `kind` v0.33.0 cluster'ı (Kubernetes v1.37.0) ile `kubectl` v1.37.3 arasında fark 0'dır; `kubectl version` ile kontrol edilir.
Hedef: H2 · Ders notu 3.2, bölüm 7 (Sürüm uyumu) · LAB-04-01 adım 9.
