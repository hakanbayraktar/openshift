# M06 — Değerlendirme

Bu belge, M06 OpenShift ile İlk Adımlar: Web Console, `oc` ve Projeler modülünün öğrenme hedeflerini (H1–H6) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~45 dakika (A: ~15 dk; B: ~8 dk; C: ~10 dk; D: ~12 dk; E sözlü/tartışma) · **Soru sayısı:** 26
**Not:** Soru metninin başındaki `(H3)` gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Hedefler ders notunun 2. bölümündedir. Verilen çıktılar temsilîdir (**Örnek çıktı**); ortam ve sürüme göre adlar değişebilir. Bu sınavda hiçbir gerçek token, parola veya kubeconfig içeriği kullanılmaz ve istenmez.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (5 soru)
- Bölüm C — Komut Yazma (4 soru)
- Bölüm D — Sorun Giderme Senaryosu (2 senaryo)
- Bölüm E — Kısa Tartışma Soruları, Seviye 1 (3 soru)

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca bir doğru seçenek vardır.

**A1.** (H1) OpenShift 4.19'dan itibaren (4.22 ve 5.0 dahil) Web Console görünümleri ve menü yolları hakkında hangi ifade doğrudur?

- a) Administrator ve Developer görünümleri varsayılan olarak ikisi birden açıktır; geliştiriciler ilk girişte doğrudan Developer görünümüne düşer.
- b) Görünümler tek bir birleşik görünümde toplanmıştır; Developer görünümü varsayılan olarak kapalıdır ve yalnızca bir cluster-admin açabilir. **Workloads → Topology** ve **Ecosystem → Software Catalog** birleşik menüdedir.
- c) OpenShift 5.0'da Web Console görsel temasıyla birlikte bütün sol menü yerleşimi değişmiş, **Topology** sayfası kaldırılmıştır.
- d) Normal bir geliştirici kendi **User preferences** sayfasından cluster genelinde Developer görünümünü etkinleştirebilir.

**A2.** (H1) Web Console'un birleşik görünümünde bir Deployment'ı inceleme ve ölçekleme hakkında hangi ifade doğrudur?

- a) **Workloads → Topology** üzerinden Pod sayısını artırmak, `oc scale` komutundan farklı bir nesne üretir; değişiklik **Workloads → Deployments → YAML** sekmesine yansımaz.
- b) Console size `oc` istemcisinden daha geniş yetkiler verir; `oc` ile alamadığınız **Compute → Nodes** listesini Sandbox'ta Console'dan görebilirsiniz.
- c) Topology panelindeki ölçekleme oku, arka planda Deployment'ın `spec.replicas` alanını değiştiren standart bir API isteği gönderir; ilgili Pod'un logları **Workloads → Pods → Pod → Logs** sekmesindedir.
- d) Bir Pod sayfasındaki **Terminal** sekmesini kullanabilmek için cluster'da mutlaka Web Terminal Operator kurulu olmalıdır.

**A3.** (H2) Çalışacağınız bir OpenShift cluster'ı için `oc` CLI'ı indirirken en çok önerilen yol ve gerekçesi hangisidir?

- a) Herhangi bir sürümden eski bir `kubectl` dosyasını kopyalayıp adını `oc` yapmak, çünkü `oc` ile `kubectl` birebir aynı ikili dosyadır.
- b) Bağlanacağınız cluster'ın Web Console'unda **?** → **Command line tools** sayfasından indirmek, çünkü doğrudan o cluster sürümüne uygun `oc` sürümünü verir.
- c) Her zaman M04'te kurulan yerel `kubectl` sürümünü kullanmak, çünkü iki alt sürüm farkı desteklenir.
- d) Yalnızca `sudo` ile sistemin `/sbin` dizinine kurmak, çünkü `oc` ev dizininde (`~/bin`) çalışmaz.

**A4.** (H2) Developer Sandbox'a token ile `oc login` yaparken token güvenliği konusunda hangi yaklaşım doğrudur?

