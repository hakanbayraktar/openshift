# LAB-04-03 — Deployment, ReplicaSet ve Kendini Onarma

Bu labda üç kopyalı bir Deployment'ı YAML ile dağıtır; Deployment → ReplicaSet → Pod zincirini inceler, bir Pod'u silerek kendini onarmayı canlı izler, uygulamayı ölçekler, image'ını günceller, bozuk bir güncellemeyi geri alırsınız.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` · ENV-00 Developer Sandbox · ENV-01 OpenShift Local |
| **Gerekli yetki** | Namespace düzeyi (`lab04` veya kendi projeniz) |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Deployment, ReplicaSet ve Pod arasındaki sahiplik ilişkisini `ownerReferences` üzerinden **açıklayabileceksiniz**.
- Bir Deployment'ı YAML ile **dağıtabilecek**, buyurgan ve bildirimsel yolla **ölçekleyebileceksiniz**.
- Silinen bir Pod'un yerine yenisinin geldiğini **gözlemleyebilecek** ve bunu uzlaştırma döngüsüyle **açıklayabileceksiniz**.
- Image güncellemesiyle yeni bir ReplicaSet oluştuğunu **gösterebilecek**, bozuk bir güncellemeyi `rollout undo` ile **geri alabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 30 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-02` tamamlandı; `lab04` namespace'i var ve varsayılan namespace.
- [ ] Ders notunun 5.8–5.9 bölümlerini okudunuz.
- [ ] Bu labda **ikinci bir terminal** kullanacaksınız (GCP VM'inde ikinci bir `gcloud compute ssh` oturumu).
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all
```

**Açıklama:** `get all` namespace'teki yaygın kaynak türlerini (Pod, Service, Deployment, ReplicaSet, Job, CronJob…) listeler. "All" adına rağmen ConfigMap, Secret, PVC ve Ingress gibi türleri **içermez**.

Beklenen: `kind-m04`, `lab04`, `No resources found in lab04 namespace.`

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, `kind` v0.33.0 / Kubernetes v1.37.0, 2026-12-08) | Yok |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Kota nedeniyle 5 kopyaya ölçekleme reddedilebilir; bu durumda 4 kullanın. Boşta kalan iş yükleri belirli bir süre sonra durdurulabilir (`versions.yaml` → `developer_sandbox`). |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | Yok |

## Senaryo

LAB-04-02'de Pod'u sildiğinizde geri gelmedi; değiştirmek istediğinizde de çoğu alan değiştirilemezdi. Gerçek uygulamalar bu yüzden tek tek Pod olarak değil, onları yöneten bir **Deployment** ile çalıştırılır. Bu labda aynı küçük web uygulamasını üç kopyayla çalıştıracak ve Kubernetes'in onu sizin yerinize nasıl ayakta tuttuğunu göreceksiniz.

Oluşturulacaklar: `web` Deployment'ı (ve onun oluşturduğu ReplicaSet'ler ile Pod'lar); `~/m04/lab-04-03/web-deploy.yaml`. Temizlikte hepsi silinir.

```mermaid
flowchart TB
    D["Deployment web<br/>replicas: 3<br/>image: agnhost:2.67.0 → 2.68.0"] -->|oluşturur| RS1["ReplicaSet web-aaaa<br/>(2.67.0)"]
    D -->|güncellemede oluşturur| RS2["ReplicaSet web-bbbb<br/>(2.68.0)"]
    RS1 --> P1["Pod"] & P2["Pod"] & P3["Pod"]
    RS2 -.->|güncelleme sonrası| P4["Pod"] & P5["Pod"] & P6["Pod"]
```

## Adımlar

