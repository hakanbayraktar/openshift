# M04 — Değerlendirme Ölçütleri: Mini Proje ve LAB-04-09 Teşhis Kaydı

Bu dosya iki teslimi değerlendirmek için kullanılır:

- **A.** M04 mini projesi "Uygulamanızı Kubernetes'e taşıyın" (görev tanımı README bölüm 13). Öğrenci `~/m04/mini-proje/` dizinini kişisel reposuna gönderir. Bu dizin CAP-00 bitirme projesinin ikinci yarısıdır.
- **B.** LAB-04-09 sonunda doldurulan `teshis-kaydi.md` (cevap anahtarı: `challenge-solutions.md` bölüm 10.8).

README'deki dört ölçüt aşağıda ayrıntılandırılmıştır: çalışırlık, bildirimsel bütünlük, label tutarlılığı ve probe doğruluğu. Bunlara kaynak yönetimi, ConfigMap kullanımı ve proje README'si eklenmiştir.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

## İçindekiler

- A. Mini proje
  - A.1 Geçit ölçütleri
  - A.2 Ölçütler
  - A.3 Geçici geçme eşiği
  - A.4 Değerlendirme süreci (komutlarla)
  - A.5 Referans çözüm
  - A.6 Hızlı başvuru: öğrencinin yazdığı doğru mu?
  - A.7 Sık görülen zayıflıklar ve geri bildirim örnekleri
- B. LAB-04-09 teşhis kaydı

---

## A. Mini proje

### A.1 Geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| Repoda **kubeconfig** (`~/.kube/config` kopyası, `kind get kubeconfig` çıktısı), **token**, **parola**, `podman save` ile üretilmiş **image arşivi** (`*.tar`) yok. | Teslim değerlendirilmez. Öğrenciye özel olarak bildirin; dosyayı silmesini ve **commit geçmişini** temizlemesini isteyin. Kubeconfig'deki istemci sertifikası cluster'a tam yetki verir; `kind` cluster'ı silinip yeniden oluşturulmalıdır. Arşiv dosyası gizli bilgi değildir ama yüzlerce MB'tır ve repoya girmez (`.gitignore`). |
| Image tag'i sabit: `latest` yok, tag'siz image yok. | Teslim değerlendirilmez; görev tanımında açıkça yazılıdır (README 13, madde 2). Tag'siz image `latest` demektir. |
| Manifest'lerde gizli bilgi yok. Proje bir parola gerektiriyorsa (gerektirmemeli) Secret değeri repoya düz metin ya da base64 olarak yazılmamış. | Teslim değerlendirilmez. base64'ün şifreleme olmadığını hatırlatın (README 5.12). |
| Ortamdan kişisel bilgi sızmıyor: GCP proje kimliği, harici IP ve kullanıcı adı README'deki çıktılarda yer tutucuyla değiştirilmiş (`<PROJE_ID>`, `<GENEL_IP>`, `<KULLANICI>`). | Düzeltilene kadar değerlendirme bekletilir. |