- a) **Display Token** sayfasındaki `oc login --token=...` komutunu doğrudan terminale yapıştırmak token'ı kabuk geçmişine yazmaz.
- b) Token'ı `read -rs OC_TOKEN` ile okuyup `oc login --token="$OC_TOKEN" --server=...` komutunu çalıştırmak, ardından `unset OC_TOKEN` yapmak; sızıntı şüphesinde token'ı sunucudan da silmek için `oc logout` çalıştırmak.
- c) Token yalnızca 5 dakika geçerli olduğu için sınıf sohbet kanalında veya ekran paylaşımında görünmesinde sakınca yoktur.
- d) `oc logout` yalnızca yerel `~/.kube/config` dosyasındaki satırı siler; token sunucuda geçerli kalmaya devam eder.

**A5.** (H3) OpenShift `Project` kaynağı ile Kubernetes `Namespace` kaynağı arasındaki ilişki hakkında hangi ifade doğrudur?

- a) `Project` ile `Namespace` birbirinden tamamen ayrı iki nesnedir; aynı projedeki Pod'lar `oc get namespace` ile görülemez.
- b) Normal bir kullanıcı `oc create namespace` komutunu her zaman çalıştırabilir, ancak `oc new-project` yalnızca `cluster-admin` içindir.
- c) `Project`, ek annotation'ları (`openshift.io/display-name`, `openshift.io/requester`, `openshift.io/sa.scc.uid-range` vb.) ve erişim kuralları bulunan bir `Namespace` görünümüdür; normal kullanıcı `oc get projects` ile erişebildiği projeleri listeleyebilirken `oc get namespaces` için `Forbidden` alır.
- d) `oc new-project openshift-deneme` komutu, `self-provisioner` rolüne sahip normal kullanıcılar için varsayılan olarak izin verilen bir adlandırmadır.

**A6.** (H3) OpenShift'in varsayılan proje rolleri (`admin`, `edit`, `view`) arasındaki fark hangisinde doğru verilmiştir?

- a) `admin` projedeki kaynakları ve rol bağlamalarını yönetebilir ancak proje kotasını değiştiremez; `edit` çoğu iş yükünü oluşturup değiştirebilir ama rol ve rol bağlamalarını göremez/değiştiremez; `view` yalnızca okur.
- b) `admin` proje kotasını artırıp silebilir; `edit` yeni kullanıcıya rol bağlaması verebilir; `view` ConfigMap düzenleyebilir.
- c) `edit` ile `admin` arasında fark yoktur; ikisi de aynı izinleri verir.
- d) `view` rolüne sahip kullanıcı, projede kimlerin hangi rolle eriştiğini görmek için `oc get rolebindings` komutunu sorunsuz çalıştırabilir.

**A7.** (H4) `oc` ile `kubectl` ilişkisi ve `oc get all` çıktısı hakkında hangi ifade doğrudur?

- a) `oc` ve `kubectl` farklı kubeconfig dosyaları kullanır; `oc login` yaptığınızda `kubectl config current-context` değişmez.
- b) `oc`, `kubectl`'in üst kümesidir ve ikisi aynı `~/.kube/config` dosyasını okur; `oc get all` bir kategori olduğu için `ConfigMap`, `Secret`, `PersistentVolumeClaim` ve `RoleBinding` gibi türleri listelemez.
- c) `oc get all` projenin içindeki her bir nesne türünü eksiksiz listeler; bu yüzden temizlikte `oc delete all -l ...` her zaman yeterlidir.
- d) `oc status` komutu standart upstream `kubectl` içinde de aynı adla bulunur.

**A8.** (H4) `inspect-web` Pod'unda `web` ve `helper` adında iki container çalışıyor; `crashy` adlı başka bir Pod ise `CrashLoopBackOff` durumunda ve 3 kez yeniden başladı. `crashy` Pod'unun çökmeden önceki logunu görmek için hangi komutu çalıştırırsınız?

- a) `oc logs crashy -f`
- b) `oc logs crashy --previous`
- c) `oc rsh crashy`
- d) `oc explain pod.status.containerStatuses`

**A9.** (H5) Web Console'da **Ecosystem → Software Catalog** içinden `Httpd` örneğini (`sclorg/httpd-ex`) `hello-httpd` adıyla dağıttığınızda arkada oluşan kaynak zinciri ve istek yolu hangisinde doğru verilmiştir?