### Adım 1 — Deployment manifest'ini yazın

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-03/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u web-deploy.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-03/web-deploy.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
mkdir -p ~/m04/lab-04-03 && cd ~/m04/lab-04-03
cat > web-deploy.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
  annotations:
    kubernetes.io/change-cause: "ilk surum: agnhost 2.67.0"
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.67.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
EOF
```

**Açıklama:** Ders notunun 5.9 bölümündeki Deployment'ın aynısı, iki farkla: image bilerek bir önceki sürümde (`2.67.0`; Adım 5'te güncelleyeceksiniz) ve `metadata.annotations` altında `kubernetes.io/change-cause` açıklaması var. Bu açıklama `rollout history` çıktısında "bu sürüm neden çıktı" sütununu doldurur.

Dosyayı okurken üç yeri işaretleyin:

| Satır | Anlamı |
|---|---|
| `apiVersion: apps/v1` | Deployment `apps` API grubundadır (`v1` değil) |
| `spec.selector.matchLabels.app: web` | Deployment'ın "benim Pod'larım" diye sayacağı Pod'lar |
| `spec.template.metadata.labels.app: web` | Oluşturulan Pod'lara verilecek label; selector ile **aynı olmak zorunda** |

Uygulamadan önce cluster tarafında doğrulayın:

```bash
kubectl apply -f web-deploy.yaml --dry-run=server
```

**Açıklama:** `--dry-run=server` nesneyi API sunucusuna gönderir; sunucu onu tam olarak doğrular (alan adları, zorunlu alanlar, selector–label uyumu) ama **kaydetmez**. `--dry-run=client`'tan farkı budur: istemci tarafı denetim, sunucunun yapacağı denetimlerin hepsini yapamaz. Beklenen: `deployment.apps/web created (server dry run)`.

### Adım 2 — Dağıtın ve zinciri inceleyin

```bash
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
kubectl get deploy,rs,pods -l app=web -o wide
```

**Açıklama:** `rollout status` Deployment'ın bütün kopyaları hazır olana kadar bekler. `get deploy,rs,pods` üç türü tek komutla listeler; `-l app=web` yalnızca bu uygulamanın nesnelerini süzer.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `-o wide` sütunları kısaltıldı):**

```text
deployment.apps/web created
Waiting for deployment "web" rollout to finish: 0 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 1 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 2 of 3 updated replicas are available...
deployment "web" successfully rolled out
NAME                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/web   3/3     3            3           4s

NAME                             DESIRED   CURRENT   READY   AGE
replicaset.apps/web-7fdf58658d   3         3         3       4s

NAME                       READY   STATUS    RESTARTS   AGE   IP            NODE
pod/web-7fdf58658d-qt4cv   1/1     Running   0          4s    10.244.0.17   m04-control-plane
pod/web-7fdf58658d-w2q2m   1/1     Running   0          4s    10.244.0.15   m04-control-plane
pod/web-7fdf58658d-xkdph   1/1     Running   0          4s    10.244.0.16   m04-control-plane
```

Sütunlar: Deployment'ta `READY 3/3` (hazır/istenen), `UP-TO-DATE` (son şablonla çalışan kopya sayısı), `AVAILABLE` (kullanılabilir kopya). ReplicaSet'te `DESIRED/CURRENT/READY`. Adlara bakın: ReplicaSet adı `web-` + şablonun özeti, Pod adı ReplicaSet adı + rastgele ek.

Sahiplik zincirini doğrudan okuyun:

```bash
POD=$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
echo "Pod: $POD"
kubectl get pod "$POD" -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
RS=$(kubectl get pod "$POD" -o jsonpath='{.metadata.ownerReferences[0].name}')
kubectl get rs "$RS" -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
```

**Açıklama:** `POD=$(...)` komutun çıktısını bir shell değişkenine atar (M01). `.items[0]` listedeki ilk Pod'dur. `metadata.ownerReferences` bir nesnenin sahibini gösterir: Pod'un sahibi ReplicaSet, ReplicaSet'in sahibi Deployment.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
Pod: web-7fdf58658d-qt4cv
ReplicaSet/web-7fdf58658d
Deployment/web
```

### Adım 3 — Kendini onarma: bir Pod'u silin

**İkinci terminalde** Pod'ları canlı izlemeye başlayın:

```bash
kubectl get pods -l app=web -w
```

**Birinci terminalde** bir Pod'u silin:

```bash
kubectl delete pod "$POD"
```

**Açıklama:** `-w` ilk listeyi basar, sonra her değişikliği yeni bir satır olarak ekler. Pod silinince ReplicaSet denetleyicisi "istenen 3, gerçek 2" farkını görür ve hemen yeni bir Pod oluşturur (ders notu 5.3, uzlaştırma döngüsü).

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ikinci terminal, yinelenen satırlar çıkarıldı):**

