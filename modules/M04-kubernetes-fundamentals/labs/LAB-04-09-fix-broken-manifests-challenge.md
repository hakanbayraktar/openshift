# LAB-04-09 — Challenge: Bozuk Manifest'leri Onarın

Bu challenge labında size içinde beş kasıtlı hata bulunan üç manifest verilir. Adım adım çözüm yoktur: modül boyunca öğrendiğiniz teşhis sırasıyla (get → describe → logs → events) hataları kendiniz bulur, düzeltir ve her biri için kök nedeni yazarsınız. Lab, modül sonu temizliğiyle biter.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~40 dk (+5 dk modül sonu temizliği) |
| **Tür** | challenge (rehbersiz) |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` · ENV-00 Developer Sandbox · ENV-01 OpenShift Local |
| **Gerekli yetki** | Namespace düzeyi (`edit` rolü yeterli) |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Çalışmayan bir uygulamada belirtiden kök nedene, `kubectl get`, `describe`, `logs` ve olay (event) kayıtlarını kullanarak **sorun giderebileceksiniz**.
- Manifest hatalarını üç katmanda **ayırt edebileceksiniz**: API sunucusunun reddettiği hatalar, Pod'un başlayamadığı hatalar, Pod'lar çalıştığı halde trafiğin ulaşmadığı hatalar.
- Her hatayı elle müdahale ile değil, manifest dosyasını düzeltip yeniden uygulayarak **giderebileceksiniz** (bildirimsel çalışma).
- Bulduğunuz her hata için belirti, kanıt ve kök nedeni kısa bir teşhis kaydında **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** challenge
- **Hazırlık:** 5 dk · **Teşhis ve onarım:** 30 dk · **Doğrulama ve teşhis kaydı:** 5 dk · **Modül sonu temizliği:** 5 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-01` … `LAB-04-08` tamamlandı (en az LAB-04-03, 04, 05 ve 06).
- [ ] Ders notunun 11. bölümünü (Sık Karşılaşılan Sorunlar ve Sorun Giderme) okudunuz.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all
```

Beklenen: `kind-m04`, `lab04`, `No resources found…` (OpenShift'te kendi projeniz).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` | DOCUMENTED · VM provası: geçti (2026-12-08) | — |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Proje kotası nedeniyle Pod'lar ek bir `FailedCreate` olayı görebilir; bu, kasıtlı hatalardan biri değildir. Container rastgele bir kullanıcı kimliğiyle çalışır; `agnhost serve-hostname` 8080 portunda bundan etkilenmemelidir (doğrulanmadı). |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | — |

## Senaryo

Bir ekip arkadaşınız küçük bir "shop" servisi için manifest'ler yazdı, uygulamaya çalıştı ve "çalışmıyor" notuyla izne çıktı. Elinizde yalnızca üç dosya var. Göreviniz servisi ayağa kaldırmak ve ekibe ne olduğunu açıklayan kısa bir teşhis kaydı bırakmak.

Uygulamanın **istenen** hali:

