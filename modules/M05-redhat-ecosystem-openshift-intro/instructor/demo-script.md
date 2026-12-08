# M05 — Demo Senaryosu: Portal Turu ve Kubernetes Manifest'i OpenShift Local'da

Bu dosya, M05'teki iki eğitmen demosunun adım adım senaryosudur: açılacak sayfa veya çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. Demo A S2'de (README 5.6–5.7, LAB-05-01'den önce), Demo B S3'te (README 5.5, LAB-05-02'den önce) yapılır.

| | |
|---|---|
| **Süre** | Demo A ~8 dk · Demo B ~12 dk (+ isteğe bağlı `kind` karşılaştırması ~4 dk) |
| **Ortam** | Demo A: tarayıcı, eğitmenin **kişisel** Red Hat hesabı. Demo B: eğitmenin ENV-01 ortamı (GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0 veya 2.64.0 / OpenShift 4.22.14); isteğe bağlı karşılaştırma için **ayrı bir makinede** M04'teki `kind` cluster'ı |
| **Yetki** | Demo A: Red Hat hesabı. Demo B: OpenShift Local'da `developer` (normal kullanıcı); `kubeadmin` kullanılmaz. `kind` tarafında kendi cluster'ınızda cluster-admin |
| **Proje / namespace** | `m05-demo` (öğrencilerin `lab05` projesiyle karışmaz) |
| **Durum** | DOCUMENTED (prova edilmedi; bütün çıktılar örnektir) |

---

## Demodan önce (ders başlamadan)

### Demo A için

- [ ] Ayrı bir tarayıcı profili açın; yalnızca kişisel Red Hat hesabınızla giriş yapın. Yer imleri çubuğunu ve adres çubuğu önerilerini kapatın (geçmişteki adresler başka hesapları veya kişisel sayfaları ele verebilir).
- [ ] Yazı boyutunu %125–150'ye çıkarın. Ekran paylaşımını **yalnızca bu tarayıcı sekmesiyle** sınırlayın.
- [ ] Aşağıdaki sekmeleri sırayla açın ve her birinde giriş yapılmış olduğunu kontrol edin. Hesap menüsünün sağ üstte ne gösterdiğine bakın; demoda o köşeye fareyi götürmeyin.

| Sekme | Adres | Demoda gösterilecek |
|---|---|---|
| 1 | <https://console.redhat.com/openshift/downloads> | "OpenShift command-line interface (oc)" satırı, işletim sistemi/mimari seçimi |
| 2 | <https://console.redhat.com/openshift/create/local> | `crc` indirme alanı ve pull secret **bölümünün yeri** |
| 3 | <https://console.redhat.com/openshift/install> | Cluster Type sayfası: altyapı türleri, "Run it yourself" |
| 4 | Customer Portal → OpenShift Container Platform yaşam döngüsü sayfası | 4.22 ve 5.0 satırları |
| 5 | <https://access.redhat.com> (arama kutusu boş) | Bilgi bankası araması |
| 6 | <https://catalog.redhat.com> → `ubi10/httpd-24` sayfası | Registry, etiketler, mimariler |
| 7 | <https://developers.redhat.com/products/rhel/download> | RHEL 10.3 Boot ISO / DVD ISO |

- [ ] Sekme 2'de pull secret bölümünün, düğmelere basılmadan içeriği **gösterip göstermediğini** kontrol edin. İçerik görünüyorsa o sekmeyi demoda açmayın; bölümün yerini README 5.6.7'den anlatın.
- [ ] Abonelik sayfasını (Customer Portal abonelik yönetimi veya Hybrid Cloud Console abonelik bölümü) demoda **açmayın**; hesap, sözleşme ve abonelik numaraları görünür. Anlatarak geçin.
- [ ] Registry service account sayfasını da açmayın: daha önce oluşturduğunuz hesaplar listelenebilir. Yalnızca adresini söyleyin (`access.redhat.com/terms-based-registry/`).

### Demo B için (VM'de)

- [ ] VM'i başlatın ve cluster'ı ayağa kaldırın (ENV-01, Faz H.1). `crc start` birkaç dakika sürer; derse girmeden önce bitmiş olsun.
- [ ] Ön kontrol ve demo projesi:

```bash
crc status
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc get project m05-demo 2>/dev/null && echo "WARNING: m05-demo exists, clean it first" || echo "m05-demo not present"
```

  **Açıklama:** `crc status` iki satırda `Running` göstermelidir. `eval $(crc oc-env)` cluster sürümüyle eşleşen `oc`'u `PATH`'e ekler. `oc login` parola sorar (`developer`); parolayı `-p` ile komut satırına yazmayın. `oc whoami` `developer` yazmalıdır. Son satır, önceki bir dersten `m05-demo` projesi kaldıysa uyarır; kaldıysa "Demodan sonra temizlik" bölümünü uygulayın. `developer` kullanıcısı silinmiş bir projeye bakınca `NotFound` yerine `Forbidden` alabilir (doğrulanmalı); iki durumda da `2>/dev/null` hatayı gizler ve "not present" yazılır.

- [ ] Demo dosyalarını hazırlayın (derste yazmayın). Kurs reposu VM'de klonluysa:

```bash
REPO=~/openshift
mkdir -p ~/m05-demo && cd ~/m05-demo
cp "$REPO"/modules/M05-redhat-ecosystem-openshift-intro/labs/files/lab-05-02/*.yaml .
ls
```

  **Açıklama:** `REPO` repoyu klonladığınız dizindir. Dört dosya kopyalanır: `web-deploy.yaml`, `web-svc.yaml`, `web-route.yaml`, `root-pod.yaml`. Repo VM'de yoksa LAB-05-02 Adım B2, B5 ve B7'deki `cat > ... <<'EOF'` bloklarını `~/m05-demo` dizininde çalıştırın; içerikler aynıdır.

- [ ] Image'ı önceden çektirin (ilk çekme demoda bekletmesin):

```bash
oc new-project m05-demo
cd ~/m05-demo
oc apply -f web-deploy.yaml
oc rollout status deployment/web --timeout=180s
oc delete -f web-deploy.yaml
```

  **Açıklama:** `oc new-project m05-demo` demo projesini oluşturur ve sizi ona geçirir. Deployment bir kez çalıştırılıp silinir; image CRC node'unun yerel deposunda kalır (kalıcılığı doğrulanmalı). Proje demoya kadar boş kalır. Sarı PodSecurity uyarısını burada görürseniz demoda da göreceksiniz demektir; görmezseniz B2'deki söylemi "görebilirsiniz" diye yumuşatın.

- [ ] İki terminal açın: **T1** VM'deki `oc` oturumu, **T2** (isteğe bağlı) `kind` karşılaştırması için ayrı makine. Yazı boyutunu büyütün.
- [ ] **Aynı VM'de `kind` ile OpenShift Local'ı birlikte çalıştırmayın** (ENV-01 kaynakları yetmez; LAB-05-02 Eğitmen Notu). `kind` karşılaştırmasını yalnızca ayrı bir makinede (ör. kendi bilgisayarınızda M04'ten kalan cluster) yapın; yoksa B3'teki örnek çıktıyı slayttan gösterin.
- [ ] Projeksiyona yansıtmayacağınız şeyler: `crc console --credentials` çıktısı, `kubeadmin` parolası, `~/pull-secret.txt` içeriği, `~/.kube/config`, GCP proje kimliği ve harici IP.

---

## Demo A — Portal turu (~8 dk, S2)

### A0 — Kuralı söyleyin (30 sn)

**Söyleyin:** "Şimdi kendi hesabımla dört siteyi gezeceğim. Hesap menüme dokunmayacağım, abonelik sayfamı açmayacağım, pull secret düğmelerine basmayacağım. Siz de labda aynısını yapacaksınız. Menü adlarını ezberlemeyin; menüler değişir. Ezberlemeniz gereken soru şu: **bu iş hangi portalın işi?**"

### A1 — Hybrid Cloud Console: indirmeler (2 dk)

**Sekme 1 (Downloads):** "OpenShift command-line interface (oc)" satırını gösterin; işletim sistemi ve mimari seçimini açın ama indirmeyin.

**Söyleyin:** "`oc`'u burada bulursunuz, ama M06'da göreceğiniz gibi en doğru yol, çalıştığınız cluster'ın kendi Web Console'undaki **Command Line Tools** sayfasıdır; sürüm cluster'la eşleşir. Mimari sorusu önemli: Mac'iniz Apple Silicon ise `arm64`, GCP VM'imiz `x86_64`."

**Sekme 3 (Cluster Type):** Altyapı türlerini ve "Run it yourself" bölümünü kaydırarak gösterin.

**Söyleyin:** "ROSA, ARO, OpenShift Dedicated kartları burada. Bunlardan birine tıklamak bulut hesabı bağlamaya ve **ücretli** kaynağa gider. Deneme düğmesine basmak da 60 günlük sayacı başlatır ve aynı denemeyi 90 gün yeniden alamazsınız. Bu derste hiçbirine basmıyoruz."

### A2 — Pull secret'ın yeri (1,5 dk)

**Sekme 2 (OpenShift Local):** Önce `crc` indirme alanını, sonra aşağı kaydırıp pull secret bölümünün **başlığını** gösterin. Fareyi düğmelerden uzak tutun.

**Söyleyin:** "Pull secret burada. İki düğme var: biri indirir, biri panoya kopyalar. Bugün ikisine de ihtiyacımız yok. Pull secret bir **paroladır**: hesabıma özel; `registry.redhat.io`, `quay.io`, `registry.connect.redhat.com` ve `cloud.openshift.com` için kimlik bilgisi taşır. ENV-01'de doğrudan VM'e, `600` izinli bir dosyaya, git deposunun dışına koyduk. Sohbete, e-postaya, ekran görüntüsüne, `evidence/` klasörüne girmez. Ben de sizden hiçbir zaman pull secret istemem."

**Sınıfa sorun:** "Biri sınıf kanalına yanlışlıkla pull secret yapıştırırsa ne yaparız?" (Beklenen: mesaj silinir, sızmış sayılır, yenileme istenir; `notes.md` bölüm 4.)

### A3 — Customer Portal: yaşam döngüsü ve bilgi bankası (2 dk)

**Sekme 4:** OpenShift yaşam döngüsü sayfasında 4.22 ve 5.0 satırlarını gösterin.

**Söyleyin:** "4.22 bir EUS sürümü; bakım desteği 2027-12-31'e kadar. 5.0'ın tam desteği 2027-11-30'a kadar. Bu tarihler ders notunda 2026-12-07 itibarıyla yazılı; bir fark görürseniz bu sayfa geçerlidir." (Ders öncesi yeniden doğrulamada tarih değiştiyse güncel tarihi söyleyin.)

**Sekme 5:** Arama kutusuna `pull-secret rotation` yazın; "How to request pull-secret rotation" sonucunu gösterin; makaleyi açıp yalnızca "Issue" bölümünü gösterin.

**Söyleyin:** "Bir sorunun çözümünü veya bir politikanın resmî metnini arıyorsam Customer Portal. Bazı makalelerin çözüm bölümü yalnızca aboneliği olan hesaplara açıktır; ücretsiz hesapta başlığı ve sorunu görürsünüz."

**Anlatarak geçin (açmadan):** "Abonelik listem de burada ve Hybrid Cloud Console'da. Hesap ve sözleşme numaraları göründüğü için açmıyorum. Registry service account sayfası `access.redhat.com/terms-based-registry/`; paylaşılan ortamlarda kişisel parolanız yerine bunu kullanırsınız."

### A4 — Ecosystem Catalog ve Red Hat Developer (1,5 dk)

**Sekme 6:** `ubi10/httpd-24` sayfasında registry adını, etiket listesini (`10.3`), mimarileri ve çekme talimatını gösterin.

**Söyleyin:** "M03 ve M04'te kullandığımız image bu. Registry `registry.access.redhat.com`: kimlik doğrulaması istemez. İnternette bir image adı bulduğunuzda önce burada arayın: Red Hat yayımlamış mı, hangi etiketler var, hangi mimariler destekleniyor?"

**Sekme 7:** RHEL 10.3 Boot ISO ve DVD ISO seçeneklerini gösterin; indirmeyin.

### A5 — Kapanış ve kural (30 sn)

**Söyleyin:** "Kural: indirme veya OpenShift hesap işi → console.redhat.com; çözüm ve politika → access.redhat.com; sertifikalı image veya ürün → catalog.redhat.com. Şimdi LAB-05-01'de aynı sayfaları kendi hesabınızla bulup tablonuza yazacaksınız."

---

## Demo B — Kubernetes manifest'i OpenShift Local'da (~12 dk, S3)

### B0 — Soruyu sorun (30 sn)

**Söyleyin:** "M04'te `kind` üzerinde üç kopyalı bir `web` uygulaması çalıştırdık. Ekibiniz OpenShift'e geçiyor ve soruyor: manifest'leri yeniden mi yazacağız? Hiç değiştirmeden deneyelim."

### B1 — Dosyalar M04'tekiyle aynı (1 dk)

T1 (VM):

```bash
cd ~/m05-demo
oc whoami
oc project m05-demo
diff -u "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/web-deploy.yaml" web-deploy.yaml && echo "identical to M04"
diff -u "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/web-svc.yaml" web-svc.yaml && echo "identical to M04"
```

**Açıklama (söyleyin):** "`oc whoami` `developer` diyor: normal kullanıcıyım, cluster-admin değilim. `diff -u` iki dosyayı karşılaştırır; çıktı boşsa ve `identical to M04` yazıyorsa dosyalar bayt bayt aynıdır." (Repo VM'de yoksa `diff` satırlarını atlayın; dosyaları `cat web-deploy.yaml` ile gösterip "OpenShift'e özgü tek satır yok" deyin. `$REPO` yeni bir terminalde tanımlı değilse `REPO=~/openshift` satırını yeniden çalıştırın.)

### B2 — Uygulayın (2 dk)

```bash
oc apply -f web-deploy.yaml -f web-svc.yaml
oc rollout status deployment/web --timeout=180s
oc get pods -l app=web -o wide
```

**Gösterin:** Sarı `Warning: would violate PodSecurity "restricted:latest": ...` satırı (görünürse); `deployment.apps/web created`, `service/web created`; üç Pod `Running`, `1/1`; node sütununda tek node.

**Söyleyin:** "Sarı satır bir **hata değil**. Kubernetes'in Pod güvenlik denetimi, manifest'te bazı güvenlik alanlarının yazılmadığını hatırlatıyor. Nesneler oluştu. OpenShift'in güvenlik bağlamı kısıtı, yani SCC, bu alanları Pod oluşturulurken bizim yerimize dolduracak. Birazdan göreceğiz."

### B3 — Container hangi kullanıcıyla çalışıyor? (3 dk)

```bash
POD=$(oc get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
oc exec "$POD" -- id
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
oc get project m05-demo -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

**Örnek çıktı:**

```text
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
1000680000
restricted-v2
1000680000/10000
```

**Gösterin (sırayla, parmakla):** `id` çıktısındaki UID; Pod spec'indeki `runAsUser` (aynı sayı); `openshift.io/scc` açıklaması; projenin UID aralığı ve UID'nin bu aralığın **ilk** değeri olduğu. Sizin sayılarınız farklı olacaktır.

**Söyleyin:** "Bu image'ın Dockerfile'ında `USER` satırı yok; M04'te `kind` üzerinde root olarak çalıştı. Burada root değil, bu projeye ayrılmış aralıktan bir UID ile çalışıyor. `runAsUser` alanını biz yazmadık; SCC yazdı. `gid=0(root)`: root **grubunun** üyesi, root kullanıcısı değil. M03'teki `chgrp -R 0 && chmod -R g=u` kuralı bu yüzden vardı."

**Söyleyin (`restricted-v3` sorusu gelirse veya kendiniz açın):** "4.20'den beri `restricted-v3` adlı bir SCC de herkese açık. Ama o, Pod'un `hostUsers: false` ile kullanıcı namespace'inde çalışmasını zorunlu kılıyor. Bizim manifest'imiz bu alanı yazmadığı için `restricted-v3`'ün doğrulamasından geçemiyor ve `restricted-v2` uygulanıyor."

**İsteğe bağlı — `kind` karşılaştırması (T2, ayrı makine, ~4 dk):** M04 cluster'ınız ayrı bir makinede çalışıyorsa:

```bash
kubectl config current-context
kubectl create namespace m05-demo
kubectl apply -n m05-demo -f web-deploy.yaml
kubectl rollout status -n m05-demo deployment/web --timeout=120s
kubectl exec -n m05-demo deploy/web -- id
kubectl apply -n m05-demo -f web-route.yaml
```

**Açıklama (söyleyin):** "İlk satır `kind-m04` demeli; değilse durun. Aynı dosyayı `kind`'a uyguluyorum. `id` burada `uid=0(root)` diyor. Son satır `Route` dosyasını uyguluyor ve `no matches for kind "Route"` hatası veriyor: `route.openshift.io` API grubu Kubernetes'te yok." (`web-deploy.yaml` ve `web-route.yaml` dosyaları T2'nin bulunduğu makinede de olmalıdır; repodaki `labs/files/lab-05-02/` kopyalarını kullanın.) Bu makine yoksa LAB-05-02 Adım B4'teki karşılaştırma kutusunun çıktısını slayttan gösterin ve **örnek çıktı** olduğunu söyleyin.

### B4 — OpenShift'e özgü kaynak: `Route` (3 dk)

T1:

```bash
cat web-route.yaml
oc apply -f web-route.yaml
oc get route web
HOST=$(oc get route web -o jsonpath='{.spec.host}')
for i in 1 2 3 4 5 6; do curl -sk "https://$HOST/"; echo; done
```

**Gösterin:** `apiVersion: route.openshift.io/v1`; `spec.host` yazılmadığı halde `oc get route` çıktısındaki üretilmiş ad (`web-m05-demo.apps-crc.testing`); `TERMINATION` sütununda `edge/Redirect`; `curl` döngüsünde farklı Pod adları.

**Söyleyin:** "M04'teki Ingress fikrinin OpenShift karşılığı. Router yerleşik geliyor, ayrıca kurmadık. Ad yazmadık; OpenShift `<route>-<proje>.<uygulama alan adı>` biçiminde üretti. `-k` sertifika doğrulamasını atlıyor; OpenShift Local'ın sertifikası kendinden imzalı olduğu için yalnızca bu lab ortamında kabul edilebilir. `curl` çerez saklamadığı için istekler Pod'lar arasında rastgele dağılıyor; tarayıcıda hep aynı Pod'u görürseniz bu oturum yapışkanlığıdır."

**`curl: (6) Could not resolve host` görürseniz:** LAB-05-02 Adım B5'teki yedek yolu canlı gösterin; bu da öğreticidir:

```bash
IP=$(getent hosts api.crc.testing | awk '{print $1}')
curl -sk --resolve "$HOST:443:$IP" "https://$HOST/"; echo
```

**Söyleyin:** "`--resolve` DNS'e sormadan adı bu IP'ye gönderiyor. Router, isteği hangi Route'a vereceğine IP'ye değil, ada bakarak karar veriyor. M04'teki `Host` başlığıyla aynı fikir."

### B5 — API grupları ve (isteğe bağlı) root Pod (2 dk)

```bash
oc api-resources --api-group=route.openshift.io
oc api-resources --api-group=project.openshift.io
```

**Söyleyin:** "Adında `openshift.io` geçen gruplar OpenShift'in eklemeleri. `kind` cluster'ında bu komutlar boş liste döndürür."

İsteğe bağlı (zaman varsa; öğrencilere LAB-05-02'de atlatacaksanız mutlaka gösterin):

```bash
cat root-pod.yaml
oc apply -f root-pod.yaml
```

**Gösterin:** `Error from server (Forbidden)` ... `unable to validate against any security context constraint`; listede `restricted-v2: ... runAsUser: Invalid value: 0: must be in the ranges: [...]` ve `restricted-v3: ... hostUsers ...` parçaları. Metin ve sıra sürüme göre değişebilir.

**Söyleyin:** "OpenShift kullanabildiğim her SCC'yi denedi ve neden uymadığını tek tek yazdı. Doğru çözüm SCC'yi gevşetmek değil, image'ı root gerektirmeyecek şekilde hazırlamak. Bir yöneticinin `anyuid` vermesi mümkündür ama bu bir güvenlik kararıdır; M10 ve M33'te."

### B6 — (İsteğe bağlı) Console'da Topology (1 dk)

Mac'ten SOCKS tüneliyle Web Console açıksa (ENV-01, G.5) `developer` / `developer` ile girin, `m05-demo` projesini seçin ve **Topology** görünümünde `web` dairesini gösterin.

**Söyleyin:** "Kubernetes'te hazır gelen bir karşılığı yok. Web Console'un platform tarafına bir örnek; M06'da ayrıntılı."

> **Uyarı:** Console'un giriş ekranında `kube:admin` seçeneğine tıklamayın; `kubeadmin` parolasını ekranda göstermeyin.

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| Demo A: Bir sayfa giriş ekranına dönüyor veya açılmıyor | Bir sonraki sekmeye geçin; o sayfanın ne için olduğunu README 5.6.5 tablosundan anlatın. Menü değişmişse "işte bu yüzden menü yolu ezberlemiyoruz" deyin ve `field-notes.md`'ye not alın. |
| Demo A: Bir sayfa beklenmedik şekilde hesap bilgisi gösteriyor | Paylaşımı hemen durdurun veya sekmeyi değiştirin; kayıt alınıyorsa o bölümü kayıttan çıkarın. |
| Demo B: `oc: command not found` | `eval $(crc oc-env)` |
| Demo B: `connection refused` | `crc status`; `Stopped` ise `crc start` birkaç dakika sürer. Beklemeyin: demoyu kendi Sandbox'ınızda Console ile yapın (LAB-05-02 Yol A, aynı manifest'ler Import YAML ile). |
| Demo B: `oc whoami` `kubeadmin` diyor | `oc login -u developer https://api.crc.testing:6443`. `kubeadmin` ile demo yapmayın; root Pod adımı farklı sonuç verebilir. |
| Pod'lar `ImagePullBackOff` | VM'den `curl -sI https://registry.k8s.io/v2/ \| head -1`; erişim yoksa LAB-05-02 Adım B3–B4'teki örnek çıktılar üzerinden anlatın ve örnek olduğunu söyleyin. |
| PodSecurity uyarısı görünmüyor | Sorun değil; "görebilirsiniz" deyin ve `field-notes.md`'ye not alın (doğrulanmalı madde). |
| `openshift.io/scc` açıklaması `restricted-v2` değil | Gördüğünüz adı söyleyin ve `field-notes.md`'ye yazın. `kubeadmin` bağlamında olmadığınızı kontrol edin. |
| `curl` Route'a bağlanamıyor | B4'teki `--resolve` yedek yolu. O da olmazsa `oc get endpointslices -l kubernetes.io/service-name=web` ile Service'in Pod'ları bulduğunu gösterin ve Route'u Console'dan (B6) açın. |
| `kind` tarafında `kubectl` bağlanamıyor | Karşılaştırmayı bırakın; LAB-05-02'deki karşılaştırma kutusunu örnek çıktı olarak gösterin. |

---

## Demodan sonra temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `m05-demo` projesini ve içindeki her şeyi siler. Önce kullanıcıyı ve projeyi kontrol edin.

T1 (VM):

```bash
oc whoami
oc project
oc delete project m05-demo
oc get projects
```

**Açıklama:**

- `oc whoami` `developer`, `oc project` `m05-demo` yazmalıdır; değilse durun.
- `oc delete project m05-demo` Deployment'ı, Service'i, Route'u ve Pod'ları birlikte siler. `root-test` Pod'u oluşmadığı için ayrıca silinecek bir şey yoktur.
- `oc get projects` listesinde `m05-demo` olmamalıdır; silme sürerken `Terminating` görünebilir.

T2 (`kind` karşılaştırması yaptıysanız):

```bash
kubectl config current-context
kubectl delete namespace m05-demo
```

**Açıklama:** Context `kind-m04` değilse durun. Namespace silinince içindeki Deployment ve Pod'lar da silinir; `Route` hiç oluşmadığı için silinecek bir şey yoktur.

Demo A için: tarayıcı profilinde bütün Red Hat sitelerinden çıkış yapın; İndirilenler klasörünüzde pull secret olmadığını kontrol edin.

Gün sonunda VM'de `crc stop`, ardından VM'i durdurun (ENV-01, H.2). `~/m05-demo/` dizinindeki manifest'ler bir sonraki ders için kalabilir; içlerinde sır yoktur.