- a) Yalnızca `Deployment` ve `Pod` oluşur; dış erişim otomatik açılmaz.
- b) `BuildConfig` → `Build` → `ImageStream` → `Deployment` → `ReplicaSet` → `Pod` zinciriyle birlikte `Service` ve `Route` oluşur; dış istek yolu tarayıcı → `Route` → `Service` → `Pod` şeklindedir.
- c) Katalog örneği her zaman yeni uygulamalar için önerilen `DeploymentConfig` kaynağını üretir; `Deployment` üretmez.
- d) Build bittiğinde `hello-httpd-1-build` Pod'u `Running` durumunda kalmak zorundadır, yoksa uygulama kapanır.

**A10.** (H5) Katalogdaki `Httpd` örneğini Console'dan dağıtmak yerine **+** → **Container images** yolunu (hazır image) kullanmak veya terminalde `oc new-app` çalıştırmak hakkında hangi ifade doğrudur?

- a) Hazır image'dan dağıtımda `BuildConfig` ve `Build` oluşmaz; terminalde `oc new-app` ise `BuildConfig`, `ImageStream`, `Deployment` ve `Service` oluşturur ancak `Route` oluşturmaz (`oc expose` gerekir).
- b) `oc new-app` komutu her zaman TLS korumalı bir `Route` otomatik olarak oluşturur.
- c) Hazır image'dan dağıtımda da kaynak koddan S2I build çalışır ve `BuildConfig` oluşur.
- d) `oc new-app` yalnızca `cluster-admin` yetkisiyle çalışır.

**A11.** (H6) Developer Sandbox projenizde bir Deployment ölçeklerken `oc describe replicaset ...` çıktısında şu olay görünüyor (**Örnek çıktı**):

```text
Warning  FailedCreate  10s  replicaset-controller  Error creating: pods "web-7f9c-abc12" is forbidden: exceeded quota: compute-deploy, requested: limits.cpu=1, used: limits.cpu=30, limited: limits.cpu=30
```

Bu mesajı nasıl yorumlarsınız?

- a) Kullanıcının Pod oluşturma RBAC yetkisi yoktur; cluster yöneticisinden `admin` rolü istenmelidir.
- b) Oturum token'ının süresi dolmuştur; `oc login` ile yeniden giriş yapıldığında sorun çözülür.
- c) Kullanıcının RBAC yetkisi vardır ancak projenin `compute-deploy` kaynak kotası dolmuştur; `oc describe quota` ile kullanım kontrol edilip gereksiz iş yükleri silinmeli veya ölçeği düşürülmelidir.
- d) Cluster'ın fiziksel CPU'su tükenmiştir; `oc get nodes` ile yeni node eklenmelidir.

**A12.** (H6) Aşağıdaki çalışmalardan hangisi Developer Sandbox (ENV-00) yerine OpenShift Local (ENV-01) ortamını gerektirir?

- a) Bir Deployment'ı **Import YAML** ile dağıtıp **Workloads → Topology** üzerinde ölçeklemek.
- b) `oc logs`, `oc describe` ve `oc exec` ile kendi projenizdeki bir Pod'u incelemek.
- c) `oc new-project` ile birden fazla yeni proje açmak ve `kubeadmin` ile `oc get nodes`, `oc get clusteroperators` veya `console.operator.openshift.io/cluster` üzerinde Developer görünümünü açmak gibi cluster-admin gözlemlerini yapmak.
- d) Kendi projenizde `oc auth can-i` çalıştırıp `ResourceQuota` ve `LimitRange` değerlerini okumak.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **Doğru** veya **Yanlış** yazın ve **bir-iki cümleyle gerekçelendirin**. Gerekçesi olmayan yanıtlar eksik sayılır.

**B1.** (H1) Web Console'un üstündeki **Project** seçicide proje değiştirdiğinizde, bilgisayarınızda açık olan terminaldeki etkin `oc project` bağlamı da otomatik olarak aynı projeye geçer.

**B2.** (H2) OpenShift Local'a ilk `oc login` sırasında gelen "certificate signed by an unknown authority" uyarısını lab ortamında `y` ile geçebildiğiniz gibi, kurumsal üretim cluster'larında da `--insecure-skip-tls-verify` bayrağıyla kalıcı olarak devre dışı bırakmak önerilen yaklaşımdır.