```text
NAME                   READY   STATUS    RESTARTS   AGE
web-7fdf58658d-qt4cv   1/1     Running   0          5s
web-7fdf58658d-w2q2m   1/1     Running   0          5s
web-7fdf58658d-xkdph   1/1     Running   0          5s
web-7fdf58658d-qt4cv   1/1     Terminating   0          6s
web-7fdf58658d-k4gfl   0/1     Pending       0          0s
web-7fdf58658d-k4gfl   0/1     ContainerCreating   0          0s
web-7fdf58658d-k4gfl   1/1     Running             0          0s
web-7fdf58658d-qt4cv   0/1     Error               0          36s
```

Yeni Pod'un adı farklıdır (yeni bir Pod'dur) ama aynı ReplicaSet'e aittir. Yeni Pod, eskisi daha `Terminating` iken hemen gelir. Eski Pod'un 30 saniye `Terminating` kalıp `Error` ile bitmesi, LAB-04-02'de gördüğünüz kapanma süresidir: agnhost `SIGTERM`'e tepki vermez, kubelet 30 saniye sonra `SIGKILL` gönderir ve container sıfırdan farklı kodla biter. Birinci terminaldeki `kubectl delete pod` komutu da bu yüzden ~30 saniye bekler. İkinci terminali açık bırakın; sonraki adımlarda da izleyeceksiniz.

Şimdi aynı anda iki Pod silin:

```bash
kubectl delete pod $(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name} {.items[1].metadata.name}')
kubectl get pods -l app=web
```

Beklenen: Kısa süre sonra yine 3 Pod `Running` (silinen ikisi 30 saniye boyunca `Terminating` olarak listede görünür; `-l app=web` onları da sayar).

### Adım 4 — Ölçekleme: buyurgan ve bildirimsel

Önce buyurgan yolla 5 kopyaya çıkın:

```bash
kubectl scale deployment web --replicas=5
kubectl get deployment web
```

