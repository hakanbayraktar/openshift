# LAB-06-01 — Web Console Turu

Bu labda OpenShift Web Console'un birleşik görünümünde yön bulmayı öğrenir, YAML ile küçük bir Deployment oluşturur ve aynı iş yükünün durumunu, Pod'larını, loglarını, olaylarını ve YAML'ını Console'un farklı sayfalarında bulursunuz.

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; Console Mac'ten SOCKS tüneliyle) |
| **Gerekli yetki** | developer (kendi projeniz). İsteğe bağlı Adım 10 yalnızca ENV-01'de `kubeadmin` (cluster-admin) ister |
| **Öğrenci başına ortam** | Kendi Sandbox'ı veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Console'un üst çubuğundaki üç menüyü (**+**, **?**, kullanıcı menüsü) ve sol menünün bölümlerini **tanıyabileceksiniz**.
- Project seçiciyle doğru projede çalıştığınızı **doğrulayabileceksiniz**.
- **Import YAML** ile bir Deployment **oluşturabileceksiniz**.
- Bir iş yükünün Topology'deki yerini, Pod'larını, loglarını, event'lerini ve YAML'ını **bulabileceksiniz**.
- Aynı nesnenin Console'un farklı sayfalarında (ve varsa Developer görünümünde) aynı nesne olduğunu **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 22 dk · **Temizlik:** 3 dk · isteğe bağlı Adım 10 (ENV-01) +5 dk · challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.1 bölümünü (Web Console) okudunuz.
- [ ] **ENV-00:** Etkin Developer Sandbox (M00 LAB-00-04).
- [ ] **ENV-01:** LAB-06-07'nin Adım 1–3 ve 6'sını yaptınız: cluster çalışıyor, Mac'te SOCKS tüneli açık, tüneli kullanan tarayıcıda Console'a `developer` ile girebiliyorsunuz.
- [ ] `oc` bu labda gerekmez.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Size verilen `<kullanıcı-adınız>-dev` projesini kullanırsınız. Sandbox'ta Developer görünümünün açık olup olmadığı, web terminalinin varlığı ve menü adları doğrulanmalı. Adım 10 yapılamaz (cluster ayarı). |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Console Mac'ten SOCKS tüneliyle açılır (kılavuz G.5). `developer`'ın hazır projesi yoktur; Adım 3'te Console'dan `lab06-console` projesini oluşturursunuz. İzleme kapalıysa **Home → Overview** ve **Metrics** sekmeleri boş veya yok olabilir (kursun VM'inde izleme açıktır). Console adımlarının CLI karşılıkları ve Adım 10 VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0); Console ekranları henüz prova edilmedi. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Aynı; Console'u doğrudan tarayıcınızda açarsınız. |

## Senaryo

Ekibinize yeni katıldınız ve size OpenShift'te bir proje verildi. Henüz `oc` kurmadınız; ilk günü Console ile geçireceksiniz. Küçük bir web sunucusu Deployment'ı oluşturup, bir sorun olduğunda bakacağınız her yeri (durum, Pod, log, olay, YAML) bulacaksınız.

```mermaid
flowchart LR
    Y["+ → Import YAML"] -->|"Create"| D["Deployment hello-console<br/>course-lab=lab-06-01"]
    D --> RS["ReplicaSet"] --> P["Pod (httpd, 8080)"]
    T["Workloads → Topology"] -.->|"daire"| D
    WD["Workloads → Deployments"] -.->|"aynı nesne"| D
    WP["Workloads → Pods → Logs / Events / Terminal"] -.-> P
```

Oluşturulacaklar: `hello-console` Deployment'ı (ve onun ReplicaSet'i, Pod'ları); ENV-01'de ek olarak `lab06-console` projesi. Temizlikte hepsi silinir.

> **Not — Görüntüler:** Bu labdaki Console görüntüleri OpenShift Local 5.0.0'da (2026-12-10) `kubeadmin` oturumuyla alındı. `developer` ile girdiğinizde sağ üstte `developer` yazar, sol menüde **Compute** ve kullanıcı menüsünde **Impersonate user** görünmez, projenin **Requester** alanında `developer` yazar. Sol menüdeki diğer farkları Adım 2'deki tabloya kendi gözleminizle yazın. Her görüntüdeki kırmızı çerçeveler, altındaki numaralı listeyle eşleşir.

> **Not — Menü adları:** Aşağıdaki menü yolları OpenShift 4.22 ve 5.0'ın Web Console kaynak kodundan doğrulanmıştır. Sandbox'ta yönetici Developer görünümünü açmış olabilir; görünüm seçici varsa her adımda verilen "Developer görünümünde" yolunu da deneyebilirsiniz. Bir menüyü bulamazsanız bulduğunuz yolu `instructor/field-notes.md` için not edin.

---

## Adımlar

### Adım 1 — Console'u açın ve sürümü not edin

1. **ENV-00:** <https://developers.redhat.com/developer-sandbox> → OpenShift kartında **Launch**. **ENV-01:** Tüneli kullanan tarayıcıda `https://console-openshift-console.apps-crc.testing`, `developer` / `developer` ile giriş.
2. İlk girişte bir karşılama veya **Guided tour** penceresi açılabilir. Turu şimdi izleyebilir veya kapatabilirsiniz; sonra **?** menüsünden yeniden açılabilir (varsa).
3. Üst çubukta **?** (yardım) → **About**'a tıklayın. Açılan pencerede OpenShift sürümünü ve Kubernetes sürümünü okuyun.

**Açıklama:** Sandbox'ın hangi OpenShift sürümünü çalıştırdığı bu kursta doğrulanmamıştır; **About** penceresi bunu öğrenmenin en kolay yoludur. Sürüm 4.19 veya üzerindeyse görünümler birleşiktir.

