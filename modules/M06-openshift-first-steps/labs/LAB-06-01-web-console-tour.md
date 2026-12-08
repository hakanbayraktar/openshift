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
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Console Mac'ten SOCKS tüneliyle açılır (kılavuz G.5). `developer`'ın hazır projesi yoktur; Adım 3'te Console'dan `lab06-console` projesini oluşturursunuz. İzleme kapalı olduğu için **Home → Overview** ve **Metrics** sekmeleri boş veya yok olabilir. Adımlar GCP VM'de prova edilecek. |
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

> **Not — Menü adları:** Aşağıdaki menü yolları OpenShift 4.22 ve 5.0'ın Web Console kaynak kodundan doğrulanmıştır. Sandbox'ta yönetici Developer görünümünü açmış olabilir; görünüm seçici varsa her adımda verilen "Developer görünümünde" yolunu da deneyebilirsiniz. Bir menüyü bulamazsanız bulduğunuz yolu `instructor/field-notes.md` için not edin.

---

## Adımlar

### Adım 1 — Console'u açın ve sürümü not edin

1. **ENV-00:** <https://developers.redhat.com/developer-sandbox> → OpenShift kartında **Launch**. **ENV-01:** Tüneli kullanan tarayıcıda `https://console-openshift-console.apps-crc.testing`, `developer` / `developer` ile giriş.
2. İlk girişte bir karşılama veya **Guided tour** penceresi açılabilir. Turu şimdi izleyebilir veya kapatabilirsiniz; sonra **?** menüsünden yeniden açılabilir (varsa).
3. Üst çubukta **?** (yardım) → **About**'a tıklayın. Açılan pencerede OpenShift sürümünü ve Kubernetes sürümünü okuyun.

**Açıklama:** Sandbox'ın hangi OpenShift sürümünü çalıştırdığı bu kursta doğrulanmamıştır; **About** penceresi bunu öğrenmenin en kolay yoludur. Sürüm 4.19 veya üzerindeyse görünümler birleşiktir.

**Doğrulama:** Sürümü not ettiniz (ör. `5.0.x` veya `4.22.x`).

### Adım 2 — Üst çubuğu ve sol menüyü tanıyın

1. Üst çubuktaki **+** simgesine tıklayın: **Import YAML**, **Import from Git**, **Container images** seçeneklerini görün. Hiçbirini seçmeden kapatın.
2. **?** menüsünü açın: **Quick starts**, **Documentation**, **Command line tools** satırlarını bulun. LAB-06-02'de `oc`'u **Command line tools**'tan indireceksiniz.
3. Sağ üstte kullanıcı adınıza tıklayın: **Copy login command**, **User preferences**, **Log out**. Şimdi hiçbirine tıklamayın.
4. Sol menüdeki bölüm başlıklarını yukarıdan aşağı okuyun ve hangilerinin **göründüğünü** aşağıdaki tabloya işaretleyin.

| Bölüm | Görünüyor mu? (ENV-00 / ENV-01 `developer`) |
|---|---|
| Home | |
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
- `Create` sonrasında `would violate PodSecurity "restricted:latest"` ile başlayan sarı bir uyarı görebilirsiniz. Bu bir **hata değildir**; nesne oluşturulur (M05, LAB-05-02).

**Doğrulama:** Deployment'ın ayrıntı sayfası açıldı; kırmızı bir hata yok.

### Adım 5 — Topology'de iş yükünü bulun ve ölçekleyin

1. Sol menüden **Workloads → Topology**'ye gidin. (Developer görünümünde: **Topology**.)
2. `hello-console` dairesini bulun. Dairenin çevresindeki halka Pod'ların durumunu renkle gösterir; image ilk kez çekilirken kısa bir süre "bekliyor" rengi görebilirsiniz.
3. Daireye tıklayın. Sağda bir panel açılır. **Details** sekmesinde Pod sayısının yanındaki yukarı oka bir kez tıklayarak Pod sayısını **2**'ye çıkarın.
4. Aynı panelde **Resources** sekmesine geçin: iki Pod'u ve (varsa) Service/Route bölümlerinin boş olduğunu görün.
5. Topology'nin üst kısmındaki **List view** simgesiyle liste görünümüne geçin, sonra **Graph view**'a geri dönün.

**Açıklama:** Topology bir Deployment'ı tek bir daire olarak çizer; Kubernetes'te hazır gelen bir karşılığı yoktur. Paneldeki ok, Deployment'ın `spec.replicas` alanını değiştirir; `oc scale deployment/hello-console --replicas=2` ile aynı API isteğidir. Bu Deployment'ın Service'i ve Route'u olmadığı için Topology'de dış bağlantı simgesi görünmez (LAB-06-05'te göreceksiniz).

**Doğrulama:** Dairede `2` Pod; ikisi de çalışıyor.

### Adım 6 — Aynı Deployment'ı başka bir sayfada bulun

1. Sol menüden **Workloads → Deployments**'a gidin ve `hello-console`'a tıklayın.
2. **Details** sekmesinde Pod sayısının `2` olduğunu görün.
3. **YAML** sekmesini açın. `spec:` altındaki `replicas: 2` satırını bulun. Ayrıca `status:` altında `readyReplicas` alanına bakın.
4. YAML'da **hiçbir şeyi değiştirmeden** sayfadan çıkın.
5. **Developer görünümü varsa:** görünüm seçiciden **Developer**'a geçin; **Topology**'de aynı daireyi ve **Project** sayfasında projenizi bulun. Sonra eski görünüme dönün.