Beklenen: `READY 5/5` (ikinci terminalde iki yeni Pod'un geldiğini görürsünüz).

Şimdi dosyanızı **değiştirmeden** yeniden uygulayın:

```bash
kubectl apply -f web-deploy.yaml
kubectl get deployment web
```

**Açıklama:** Dosyada hâlâ `replicas: 3` yazdığı için `apply` istenen durumu 3'e geri getirir ve iki Pod silinir. `kubectl scale` ile yaptığınız değişiklik kalıcı değildi; doğruluk kaynağı dosyadır (ders notu 5.9, "bildirimsel tutarlılık" uyarısı).

Beklenen: `deployment.apps/web configured` ve kısa süre sonra `READY 3/3`.

Kalıcı ölçeklemeyi dosyada yapın: `web-deploy.yaml` içinde `replicas: 3` satırını `replicas: 4` yapın ve uygulayın:

```bash
sed -i 's/^  replicas: 3$/  replicas: 4/' web-deploy.yaml
grep 'replicas:' web-deploy.yaml
kubectl apply -f web-deploy.yaml
kubectl get deployment web
```

**Açıklama:** `sed -i 's/ESKİ/YENİ/' DOSYA` dosyayı yerinde düzenler (M01 5.10); `^` satır başı, `$` satır sonu demektir, böylece yalnızca tam olarak `  replicas: 3` olan satır değişir. macOS'ta `sed -i ''` biçimi gerekir; isterseniz değişikliği editörle de yapabilirsiniz.

Beklenen: `replicas: 4`, `READY 4/4`.

### Adım 5 — Yuvarlanan güncelleme

Image'ı `2.68.0`'a güncelleyin ve değişiklik nedenini yazın:

```bash
sed -i -e 's#agnhost:2.67.0#agnhost:2.68.0#' -e 's#ilk surum: agnhost 2.67.0#guncelleme: agnhost 2.68.0#' web-deploy.yaml
grep -E 'image:|change-cause' web-deploy.yaml
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
```

**Açıklama:** `sed -e KURAL1 -e KURAL2` iki değiştirmeyi birden yapar; `/` yerine `#` ayırıcısı kullanılır, çünkü image adında `/` vardır. Pod şablonundaki (`spec.template`) herhangi bir değişiklik yeni bir **rollout** başlatır: Deployment yeni bir ReplicaSet oluşturur, onu kademeli büyütür, eskisini kademeli küçültür. İkinci terminalde yeni Pod'ların gelip eskilerin gittiğini izleyin.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `rollout status`, yinelenen satırlar çıkarıldı):**

```text
Waiting for deployment "web" rollout to finish: 2 out of 4 new replicas have been updated...
Waiting for deployment "web" rollout to finish: 3 out of 4 new replicas have been updated...
Waiting for deployment "web" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "web" rollout to finish: 3 of 4 updated replicas are available...
deployment "web" successfully rolled out
```

```bash
kubectl get rs -l app=web -o wide
kubectl rollout history deployment/web
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `SELECTOR` sütunu çıkarıldı):**

```text
NAME             DESIRED   CURRENT   READY   AGE   CONTAINERS   IMAGES
web-6ff875d54c   4         4         4       1s    web          registry.k8s.io/e2e-test-images/agnhost:2.68.0
web-7fdf58658d   0         0         0       69s   web          registry.k8s.io/e2e-test-images/agnhost:2.67.0

deployment.apps/web
REVISION  CHANGE-CAUSE
1         ilk surum: agnhost 2.67.0
2         guncelleme: agnhost 2.68.0
```

Artık **iki ReplicaSet** var: yenisi 4 Pod'u çalıştırıyor, eskisi 0'a indirildi ama **silinmedi**. Geri alma işlemi bu eski ReplicaSet'i yeniden büyütmekten ibarettir. Kaç eski ReplicaSet saklanacağını `spec.revisionHistoryLimit` belirler (varsayılan 10).

### Adım 6 — Bozuk güncelleme ve geri alma

Var olmayan bir image tag'iyle "kötü bir sürüm" yayımlayın:

```bash
kubectl set image deployment/web web=registry.k8s.io/e2e-test-images/agnhost:9.99.9
kubectl annotate deployment web kubernetes.io/change-cause="hatali surum: 9.99.9" --overwrite
kubectl rollout status deployment/web --timeout=60s
```

**Açıklama:** Bu adımda bilerek buyurgan komut (`set image`) kullanırsınız; sahada acil durumlarda böyle hızlı müdahaleler görürsünüz. `--timeout=60s` `rollout status`'un en çok 60 saniye beklemesini sağlar. Yeni Pod'lar image'ı çekemeyecek ve hiçbir zaman hazır olmayacak.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; yinelenen satırlar çıkarıldı):**

```text
deployment.apps/web image updated
deployment.apps/web annotated
Waiting for deployment "web" rollout to finish: 2 out of 4 new replicas have been updated...
error: timed out waiting for the condition
```

```bash
kubectl get pods -l app=web
kubectl get deployment web
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME                   READY   STATUS         RESTARTS   AGE
web-5454c96dc5-z4n2c   0/1     ErrImagePull   0          61s
web-5454c96dc5-zwwqq   0/1     ErrImagePull   0          61s
web-6ff875d54c-2srsv   1/1     Running        0          61s
web-6ff875d54c-8qgkl   1/1     Running        0          62s
web-6ff875d54c-mcqwb   1/1     Running        0          62s

NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    3/4     2            3           2m10s
```

Yeni Pod'ların `STATUS` sütunu `ErrImagePull` ile `ImagePullBackOff` arasında gidip gelir.

**Yorum:** Yuvarlanan güncelleme, yeni Pod'lar hazır olmadıkça eski Pod'ların hepsini kapatmaz. Varsayılan ayarlarla (`maxUnavailable` ve `maxSurge` %25) 4 kopyanın en çok 1'i eksik olabilir ve en çok 1 fazlası açılabilir; bu yüzden 3 eski Pod hâlâ çalışıyor ve uygulama (azalmış kapasiteyle) hizmet vermeye devam ediyor. Ayrıntı M07'de.

Nedeni teşhis edin ve geri alın:

```bash
kubectl describe pod $(kubectl get pods -l app=web --field-selector=status.phase=Pending -o jsonpath='{.items[0].metadata.name}') | tail -n 6
kubectl rollout undo deployment/web
kubectl rollout status deployment/web
kubectl get deploy,rs -l app=web
```

**Açıklama:** `--field-selector=status.phase=Pending` Pod'ları bir alanın değerine göre süzer; image'ı çekilemeyen Pod'lar `Pending` aşamasındadır. `describe` çıktısının sonundaki Events'te `Failed to pull image ... not found` görürsünüz. `rollout undo` bir önceki revizyona (2.68.0) döner.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; Events kısmı, `rpc error` satırı kısaltıldı):**

```text
  Normal   Pulling    19s (x3 over 60s)  kubelet            spec.containers{web}: Pulling image "registry.k8s.io/e2e-test-images/agnhost:9.99.9"
  Warning  Failed     19s (x3 over 60s)  kubelet            spec.containers{web}: Failed to pull image "registry.k8s.io/e2e-test-images/agnhost:9.99.9": rpc error: code = NotFound desc = failed to pull and unpack image "...": failed to resolve reference "...": registry.k8s.io/e2e-test-images/agnhost:9.99.9: not found
  Warning  Failed     19s (x3 over 60s)  kubelet            spec.containers{web}: Error: ErrImagePull
  Normal   BackOff    4s (x3 over 59s)   kubelet            spec.containers{web}: Back-off pulling image "registry.k8s.io/e2e-test-images/agnhost:9.99.9"
  Warning  Failed     4s (x3 over 59s)   kubelet            spec.containers{web}: Error: ImagePullBackOff
```

`rollout undo` çıktısının başında bir uyarı görürsünüz:

```text
Warning: resource deployments/web was previously managed with 'kubectl apply'. Rolling back will not update the kubectl.kubernetes.io/last-applied-configuration annotation, which may cause unexpected behavior on future 'kubectl apply' operations. Consider using 'kubectl apply' with your previous configuration file instead.
deployment.apps/web rolled back
```

**Açıklama:** `kubectl` size aşağıdaki "dosyanız artık geride" uyarısının aynısını söylüyor: geri alma cluster'ı değiştirir, `apply`'ın hatırladığı son yapılandırmayı değiştirmez. Acil durumda `undo` hızlıdır; ardından doğruluk kaynağı olan dosyayı `apply` ile yeniden esas almak gerekir.

Geri almanın geçmişte nasıl göründüğüne bakın:

```bash
kubectl rollout history deployment/web
kubectl get deployment web -o jsonpath='{.metadata.annotations.kubernetes\.io/change-cause}{"\n"}'
```

**Açıklama:** İkinci komut Deployment'ın üzerindeki `change-cause` açıklamasını yazar; açıklama adındaki noktalar `\.` ile kaçırılır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
deployment.apps/web
REVISION  CHANGE-CAUSE
1         ilk surum: agnhost 2.67.0
3         hatali surum: 9.99.9
4         guncelleme: agnhost 2.68.0

guncelleme: agnhost 2.68.0
```

**Yorum:** `rollout undo` yeni bir şablon icat etmez; 2 numaralı revizyonun ReplicaSet'ini yeniden büyütür ve o şablon **yeni bir numara** alır (4). Aynı şablon geçmişte iki kez yer almadığı için 2 numara listeden kalkar. `rollout undo` ayrıca o ReplicaSet'teki açıklamaları, `change-cause` dahil, Deployment'a geri kopyalar; bu yüzden Adım 6 başında elle yazdığınız `hatali surum: 9.99.9` açıklaması Deployment'tan kalkar ve yerine `guncelleme: agnhost 2.68.0` gelir. Belirli bir revizyona dönmek için `kubectl rollout undo deployment/web --to-revision=N` kullanılır.

> **Uyarı — dosyanız artık geride:** `set image` ve `rollout undo` cluster'ı değiştirdi ama `web-deploy.yaml` dosyasını değiştirmedi. Şu an dosyada da cluster'da da `2.68.0` var; bu bir tesadüf. Gerçek hayatta acil müdahaleden sonra değişikliği **mutlaka dosyaya (ve Git'e) işleyin**; yoksa bir sonraki `apply` acil düzeltmenizi geri alır. Kontrol için:

```bash
kubectl diff -f web-deploy.yaml
```

**Açıklama:** `kubectl diff` dosyadaki istenen durumla cluster'daki hali karşılaştırır ve farkları `diff` biçiminde gösterir; fark yoksa hiçbir şey yazmaz. Burada büyük olasılıkla **hiçbir şey** görmezsiniz: geri alma hem image'ı (`2.68.0`) hem `change-cause` açıklamasını (`guncelleme: agnhost 2.68.0`) dosyadaki hale döndürdü. Yalnızca `kubectl set image` yapıp geri almasaydınız `diff` image satırındaki farkı gösterirdi. Bir fark görürseniz `kubectl apply -f web-deploy.yaml` ile dosyadaki hali yeniden esas alın. (Provada çıktı boştu, çıkış kodu 0.)

### Adım 7 — Deployment'ı silin: zincirleme silme

İkinci terminaldeki izlemeyi `Ctrl+C` ile durdurun. Sonra:

```bash
kubectl delete -f web-deploy.yaml
kubectl get deploy,rs,pods -l app=web
```

**Açıklama:** Deployment silinince sahiplik zinciri sayesinde onun ReplicaSet'leri ve onların Pod'ları da silinir (çöp toplama, garbage collection). Pod'ları tek tek silmeniz gerekmez.

Beklenen: `kubectl delete` hemen döner (`deployment.apps "web" deleted from lab04 namespace`); Pod'lar ise yaklaşık 30 saniye `Terminating` görünür, ardından `No resources found in lab04 namespace.` Provada geri alma ve yeniden uygulama sırasında kalan eski Pod'larla birlikte 12 Pod aynı anda `Terminating` listelendi.

## Doğrulama

Bu labın doğrulaması adımların içinde yapıldı. Kanıt olarak şunları gözlemlediğinizden emin olun (gerekirse Adım 1–5'i hızlıca tekrarlayın, sonra temizlik yapın):

| Kontrol | Komut | Beklenen |
|---|---|---|
| Kendini onarma | Adım 3: Pod sil, `kubectl get pods -l app=web` | Kısa süre sonra yine istenen sayıda `Running` Pod; silinenin yerine **yeni adlı** bir Pod |
| Bildirimsel ölçek | Adım 4: `kubectl get deployment web -o jsonpath='{.spec.replicas} {.status.readyReplicas}{"\n"}'` | `4 4` |
| Yeni ReplicaSet | Adım 5: `kubectl get rs -l app=web` | İki ReplicaSet: biri `0`, biri `4` |
| Geri alma | Adım 6: `kubectl rollout history deployment/web` | Revizyonlar 1, 3, 4; en son revizyon (4) `guncelleme: agnhost 2.68.0`; 2 numara listede yok; bütün Pod'lar `Running` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `The Deployment "web" is invalid: spec.template.metadata.labels: Invalid value: ...: selector does not match template labels` | `selector.matchLabels` ile şablon label'ları farklı | İkisini aynı yapın |
| `error: unable to recognize "web-deploy.yaml": no matches for kind "Deployment" in version "v1"` | `apiVersion: v1` yazılmış | `apiVersion: apps/v1` |
| Pod silindi, yerine yenisi gelmedi | Pod bir Deployment'a ait değildi (LAB-04-02'deki gibi tek başına Pod) veya yanlış namespace | `kubectl get pod AD -o jsonpath='{.metadata.ownerReferences}'` |
| `kubectl scale` ile yaptığım değişiklik kayboldu | Sonradan `apply` dosyadaki değeri geri getirdi | Değişikliği dosyada yapın |
| `rollout status` sonsuza kadar bekliyor | Yeni Pod'lar hazır olmuyor (image, probe, kaynak) | `--timeout` ekleyin; `kubectl get pods` + `describe` ile teşhis; `kubectl rollout undo` |
| `sed: 1: "web-deploy.yaml": ...` (macOS) | BSD `sed -i` sözdizimi farklı | `sed -i '' 's/.../.../' dosya` veya editörle düzenleyin |
| `exceeded quota` (Sandbox) | Proje kotası 5 kopyaya izin vermiyor | Adım 4'te 5 yerine 4 kullanın |
| İkinci terminalde `-w` hiçbir şey göstermiyor | İkinci terminalde varsayılan namespace veya context farklı | O terminalde de `kubectl config current-context` ve namespace kontrolü |

## Temizlik

Adım 7 Deployment'ı ve ona bağlı her şeyi sildi. Silmediyseniz:

> **Uyarı (yıkıcı işlem):** Önce context'i kontrol edin.

```bash
kubectl config current-context
kubectl delete -f ~/m04/lab-04-03/web-deploy.yaml --ignore-not-found
kubectl get all
```

**Açıklama:** `--ignore-not-found` nesne zaten silinmişse hata vermez.

Beklenen: `No resources found in lab04 namespace.`

## Challenge

1. `web` Deployment'ını yeniden oluşturun ve bir Pod'un `app` label'ını `app=debug` olarak değiştirin (`kubectl label ... --overwrite`). `kubectl get pods --show-labels` ile kaç Pod gördüğünüzü ve nedenini açıklayın. Etiketi değiştirilen Pod'un sahibi hâlâ ReplicaSet mi?
2. `web-deploy.yaml`'ı değiştirmeden, yalnızca `kubectl rollout` komutlarıyla 1. revizyona (2.67.0) dönün; sonra dosyadaki hale geri getirin. Bu görevi Adım 7'deki silmeden **önce** yapın: Deployment silinince revizyon geçmişi de silinir.
3. Deployment'ı `kubectl create deployment ... --dry-run=client -o yaml` ile sıfırdan üretip `web-deploy.yaml` ile karşılaştırın. Hangi alanlar eksik veya farklı? Dikkat: `kubectl create deployment ... -- ARGÜMANLAR` biçimi değerleri `args` değil `command` alanına yazar; agnhost'ta bu, image'ın kendi giriş komutunu ezer.

**İpucu 1:** ReplicaSet de Pod'ları label ile sayar (ders notu 5.8). `ownerReferences`'a bakın.
**İpucu 2:** `kubectl rollout undo --help` içinde `--to-revision`.
**İpucu 3:** Ders notu 5.4, iskelet üretme.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~8 dk, Adım 3 ~5 dk, Adım 4 ~5 dk, Adım 5–6 ~12 dk, Adım 7 ~2 dk.
- **Canlı demo (atlanamaz):** Adım 3'ü projeksiyonda kendi cluster'ınızda iki terminal yan yana göstererek yapın; öğrenciler sonra kendileri tekrarlasın. Silme anında sınıfa sorun: "Yeni Pod'u kim oluşturdu? Kubelet mi, zamanlayıcı mı, ReplicaSet denetleyicisi mi?" (Oluşturan ReplicaSet denetleyicisi; node'u zamanlayıcı seçer; çalıştıran kubelet.)
- **Vurgu:** Adım 4'teki "apply geri aldı" anı bildirimsel modelin en akılda kalan gösterimidir; Adım 6'daki "dosyanız artık geride" uyarısı GitOps'a (M29) zemin hazırlar.
- **Takılma noktaları:** agnhost Pod'larının silinmesinin 30 saniye sürmesi (`SIGTERM`'e tepki yok; provada gözlendi, Adım 3 açıklaması); `rollout undo`'nun `last-applied-configuration` uyarısı; macOS `sed -i`; `$POD` değişkeninin yeni terminalde tanımsız olması; `rollout status`'un `--timeout` olmadan beklemesi; `get all`'ın ConfigMap/Secret göstermemesi.
- **Sandbox:** Kota nedeniyle Adım 4'te 5 kopya reddedilirse sorun değil; amaç "apply geri getirdi" gözlemidir.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0 |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, agnhost 2.67.0 → 2.68.0 |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-03.md` dosyası yok); bozuk güncellemede 3 eski Pod çalışır kaldı (`3/4`) |
| Açık engeller | Sandbox kotası; ENV-00/ENV-01 yolu — doğrulanmalı |

## Kaynaklar

- Deployment (güncelleme, geri alma, `revisionHistoryLimit`, `change-cause`): <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/> (2026-12-07)
- ReplicaSet: <https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/> (2026-12-07)
- Sahiplik ve çöp toplama (`ownerReferences`): <https://kubernetes.io/docs/concepts/architecture/garbage-collection/> (2026-12-07)
- `kubectl rollout`, `kubectl scale`, `kubectl diff`, `--dry-run`: <https://kubernetes.io/docs/reference/kubectl/generated/> (2026-12-07)