- ConfigMap `shop-settings`, içinde `SHOP_TITLE` anahtarı.
- Deployment `shop`: 2 kopya, image `registry.k8s.io/e2e-test-images/agnhost` (LAB-04-03'te kullandığınız sürüm ailesi), `serve-hostname` alt komutuyla **8080** portunda HTTP sunar; `SHOP_TITLE` ortam değişkenini ConfigMap'ten alır; readiness probe'u var.
- Service `shop` (ClusterIP): `port: 80` üzerinden Deployment'ın Pod'larına gider.
- Bütün nesnelerde label `app: shop`.

```mermaid
flowchart LR
    C["client Pod<br/>curl http://shop"] --> S["Service shop :80"]
    S -->|"selector app=shop<br/>targetPort ?"| P1["Pod shop-…<br/>:8080"]
    S --> P2["Pod shop-…<br/>:8080"]
    CM["ConfigMap shop-settings"] -.->|envFrom| P1
    CM -.-> P2
```

## Kurallar

1. Hataları **dosyaları düzelterek** giderin ve `kubectl apply -f` ile uygulayın. `kubectl edit`, `kubectl patch`, `kubectl set` veya `kubectl label` ile canlı nesneleri değiştirmek bu challenge'da sayılmaz: çözüm dosyalarda olmalı.
2. ConfigMap'in adını ve `SHOP_TITLE` anahtarını değiştirmeyin; ekip başka yerlerde bu adı kullanıyor.
3. Image deposunu (`registry.k8s.io/e2e-test-images/agnhost`) değiştirmeyin; yalnızca tag'i düzeltebilirsiniz.
4. Bir hatayı düzelttiğinizde hemen teşhis kaydınıza yazın (aşağıdaki şablon).
5. İnternette çözüm aramak serbesttir; ama önce cluster'ın size ne söylediğini okuyun.

## Hazırlık

Bozuk dosyaları oluşturun. Bu blokları olduğu gibi kopyalayın; hatalar kasıtlıdır.

> **İpucu:** Aynı üç bozuk dosya kurs reposunda hazır durur. Uzun blokları kopyalamak yerine dizini oluşturup dosyaları oradan alabilirsiniz: `REPO=~/openshift` (repoyu klonladığınız dizin), ardından `mkdir -p ~/m04/lab-04-09 && cp "$REPO"/modules/M04-kubernetes-fundamentals/labs/files/lab-04-09/0*.yaml ~/m04/lab-04-09/`. `0*.yaml` kalıbı yalnızca `0` ile başlayan üç manifest'i seçer. Aynı klasördeki `teshis-kaydi.md` teşhis kaydı şablonudur; isterseniz onu da kopyalayın. Dosyaları kopyaladıysanız aşağıdaki bloğu atlayıp `ls -l` ile üç dosyayı görün ve istemci Pod'u adımına geçin.

```bash
mkdir -p ~/m04/lab-04-09 && cd ~/m04/lab-04-09
cat > 01-configmap.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: shop-settings
  labels:
    app: shop
data:
  SHOP_TITLE: "M04 Shop"
EOF
cat > 02-deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shop
  labels:
    app: shop
spec:
  replicas: 2
  selector:
    matchLabels:
      app: shop
  template:
    metadata:
      labels:
        app: shop
    spec:
      containers:
      - name: shop
        image: registry.k8s.io/e2e-test-images/agnhost:2.68
        args: ["serve-hostname", "--http=true", "--port=8080"]
        envFrom:
        - configMapRef:
            name: shop-config
        readinessProbe:
          httpGet:
            path: /
            port: 8080
      ports:
      - containerPort: 8080
EOF
cat > 03-service.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: shop
  labels:
    app: shop
spec:
  selector:
    app: shop-web
  ports:
  - name: http
    port: 80
    targetPort: 80
EOF
ls -l
```

Test için bir istemci Pod'u oluşturun (LAB-04-04'teki gibi):

```bash
kubectl run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait --for=condition=Ready pod/client --timeout=60s
```

Şimdi ekip arkadaşınızın yaptığını yapın:

```bash
kubectl apply -f ~/m04/lab-04-09/
```

**Açıklama:** `kubectl apply -f DİZİN` dizindeki bütün `.yaml` dosyalarını ad sırasıyla uygular. Dosya adlarındaki `01-`, `02-`, `03-` önekleri bu sırayı belirler. Bir dosyada hata olması diğerlerinin uygulanmasını engellemez; çıktının **her satırını** okuyun.

Buradan sonrası sizin.

## Görev

İçeride **beş** hata var. Üç farklı katmanda ortaya çıkarlar:

| Katman | Nerede görürsünüz | Kaç hata |
|---|---|---|
| A — API sunucusu nesneyi reddeder | `kubectl apply` çıktısı | 1 |
| B — Pod'lar oluşur ama çalışmaz/hazır olmaz | `kubectl get pods`, `kubectl describe pod`, olaylar | 2 |
| C — Pod'lar hazırdır ama Service'ten yanıt gelmez | `kubectl get endpointslices`, istemci Pod'undan `curl` | 2 |

Bir katmandaki hata, bir sonraki katmandakini gizleyebilir: birini düzeltince yenisi görünürse bu normaldir.

Kullanabileceğiniz komutlar (hepsini modül boyunca gördünüz):

```bash
kubectl get deploy,rs,pods,svc -l app=shop
kubectl get pods -l app=shop
kubectl describe pod POD-ADI
kubectl logs POD-ADI
kubectl get events --sort-by=.lastTimestamp
kubectl get endpointslices -l kubernetes.io/service-name=shop
kubectl describe svc shop
kubectl get configmaps
kubectl get pods -l app=shop --show-labels
kubectl exec client -- curl -s -m 3 http://shop
kubectl apply -f ~/m04/lab-04-09/ --dry-run=server
```