**B3.** (H3) `self-provisioner` yetkisine sahip bir kullanıcı `oc new-project lab06-a` komutunu çalıştırdığında, OpenShift projeyi oluşturur, kullanıcıyı o projenin `admin`'i yapar ve `oc` istemcisini otomatik olarak `lab06-a` projesine geçirir.

**B4.** (H4, H5) `oc delete all -l app=hello-httpd` komutunu çalıştırdığınızda, uygulamanın oluşturduğu `ConfigMap`, `Secret` (ör. webhook Secret'ları) ve `PersistentVolumeClaim` kaynakları da otomatik olarak silinir.

**B5.** (H6) `oc auth can-i create services` komutunun `yes` döndürmesi, Developer Sandbox projenizde `type: LoadBalancer` olan bir `Service` oluşturabileceğinizi garanti eder.

---

## Bölüm C — Komut Yazma

Yalnızca bu modülde öğretilen komut ve seçenekleri yazın. Prompt işareti (`$`) yazmayın. `zsh` uyumluluğuna dikkat edin.

**C1.** (H2)
a) Bir erişim token'ını ekranda göstermeden ve kabuk geçmişine yazmadan `OC_TOKEN` değişkenine okuyan, `https://api.sandbox.example.com:6443` sunucusuna giriş yapan ve ardından değişkeni bellekten silen üç komutu yazın.
b) Kabuk geçmişinde `sha256~` ile başlayan token kalmadığını `bash` ve `zsh` için doğrulayan komutu yazın.
c) Hangi kullanıcıyla, hangi API sunucusuna, hangi context ile bağlı olduğunuzu ve Web Console adresini gösteren dört `oc whoami` komutunu yazın.

**C2.** (H3)
a) OpenShift Local'da (ENV-01) `lab06-a` adıyla, görünen adı `LAB-06 Proje A` ve açıklaması `M06 lab projesi` olan yeni bir proje oluşturan komutu yazın.
b) Erişiminiz olan bütün projeleri listeleyen ve yalnızca etkin projenin adını (ek metin olmadan) yazdıran iki komutu yazın.
c) Etkin projedeki rol bağlamalarını `AD`, `ROL` ve `KIME` sütunlarıyla (`custom-columns` kullanarak) listeleyen komutu yazın.

**C3.** (H4)
a) `course-lab=lab-06-04` etiketli Pod'ları IP ve node bilgisiyle listeleyen komutu yazın.
b) `POD` değişkeninde adı tutulan iki container'lı Pod'un `web` container'ında tek komutla `id` çalıştıran ve etkileşimli kabuk açan iki komutu yazın.
c) `crashy` Pod'unun bir önceki çökmüş container'ına ait logları gösteren komutu yazın.
d) Projedeki olayları zaman sırasına göre (en yeni en altta) listeleyen ve `Route` nesnesinin `spec.to` alanını cluster şemasından açıklayan iki komutu yazın.

**C4.** (H5, H6)
a) `httpd` builder ImageStream'i ile `https://github.com/sclorg/httpd-ex.git` deposundan `hello-httpd` adında ve `course-lab=lab-06-05` etiketli bir uygulama oluşturan, ardından `hello-httpd` Service'ini aynı etiketle dışarı açan iki komutu yazın.
b) İşlemi denemeden önce `oc auth can-i` ile sırasıyla (1) yeni proje talep etme, (2) cluster node'larını listeleme ve (3) `openshift-console` projesindeki Pod'ları listeleme yetkilerinizi sorgulayan üç komutu yazın.
c) Etkin projenin `ResourceQuota` ve `LimitRange` ayrıntılarını okuyan iki komutu yazın.

---

## Bölüm D — Sorun Giderme Senaryosu

Her senaryoda yalnızca sonuca değil, kök nedene ve kullandığınız teşhis komutlarına yer verin.

**D1.** (H2, H3, H6) **Senaryo 1 — Yanlış bağlam mı, oturum mu, yetki mi?**

Bir katılımcı aynı bilgisayarda M04 (`kind-m04`), Developer Sandbox (ENV-00) ve OpenShift Local (ENV-01) ortamlarıyla çalışıyor. Gün içinde terminalde sırasıyla şu üç hatayı alıyor (**Örnek çıktı**):