### A.2 Ölçütler

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Çalışırlık** | `kubectl apply -f ~/m04/mini-proje/` hata veriyor; ya da Pod'lar `Ready` olmuyor veya Service yanıt vermiyor | Tek `apply` ile bütün nesneler oluşuyor; 2 Pod `Running` ve `READY 1/1`; test Pod'undan `curl http://SERVİS` karşılama metnini döndürüyor | Ek olarak `kubectl apply --dry-run=server -f` temiz; 5 dakika sonra `RESTARTS` hâlâ 0; Pod'lardan biri silinince Service kesintisiz yanıt vermeye devam ediyor |
| 2 | **Bildirimsel bütünlük** | Çalışması için elle bir komut gerekiyor (ör. `kubectl label`, `kubectl create configmap`, `kubectl scale`, `kubectl edit`) ve bu dosyalarda yok | Dizin silinip yeniden uygulanınca (`delete -f` + `apply -f`) aynı sonuç; image yükleme gibi cluster dışı tek adım README'de yazılı | Uygulama sırası dosya adlarından anlaşılıyor (`01-`, `02-`, `03-`); her nesnede `metadata.name` açık ve namespace dosyaya gömülmemiş (öğrenci `-n` ile istediği namespace'e kurabiliyor) ya da gömülüyse README'de belirtilmiş |
| 3 | **Label tutarlılığı** | Deployment selector'ı şablon label'larıyla eşleşmiyor (`apply` reddeder) veya Service selector'ı Pod'ları seçmiyor (`Endpoints <none>`) | Deployment `selector.matchLabels`, şablon `labels` ve Service `selector` aynı label'ı kullanıyor; bütün nesnelerde `metadata.labels` var | Selector en az label'la yazılmış (yalnızca `app: mini-proje`); ek label'lar (ör. `version`) yalnızca `metadata`'da, selector'da değil; öğrenci README'de selector'ın neden değiştirilemez olduğunu (README 5.8) bir cümleyle açıklıyor |
| 4 | **Probe doğruluğu** | Probe yok, ya da var olmayan bir yola/porta bakıyor (Pod hiç `Ready` olmuyor veya sürekli yeniden başlıyor) | `readinessProbe` ve `livenessProbe` var; ikisi de container'ın gerçekten dinlediği porta ve var olan bir yola bakıyor; liveness bir dış bağımlılığa (veritabanı, başka bir Service) bağlı değil | Readiness ile liveness amaca göre farklılaşmış (ör. readiness `httpGet`, liveness `tcpSocket` ya da daha toleranslı eşikler); `initialDelaySeconds`/`periodSeconds`/`failureThreshold` gerekçesi README'de kısaca var; yavaş açılan uygulamada `startupProbe` |
| 5 | **Kaynak istek ve limitleri** | `resources` yok veya yalnızca biri var | Her container'da `requests` ve `limits` (CPU ve bellek); limit ≥ istek; değerler uygulamayı `OOMKilled` etmeyecek kadar | Değerler gözleme dayalı (ör. `kubectl top` yoksa bile `RESTARTS` ve `Last State` kontrolü yapılmış ve README'de belirtilmiş); CPU birimi (`m`) ve bellek birimi (`Mi`) doğru |
| 6 | **ConfigMap kullanımı** | Karşılama metni image'a veya manifest'e gömülü; ConfigMap yok ya da kullanılmıyor | Karşılama metni ConfigMap'ten ortam değişkeni (`env.valueFrom` / `envFrom`) veya dosya (volume) olarak geliyor ve yanıtta görünüyor | ConfigMap değiştirildiğinde ne olacağı README'de doğru yazılmış: ortam değişkeni ise `kubectl rollout restart` gerekir; dosya ise kubelet bir süre sonra günceller, `subPath` ile bağlanmışsa güncellemez (README 5.11) |
| 7 | **Proje README'si** | Yok veya yalnızca başlık | Kurulum (`kubectl apply -f`), doğrulama (`kubectl get pods`, test Pod'undan `curl`) ve silme (`kubectl delete -f`) komutları var; komutlar kod bloğunda ve kopyala-yapıştır çalışıyor | Image'ın nereden geldiği (registry veya `podman save` + `kind load image-archive` adımları) ve beklenen çıktı örneği var; bilinen sınırlamalar yazılmış |

### A.3 Geçici geçme eşiği (öneri)