**Açıklama (yeni olanlar):** `-l app=shop` yalnızca bu label'ı taşıyan nesneleri listeler. `curl -m 3` en çok 3 saniye bekler; yanıt gelmeyen bir Service'te terminalin takılı kalmasını önler. `--dry-run=server` dosyaları API sunucusuna doğrulatır ama hiçbir şey kaydetmez; düzeltmenizi uygulamadan önce sınamanın güvenli yoludur.

### Teşhis kaydı şablonu

`~/m04/lab-04-09/teshis-kaydi.md` dosyasını oluşturun ve her hata için şu tabloyu doldurun:

```bash
cat > ~/m04/lab-04-09/teshis-kaydi.md <<'EOF'
# shop - teshis kaydi

| # | Belirti (ne gordunuz) | Kanit (hangi komut, hangi satir) | Kok neden | Duzeltme (hangi dosya, ne degisti) |
|---|---|---|---|---|
| 1 |  |  |  |  |
| 2 |  |  |  |  |
| 3 |  |  |  |  |
| 4 |  |  |  |  |
| 5 |  |  |  |  |

## Bir dahaki sefere bunu onlemek icin
-
EOF
```

**Açıklama:** Dosyanın içi ASCII karakterlerle yazıldı; kendi kaydınızı Türkçe karakterlerle doldurabilirsiniz. "Belirti" ile "kök neden" farklı şeylerdir: `ImagePullBackOff` bir belirtidir; kök neden "image'ın o tag'i registry'de yok" gibi bir cümledir.

## İpuçları

Önce ipucusuz deneyin. Takılırsanız ipuçlarını **sırayla** açın; her biri bir öncekinden daha fazla şey söyler.

<details>
<summary>İpucu 1 — Nereden başlamalı?</summary>

`kubectl apply` çıktısında üç satır olmalı (her dosya için bir). Hangi dosya için `created` yerine `Error` yazıyor? Hata mesajındaki alan yolunu (ör. `spec.template.spec....`) dosyadaki girintiyle karşılaştırın. Ders notu 5.5 ve LAB-04-02'deki "bilinmeyen alan" hatasını hatırlayın.

</details>

<details>
<summary>İpucu 2 — Deployment oluştu ama Pod'lar hazır değil</summary>

`kubectl get pods -l app=shop` çıktısındaki `STATUS` sütunu size hangi aşamada takıldığını söyler. `kubectl describe pod` çıktısının en altındaki `Events` bölümünü okuyun. Bir image tag'inin var olup olmadığından emin değilseniz, aynı image'ı çalışan istemci Pod'unuzun hangi tag'le çektiğine bakın: `kubectl get pod client -o jsonpath='{.spec.containers[0].image}'`.

</details>

<details>
<summary>İpucu 3 — Image düzeldi, yeni bir hata çıktı</summary>