1. `oc get routes`
   ```text
   error: the server doesn't have a resource type "routes"
   ```
2. `oc get pods`
   ```text
   error: You must be logged in to the server (Unauthorized)
   ```
3. `oc delete route shop -n team-shop`
   ```text
   Error from server (Forbidden): routes.route.openshift.io "shop" is forbidden: User "ayse" cannot delete resource "routes" in API group "route.openshift.io" in the namespace "team-shop"
   ```

Sorular:
a) Her üç hatanın olası kök nedenini birer cümleyle açıklayın. 1. hata neden `oc` kurulumunun bozuk olduğunu göstermez?
b) 2. hatadaki `Unauthorized` (HTTP 401) ile 3. hatadaki `Forbidden` (HTTP 403) arasındaki temel fark nedir?
c) 3. hatadaki mesajı beş parçasına (**Kim**, **Fiil**, **Kaynak**, **API grubu**, **Kapsam**) ayırın.
d) Her bir hata için ilk çalıştıracağınız teşhis komutunu ve çözüm adımını yazın.

**D2.** (H1, H4, H5, H6) **Senaryo 2 — Çöken Pod ve kota engeli**

Ekibinizden bir geliştirici, Developer Sandbox projesinde hem `api-worker` adlı Pod'un sürekli yeniden başladığını hem de yeni dağıttığı `test-app` Deployment'ının hiç Pod açamadığını bildiriyor. Size gönderdiği temsilî çıktılar (**Örnek çıktı**):

```text
# oc status (kısaltılmış)
Errors:
  pod/api-worker is crash-looping

# oc get pods
NAME          READY   STATUS             RESTARTS      AGE
api-worker    0/1     CrashLoopBackOff   4 (20s ago)   3m

# oc describe replicaset test-app-6b9f8d7c54 (Events bölümü)
Warning  FailedCreate  12s  replicaset-controller  Error creating: pods "test-app-6b9f8d7c54-9x4k2" is forbidden: exceeded quota: compute-deploy, requested: limits.memory=1000Mi, used: limits.memory=30Gi, limited: limits.memory=30Gi
```

Sorular:
a) `api-worker` Pod'unun neden çöktüğünü bulmak için `oc` ile izleyeceğiniz inceleme sırasını (komutlarıyla birlikte) ve aynı bilgileri Web Console'da hangi sayfa/sekmelerde bulacağınızı yazın. Neden düz `oc logs api-worker` yerine `--previous` bayrağı gerekir?
b) Geliştirici, `test-app` manifest'inde hiç `resources` bölümü yazmadığını söylüyor. Buna rağmen hata mesajında neden `requested: limits.memory=1000Mi` görünüyor? Bu varsayılan değeri hangi komutla doğrularsınız?
c) `test-app` hatasında mesaj `is forbidden` ile başlıyor; burada sorun RBAC yetkisi mi yoksa kota mıdır? Hangi komutla projenin kota kullanımını inceleyip sorunu nasıl çözersiniz?
d) Geliştirici yer açmak için `oc delete all -l app=old-demo` çalıştırdı ve "eski uygulamadan hiçbir şey kalmadı" diyor. Hangi tür kaynaklar hâlâ projede kalmış olabilir?

---

## Bölüm E — Kısa Tartışma Soruları (Seviye 1)

Bu bölüm sözlü tartışma veya öz değerlendirme içindir; her soruyu 1–2 dakikada, örnek vererek yanıtlayın.

**E1.** (H3, H4) "Kubernetes `Namespace` ile OpenShift `Project` arasındaki fark nedir? OpenShift üzerinde `oc` ile `kubectl` arasında ne fark vardır ve günlük işte hangisini tercih edersiniz?"

**E2.** (H4, H6) "`Forbidden` (403) ile `Unauthorized` (401) hatası arasındaki farkı açıklayın. Ayrıca `oc get all` komutu neden bir projedeki her şeyi göstermez?"

**E3.** (H2) "Erişim token'ınızın ekran paylaşımında göründüğünü veya kabuk geçmişine yazıldığını fark ettiniz. İlk olarak ne yaparsınız, geçmişi nasıl denetlersiniz ve bir dahaki sefere bunu nasıl önlersiniz?"