- Bütün geçit ölçütleri karşılanmış **ve**
- 1–4 numaralı ölçütlerin (README'deki dört ana ölçüt) hepsinde en az **Yeterli** **ve**
- 5–7 numaralı ölçütlerden en fazla biri **Yetersiz**.

"İyi" düzeyleri not için değil, geri bildirim için kullanılır.

### A.4 Değerlendirme süreci (komutlarla)

Değerlendirmeyi kendi `kind` cluster'ınızda, öğrenciye ait ayrı bir namespace'te yapın; öğrencinin manifest'lerini çalıştırmadan önce okuyun (güvenilmeyen içerik: `hostPath`, `privileged: true`, `hostNetwork` gibi alanlar mini projede gerekmez; varsa çalıştırmadan geri bildirim verin).

1. Repoyu klonlayın ve dizine geçin. Commit geçmişinde geçit ölçütlerini kontrol edin:

   ```bash
   git log --stat --oneline
   git log -p | grep -n -i -E 'client-key-data|token:|password|BEGIN .*PRIVATE KEY' | head
   grep -rn -E 'image: [^:]+$|:latest' .
   ```

   **Açıklama:** `git log -p` bütün geçmişin farklarını yazar; silinmiş bir kubeconfig geçmişte duruyorsa `client-key-data` satırı bulunur. Son komut tag'siz veya `latest` tag'li image satırlarını arar (registry adresinde port varsa ilk desen yanlış alarm verebilir; gözle kontrol edin).

2. Statik kontrol ve kurulum:

   ```bash
   kubectl config current-context
   kubectl create namespace eval-OGRENCI
   kubectl apply --dry-run=server -n eval-OGRENCI -f .
   kubectl apply -n eval-OGRENCI -f .
   kubectl rollout status -n eval-OGRENCI deployment --timeout=120s
   kubectl get all -n eval-OGRENCI --show-labels
   ```

   **Açıklama:** `OGRENCI` yerine öğrencinin kısa adını yazın. `rollout status deployment` adı verilmeden namespace'teki bütün Deployment'ları bekler. Öğrencinin image'ı yalnızca yerel bir arşivse, README'sindeki `podman load` / `kind load image-archive` adımlarını önce uygulayın (bu akış Podman sağlayıcısıyla doğrulanmalı). Öğrenci README'de proje dizininin yanında `README.md` tutuyorsa `apply -f .` onu atlar.

3. Çalışırlık ve label tutarlılığı:

   ```bash
   kubectl get endpointslices -n eval-OGRENCI
   kubectl run curl-eval -n eval-OGRENCI --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
   kubectl wait -n eval-OGRENCI --for=condition=Ready pod/curl-eval --timeout=60s
   kubectl exec -n eval-OGRENCI curl-eval -- curl -s -m 3 http://SERVIS_ADI
   ```

   **Açıklama:** `SERVIS_ADI` öğrencinin Service adıdır. Beklenen: EndpointSlice'ta iki hazır endpoint ve doğru port; `curl` karşılama metnini döndürür. `curl-eval` Pod'u öğrencinin label'ını taşımaz, dolayısıyla Service'e karışmaz.

4. Probe doğruluğu ve kaynaklar:

   ```bash
   kubectl get deployment -n eval-OGRENCI -o yaml | grep -n -A6 -E 'readinessProbe|livenessProbe|resources'
   kubectl describe pods -n eval-OGRENCI -l app=mini-proje | grep -E 'Unhealthy|Restart Count|Last State|Reason'
   ```

   **Açıklama:** İlk komut probe ve kaynak bloklarını gösterir; probe portunu container'ın dinlediği portla karşılaştırın (ör. httpd 8080). İkinci komutta `Unhealthy` olayı veya sıfırdan büyük `Restart Count` varsa probe veya limit sorunludur. `app=mini-proje` öğrencinin label'ı farklıysa değiştirilir.

5. Bildirimsel bütünlük:

   ```bash
   kubectl delete -n eval-OGRENCI -f .
   kubectl apply -n eval-OGRENCI -f .
   kubectl rollout status -n eval-OGRENCI deployment --timeout=120s
   kubectl exec -n eval-OGRENCI curl-eval -- curl -s -m 3 http://SERVIS_ADI
   ```

6. Temizlik (yıkıcı; yalnızca değerlendirme namespace'i):

   ```bash
   kubectl config current-context
   kubectl delete namespace eval-OGRENCI
   ```

7. Her öğrenciye en az bir güçlü yan ve bir gelişim önerisi yazın (A.7).

### A.5 Referans çözüm

İki geçerli yol vardır. Aşağıdaki çözüm M03 image'ı olmayan öğrencinin yolunu (httpd + ConfigMap'ten `index.html`) gösterir; README 13'teki "M03 image'ınız yoksa" seçeneğidir. Kendi image'ını kullanan öğrencide fark yalnızca `image`, port, probe yolu ve ConfigMap'in bağlanma biçimindedir. Bu manifest'ler gerçek bir cluster'da çalıştırılmadı (DOCUMENTED); ilk provada `field-notes.md`'ye işlenecektir.

**`01-configmap.yaml`:**

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: mini-proje-content
  labels:
    app: mini-proje
data:
  index.html: |
    <h1>Merhaba, M04 mini proje</h1>
```

**`02-deployment.yaml`:**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mini-proje
  labels:
    app: mini-proje
spec:
  replicas: 2
  selector:
    matchLabels:
      app: mini-proje
  template:
    metadata:
      labels:
        app: mini-proje
    spec:
      containers:
      - name: web
        image: registry.access.redhat.com/ubi10/httpd-24:10.3
        ports:
        - name: http
          containerPort: 8080
        volumeMounts:
        - name: content
          mountPath: /var/www/html
          readOnly: true
        readinessProbe:
          httpGet:
            path: /index.html
            port: http
          periodSeconds: 5
        livenessProbe:
          tcpSocket:
            port: http
          initialDelaySeconds: 10
          periodSeconds: 10
        resources:
          requests:
            cpu: 50m
            memory: 64Mi
          limits:
            cpu: 250m
            memory: 128Mi
      volumes:
      - name: content
        configMap:
          name: mini-proje-content
```

**`03-service.yaml`:**

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mini-proje
  labels:
    app: mini-proje
spec:
  type: ClusterIP
  selector:
    app: mini-proje
  ports:
  - name: http
    port: 80
    targetPort: http
```

**Tasarım notları (öğrenciye geri bildirimde kullanılabilir):**

- Probe'lar ve `targetPort` port numarası yerine **adlandırılmış porta** (`http`) bakar; container portu değişirse tek yerde değişir.
- Readiness gerçek içeriğe bakar (`/index.html` ConfigMap'ten gelir; ConfigMap bağlanmadıysa `404` → Pod hazır olmaz). Liveness yalnızca sürecin portu dinlediğine bakar.
- ConfigMap bütün `/var/www/html` dizinine bağlandığı için dizin salt okunurdur ve yalnızca `index.html` içerir. httpd'nin bu dizine yazmadığı LAB-04-05'te varsayıldı; ilk provada doğrulanmalı. `subPath` ile tek dosya bağlamak dizini korur ama ConfigMap güncellemesi Pod'a yansımaz (README 5.11).
- Bellek limiti httpd için tahminidir (doğrulanmalı); `OOMKilled` görülürse yükseltilir.
- Kendi image'ını kullanan öğrencide (`localhost/hello-web:v1`) `imagePullPolicy: IfNotPresent` zorunludur; yoksa kubelet `localhost` registry'sinden çekmeye çalışır ve `ErrImagePull` görülür (README 13; `kind load` akışı doğrulanmalı).

**Örnek proje `README.md`'si (öğrencinin yazması beklenenin özü):**

````markdown
# mini-proje

Kurulum:

```bash
kubectl apply -f ~/m04/mini-proje/
kubectl rollout status deployment/mini-proje
```

Doğrulama:

```bash
kubectl get pods -l app=mini-proje
kubectl run tmp --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --rm -it --restart=Never -- curl -s http://mini-proje
```

Silme:

```bash
kubectl delete -f ~/m04/mini-proje/
```
````

### A.6 Hızlı başvuru: öğrencinin yazdığı doğru mu?

| Öğrencinin yazdığı | Doğru mu? | Not |
|---|---|---|
| "ConfigMap'i değiştirdim, `apply` ettim; ortam değişkeni hemen güncellendi." | Yanlış | Ortam değişkenleri container başlarken okunur; `kubectl rollout restart` gerekir (README 5.11). |
| "Liveness probe veritabanı bağlantısını kontrol ediyor, böylece veritabanı düşünce uygulama yeniden başlar." | Yanlış (tasarım hatası) | Dış bağımlılık düşünce bütün kopyalar aynı anda yeniden başlar; bu kontrol readiness'a aittir (README 5.13). |
| "Selector'a `version: v1` label'ı da ekledim, daha güvenli." | Eksik | Selector değiştirilemez (immutable); sürüm label'ı selector'a girerse bir sonraki sürümde Deployment'ı silip yeniden oluşturmak gerekir. |
| "`limits` koymadım, böylece uygulama yavaşlamaz." | Yanlış | Görev her container'da istek ve limit ister; limitsiz container node'un belleğini tüketebilir. |
| "`targetPort: 80`, çünkü Service 80'de." | Duruma bağlı | `targetPort` container'ın dinlediği porttur; httpd image'ında 8080 (LAB-04-09 hata 5). |
| "`imagePullPolicy: Always` yazdım ki hep güncel olsun." | Yanlış (yerel image'da) | `kind load` ile yüklenen image registry'de yoksa `ErrImagePull`; ayrıca sabit tag'le "güncel" kavramı anlamsızdır. |
| "Namespace'i `metadata.namespace: lab04` diye yazdım." | Kabul edilebilir | Belirtilmişse sorun değil; ama başka namespace'e kurmayı engeller. README'de yazılmalı. |
| "Readiness ve liveness aynı yola bakıyor." | Kabul edilebilir ama zayıf | Basit uygulamada çalışır; eşikler aynıysa geçici yük yeniden başlatmaya dönüşebilir (LAB-04-06 challenge 2). |

### A.7 Sık görülen zayıflıklar ve geri bildirim örnekleri

**Sık görülen zayıflıklar:**

- Selector'da `app: mini-proje`, Service'te `app: mini-project` gibi yazım farkı → `Endpoints <none>`.
- Probe 80'e bakıyor, httpd 8080'de dinliyor → Pod hiç `Ready` olmuyor.
- `--dry-run=client -o yaml` iskeletinden kalan `creationTimestamp: null`, `resources: {}`, `status: {}` satırları (zararsız ama dağınık; LAB-04-03 challenge 3).
- Image yükleme adımı README'de yok; değerlendiren kişinin cluster'ında `ErrImagePull`.
- `kubectl create configmap --from-literal` ile cluster'da oluşturulmuş, dosyası olmayan ConfigMap → silip yeniden kurunca `CreateContainerConfigError`.

**Geri bildirim örnekleri:**

- **Label yazım farkı:** "Service'iniz `app: mini-project` seçiyor, Pod'larınız `app: mini-proje` taşıyor; `kubectl get endpointslices` boş çıkıyor. Selector'ları tek bir yerden kopyalamak ve `kubectl get pods -l <selector>` ile denemek bu hatayı önler (README 11, LAB-04-04)."
- **Probe portu:** "Readiness probe'unuz 80 portuna bakıyor ama httpd image'ı 8080'de dinliyor; Pod'lar hiç `Ready` olmuyor. Portu adlandırıp (`name: http`) probe'da adı kullanırsanız bu tür uyumsuzluklar azalır."
- **Bildirimsel bütünlük:** "Projeyi silip yeniden kurduğumda Pod'lar `CreateContainerConfigError` verdi: `greeting` ConfigMap'i dizinde yok, sanırım komutla oluşturmuştunuz. `kubectl get cm greeting -o yaml` çıktısını temizleyip `01-configmap.yaml` olarak ekleyin."
- **Güçlü yan örneği:** "Liveness'ı `tcpSocket`, readiness'ı gerçek sayfaya `httpGet` olarak ayırmanız ve README'de nedenini açıklamanız çok iyi; README 5.13'teki ayrımı doğru uygulamışsınız."

---

## B. LAB-04-09 teşhis kaydı

Öğrenci `~/m04/lab-04-09/teshis-kaydi.md` dosyasını doldurur (beş satır + "Bir dahaki sefere" bölümü). Cevap anahtarı `challenge-solutions.md` bölüm 10.8'dedir. Kayıt, labın "Doğrulama" bölümündeki betik sonucundan bağımsız değerlendirilir: betik geçse bile kayıt zayıfsa geri bildirim verilir.

### B.1 Ölçütler

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Belirti ve kök neden ayrımı** | "Belirti" ile "kök neden" aynı ifade (ör. kök neden: "ImagePullBackOff") ya da kök neden yok | Beş satırın en az dördünde belirti gözlemdir (durum, hata), kök neden bir dosyadaki somut yanlıştır (tag yok, ad yanlış, selector eşleşmiyor) | Beş satırda da ayrım net; kök neden "neden bu belirtiyi üretir" sorusunu da yanıtlıyor (ör. "kubelet image'ı çekemediği için yapılandırma aşamasına geçmedi") |
| 2 | **Kanıt** | Kanıt sütunu boş ya da "describe'a baktım" gibi genel | Her satırda komut ve ilgili çıktı satırı (ör. Events'teki hata metni, `ENDPOINTS` sütunu) var | Kanıt, kök nedeni doğrudan gösteren en kısa komut (ör. `kubectl get endpointslices -l kubernetes.io/service-name=shop`, `kubectl get svc shop -o jsonpath='{.spec.selector}'`); varsayım değil gözlem |
| 3 | **Sıra ve katman** | Hatalar rastgele sırada; hangisinin hangisini gizlediği fark edilmemiş | Satırlar karşılaşma sırasında (A → B → C); en az bir satırda "bu hata, öncekini düzeltince göründü" notu | Gizleme zinciri açıkça yazılmış (Deployment oluşmadan Pod hatası görünmez; selector düzelmeden port hatası görünmez) |
| 4 | **Düzeltmenin kurallara uygunluğu** | Bir kural ihlali var (ConfigMap adı değiştirilmiş veya yenisi oluşturulmuş, image deposu değişmiş, canlı nesne `edit`/`patch` ile düzeltilmiş) ya da `--validate=false` kullanılmış | Beş düzeltme de yalnızca dosyalarda ve kurallara uygun; dosya ve değişen alan yazılı | Düzeltmenin neden en küçük değişiklik olduğu belirtilmiş (ör. "`port` değil `targetPort`, çünkü istemciler 80 kullanıyor") |
| 5 | **"Bir dahaki sefere" bölümü** | Boş | En az iki somut önlem (ör. `--dry-run=server`, uygulama sonrası `endpointslices` kontrolü) | Hangi önlemin hangi hatayı yakalayacağı eşleştirilmiş; `--dry-run=server`'ın yalnızca hata 1'i yakaladığı belirtilmiş (challenge 2 ile uyumlu) |

### B.2 Geçici eşik (öneri)

Beş ölçütün hepsinde en az **Yeterli**. Kural ihlali (ölçüt 4 "Yetersiz") varsa öğrenciden ilgili düzeltmeyi kurallara uygun biçimde tekrarlaması istenir.

### B.3 Değerlendirmede bakılacaklar

- Öğrencinin dosyalarını çözümle karşılaştırın (`challenge-solutions.md` bölüm 10.7'deki `diff -u` komutları). Kayıtta yazmayan bir değişiklik dosyada varsa sorun.
- Öğrenci satırları farklı sırayla bulmuş olabilir (ör. Service hatalarını Pod'lar hazır olmadan fark etmiş). Sıra farklıysa ama gerekçesi kanıtla yazılmışsa "Yeterli" verin.
- Kopya işareti: Kanıt sütununda ders notundaki veya bu dosyadaki örnek Pod adları (`shop-5d9c7b8f4d-2kx9p` gibi) birebir görünüyorsa öğrenciden kendi çıktısını isteyin.

**Geri bildirim örneği:** "3. satırda kök neden olarak 'CreateContainerConfigError' yazmışsınız; bu belirtidir. Kök neden, Deployment'ın var olmayan `shop-config` adına başvurmasıdır. Kanıt sütununa Events'teki `configmap "shop-config" not found` satırını eklerseniz kayıt tamamlanır."