kubelet önce image'ı çeker, sonra container'ın yapılandırmasını (ortam değişkenleri, volume'lar) hazırlar. Yapılandırma için gereken bir nesne yoksa durum `CreateContainerConfigError` olur (LAB-04-05). `kubectl get configmaps` çıktısındaki adı Deployment'taki başvuruyla karşılaştırın. Kural 2'yi unutmayın: hangisini düzeltmelisiniz?

Eski Pod'lar `ImagePullBackOff` durumunda kalmaya devam eder; `describe` için `CreateContainerConfigError` durumundaki yeni Pod'u seçin (adındaki ReplicaSet kısmı farklıdır).

</details>

<details>
<summary>İpucu 4 — Pod'lar Ready, ama curl yanıt vermiyor</summary>

Service'in arkasında kimse var mı? `kubectl get endpointslices -l kubernetes.io/service-name=shop` çıktısında `ENDPOINTS` sütunu boşsa Service hiçbir Pod seçmiyordur: Service'in `selector`'ını Pod'ların label'larıyla (`--show-labels`) karşılaştırın (LAB-04-04).

</details>

<details>
<summary>İpucu 5 — Endpoint'ler dolu, ama bağlantı reddediliyor</summary>

EndpointSlice çıktısında Pod IP'lerinin yanındaki port numarasına bakın. Container hangi portta dinliyor (`args`)? Service isteği hangi porta iletiyor? `port` ile `targetPort` arasındaki farkı ders notu 5.10'da hatırlayın.

</details>

## Doğrulama

Bütün hataları düzelttiğinizde şu komutlar beklenen sonuçları vermelidir:

```bash
cd ~/m04/lab-04-09
kubectl apply -f . --dry-run=server
kubectl rollout status deployment/shop --timeout=90s
kubectl get pods -l app=shop
kubectl get endpointslices -l kubernetes.io/service-name=shop
kubectl exec client -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' http://shop
kubectl exec client -- curl -s -m 3 http://shop; echo
kubectl exec deploy/shop -- printenv SHOP_TITLE
```

**Açıklama:** `-o /dev/null -w '%{http_code}\n'` yanıt gövdesini atar ve yalnızca HTTP durum kodunu yazdırır. `kubectl exec deploy/shop` Deployment'ın Pod'larından birini kendisi seçer. `printenv` bir ortam değişkeninin değerini yazdırır.

| Kontrol | Beklenen |
|---|---|
| `--dry-run=server` | Üç satır, hata yok |
| `rollout status` | `deployment "shop" successfully rolled out` |
| Pod'lar | 2 Pod, `READY 1/1`, `STATUS Running`, `RESTARTS 0` |
| EndpointSlice | İki Pod IP'si, port `8080` |
| HTTP durum kodu | `200` |
| Yanıt gövdesi | Yanıt veren Pod'un adı (`shop-…`); birkaç kez çalıştırınca iki farklı ad görebilirsiniz |
| `SHOP_TITLE` | `M04 Shop` |
| Bildirimsel bütünlük | `kubectl delete -f . && kubectl apply -f .` sonrası aynı sonuçlar, elle hiçbir ek işlem gerekmeden (silinen eski Pod'lar ~30 sn `Terminating` görünebilir; onları saymayın) |
| Teşhis kaydı | Beş satır dolu; her satırda kanıt komutu ve kök neden var |

**Denetim betiği (isteğe bağlı):** Yukarıdaki kontrollerin çoğunu tek seferde yapan salt okunur bir betik vardır:

```bash
REPO=~/openshift
bash "$REPO/scripts/m04/check-lab-04-09.sh" --namespace lab04
```

**Açıklama:** `REPO` repoyu klonladığınız dizindir. ENV-00/01'de `lab04` yerine kendi proje adınızı yazın. Betik yalnızca okur (`get`, `exec`); hiçbir nesneyi oluşturmaz, değiştirmez veya silmez. ConfigMap'i, Deployment'ın hazır kopya sayısını, Pod'ların hazır olmasını, EndpointSlice'taki 8080 portunu, `http://shop` yanıtının `200` olmasını ve `SHOP_TITLE` değerini denetler. Bilerek **hangi hatanın kaldığını söylemez**; yalnızca hangi beklenen özelliğin eksik olduğunu yazar, teşhis yine sizindir. `--help` bütün seçenekleri gösterir. Betik iki kontrolü sizin yerinize yapamaz: tablodaki `kubectl delete -f . && kubectl apply -f .` bütünlük kontrolü ve teşhis kaydı sizin sorumluluğunuzdadır.

Son kontrol, çözümünüzün yalnızca dosyalarda olduğunu kanıtlar (Kural 1). Silip yeniden uygulamadan önce teşhis kaydınızı kaydettiğinizden emin olun; `teshis-kaydi.md` bir Kubernetes manifest'i olmadığı için `kubectl apply -f .` onu atlar (yalnızca `.yaml`, `.yml` ve `.json` uzantılı dosyalar okunur).

## Sık Karşılaşılan Hatalar

Bu tablo kasıtlı hataları değil, onları ararken yapılan yan hataları listeler.

| Belirti | Neden | Çözüm |
|---|---|---|
| Düzeltme yaptınız ama hiçbir şey değişmedi | Dosyayı kaydettiniz ama `kubectl apply` çalıştırmadınız ya da başka dizindesiniz | `pwd`; `kubectl apply -f ~/m04/lab-04-09/` |
| `kubectl get pods` hiçbir şey göstermiyor | Yanlış namespace veya context | Ön kontroldeki iki komut |
| Image'ı düzelttiniz ama eski iki Pod `ImagePullBackOff`'ta kalıyor, yanlarında üçüncü bir Pod var | 2 kopyalı Deployment'ta varsayılan güncelleme stratejisi (`maxSurge` 25% → 1, `maxUnavailable` 25% → 0) önce tek bir yeni Pod açar; eski Pod'lar ancak yeni Pod `Ready` olunca silinir. Yeni Pod başka bir hatada (ör. `CreateContainerConfigError`) takılırsa eskiler kalır | Bu bir hata değil; yeni Pod'un durumunu `describe` ile okuyun. Kalan hata düzelince `kubectl rollout status deployment/shop` eskileri de temizler |
| `kubectl edit` ile düzelttiniz, `delete`/`apply` sonrası hata geri geldi | Canlı nesne değişti, dosya değişmedi | Düzeltmeyi dosyaya taşıyın (Kural 1) |
| `curl` takılı kalıyor | `-m 3` unutuldu | `Ctrl+C`; `-m 3` ile yeniden |
| `kubectl exec client` → `pods "client" not found` | İstemci Pod'u oluşturulmadı veya silindi | Hazırlık bölümündeki `kubectl run client` komutu |
| YAML düzeltmesinden sonra `error converting YAML to JSON` | Girintide sekme (Tab) karakteri veya hizalama hatası | Yalnızca boşluk kullanın; ders notu 5.5 |

## Temizlik

Challenge'ın kaynaklarını silin; dizini ve teşhis kaydınızı saklayın:

```bash
kubectl config current-context
kubectl delete -f ~/m04/lab-04-09/ --ignore-not-found
kubectl delete pod client --ignore-not-found
kubectl get all,configmaps -l app=shop
```

Beklenen son çıktı: `No resources found in lab04 namespace.` Silmeden hemen sonra `shop-…` Pod'ları yaklaşık 30 saniye `Terminating` olarak listelenebilir: agnhost `SIGTERM`'e tepki vermez ve kubelet süre dolunca container'ı sonlandırır (LAB-04-02 Adım 5 notu). Yarım dakika sonra son komutu yeniden çalıştırın.

### Modül sonu temizliği

Bu, modülün son labıdır. Mini projeyi (ders notu 13. bölüm) de bitirdiyseniz modül boyunca kullandığınız namespace'i silebilirsiniz.

> **Uyarı (yıkıcı işlem):** Namespace silmek, içindeki **bütün** nesneleri (Pod, Service, ConfigMap, Secret, PVC ve PVC'lerdeki veri) geri dönüşsüz siler. Önce doğru cluster'da olduğunuzu kontrol edin; çıktı `kind-m04` değilse durun.

```bash
kubectl config current-context
kubectl get all,configmaps,secrets,pvc -n lab04
kubectl delete namespace lab04
kubectl config set-context --current --namespace=default
kubectl get namespaces
```

**Açıklama:** İkinci komut silinecekleri son kez gösterir. `kubectl delete namespace` namespace'i ve içindeki her şeyi siler; birkaç saniye `Terminating` durumunda görünebilir. Namespace silindikten sonra context'iniz hâlâ `lab04`'ü varsayılan olarak gösterdiği için dördüncü komutla varsayılanı `default`'a geri alırsınız. Son komutta `lab04` görünmemelidir.

**ENV-00 / ENV-01:** Developer Sandbox'ta projenizi silemezsiniz; yalnızca içindekileri silin (`kubectl delete all --all` yerine yukarıdaki gibi dosya ve ad ile silmeyi tercih edin). OpenShift Local'da `oc delete project lab04` kullanılır.

**Cluster'ı silmeli misiniz?** CAP-00 bitirme projesi aynı `m04` cluster'ını kullanır; bu yüzden **silmemeniz önerilir**. Disk alanına ihtiyacınız varsa LAB-04-01'in Temizlik bölümündeki `kind delete cluster --name m04` komutunu ve uyarısını okuyun. `~/m04/` dizinindeki manifest'leriniz cluster silinse bile kalır.

## Challenge

Bu lab zaten bir challenge'dır. Erken bitirenler için:

1. **Hata üretme sırası:** Arkadaşınız için kendi bozuk manifest setinizi hazırlayın: ders notu 11. bölümdeki belirti tablosundan, bu labda olmayan üç hata seçin (ör. `livenessProbe` yanlış port, `memory` limiti çok düşük, yanlış Secret anahtarı). Takas edip birbirinizinkini çözün.
2. **Önleme:** Bu beş hatadan hangileri `kubectl apply --dry-run=server` ile yakalanabilirdi, hangileri yakalanamazdı? Nedenini tek cümleyle açıklayın. Yakalanamayanlar için hangi otomatik kontrolü önerirdiniz?

(Çözüm ve cevap anahtarı: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Hazırlık ~5 dk, bireysel çalışma ~25 dk, ortak değerlendirme ~10 dk. 15. dakikada sınıfın yarısı A katmanını geçemediyse İpucu 1'i herkese birlikte açın.
- **Akış:** Öğrencilere çözüm söylemeyin; "cluster size ne diyor?" sorusuyla `describe` ve olaylara yönlendirin. Ortak değerlendirmede beş hatayı **katman sırasıyla** tahtaya yazdırın: belirti → kanıt komutu → kök neden.
- **Vurgu:** Bir hatanın diğerini gizlemesi (image hatası, eksik ConfigMap hatasını; selector hatası, port hatasını gizler) gerçek hayatta en sık kafa karıştıran durumdur. "Bir düzeltmeden sonra yeni hata çıkması ilerleme demektir."
- **Kural 1'in nedeni:** Canlı nesneyi `kubectl edit` ile düzelten öğrenci uygulamayı çalıştırır ama dosya bozuk kalır; "delete + apply" kontrolü bunu ortaya çıkarır. Bunu ilerideki modüllerde GitOps'a (M29) bağlayın.
- **Takılma noktaları:** `apply` çıktısında yalnızca son satıra bakmak (Deployment hatasını kaçırmak); ConfigMap'in adını Deployment'a uydurmak yerine yeni bir ConfigMap oluşturmak (Kural 2 ihlali, tartışmaya açın); `targetPort`'u `8080` yerine `port`'u değiştirerek "düzeltmeye" çalışmak.
- **Hata mesajları:** Labdaki ipuçları hata metinlerini birebir vermez. Kubernetes 1.37'deki gerçek metinler 2026-12-08 provasında kaydedildi (`evidence/LAB-04-09.md`): katman A `strict decoding error: unknown field "spec.template.spec.ports"`, katman B `... agnhost:2.68: not found` ve `configmap "shop-config" not found`. 1.37'de `describe` olaylarının mesajı `spec.containers{shop}:` önekiyle başlar.
- **Üç Pod görüntüsü:** Image düzeltildikten sonra sınıfta "neden üç Pod var, eskiler neden silinmiyor?" sorusu gelir. Provada eski iki `ImagePullBackOff` Pod'u, yeni `CreateContainerConfigError` Pod'u `Ready` olmadığı için hata 3 düzelene kadar kaldı (`maxUnavailable` 2 kopyada 0'a yuvarlanır). Bunu LAB-04-03'teki bozuk güncellemeye bağlayın.
- **Değerlendirme:** Teşhis kaydı, çalışan uygulama kadar önemlidir. Ölçütler `instructor/rubric.md`; cevap anahtarı `instructor/challenge-solutions.md`.
- **Çözüm dosyaları ve prova:** Düzeltilmiş manifest'ler `instructor/solutions/lab-04-09/` altındadır; her düzeltme `# fix N:` yorumuyla işaretlidir. Dersten önce bu dosyaları kendi cluster'ınızda uygulayıp `scripts/m04/check-lab-04-09.sh --namespace lab04` ile denetleyin; betiğin hepsini geçmesi, çözümün ve betiğin birbiriyle tutarlı olduğunu gösterir. Ardından bozuk dosyalarla (`labs/files/lab-04-09/`) başlayıp betiğin hangi kontrollerde başarısız olduğunu görün; öğrencilere ipucu verirken bu çıktı işinize yarar. Çözüm klasörünü öğrencilerle paylaşmayın.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0, kube-proxy `nftables` |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, `agnhost:2.68.0` |
| Kanıt | `evidence/LAB-04-09.md` (VM provası); beş hata beklenen katmanda ve sırada göründü, denetim betiği her aşamada beklenen sonucu verdi |
| Açık engeller | ENV-00 Sandbox'ta kota ve rastgele UID etkisi, ENV-01 OpenShift Local — doğrulanmadı |

## Kaynaklar

- Uygulamalarda sorun giderme: <https://kubernetes.io/docs/tasks/debug/debug-application/> (2026-12-07)
- Pod'larda hata ayıklama: <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/> (2026-12-07)
- Service'lerde hata ayıklama: <https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/> (2026-12-07)
- Sunucu tarafı alan doğrulaması (`--validate`, bilinmeyen alanlar): <https://kubernetes.io/docs/reference/using-api/api-concepts/#field-validation> (2026-12-07)
- `kubectl apply`: <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/> (2026-12-07)
- EndpointSlice: <https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/> (2026-12-07)