**Doğrulama:** Sürümü not ettiniz (ör. `5.0.x` veya `4.22.x`).

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 1: girişten sonraki ilk sayfa](images/LAB-06-01-konsol-01-ilk-sayfa.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Kırmızı bant: OpenShift Local'ın yalnızca geliştirme ve test için olduğunu hatırlatır. Sandbox'ta bu bant yoktur.
2. **2 numaralı çerçeve** — Üst çubuktaki simgeler: uygulama başlatıcı, bildirimler (zil), **+** (hızlı oluşturma) ve **?** (yardım). Adım 2'de bunları tek tek açacaksınız.
3. **3 numaralı çerçeve** — Oturum açan kullanıcı. Bu görüntüler `kubeadmin` ile alındı; siz `developer` ile girdiyseniz burada `developer` yazar.
4. **4 numaralı çerçeve** — Sol menü: Bütün sayfalara buradan gidersiniz. En üstteki **Core platform** başlığı, birleşik Console'un ana menüsüdür.

![LAB-06-01 Adım 1: yardım (?) menüsü](images/LAB-06-01-konsol-02-yardim-menusu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **?** simgesi: Yardım menüsünü açar.
2. **2 numaralı çerçeve** — **Command line tools**: LAB-06-02'de `oc` istemcisini buradan indireceksiniz.
3. **3 numaralı çerçeve** — **About**: Sürüm bilgisinin olduğu pencere. Şimdi buna tıklayın.

![LAB-06-01 Adım 1: About penceresinde sürüm bilgisi](images/LAB-06-01-konsol-03-about.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Cluster update available**: Kümeye yeni bir sürüm önerildiğini söyler. **Update cluster** bağlantısına tıklamayın; güncelleme bu labın konusu değildir ve geri alınamaz.
2. **2 numaralı çerçeve** — **OpenShift version** = `5.0.0`: Doğrulama adımında not edeceğiniz değer.
3. **3 numaralı çerçeve** — **Kubernetes version** = `v1.36.5`: OpenShift 5.0.0'ın altında çalışan Kubernetes sürümü.
4. **4 numaralı çerçeve** — **Channel** = `stable-5.0`: Kümenin güncellemeleri hangi kanaldan aldığı. Alttaki **Cluster ID** her kümede farklıdır; görüntüde gizlendi.

### Adım 2 — Üst çubuğu ve sol menüyü tanıyın

1. Üst çubuktaki **+** simgesine tıklayın: **Import YAML**, **Import from Git**, **Container images** seçeneklerini görün. Hiçbirini seçmeden kapatın.
2. **?** menüsünü açın: **Quick starts**, **Documentation**, **Command line tools** satırlarını bulun. LAB-06-02'de `oc`'u **Command line tools**'tan indireceksiniz.
3. Sağ üstte kullanıcı adınıza tıklayın: **Copy login command**, **User preferences**, **Log out**. Şimdi hiçbirine tıklamayın.
4. Sol menüdeki bölüm başlıklarını yukarıdan aşağı okuyun ve hangilerinin **göründüğünü** aşağıdaki tabloya işaretleyin.

| Bölüm | Görünüyor mu? (ENV-00 / ENV-01 `developer`) |
|---|---|
| Home | |
| Favorites | |
| Ecosystem | |
| Workloads | |
| Networking | |
| Storage | |
| Builds | |
| Observe | |
| Compute | |
| User Management | |
| Administration | |

5. Sol üstte bir görünüm seçici (ör. "Administrator / Developer" yazan bir açılır liste) var mı? Varsa not edin.

**Açıklama:** Menüde gördükleriniz yetkinize bağlıdır. Örneğin **Compute** bölümü yalnızca node listeleme yetkisi olan kullanıcılara gösterilir; `developer` ve Sandbox kullanıcısı görmez. 4.19'dan beri Developer görünümü varsayılan olarak kapalıdır; görünüm seçici yoksa bu normaldir.

**Doğrulama:** Tablo dolu; **Compute**'u görmediğinizi not ettiniz (beklenen).

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 2: + (hızlı oluşturma) menüsü](images/LAB-06-01-konsol-04-arti-menusu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **+** simgesi: Hızlı oluşturma menüsünü açar.
2. **2 numaralı çerçeve** — Üç seçenek: **Import YAML** (Adım 4'te kullanacaksınız), **Import from Git**, **Container images**. Şimdi hiçbirini seçmeyin.

![LAB-06-01 Adım 2: kullanıcı menüsü](images/LAB-06-01-konsol-05-kullanici-menusu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Kullanıcı adınız: Menüyü açar.
2. **2 numaralı çerçeve** — **Copy login command**: `oc login` için token'lı komutu veren sayfa (LAB-06-02).
3. **3 numaralı çerçeve** — **Impersonate user**: Yalnızca `kubeadmin` gibi yetkili kullanıcılarda görünür; başka bir kullanıcının gözünden bakmayı sağlar (M10). `developer` bu satırı görmez.
4. **4 numaralı çerçeve** — **User preferences**: Adım 9'da açacağınız tercihler sayfası.
5. **5 numaralı çerçeve** — **Log out**: Oturumu kapatır. Şimdi tıklamayın.

![LAB-06-01 Adım 2: sol menünün bölümleri (kubeadmin)](images/LAB-06-01-konsol-06-sol-menu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Workloads**, **Networking**, **Storage**, **Builds**, **Observe**: `developer`'ın da gördüğü bölümler.
2. **2 numaralı çerçeve** — **Compute**: Node'ları listeleme yetkisi isteyen bölüm. `kubeadmin` görür; `developer` ve Sandbox kullanıcısı **görmez**. Tabloyu doldururken farkı burada arayın.
3. **3 numaralı çerçeve** — **User Management** ve **Administration**: Bu görüntüde `kubeadmin` olduğu için görünüyor; `developer` ile hangilerini gördüğünüzü tabloya yazın.

> **Prova gözlemi:** OpenShift Local 5.0.0'da `kubeadmin` ile sol menü sırası **Home, Favorites, Ecosystem, Workloads, Networking, Storage, Builds, Observe, Compute, User Management, Administration** oldu. **Favorites**, yıldızladığınız sayfaların listesidir; tabloya eklendi. Sol üstte görünüm seçici **yoktu** (Developer görünümü varsayılan olarak kapalı). Ana sayfadaki **Getting started resources** kartında **Enable the Developer Perspective** bağlantısı bunun ipucudur.

### Adım 3 — Doğru projeyi seçin

**ENV-00:**

1. Sol menüden **Home → Projects**'e gidin. Listede `<kullanıcı-adınız>-dev` projesini görün.
2. Herhangi bir iş yükü sayfasının (ör. **Workloads → Deployments**) üstündeki **Project** listesinden bu projeyi seçin.
3. Projede `hello-console` adlı bir Deployment olmadığını kontrol edin. Varsa önceki bir denemeden kalmıştır; silin.

**ENV-01 (`developer`'ın hiç projesi yoktur):**

1. **Home → Projects** → **Create Project**.
2. **Name:** `lab06-console`, **Display name:** `LAB-06-01 Console`, **Description:** `M06 web console tour`. **Create**.
3. Proje sayfası açılır. **Details** sekmesinde **Requester** alanında `developer` yazdığını görün.

**Açıklama:** Console'daki Project seçici, o anda hangi projenin nesnelerini gördüğünüzü belirler. Proje oluşturduğunuzda OpenShift sizi o projenin `admin`'i yapar (LAB-06-03'te `oc` ile ayrıntılı göreceksiniz). Developer görünümündeyseniz proje listesi sayfanın üstündeki **Project** menüsündedir; **Create Project** de oradadır.

**CLI karşılığı (ENV-01, VM'de; Console'u kullanamıyorsanız):**

```bash
oc whoami
oc new-project lab06-console --display-name="LAB-06-01 Console" --description="M06 web console tour"
oc get project lab06-console -o jsonpath='{.metadata.annotations.openshift\.io/requester}{"\n"}'
```

**Açıklama:** `oc new-project` Console'daki **Create Project** formunun yaptığını yapar; `--display-name` ve `--description` formdaki iki alana karşılık gelir. Son komut **Requester** alanının değerini (`openshift.io/requester` annotation'ı) okur.

![LAB-06-01 Adım 3: projeyi oc new-project ile oluşturmak](images/LAB-06-01-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `developer`: Projeyi günlük kullanıcı açıyor; proje açmak için `kubeadmin` gerekmez.
2. **2 numaralı çerçeve** — `oc new-project` komutu: Ad, görünen ad ve açıklama, Console formundaki üç alanla aynı.
3. **3 numaralı çerçeve** — `Now using project "lab06-console"`: `oc` sizi yeni projeye geçirdi. Altındaki `oc new-app ...` önerileri bilgi amaçlıdır; çalıştırmayın.
4. **4 numaralı çerçeve** — `developer`: **Details** sekmesindeki **Requester** alanının kaynağı bu annotation'dır.

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 3: Create Project formu](images/LAB-06-01-konsol-07-proje-olustur.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Name** = `lab06-console`: Projenin (namespace'in) gerçek adı; küçük harf, rakam ve tire. Sonradan değiştirilemez.
2. **2 numaralı çerçeve** — **Display name** = `LAB-06-01 Console`: Listelerde görünen ad; isteğe bağlı.
3. **3 numaralı çerçeve** — **Description** = `M06 web console tour`: Açıklama; isteğe bağlı.
4. **4 numaralı çerçeve** — **Create**: Projeyi oluşturur ve proje sayfasını açar.

![LAB-06-01 Adım 3: proje Details sekmesi ve Requester](images/LAB-06-01-konsol-08-proje-requester.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `pod-security.kubernetes.io/...` etiketleri: Proje açılır açılmaz OpenShift'in eklediği Pod güvenlik standardı (PSA) etiketleri (M05). Siz yazmadınız.
2. **2 numaralı çerçeve** — **Requester** = projeyi açan kullanıcı. Bu görüntüde `kubeadmin`, çünkü proje `kubeadmin` oturumuyla açıldı; siz `developer` ile açtıysanız `developer` yazar.

**Doğrulama:** Project seçicide ENV-00'da `<kullanıcı-adınız>-dev`, ENV-01'de `lab06-console` seçili.

### Adım 4 — Import YAML ile Deployment oluşturun

1. Üst çubukta **+** → **Import YAML**.
2. Editörün üstünde seçili projenin doğru olduğunu kontrol edin.
3. Aşağıdaki YAML'ı yapıştırın ve **Create**'e basın.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hello-console
  labels:
    app: hello-console
    course-lab: lab-06-01
spec:
  replicas: 1
  selector:
    matchLabels:
      app: hello-console
  template:
    metadata:
      labels:
        app: hello-console
        course-lab: lab-06-01
    spec:
      containers:
      - name: httpd
        image: registry.access.redhat.com/ubi10/httpd-24:10.3
        ports:
        - containerPort: 8080
```

**Açıklama:**

- Bu, M04'te yazdığınız türden düz bir Kubernetes Deployment'ıdır; OpenShift'e özgü hiçbir alan yoktur.
- `metadata.namespace` alanı yazılmadığı için nesne Console'da seçili projeye oluşturulur.
- `course-lab: lab-06-01` etiketi, bu labda oluşturduğunuz her şeyi daha sonra arayıp silmek içindir.
- Image, Red Hat'in kimlik doğrulama istemeyen registry'sindeki UBI 10 tabanlı Apache HTTP Server'dır; root olmayan kullanıcıyla 8080 portunda dinler (M03, M04).
- `Create` sonrasında `would violate PodSecurity "restricted:latest"` ile başlayan sarı bir uyarı görebilirsiniz. Bu bir **hata değildir**; nesne oluşturulur (M05, LAB-05-02). OpenShift Local 5.0.0 provasında aynı YAML `oc apply` ile uygulandığında bu uyarı **görülmedi**.

**CLI karşılığı (ENV-01, VM'de):** YAML'ı `hello-console.yaml` adıyla kaydedip:

```bash
oc apply -f hello-console.yaml
oc rollout status deployment/hello-console --timeout=180s
```

**Açıklama:** `oc apply -f`, **Import YAML → Create** ile aynı API isteğini gönderir. `oc rollout status`, Deployment'ın bütün Pod'ları hazır olana kadar bekler ve sonucu yazar; `--timeout` en fazla ne kadar bekleneceğidir.

![LAB-06-01 Adım 4: YAML'ı oc apply ile uygulamak](images/LAB-06-01-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `deployment.apps/hello-console created`: Nesne oluşturuldu; PodSecurity uyarısı çıkmadı.
2. **2 numaralı çerçeve** — `successfully rolled out`: Pod hazır. Provada image ilk kez çekilirken bu birkaç saniye sürdü.

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 4: Import YAML editörü](images/LAB-06-01-konsol-09-import-yaml.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Project: lab06-console**: Nesnenin oluşturulacağı proje. YAML'da `namespace` olmadığı için bu seçim belirleyicidir; yanlışsa önce buradan düzeltin.
2. **2 numaralı çerçeve** — Editör: YAML'ı buraya yapıştırın. Girintiler bozulmamalı.
3. **3 numaralı çerçeve** — **Create**: Nesneyi oluşturur.

![LAB-06-01 Adım 4: Create sonrası Deployment ayrıntı sayfası](images/LAB-06-01-konsol-10-deployment-olustu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Deployments > Deployment details` ve `hello-console`: Create başarılı oldu, Console sizi yeni nesnenin sayfasına getirdi.
2. **2 numaralı çerçeve** — Sekmeler: **Details**, **YAML**, **ReplicaSets**, **Pods**, **Events**... Adım 6 ve 7'de bunları kullanacaksınız.
3. **3 numaralı çerçeve** — Pod halkası: `1 Pod`; mavi halka Pod'un çalıştığını gösterir. Yanındaki oklar Pod sayısını değiştirir.

> **Prova gözlemi:** Console'dan **Create** sonrasında da PodSecurity uyarısı çıkmadı; sayfa doğrudan Deployment ayrıntısına geçti.

**Doğrulama:** Deployment'ın ayrıntı sayfası açıldı; kırmızı bir hata yok.

### Adım 5 — Topology'de iş yükünü bulun ve ölçekleyin

1. Sol menüden **Workloads → Topology**'ye gidin. (Developer görünümünde: **Topology**.)
2. `hello-console` dairesini bulun. Dairenin çevresindeki halka Pod'ların durumunu renkle gösterir; image ilk kez çekilirken kısa bir süre "bekliyor" rengi görebilirsiniz.
3. Daireye tıklayın. Sağda bir panel açılır. **Details** sekmesinde Pod sayısının yanındaki yukarı oka bir kez tıklayarak Pod sayısını **2**'ye çıkarın.
4. Aynı panelde **Resources** sekmesine geçin: iki Pod'u ve (varsa) Service/Route bölümlerinin boş olduğunu görün.
5. Topology'nin üst kısmındaki **List view** simgesiyle liste görünümüne geçin, sonra **Graph view**'a geri dönün.

**Açıklama:** Topology bir Deployment'ı tek bir daire olarak çizer; Kubernetes'te hazır gelen bir karşılığı yoktur. Paneldeki ok, Deployment'ın `spec.replicas` alanını değiştirir; `oc scale deployment/hello-console --replicas=2` ile aynı API isteğidir. Bu Deployment'ın Service'i ve Route'u olmadığı için Topology'de dış bağlantı simgesi görünmez (LAB-06-05'te göreceksiniz).

**CLI karşılığı (ENV-01, VM'de; Adım 5 ve 6 birlikte):**

```bash
oc scale deployment/hello-console --replicas=2
oc rollout status deployment/hello-console --timeout=120s
oc get deployment hello-console
oc get deployment hello-console -o jsonpath='spec.replicas={.spec.replicas} status.readyReplicas={.status.readyReplicas}{"\n"}'
```

**Açıklama:** `oc scale` Topology'deki yukarı okun yaptığı değişikliği (`spec.replicas`) yapar. Son komut Adım 6'daki YAML sekmesinde bakacağınız iki alanı yan yana yazar: `spec` istenen, `status` gerçekleşen.

![LAB-06-01 Adım 5–6: oc scale ve spec/status karşılaştırması](images/LAB-06-01-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `oc scale ... --replicas=2`: Topology'deki okun CLI karşılığı.
2. **2 numaralı çerçeve** — `hello-console 2/2`: İki Pod istendi, ikisi hazır.
3. **3 numaralı çerçeve** — `spec.replicas=2 status.readyReplicas=2`: YAML sekmesinde göreceğiniz iki alan; istenen ile gerçek durum eşit.

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 5: Topology ve Pod sayısını artırma](images/LAB-06-01-konsol-11-topology-olcekle.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `hello-console` dairesi: Deployment'ın Topology'deki çizimi. Tıklayınca sağda panel açılır.
2. **2 numaralı çerçeve** — **Details** sekmesi: Pod sayısı ve okları bu sekmededir.
3. **3 numaralı çerçeve** — `2 Pods` ve yukarı ok: Oka bir kez tıkladınız; halka iki Pod'u gösteriyor.

![LAB-06-01 Adım 5: Resources sekmesi](images/LAB-06-01-konsol-12-topology-resources.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Pods**: İki Pod, ikisi de `Running`. Adları aynı ReplicaSet önekiyle başlar.
2. **2 numaralı çerçeve** — **Services**: `No Services found`: Bu Deployment'ın Service'i yok.
3. **3 numaralı çerçeve** — **Routes**: `No Routes found`: Dışarıdan erişim adresi yok (LAB-06-05'te oluşacak).

> **Prova gözlemi:** OpenShift Local 5.0.0'da daireye tıklayınca panel **Resources** sekmesiyle açıldı; okları görmek için önce **Details** sekmesine geçmeniz gerekebilir. Panelin üstünde **Health checks** uyarısı da çıktı: container'da canlılık/hazırlık denetimi (probe) olmadığını söyler. Bu labda probe eklemiyoruz; M07'de göreceksiniz.

**Doğrulama:** Dairede `2` Pod; ikisi de çalışıyor.

### Adım 6 — Aynı Deployment'ı başka bir sayfada bulun

1. Sol menüden **Workloads → Deployments**'a gidin ve `hello-console`'a tıklayın.
2. **Details** sekmesinde Pod sayısının `2` olduğunu görün.
3. **YAML** sekmesini açın. `spec:` altındaki `replicas: 2` satırını bulun. Ayrıca `status:` altında `readyReplicas` alanına bakın.
4. YAML'da **hiçbir şeyi değiştirmeden** sayfadan çıkın.
5. **Developer görünümü varsa:** görünüm seçiciden **Developer**'a geçin; **Topology**'de aynı daireyi ve **Project** sayfasında projenizi bulun. Sonra eski görünüme dönün.

**Açıklama:** Topology'deki ok, Deployments sayfası ve YAML aynı API nesnesinin üç farklı penceresidir. YAML'daki `spec` sizin istediğiniz durumu, `status` OpenShift'in gördüğü gerçek durumu gösterir (M04 bildirimsel model).

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 6: YAML sekmesinde spec.replicas](images/LAB-06-01-konsol-13-deployment-yaml-spec.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `spec:` altında `replicas: 2`: Sizin istediğiniz Pod sayısı. Topology'deki ok bu satırı değiştirdi.

![LAB-06-01 Adım 6: YAML sekmesinde status](images/LAB-06-01-konsol-14-deployment-yaml-status.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `securityContext: {}`: Deployment'ın Pod şablonunda güvenlik ayarı boş. Adım 7'de Pod'un YAML'ında bu alanın OpenShift tarafından doldurulduğunu göreceksiniz.
2. **2 numaralı çerçeve** — `status:` altında `replicas: 2`, `readyReplicas: 2`, `availableReplicas: 2`: OpenShift'in gördüğü gerçek durum; istenenle eşit.

> **İpucu:** Editör küçük görünüyorsa editörün üstündeki tam ekran simgesiyle büyütün. Çıkarken **Save**'e basmayın; **Cancel** veya başka bir sayfaya geçmek yeterlidir.

**Doğrulama:** YAML'da `replicas: 2` var.

### Adım 7 — Bir Pod'un Details, YAML, Logs, Events ve Terminal sekmeleri

1. Deployment sayfasında **Pods** sekmesine geçin ve Pod'lardan birine tıklayın (veya **Workloads → Pods**).
2. **Details:** Pod'un hangi **node**'da çalıştığını ve IP adresini bulun.
3. **YAML:** Sayfa içi aramayla (Ctrl+F / Cmd+F) `image:` ve `runAsUser` alanlarını bulun. `runAsUser` değerini not edin.
4. **Logs:** Apache HTTP Server'ın açılış satırlarını görün.
5. **Events:** Pod'un zamanlanması (`Scheduled`), image çekilmesi (`Pulling`/`Pulled`) ve başlatılması (`Created`/`Started`) olaylarını sırasıyla görün.
6. **Terminal:** Açılan kabukta şu komutları çalıştırın:

```bash
id
hostname
```

**Açıklama:**

- Node adı: Sandbox'ta bile Pod'unuzun çalıştığı node'un **adını** görebilirsiniz; ama node'un kendisini (**Compute → Nodes**) göremezsiniz. Bunu LAB-06-04 ve LAB-06-06'da `oc` ile tekrar göreceksiniz.
- `runAsUser`: Manifest'te yazmadığınız bu alanı OpenShift'in güvenlik bağlamı kısıtı (SCC) doldurmuştur; değer projenin UID aralığındandır (M05).
- `id`: Container'ın hangi kullanıcıyla çalıştığını gösterir; `uid=0(root)` **olmamalıdır**.
- `hostname`: Pod'un adını yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc exec` ile, Terminal sekmesindeki `id` ve `hostname` ile aynı komutlar):**

```text
uid=1000650000(1000650000) gid=0(root) groups=0(root),1000650000
hello-console-55d7c496d6-mrz97
```

UID sizde farklı olur: her proje kendi UID aralığını alır.

**CLI karşılığı (ENV-01, VM'de):**

```bash
POD=$(oc get pods -l app=hello-console -o jsonpath='{.items[0].metadata.name}')
echo "$POD"
oc get pod "$POD" -o wide
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc exec "$POD" -- id
oc exec "$POD" -- hostname
oc logs "$POD" | head -n 12
oc get events --field-selector involvedObject.name="$POD" --sort-by=.lastTimestamp
```

**Açıklama:** `POD=$(...)` ilk Pod'un adını değişkene alır. `-o wide` **Details** sekmesindeki node ve IP bilgisini, jsonpath **YAML** sekmesindeki `runAsUser` değerini, `oc exec POD -- KOMUT` **Terminal** sekmesini, `oc logs` **Logs** sekmesini, `oc get events --field-selector involvedObject.name=...` yalnızca bu Pod'un olaylarını (**Events** sekmesi) gösterir. `| head -n 12` logun ilk 12 satırını alır.

![LAB-06-01 Adım 7: Pod'un node'u, runAsUser ve id çıktısı](images/LAB-06-01-adim-7a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Pod adı: Değişken doğru dolmuş; sonraki komutlar bu Pod'a gider.
2. **2 numaralı çerçeve** — `NODE` sütununda `crc` ve Pod IP'si: **Details** sekmesinde göreceğiniz bilgiler. OpenShift Local'da tek node vardır.
3. **3 numaralı çerçeve** — `runAsUser` = `1000650000`: Manifest'te yazmadığınız bu değeri SCC atadı.
4. **4 numaralı çerçeve** — `id` çıktısı: `uid` 3 numaralı çerçevedekiyle aynı sayı ve `0` (root) değil. `gid=0(root)` grubu OpenShift'in rastgele UID'li container'lara verdiği gruptur (M05).
5. **5 numaralı çerçeve** — `hostname` = Pod adı.

![LAB-06-01 Adım 7: Pod logları ve olayları](images/LAB-06-01-adim-7b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `resuming normal operations`: Apache HTTP Server'ın açıldığını söyleyen satır; **Logs** sekmesinde de bunu ararsınız. Üstteki `AH00558` (sunucu adı) ve `AH01909` (sertifika adı) uyarıları bu image'da normaldir, hata değildir.
2. **2 numaralı çerçeve** — `Scheduled ... to crc`: Zamanlayıcı Pod'u `crc` node'una yerleştirdi.
3. **3 numaralı çerçeve** — `Pulled`, `Created`, `Started`: Image hazırdı (`already present on machine`; aynı image ilk Pod için zaten çekilmişti), container oluşturuldu ve başlatıldı.

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 7: Pod sayfasının sekmeleri](images/LAB-06-01-konsol-15-pod-sekmeler.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Sekmeler: **Details**, **Metrics**, **YAML**, **Environment**, **Logs**, **Events**, **Terminal**. Bu adımda beşini sırayla açacaksınız.

![LAB-06-01 Adım 7: Details sekmesinde Pod IP ve Node](images/LAB-06-01-konsol-16-pod-node-ip.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Pod IP**: Pod'un küme içindeki adresi (`10.217.x.x`); her Pod'da farklıdır.
2. **2 numaralı çerçeve** — **Node** = `crc`: Pod'un çalıştığı node. OpenShift Local'da tek node vardır.

![LAB-06-01 Adım 7: Pod YAML'ında runAsUser](images/LAB-06-01-konsol-17-pod-yaml-runasuser.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `nodeName: crc`: Details sekmesindeki node bilgisinin YAML'daki yeri.
2. **2 numaralı çerçeve** — `runAsUser: 1000840000`: Manifest'te yazmadığınız bu değeri SCC atadı. Sayı her projede farklıdır.
3. **3 numaralı çerçeve** — `runAsNonRoot: true` ve `allowPrivilegeEscalation: false`: Container'ın root olamayacağını ve yetki yükseltemeyeceğini söyleyen, yine SCC'nin eklediği alanlar (M05).

![LAB-06-01 Adım 7: Logs sekmesi](images/LAB-06-01-konsol-18-pod-logs.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Container seçici `httpd`: Pod'da birden çok container olsaydı buradan seçerdiniz.
2. **2 numaralı çerçeve** — Son satırlar: `Apache/2.4.63 (Red Hat Enterprise Linux) ... configured` ve `Command line: 'httpd -D FOREGROUND'`: Apache HTTP Server açıldı. Üstteki `AH00558` ve `AH01909` uyarıları bu image'da normaldir.

![LAB-06-01 Adım 7: Events sekmesi](images/LAB-06-01-konsol-19-pod-events.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Add eth0 [10.217.0.87/23] from ovn-kubernetes`: Pod'a ağ arayüzü ve IP verildi.
2. **2 numaralı çerçeve** — `Container image ... already present on machine`: Image node'da zaten vardı (ilk Pod çekmişti); bu yüzden `Pulling` yerine doğrudan bu olay görünür.

![LAB-06-01 Adım 7: Terminal sekmesinde id ve hostname](images/LAB-06-01-konsol-20-pod-terminal.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Terminal** sekmesi: Kabuk container'ın içinde açılır (`sh-5.2$`).
2. **2 numaralı çerçeve** — `id` → `uid=1000840000`: YAML'daki `runAsUser` ile aynı sayı ve `0` (root) değil.
3. **3 numaralı çerçeve** — `hostname` → Pod adı.

> **Prova gözlemi:** Terminal'de `clear` yazınca `sh: clear: command not found` döndü; UBI tabanlı bu image'da `clear` komutu yok. Ekranı temizlemek için Ctrl+L kullanın. Events sekmesi provada 5 olay gösterdi (`Showing 5 events`); ekrana sığmayanları görmek için aşağı kaydırın.

**Doğrulama:** Node adını, `runAsUser` değerini ve `id` çıktısındaki UID'yi not ettiniz; ikisi aynı sayı.

> **Not:** Pod'un **Terminal** sekmesi container'ın içinde çalışır. Üst çubukta bir `>_` (web terminali) simgesi görüyorsanız o ayrı bir özelliktir (Web Terminal Operator); bu labda kullanmıyoruz.

### Adım 8 — Arama, olaylar ve API Explorer

1. **Home → Search** → **Resources** listesinden `Deployment` ve `Pod` seçin → **Label** kutusuna `course-lab=lab-06-01` yazın. Sonuçlarda bir Deployment ve iki Pod görün.
2. **Home → Events**: Projedeki olay akışını görün. Bir Pod'u silerseniz (yapmayın) burada canlı belirirdi.
3. **Home → API Explorer**: Arama kutusuna `Route` yazın, `route.openshift.io` grubundaki `Route` türüne tıklayın. **Schema** sekmesinde `spec.to` alanını bulun.

**Açıklama:** Search, `oc get deployment,pod -l course-lab=lab-06-01` komutunun Console karşılığıdır. API Explorer, `oc api-resources` ve `oc explain route.spec.to` komutlarının grafik karşılığıdır.

![LAB-06-01 Adım 8: Search ve API Explorer'ın CLI karşılıkları](images/LAB-06-01-adim-8.png)

**Görüntüde neye bakmalısınız?** (`oc get deployment,pod -l course-lab=lab-06-01` ve `oc explain route.spec.to | head -n 12`)

1. **1 numaralı çerçeve** — Bir Deployment: Etiketle arama, Search sayfasındaki sonucun aynısı.
2. **2 numaralı çerçeve** — İki Pod: Adım 5'te ölçeklediğiniz iki kopya.
3. **3 numaralı çerçeve** — `GROUP: route.openshift.io`: API Explorer'da bulacağınız grup.
4. **4 numaralı çerçeve** — `FIELD: to <RouteTargetReference>`: **Schema** sekmesinde bakacağınız `spec.to` alanı; açıklaması altta.

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 8: Search filtreleri](images/LAB-06-01-konsol-21-search-filtre.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Resources (2)**: Aranacak türler; `Deployment` ve `Pod` seçili.
2. **2 numaralı çerçeve** — Seçili tür etiketleri: `Deployment`, `Pod`. Birini kaldırmak için yanındaki ×.
3. **3 numaralı çerçeve** — **Label** = `course-lab=lab-06-01`: Etiket süzgeci; `oc get ... -l course-lab=lab-06-01` ile aynı.

![LAB-06-01 Adım 8: Search sonuçları](images/LAB-06-01-konsol-22-search-sonuc.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Bir Deployment: `hello-console`, `2 of 2 pods`, etiketleri ve Pod seçicisi.
2. **2 numaralı çerçeve** — **Pods** bölümü: Aşağı kaydırınca iki Pod listelenir.

![LAB-06-01 Adım 8: API Explorer'da Route türü](images/LAB-06-01-konsol-23-api-explorer.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Route` - `route.openshift.io` - `v1` - `true` (namespace'li): Tıklayacağınız satır. Arama `Route` kelimesini içeren 13 tür getirir; doğru olanı **Group** sütunundan ayırt edin.

![LAB-06-01 Adım 8: Route Schema sekmesinde spec.to](images/LAB-06-01-konsol-24-route-schema.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `to` (`object – required`): Route'un trafiği göndereceği hedef; yalnızca Service olabilir. `oc explain route.spec.to` ile aynı açıklama.

> **Prova gözlemi:** API Explorer'da `Route` araması `route.openshift.io/Route`'un yanında Gateway API türlerini de (`gateway.networking.k8s.io` grubunda `HTTPRoute`, `GRPCRoute`, `TLSRoute`) listeledi. Bunlar OpenShift 5.0'da hazır gelen Kubernetes Gateway API'sidir; M11'de ele alınır. Schema'da `spec`'e girmek için `spec` satırındaki **View details** bağlantısını kullanın.

**Doğrulama:** Search 1 Deployment + 2 Pod gösterdi; API Explorer'da `route.openshift.io` grubunu buldunuz.

### Adım 9 — Kullanıcı tercihleri

1. Kullanıcı adınız → **User preferences**.
2. **General** bölümünde açılışta gelecek varsayılan projeyi ve temayı, **Language** bölümünde dili görün.
3. Hiçbir ayarı değiştirmeden çıkın (isterseniz temayı değiştirip geri alabilirsiniz).

**Açıklama:** Tercihler kullanıcıya özeldir ve cluster'ı etkilemez. OpenShift 5.0'da her sayfada yüksek kontrast kipi de vardır. Bölüm adları sürüme göre farklı olabilir (doğrulanmalı).

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 9: User preferences](images/LAB-06-01-konsol-25-tercihler.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **General**: Seçili bölüm.
2. **2 numaralı çerçeve** — Diğer bölümler: **Language** (dil), **Notifications**, **Applications**.
3. **3 numaralı çerçeve** — **Project** = `Last viewed`: Açılışta gelecek varsayılan proje. Üstte kalan **Color scheme** (tema) ve **Contrast mode** (yüksek kontrast) de bu bölümdedir.

> **Prova gözlemi:** OpenShift Local 5.0.0'da **General** bölümünde sırasıyla **Color scheme, Contrast mode, Search (exact string match), Lightspeed, Project, Topology, Create/Edit resource method** alanları vardı. Sayfanın üstünde "Any changes will be autosaved" yazar: değiştirdiğiniz her ayar hemen kaydedilir.

**Doğrulama:** Tercihler sayfasını buldunuz.

### Adım 10 — (İsteğe bağlı, yalnızca ENV-01) Developer görünümünü açıp kapatmak

> **Uyarı — Cluster ayarı:** Bu adım bütün cluster'ın Console ayarını değiştirir ve `kubeadmin` (cluster-admin) ister. Yalnızca **kendi** OpenShift Local'ınızda yapın, sonunda geri alın. Sandbox'ta yapamazsınız; denemeyin. Sınıfta bu adım genellikle eğitmen demosu olarak gösterilir.

VM'de:

```bash
oc config use-context crc-admin
oc whoami
oc patch console.operator.openshift.io/cluster --type=merge -p '{"spec":{"customization":{"perspectives":[{"id":"dev","visibility":{"state":"Enabled"}}]}}}'
oc get console.operator.openshift.io/cluster -o jsonpath='{.spec.customization.perspectives}{"\n"}'
```

**Açıklama:**

- `oc config use-context crc-admin` ve `oc whoami`: `kubeadmin`'e geçtiğinizi doğrular.
- `oc patch ...`: Console Operator'ın cluster yapılandırmasında Developer görünümünü (`id: dev`) görünür yapar (ders notu 5.1.2). Aynı ayar Console'da **Administration → Cluster Settings → Configuration → Console (`operator.openshift.io`) → Actions → Customize → General → Perspectives** yolundadır.
- `oc get ... -o jsonpath=...`: Ayarın yazıldığını gösterir.

Console Operator, Console Pod'unu yeniden başlatır; provada yeni Pod yaklaşık 15 saniyede hazır oldu. Bunu VM'de izlemek isterseniz:

```bash
oc rollout status deployment/console -n openshift-console --timeout=600s
oc get pods -n openshift-console -l app=console
```

**Açıklama:** İlk komut yeni Console Pod'u hazır olana kadar bekler; ikincisi eski Pod'un `Terminating`, yenisinin `Running` olduğunu gösterir. İki komut da yalnızca okur.

Console Pod'u yeniden başladıktan sonra tarayıcıda sayfayı yenileyin: sol üstte bir görünüm seçici ve içinde **Developer** belirmelidir. Developer görünümünde **+Add**, **Topology** ve **Project** sayfalarını gezin; Adım 6'nın 5. maddesini yapın.

Geri almak için:

```bash
oc patch console.operator.openshift.io/cluster --type=merge -p '{"spec":{"customization":{"perspectives":[{"id":"dev","visibility":{"state":"Disabled"}}]}}}'
oc config use-context crc-developer
oc whoami
```

**Açıklama:** İlk komut Developer görünümünü yeniden gizler; son iki komut günlük kullanıcıya döndüğünüzü doğrular.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; patch ve get):**

```text
console.operator.openshift.io/cluster patched
[{"id":"dev","visibility":{"state":"Enabled"}}]
```

![LAB-06-01 Adım 10: Developer görünümünü açmak](images/LAB-06-01-adim-10a.png)

**Görüntüde neye bakmalısınız?** (Görüntüde patch'ten önce bir `oc get` daha var: başlangıç değerini görmek için.)

1. **1 numaralı çerçeve** — `kubeadmin`: Cluster ayarını yalnızca cluster-admin değiştirebilir.
2. **2 numaralı çerçeve** — Başlangıç değeri `"state":"Disabled"`: OpenShift Local 5.0.0'da bu ayar baştan açıkça `Disabled` yazılıdır. Geri alma adımı ayarı tam olarak bu değere döndürür.
3. **3 numaralı çerçeve** — `patched`: Değişiklik kabul edildi.
4. **4 numaralı çerçeve** — `"state":"Enabled"`: Ayar yazıldı.

![LAB-06-01 Adım 10: Console Pod'unun yeniden başlaması](images/LAB-06-01-adim-10b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `successfully rolled out`: Yeni Console Pod'u hazır.
2. **2 numaralı çerçeve** — Eski Pod `Terminating`: Operator, yeni ayarla yeni bir Pod açıp eskisini kapatıyor.
3. **3 numaralı çerçeve** — `state: Enabled`: Operator ayarı Console'un kendi yapılandırmasına (`console-config` ConfigMap'i) işledi. (Bu komut yalnızca gözlem içindir; labda zorunlu değil.)

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Adım 10: sol üstte beliren görünüm seçici](images/LAB-06-01-konsol-29-gorunum-secici.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Görünüm seçici: `Enabled` sonrasında sol menünün üstünde açılır liste olarak belirdi; içinde o an seçili görünüm (**Core platform**) yazar.
2. **2 numaralı çerçeve** — Seçenekler: **Core platform** ve **Developer**. Developer'ı seçin.

![LAB-06-01 Adım 10: Developer görünümünün menüsü](images/LAB-06-01-konsol-30-developer-gorunumu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Seçili görünüm: **Developer**.
2. **2 numaralı çerçeve** — **+Add** ve **Topology**: Developer görünümünün ilk iki sayfası.
3. **3 numaralı çerçeve** — **Builds**, **Helm**, **Project**: Geliştiriciye yönelik diğer sayfalar.

> **Prova gözlemi:** Developer görünümüne ilk geçişte **Welcome to the Developer Perspective** penceresi açıldı (**Launch tour** / **Skip tour**). Ayar değiştikten sonra Console Pod'u yeniden başladığı için tarayıcıdaki oturum geçersiz oldu: sayfa önce "Unable to connect to the server", ardından "Authentication error" gösterdi. Console adresini yeniden açıp giriş yapınca düzeldi. Geri alma (`Disabled`) sonrasında da Console yeniden başlar ve yeniden giriş istenir; görünüm seçici kaybolur.

![LAB-06-01 Adım 10: geri alma](images/LAB-06-01-adim-10c.png)

**Görüntüde neye bakmalısınız?** (Görüntüde geri alma komutları ile birlikte isteğe bağlı `oc rollout status` ve `oc get` da var.)

1. **1 numaralı çerçeve** — `Disabled` ile patch: Ayarı başlangıç değerine döndüren komut.
2. **2 numaralı çerçeve** — Console Pod'u bir kez daha yeniden başladı (provada yine ~15 saniye).
3. **3 numaralı çerçeve** — `"state":"Disabled"`: Ayar başlangıçtaki değerle aynı.
4. **4 numaralı çerçeve** — `developer`: Günlük kullanıcıya döndünüz.

> **Uyarı — Etkin proje sıfırlanır:** `oc config use-context crc-developer` sizi `crc-developer` bağlamına götürür; bu bağlamda proje seçili değildir (`oc new-project` sizi ayrı bir bağlama geçirmişti). Bu labın temizliğini VM'den yapacaksanız önce `oc project lab06-console` çalıştırın; aksi hâlde `oc delete deployment hello-console` komutu `default` projesinde çalışmaya çalışır ve `Forbidden` alırsınız (provada görüldü).

**Doğrulama:** Developer görünümü açıkken göründü, geri aldıktan sonra kayboldu (sayfa yenilendikten sonra); `oc whoami` → `developer`.

---

## Doğrulama

| Kontrol | Nerede | Beklenen |
|---|---|---|
| Sürüm | **?** → **About** | 4.19 veya üzeri (4.22.x / 5.0.x beklenir) |
| Menü | Sol menü | **Compute** görünmüyor (`developer`) |
| Deployment | **Workloads → Topology** | `hello-console` dairesi, 2 Pod |
| Aynı nesne | **Workloads → Deployments → hello-console → YAML** | `replicas: 2` |
| Pod ayrıntısı | Pod → Details / YAML | Node adı ve `runAsUser` bulundu |
| Log ve olay | Pod → Logs / Events | Apache açılış satırları; `Scheduled`, `Pulled`, `Started` |
| Kullanıcı | Pod → Terminal → `id` | `uid=0` değil; `runAsUser` ile aynı |
| Arama | **Home → Search**, `course-lab=lab-06-01` | 1 Deployment, 2 Pod |

Öğrenci, eğitmene (veya kendine) şu soruyu yanıtlayabilmelidir: "`hello-console`'un loglarını, son olaylarını ve YAML'ını Console'da nereden bulursunuz? Topology'deki daire ile **Workloads → Deployments** sayfası aynı nesne mi?"

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Deployment oluştu ama Topology boş | Topology'de başka bir proje seçili | Project seçicide doğru projeyi seçin |
| Import YAML: `namespaces "..." is forbidden` veya `projects.project.openshift.io is forbidden` | Seçili proje sizin değil veya **All Projects** seçili | Kendi projenizi seçip tekrar deneyin |
| `AlreadyExists` | Önceki denemeden kalan `hello-console` | Önce eskisini silin (Temizlik) |
| Pod `ImagePullBackOff` | `registry.access.redhat.com`'a erişim sorunu veya image adı yanlış | Pod → Events'te mesajı okuyun; image adını kontrol edin |
| Pod `CrashLoopBackOff`, logda "CPU does not support x86-64-v3" benzeri bir satır (metin doğrulanmalı) | UBI 10, x86-64-v3 işlemci ister; eski işlemcili bir node | Image'ı `registry.access.redhat.com/ubi9/httpd-24:9.8` yapın (`versions.yaml` yedek image) |
| Sarı `would violate PodSecurity` uyarısı | Manifest'te güvenlik alanları yok | Hata değil; nesne oluşturuldu |
| Terminal sekmesi açılmıyor | Pod henüz `Running` değil veya `pods/exec` yetkisi yok | Pod'un `Running` olmasını bekleyin; kendi projenizde olduğunuzu kontrol edin |
| **Home → Overview** veya **Metrics** boş (ENV-01) | OpenShift Local'da izleme kapalı | Beklenen |
| Sandbox'ta "exceeded quota" | Projede eski uygulamalar kotayı dolduruyor | Kullanmadığınız Deployment'ları silin |
| Adım 10: `Forbidden` | `developer` bağlamındasınız | `oc config use-context crc-admin`; Sandbox'ta yapılamaz |

## Temizlik

> **Uyarı (yıkıcı işlem):** Silmeden önce Project seçicide doğru projenin seçili olduğunu kontrol edin.

**ENV-00 ve ENV-01:**

1. **Workloads → Deployments → hello-console** → sağdaki **Actions** (veya satırdaki üç nokta) → **Delete Deployment** → onaylayın. Bağımlı nesnelerin (ReplicaSet, Pod) de silinmesi seçeneği işaretliyse bırakın.
2. **Home → Search**'te `course-lab=lab-06-01` etiketiyle `Deployment`, `ReplicaSet` ve `Pod` arayın; sonuç kalmadığını görün (Pod'ların silinmesi birkaç saniye sürebilir).

**Yalnızca ENV-01:**

3. **Home → Projects** → `lab06-console` satırındaki üç nokta → **Delete Project** → proje adını yazarak onaylayın.
4. Adım 10'u yaptıysanız Developer görünümünü geri aldığınızı (`Disabled`) ve VM'de `oc whoami` çıktısının `developer` olduğunu kontrol edin.

**CLI karşılığı (ENV-01, VM'de):**

```bash
oc project lab06-console
oc project -q
oc delete deployment hello-console
oc get deployment,replicaset,pod -l course-lab=lab-06-01
oc delete project lab06-console
oc get projects
```

**Açıklama:** `oc project lab06-console` doğru projeyi seçer, `oc project -q` bunu doğrular. `oc delete deployment` Deployment'ı siler; ReplicaSet ve Pod'lar sahiplerine bağlı oldukları için onlar da silinir (çöp toplama). `oc get ... -l` hiçbir şey kalmadığını, `oc delete project` ve `oc get projects` projenin gittiğini gösterir.

![LAB-06-01 Temizlik: CLI ile silme ve doğrulama](images/LAB-06-01-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `lab06-console`: Silmeden önce doğru projedesiniz.
2. **2 numaralı çerçeve** — `deleted from lab06-console namespace`: `oc` 5.0 silme mesajında projeyi de yazar.
3. **3 numaralı çerçeve** — `No resources found`: Deployment ile birlikte ReplicaSet ve Pod'lar da gitti.
4. **4 numaralı çerçeve** — Silinen projeyi okumaya çalışınca `Forbidden` (NotFound değil): Proje yok ve `developer` artık onu göremiyor. Beklenen davranış budur.
5. **5 numaralı çerçeve** — `No resources found`: `developer`'ın hiç projesi kalmadı.

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile):**

![LAB-06-01 Temizlik: Actions menüsünde Delete Deployment](images/LAB-06-01-konsol-26-delete-deployment-menu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Delete Deployment**: **Actions** menüsünün en altında; menü uzunsa aşağı kaydırın.

![LAB-06-01 Temizlik: Delete Deployment onayı](images/LAB-06-01-konsol-27-delete-deployment-onay.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Silinecek nesne ve proje: `hello-console`, `lab06-console`. **Delete dependent objects** işaretli kalsın; ReplicaSet ve Pod'lar da silinir.
2. **2 numaralı çerçeve** — **Delete**: Silmeyi onaylar.

![LAB-06-01 Temizlik: Delete Project onayı](images/LAB-06-01-konsol-28-delete-project-onay.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Uyarı: İşlem geri alınamaz; projedeki her şey silinir.
2. **2 numaralı çerçeve** — Onay kutusu: Projenin adını (`lab06-console`) aynen yazmadan **Delete** etkinleşmez.
3. **3 numaralı çerçeve** — **Delete**: Projeyi siler. Proje birkaç saniye `Terminating` görünebilir.

**ENV-00:** Projenizi **silmeyin**; Sandbox size bir tane verir.

**Temizliği doğrulama:** Search sonuç döndürmüyor; ENV-01'de **Home → Projects** listesinde `lab06-console` yok (silinirken kısa bir süre `Terminating` görünebilir).

## Challenge

1. Topology'den `hello-console`'u 3 Pod'a çıkarın, ardından Pod'lardan birini **Workloads → Pods** sayfasından silin. Ne oluyor? Hangi Console sayfasında, hangi olaylarla görüyorsunuz? M04'teki hangi kavramla açıklarsınız?
2. Deployment'ın YAML sekmesinde image etiketini var olmayan bir değerle (ör. `10.3-yok`) değiştirip kaydedin. Topology'de, Pod sayfasında ve Events'te ne görüyorsunuz? Sonra geri alın.
3. **Home → Search**'te etiketiyle bulduğunuz nesnelerin listesine `ReplicaSet` türünü de ekleyin. Kaç ReplicaSet var? Challenge 2'den sonra sayı neden değişti?

**İpucu 1:** Kendini onarma (self-healing), ReplicaSet. **İpucu 2:** `ImagePullBackOff`; yuvarlanan güncelleme eski Pod'ları hemen silmez. **İpucu 3:** Her şablon değişikliği yeni bir ReplicaSet üretir.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~7 dk, Adım 4 ~3 dk, Adım 5–6 ~5 dk, Adım 7 ~5 dk, Adım 8–9 ~4 dk, temizlik ~3 dk. Adım 10 genellikle eğitmen demosu olarak (ENV-01, `kubeadmin`) ~5 dk.
- **Önemli değişiklik:** Öğrencilerin izlediği eski videolar ve kitaplar "Developer perspektifine geçin, +Add'e tıklayın" der. 4.19'dan beri bu görünüm varsayılan olarak kapalıdır. Sınıfta önce birleşik görünümdeki yolu (**Workloads → Topology**, **Ecosystem → Software Catalog**) gösterin; Sandbox'ta görünüm seçici varsa ikisini birlikte gösterin.
- **Vurgulanacak noktalar:** (1) Project seçici her şeydir. (2) Topology, Deployments sayfası ve YAML aynı nesnedir; Console bir API istemcisidir. (3) Node adını görmek ile node'u görmek farklıdır.
- **Sınıfa sorular:** "Topology'deki oka bastığınızda arka planda hangi alan değişti?" (`spec.replicas`). "Sol menüde neden **Compute** yok?" (yetki; cluster kapsamlı kaynak).
- **Takılma noktaları:** ENV-01'de Firefox proxy ayarında "Proxy DNS when using SOCKS v5" işaretlenmemişse adlar çözülmez. Sandbox'ta eski M04/M05 kalıntıları kotayı doldurmuş olabilir. Bazı öğrenciler Import YAML'da **All Projects** seçiliyken oluşturmaya çalışır.
- **Sınıf ortamı:** Her öğrenci kendi projesinde çalışır; çakışma yoktur. Adım 10'u öğrencilere yaptıracaksanız yalnızca kendi OpenShift Local'ı olanlara ve geri alma adımını birlikte yaparak.
- Ayrıntılı zaman planı ve demo: `instructor/notes.md`, `instructor/demo-script.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): kısmen. Console adımlarının CLI karşılıkları (proje, `oc apply`, ölçekleme, Pod ayrıntısı, log, olay, `exec`, etiketle arama, `oc explain`), Adım 10 (aç, izle, geri al) ve temizlik geçti. Console ekranları (Adım 1–9, temizlik) Mac'teki tarayıcıdan tünelle `kubeadmin` oturumuyla prova edildi; numaralı çerçeveli görüntüler `images/LAB-06-01-konsol-*.png`. Adım 10'un Console görüntüleri de alındı (görünüm seçici, Developer menüsü). `developer` oturumuyla Console turu henüz yapılmadı |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` (Adım 10: `kubeadmin`) |
| Ürün sürümleri | OpenShift 5.0.0, `ubi10/httpd-24:10.3` (Apache/2.4.63) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-06-01-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Menü yolları ve üst çubuk öğeleri `openshift/console` kaynak kodundan (`release-4.22`, `release-5.0`) doğrulandı; Developer görünümünü açma prosedürü `openshift-docs` (`enabling-developer-perspective-web-console.adoc`) ile aynı |
| Provada kapanan maddeler | httpd-24 logunun açılış satırları (`resuming normal operations`); Adım 10'da başlangıç değeri `Disabled`, patch sonrası Console Pod'unun ~15 sn'de yenilenmesi ve geri almanın aynı değere dönmesi; `oc apply` ile PodSecurity uyarısının çıkmaması; `use-context crc-developer` sonrası etkin projenin sıfırlanması |
| Açık engeller | Doğrulanmalı (Console, tarayıcı gerekir): Sandbox'taki sürüm ve görünüm seçici; Topology panelindeki sekme adları ve ölçekleme okunun yeri; **User preferences** bölüm adları; silme menü adları; `Disabled` sonrası görünüm seçicinin gerçekten kaybolması; ENV-01'de **Home → Overview** / **Metrics** görünümü |

## Kaynaklar

- Birleşik görünüm ve Developer görünümünü açma: `openshift/openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`, `snippets/snip-unified-perspective-web-console.adoc`, `modules/enabling-developer-perspective-web-console.adoc` — 2026-12-08
- Topology görünümü: aynı dallar, `modules/odc-viewing-application-topology.adoc` — 2026-12-08
- Menü yapısı ve üst çubuk: <https://github.com/openshift/console/tree/release-5.0/frontend/packages/dev-console>, <https://github.com/openshift/console/blob/release-5.0/frontend/public/components/masthead/masthead-toolbar.tsx> — 2026-12-08
- Projeyi Console'dan oluşturma: `modules/creating-a-project-using-the-web-console.adoc` — 2026-12-08
- `ubi10/httpd-24:10.3` ve UBI 9 yedeği: `versions.yaml` → `m04_lab_images` — 2026-12-07