**Açıklama:** Topology'deki ok, Deployments sayfası ve YAML aynı API nesnesinin üç farklı penceresidir. YAML'daki `spec` sizin istediğiniz durumu, `status` OpenShift'in gördüğü gerçek durumu gösterir (M04 bildirimsel model).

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

**Örnek çıktı (Terminal):**

```text
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
hello-console-6d8f9c7b5d-x2kqp
```

**Doğrulama:** Node adını, `runAsUser` değerini ve `id` çıktısındaki UID'yi not ettiniz; ikisi aynı sayı.

> **Not:** Pod'un **Terminal** sekmesi container'ın içinde çalışır. Üst çubukta bir `>_` (web terminali) simgesi görüyorsanız o ayrı bir özelliktir (Web Terminal Operator); bu labda kullanmıyoruz.

### Adım 8 — Arama, olaylar ve API Explorer

1. **Home → Search** → **Resources** listesinden `Deployment` ve `Pod` seçin → **Label** kutusuna `course-lab=lab-06-01` yazın. Sonuçlarda bir Deployment ve iki Pod görün.
2. **Home → Events**: Projedeki olay akışını görün. Bir Pod'u silerseniz (yapmayın) burada canlı belirirdi.
3. **Home → API Explorer**: Arama kutusuna `Route` yazın, `route.openshift.io` grubundaki `Route` türüne tıklayın. **Schema** sekmesinde `spec.to` alanını bulun.

**Açıklama:** Search, `oc get deployment,pod -l course-lab=lab-06-01` komutunun Console karşılığıdır. API Explorer, `oc api-resources` ve `oc explain route.spec.to` komutlarının grafik karşılığıdır.

**Doğrulama:** Search 1 Deployment + 2 Pod gösterdi; API Explorer'da `route.openshift.io` grubunu buldunuz.

### Adım 9 — Kullanıcı tercihleri

1. Kullanıcı adınız → **User preferences**.
2. **General** bölümünde açılışta gelecek varsayılan projeyi ve temayı, **Language** bölümünde dili görün.
3. Hiçbir ayarı değiştirmeden çıkın (isterseniz temayı değiştirip geri alabilirsiniz).

**Açıklama:** Tercihler kullanıcıya özeldir ve cluster'ı etkilemez. OpenShift 5.0'da her sayfada yüksek kontrast kipi de vardır. Bölüm adları sürüme göre farklı olabilir (doğrulanmalı).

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

Birkaç dakika sonra (Console Pod'u yeniden başladıktan sonra) tarayıcıda sayfayı yenileyin: sol üstte bir görünüm seçici ve içinde **Developer** belirmelidir. Developer görünümünde **+Add**, **Topology** ve **Project** sayfalarını gezin; Adım 6'nın 5. maddesini yapın.

Geri almak için:

```bash
oc patch console.operator.openshift.io/cluster --type=merge -p '{"spec":{"customization":{"perspectives":[{"id":"dev","visibility":{"state":"Disabled"}}]}}}'
oc config use-context crc-developer
oc whoami
```

**Açıklama:** İlk komut Developer görünümünü yeniden gizler; son iki komut günlük kullanıcıya döndüğünüzü doğrular.

**Örnek çıktı (ilk patch ve get):**

```text
console.operator.openshift.io/cluster patched
[{"id":"dev","visibility":{"state":"Enabled"}}]
```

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
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.65.0 / OpenShift 5.0.0) |
| Ürün sürümleri | OpenShift 5.0 ve 4.22 (hedef), `ubi10/httpd-24:10.3` |
| Kanıt | — (`evidence/LAB-06-01/` henüz yok) |
| Statik kontrol | Menü yolları ve üst çubuk öğeleri `openshift/console` kaynak kodundan (`release-4.22`, `release-5.0`) doğrulandı; Developer görünümünü açma prosedürü `openshift-docs` (`enabling-developer-perspective-web-console.adoc`) ile aynı. YAML `kubectl --dry-run` ile denenmedi |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: Sandbox'taki sürüm ve görünüm seçici; Topology panelindeki sekme adları ve ölçekleme okunun yeri; **User preferences** bölüm adları; silme menü adları; httpd-24 logunun açılış satırları; Adım 10'da `Disabled` değerinin görünümü gizlemesi ve Console Pod'unun yeniden başlama süresi |

## Kaynaklar

- Birleşik görünüm ve Developer görünümünü açma: `openshift/openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`, `snippets/snip-unified-perspective-web-console.adoc`, `modules/enabling-developer-perspective-web-console.adoc` — 2026-12-08
- Topology görünümü: aynı dallar, `modules/odc-viewing-application-topology.adoc` — 2026-12-08
- Menü yapısı ve üst çubuk: <https://github.com/openshift/console/tree/release-5.0/frontend/packages/dev-console>, <https://github.com/openshift/console/blob/release-5.0/frontend/public/components/masthead/masthead-toolbar.tsx> — 2026-12-08
- Projeyi Console'dan oluşturma: `modules/creating-a-project-using-the-web-console.adoc` — 2026-12-08
- `ubi10/httpd-24:10.3` ve UBI 9 yedeği: `versions.yaml` → `m04_lab_images` — 2026-12-07
