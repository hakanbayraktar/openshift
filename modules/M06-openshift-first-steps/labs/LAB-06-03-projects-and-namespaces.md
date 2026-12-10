# LAB-06-03 — Project ve Namespace

Bu labda Project ile Namespace'in aynı nesnenin iki görünümü olduğunu kendi gözünüzle görür, projeler arasında geçiş yapar, (izniniz varsa) proje oluşturur ve siler, bir projede kimin hangi rolle çalıştığını rol bağlamalarından okursunuz. Sandbox'ta proje oluşturma denemesinin sonucunu yorumlar, OpenShift Local'da tam akışı uygularsınız.

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox (Yol A: proje oluşturma kısıtlı, mevcut projede gözlem) · ENV-01 OpenShift Local (Yol B: tam akış; GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer. ENV-01'de `developer` kullanıcısının `self-provisioner` rolü (varsayılan). İsteğe bağlı Adım B7 `kubeadmin` ile yalnızca okuma |
| **Öğrenci başına ortam** | Kendi Sandbox'ı ve/veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `oc project`, `oc projects` ve `oc project AD` ile etkin projeyi **görebilecek** ve **değiştirebileceksiniz**.
- `oc get project` ile `oc get namespace` çıktılarını **karşılaştırabilecek** ve farkı (API grubu, listeleme yetkisi, annotation'lar) **açıklayabileceksiniz**.
- `oc new-project` ile proje **oluşturabilecek** (ENV-01) veya neden oluşturamadığınızı `oc auth can-i` ile **kanıtlayabileceksiniz** (ENV-00).
- Bir projedeki rol bağlamalarını okuyup kimin `admin`, `edit` veya `view` olduğunu **söyleyebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** ~18 dk · **Temizlik:** 3 dk · challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir. Zaman daralırsa Yol B'nin Adım B7'si atlanabilir.

## Ön Koşullar

- [ ] Ders notunun 5.4 bölümünü (Project ve Namespace, rollere giriş) okudunuz.
- [ ] LAB-06-02: `oc` kurulu ve girişlisiniz.
- [ ] Ön kontrol:

```bash
oc whoami
oc whoami --show-server
oc project
```

**Açıklama:** Kim olduğunuzu, hangi cluster'da ve hangi projede olduğunuzu doğrular. ENV-01'de `oc whoami` çıktısı `developer` olmalıdır (`kubeadmin` değil). `developer`'ın hiç projesi yoksa `oc project` şu mesajı verir; bu Yol B'de beklenir: `No project has been set. Pass a project name to make that the default.` (OpenShift Local 5.0.0 provası).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Tek proje (`<kullanıcı-adınız>-dev`). Yeni proje oluşturmanın reddedilmesi beklenir; gerçek sonuç ve hata metni doğrulanmalı. Projeyi silmeye çalışmayın. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Tam akış. `lab06-a` ve `lab06-b` projeleri oluşturulup labın sonunda silinir. Yol B VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Aynı. |

## Senaryo

Yeni bir ekibe katıldığınızda size "projen hazır" denir. Ama proje nedir, Kubernetes'teki namespace ile aynı şey mi, kendiniz açabilir misiniz, içinde kim ne yapabilir? Bu labda bu soruların yanıtlarını iki farklı ortamda, iki farklı yetki düzeyinde bulacaksınız.

```mermaid
flowchart LR
    U["developer / Sandbox kullanıcısı"] -->|"oc new-project"| PR["ProjectRequest<br/>project.openshift.io"]
    PR -->|"proje şablonu"| NS["Namespace + annotation'lar<br/>(display-name, requester)"]
    PR -->|"otomatik"| RB["RoleBinding admin<br/>→ talep eden kullanıcı"]
    U -.->|"oc create namespace"| X["Forbidden<br/>(cluster kapsamlı yetki yok)"]
```

Oluşturulacaklar: ENV-01'de `lab06-a` ve `lab06-b` projeleri (temizlikte silinir). ENV-00'da hiçbir nesne oluşturulmaz.

---

## Yol A — ENV-00: Developer Sandbox

### Adım A1 — Projelerinizi görün

```bash
oc projects
oc project
oc project -q
```

**Açıklama:** `oc projects` erişebildiğiniz projeleri listeler ve etkin olanı `*` ile işaretler. `oc project` etkin projeyi sunucu adresiyle birlikte, `oc project -q` yalnızca adını yazar.

**Örnek çıktı:**

```text
You have one project on this server: "<KULLANICI>-dev".

Using project "<KULLANICI>-dev" on server "https://api.SANDBOX_CLUSTER_ADRESI:6443".
Using project "<KULLANICI>-dev" on server "https://api.SANDBOX_CLUSTER_ADRESI:6443".
<KULLANICI>-dev
```

**Doğrulama:** Tek proje: `<KULLANICI>-dev`.

### Adım A2 — Aynı nesne, iki görünüm

Önce projenizin adını bir değişkene alın, sonra iki görünümü karşılaştırın:

```bash
NS=$(oc project -q)
echo "$NS"
oc get project "$NS"
oc get namespace "$NS"
oc get project "$NS" -o jsonpath='{.apiVersion} {.kind}{"\n"}'
oc get namespace "$NS" -o jsonpath='{.apiVersion} {.kind}{"\n"}'
oc get project "$NS" -o jsonpath='{.metadata.annotations}{"\n"}'
```

**Açıklama:**

- `NS=$(oc project -q)`: Proje adını `NS` değişkenine koyar; sonraki komutlarda adı elle yazmazsınız.
- `oc get project` ve `oc get namespace`: Aynı adla iki farklı türü sorgular. İkisi de aynı nesneyi gösterir.
- `jsonpath='{.apiVersion} {.kind}'`: Türün API sürümünü ve adını yazar: `project.openshift.io/v1 Project` ve `v1 Namespace`.
- `{.metadata.annotations}`: Projenin annotation'ları. Sandbox şablonuna göre `openshift.io/display-name`, `openshift.io/description` ve `openshift.io/requester` (sizin kullanıcı adınız) beklenir; OpenShift ayrıca `openshift.io/sa.scc.uid-range` gibi annotation'lar ekler (M05).

**Örnek çıktı (kısaltılmış):**

```text
<KULLANICI>-dev
NAME              DISPLAY NAME      STATUS
<KULLANICI>-dev   <KULLANICI>-dev   Active
NAME              STATUS   AGE
<KULLANICI>-dev   Active   21d
project.openshift.io/v1 Project
v1 Namespace
{"openshift.io/description":"<KULLANICI>-dev","openshift.io/display-name":"<KULLANICI>-dev","openshift.io/requester":"<KULLANICI>","openshift.io/sa.scc.mcs":"s0:c27,c4","openshift.io/sa.scc.supplemental-groups":"1000680000/10000","openshift.io/sa.scc.uid-range":"1000680000/10000",...}
```

**Yorum:** `oc get project` çıktısında `DISPLAY NAME` sütunu vardır; `oc get namespace`'te yoktur. Tek bir namespace'i adıyla okumak Sandbox'ta da çalışması beklenir (doğrulanmalı); listeleme ise farklıdır (Adım A3).

**Doğrulama:** İki farklı `apiVersion`/`kind`, aynı ad; annotation'larda `openshift.io/requester` sizsiniz.

### Adım A3 — Listeleme: projeler evet, namespace'ler hayır

```bash
oc get projects
oc get namespaces
oc auth can-i list namespaces
oc auth can-i list projects
```

**Açıklama:**

- `oc get projects`: Yalnızca erişiminiz olan projeleri döndürür. Bu yüzden Sandbox gibi binlerce kullanıcılı bir cluster'da bile size yalnızca kendi projeniz görünür.
- `oc get namespaces`: Cluster'daki **bütün** namespace'leri listelemeyi ister; bu cluster kapsamlı bir yetkidir ve normal kullanıcıda yoktur. `Forbidden` beklenir.
- `oc auth can-i ...`: Aynı soruları işlemi denemeden sorar.

> **Uyarı — `can-i` ve cluster kapsamlı kaynaklar:** OpenShift Local 5.0.0 provasında `developer`, `admin`'i olduğu bir projede `oc auth can-i list namespaces` sorduğunda yanıt `yes` oldu (önünde `Warning: resource 'namespaces' is not namespace scoped` satırıyla), ama `oc get namespaces` `Forbidden` döndü. Soru projeyle birlikte sorulduğu için proje içindeki rol bağlaması yanıtı etkiler; gerçek listeleme ise cluster kapsamlıdır. Cluster kapsamlı sorularda `oc auth can-i list namespaces --all-namespaces` kullanın (provada `no`). Sandbox'ta `edit` rolüyle de aynı durum görülebilir (Sandbox'ta doğrulanmadı).

**Örnek çıktı:**

```text
NAME              DISPLAY NAME      STATUS
<KULLANICI>-dev   <KULLANICI>-dev   Active
Error from server (Forbidden): namespaces is forbidden: User "<KULLANICI>" cannot list resource "namespaces" in API group "" at the cluster scope
no
yes
```

**Doğrulama:** `oc get projects` çalıştı; `oc get namespaces` `Forbidden`.

### Adım A4 — Yeni proje açabilir miyim?

Önce sorun, sonra deneyin:

```bash
oc auth can-i create projectrequests
oc auth can-i create namespaces
oc new-project "$NS-lab06"
```

**Açıklama:**

- `oc auth can-i create projectrequests`: `oc new-project`'in gönderdiği isteğe izniniz var mı? Sandbox'ta `no` beklenir.
- `oc auth can-i create namespaces`: Doğrudan namespace oluşturma; normal kullanıcıda her zaman `no`.
- `oc new-project "$NS-lab06"`: Denemenin kendisi. Reddedilmesi beklenir.

**Örnek çıktı (beklenen; gerçek metin doğrulanmalı):**

```text
no
no
Error from server (Forbidden): You may not request a new project via this API.
```

**Yorum:** `ProjectRequest` iznini `self-provisioner` rolü verir. Sandbox kullanıcısına bu rol verilmez; size tek proje ayrılır. Sandbox ayrıca kendi mekanizmasıyla ek "alan" (space) talebine izin verebilir, ama bu `oc new-project` ile değil, Sandbox'ın kendi arayüzüyle yapılır ve bu kursta kullanılmaz.

> **Not — Beklenmeyen sonuç:** `oc new-project` başarılı olursa (Sandbox kuralları değişmiş olabilir) yeni projeyi hemen silin (`oc delete project "$NS-lab06"`), `oc project "$NS"` ile asıl projenize dönün ve sonucu `instructor/field-notes.md` için not edin.

**Doğrulama:** İki `can-i` sorusu `no`; `oc new-project` reddedildi; hâlâ `$NS` projesindesiniz (`oc project -q`).

### Adım A5 — Bu projede kim ne yapabilir?

```bash
oc get rolebindings
oc get rolebindings -o 'custom-columns=AD:.metadata.name,ROL:.roleRef.name,KIME:.subjects[*].name'
oc auth can-i create deployments
oc auth can-i delete resourcequotas
oc auth can-i create rolebindings
```

**Açıklama:**

- `oc get rolebindings`: Projedeki rol bağlamalarını listeler. Sandbox şablonuna göre `<KULLANICI>-edit` (size `edit` cluster rolünü verir) ve `<KULLANICI>-rbac-edit` (kendi projenizde rol ve rol bağlamalarını yönetmenizi sağlayan `rbac-edit` rolü) beklenir; ayrıca Sandbox yöneticilerine ait `crtadmin-*` bağlamaları ve OpenShift'in otomatik `system:*` bağlamaları görünebilir.
- `custom-columns`: Her bağlamanın adını, hangi rolü (`roleRef.name`) ve kime (`subjects[*].name`) verdiğini tek satırda gösterir.
- Son üç `can-i`: `edit` ile Deployment oluşturabilirsiniz (`yes`); kotayı silemezsiniz (`no`); `rbac-edit` sayesinde rol bağlaması oluşturabilirsiniz (`yes` beklenir).

**Örnek çıktı (kısaltılmış):**

```text
AD                          ROL                    KIME
<KULLANICI>-edit            edit                   <KULLANICI>
<KULLANICI>-rbac-edit       rbac-edit              <KULLANICI>
crtadmin-pods               exec-pods              crtadmin-users-view
crtadmin-view               view                   crtadmin-users-view
system:image-pullers        system:image-puller    system:serviceaccounts:<KULLANICI>-dev
...
yes
no
yes
```

**Yorum:** Bu projede `admin` değil `edit`'siniz. `edit` normalde rol bağlamalarını göremez; görebilmenizin nedeni Sandbox'ın size ayrıca verdiği `rbac-edit` rolüdür. Bu ayrım ders notu 5.4.4'teki tabloyla birlikte okunmalıdır.

**Doğrulama:** Kendi kullanıcınıza bağlı `edit` bağlamasını buldunuz.

### Adım A6 — Console'da aynı bilgiler

1. **Home → Projects** → projenize tıklayın.
2. **Details** sekmesinde **Display name**, **Description**, **Requester** alanlarını görün.
3. **RoleBindings** sekmesinde Adım A5'teki bağlamaları görün. (Developer görünümü açıksa: **Project** → **Project Access**.)

**Doğrulama:** Console ile `oc` aynı bilgileri gösteriyor.

---

## Yol B — ENV-01: OpenShift Local (`developer`)

### Adım B1 — Başlangıç durumu ve izinler

```bash
oc whoami
oc projects
oc auth can-i create projectrequests
oc auth can-i create namespaces
```

**Açıklama:** `developer`'ın başlangıçta hiç projesi yoktur. `oc auth can-i create projectrequests` → `yes` (varsayılan `self-provisioner`); `oc auth can-i create namespaces` → `no`. İki `can-i` sorusunda da önce bir `Warning: ... is not namespace scoped` satırı çıkar: sorduğunuz kaynak cluster kapsamlıdır; yanıt alttaki satırdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
developer
You are not a member of any projects. You can request a project to be created with the 'new-project' command.
Warning: resource 'projectrequests' is not namespace scoped in group 'project.openshift.io'

yes
Warning: resource 'namespaces' is not namespace scoped

no
```

![LAB-06-03 Adım B1: başlangıç durumu ve izinler](images/LAB-06-03-adim-B1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `developer`: Doğru kullanıcı (`kubeadmin` değil).
2. **2 numaralı çerçeve** — `You are not a member of any projects`: Başlangıçta hiç proje yok.
3. **3 numaralı çerçeve** — `projectrequests` → `yes`: `oc new-project` kullanabilirsiniz.
4. **4 numaralı çerçeve** — `namespaces` → `no`: Doğrudan namespace oluşturamazsınız.

**Doğrulama:** `projectrequests` → `yes`, `namespaces` → `no`.

### Adım B2 — `kubectl create namespace` yolu neden çalışmaz?

```bash
oc create namespace lab06-ns
```

**Açıklama:** M04'te `kubectl create namespace` ile namespace açıyordunuz; orada cluster-admin'diniz. Burada normal kullanıcısınız: namespace oluşturmak cluster kapsamlı bir yetkidir. `Forbidden` beklenir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Error from server (Forbidden): namespaces is forbidden: User "developer" cannot create resource "namespaces" in API group "" at the cluster scope
```

![LAB-06-03 Adım B2: oc create namespace reddedildi](images/LAB-06-03-adim-B2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `cannot create resource "namespaces" ... at the cluster scope`: Fiil `create`, kaynak `namespaces`, kapsam cluster. Proje açmanın yolu `oc new-project`'tir (Adım B3).

**Doğrulama:** `Forbidden`; namespace oluşmadı.

### Adım B3 — İki proje oluşturun ve aralarında geçin

```bash
oc new-project lab06-a --display-name="LAB-06 Proje A" --description="M06 projects lab"
oc project -q
oc new-project lab06-b
oc project -q
oc projects
oc project lab06-a
oc project -q
```

**Açıklama:**

- `oc new-project lab06-a ...`: `ProjectRequest` gönderir. API sunucusu projeyi oluşturur, sizi `admin` yapar ve `oc` sizi yeni projeye geçirir. `--display-name` Console'da görünen adı, `--description` açıklamayı belirler.
- `oc new-project lab06-b`: İkinci proje; görünen ad verilmezse adın kendisi kullanılır. `oc` sizi şimdi `lab06-b`'ye geçirdi.
- `oc projects`: İki projeyi listeler; `*` etkin olanı gösterir.
- `oc project lab06-a`: Etkin projeyi geri `lab06-a` yapar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (kısaltılmış)

```text
Now using project "lab06-a" on server "https://api.crc.testing:6443".
...
lab06-a
Now using project "lab06-b" on server "https://api.crc.testing:6443".
...
lab06-b
You have one project on this server: "LAB-06 Proje A (lab06-a)".

Using project "lab06-b" on server "https://api.crc.testing:6443".
Now using project "lab06-a" on server "https://api.crc.testing:6443".
lab06-a
```

![LAB-06-03 Adım B3: iki proje ve aralarında geçiş](images/LAB-06-03-adim-B3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `lab06-a`: `oc new-project` sizi yeni projeye geçirdi.
2. **2 numaralı çerçeve** — `lab06-b`: İkinci `oc new-project` sizi sessizce `lab06-b`'ye geçirdi.
3. **3 numaralı çerçeve** — `You have one project on this server`: İki proje açtığınız hâlde liste yalnızca `lab06-a`'yı gösteriyor. Proje listesi, yetkileri bir önbellekten okur ve yeni projeyi birkaç saniye geç gösterir. `oc new-project` başarılı olduysa proje vardır.
4. **4 numaralı çerçeve** — `lab06-a`: `oc project lab06-a` ile geri döndünüz.

Aynı gecikme ayrı bir denemede de görüldü: hemen sorulan `oc projects` hiç proje göstermedi, 10 saniye sonra ikisi de listedeydi:

![LAB-06-03 Adım B3: proje listesinin gecikmesi](images/LAB-06-03-adim-B3-gecikme.png)

**Görüntüde neye bakmalısınız?** (Bu denemede `lab06-x` ve `lab06-y` adları kullanıldı ve hemen silindi.)

1. **1 numaralı çerçeve** — Proje açıldıktan hemen sonra: `You are not a member of any projects`.
2. **2 numaralı çerçeve** — 10 saniye sonra: iki proje listede, `*` etkin olanı gösteriyor.

> **Uyarı — Etkin proje sessizce değişir:** `oc new-project` sizi her seferinde yeni projeye geçirir. Bir sonraki komutunuz farkında olmadan yeni projede çalışır. Proje oluşturduktan sonra her zaman `oc project -q` ile bakın.

**Doğrulama:** İki proje var (`oc projects` listesinde görünmüyorsa birkaç saniye sonra tekrar sorun); etkin proje `lab06-a`.

### Adım B4 — Project ve Namespace görünümleri, listeleme farkı

```bash
oc get project lab06-a -o yaml
oc get namespace lab06-a -o jsonpath='{.apiVersion} {.kind} {.metadata.annotations.openshift\.io/requester}{"\n"}'
oc get projects
oc get namespaces
```

**Açıklama:**

- `oc get project lab06-a -o yaml`: `apiVersion: project.openshift.io/v1`, `kind: Project`; `metadata.annotations` altında `openshift.io/display-name: LAB-06 Proje A`, `openshift.io/description`, `openshift.io/requester: developer` ve UID aralığı.
- İkinci komut: Aynı nesneyi `Namespace` olarak okur ve `requester` annotation'ını yazar. jsonpath'te nokta içeren annotation adlarında noktalar `\.` ile kaçırılır.
- `oc get projects`: Yalnızca sizin iki projeniz.
- `oc get namespaces`: `Forbidden` (cluster kapsamlı listeleme).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (ikinci, üçüncü ve dördüncü komut)

```text
v1 Namespace developer
NAME      DISPLAY NAME     STATUS
lab06-a   LAB-06 Proje A   Active
lab06-b                    Active
Error from server (Forbidden): namespaces is forbidden: User "developer" cannot list resource "namespaces" in API group "" at the cluster scope
```

![LAB-06-03 Adım B4: Project ve Namespace görünümleri](images/LAB-06-03-adim-B4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `apiVersion: project.openshift.io/v1`, `kind: Project`: OpenShift'in proje görünümü.
2. **2 numaralı çerçeve** — `display-name` ve `requester: developer`: `--display-name` ile verdiğiniz ad ve projeyi isteyen kullanıcı.
3. **3 numaralı çerçeve** — `sa.scc.uid-range`: Bu projedeki container'ların alacağı UID aralığı (M05). Alttaki `pod-security.kubernetes.io/*` etiketleri Pod güvenlik standardını gösterir.
4. **4 numaralı çerçeve** — `v1 Namespace developer`: Aynı nesne, Kubernetes'in `Namespace` görünümünden okundu; aynı annotation var.
5. **5 numaralı çerçeve** — `lab06-b` satırı: Görünen ad verilmediği için `DISPLAY NAME` boş.
6. **6 numaralı çerçeve** — `oc get namespaces` → `Forbidden`: Cluster kapsamlı listeleme yetkiniz yok; proje listesi ise size göre süzülür.

**Doğrulama:** Project ve Namespace aynı adla iki türde; `requester` `developer`; namespace listesi `Forbidden`.

### Adım B5 — Projede kim ne yapabilir?

```bash
oc get rolebindings -n lab06-a
oc describe rolebinding.rbac admin -n lab06-a
oc auth can-i delete resourcequotas -n lab06-a
oc auth can-i create rolebindings -n lab06-a
```

**Açıklama:**

- `oc get rolebindings -n lab06-a`: `-n` başka bir projeyi sorgular (etkin projeyi değiştirmeden). `admin` bağlaması ve `system:` ile başlayan otomatik bağlamalar beklenir.
- `oc describe rolebinding.rbac admin`: `admin` bağlamasının `ClusterRole/admin`'i `User developer`'a verdiğini gösterir. `rolebinding.rbac` yazımı, aynı adı taşıyabilecek eski OpenShift API'si yerine standart RBAC türünü seçer.
- Son iki `can-i`: `admin` kotayı değiştiremez (`no`), ama rol bağlaması oluşturup projeyi paylaşabilir (`yes`).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                    ROLE                               AGE
admin                   ClusterRole/admin                  6s
system:deployers        ClusterRole/system:deployer        6s
system:image-builders   ClusterRole/system:image-builder   6s
system:image-pullers    ClusterRole/system:image-puller    6s
Name:         admin
Labels:       <none>
Annotations:  <none>
Role:
  Kind:  ClusterRole
  Name:  admin
Subjects:
  Kind  Name       Namespace
  ----  ----       ---------
  User  developer
no
yes
```

![LAB-06-03 Adım B5: projedeki rol bağlamaları](images/LAB-06-03-adim-B5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `admin  ClusterRole/admin`: Proje açılırken oluşturulan bağlama.
2. **2 numaralı çerçeve** — `User  developer`: Bu bağlama `admin` rolünü size veriyor.
3. **3 numaralı çerçeve** — `delete resourcequotas` → `no`: Proje `admin`'i bile kotayı silemez.
4. **4 numaralı çerçeve** — `create rolebindings` → `yes`: Projenizi başkalarıyla paylaşabilirsiniz (Challenge 1).

**Doğrulama:** `admin` bağlaması `developer`'a ait.

### Adım B6 — Varsayılan proje tuzağı ve ad kuralları

```bash
oc project default
oc new-project openshift-lab06
```

**Açıklama:**

- `oc project default`: `developer`'ın `default` projesine erişimi yoktur; bir hata beklenir. Bu, kendi kullanıcınızla yanlışlıkla sistem projelerinde çalışmanızı önler.
- `oc new-project openshift-lab06`: `openshift-` ve `kube-` ile başlayan adlar `oc new-project` ile açılamaz (resmî belge); bir hata beklenir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
error: You are not a member of project "default".
Your projects are:
* LAB-06 Proje A (lab06-a)
* lab06-b
Error from server (Forbidden): project.project.openshift.io "openshift-lab06" is forbidden: cannot request a project starting with "openshift-"
```

Ardından projenizi kontrol edin:

```bash
oc project -q
```

![LAB-06-03 Adım B6: default projesi ve yasak ön ekler](images/LAB-06-03-adim-B6.png)

**Görüntüde neye bakmalısınız?** (Görüntüde `kube-` ön eki de denendi.)

1. **1 numaralı çerçeve** — `You are not a member of project "default"`: `developer` sistem projesine geçemez; altında erişebildiğiniz projeler listelenir.
2. **2 numaralı çerçeve** — `cannot request a project starting with "openshift-"`: Ön ek yasağı.
3. **3 numaralı çerçeve** — `kube-` için aynı yasak.
4. **4 numaralı çerçeve** — `lab06-a`: Başarısız komutlar etkin projeyi değiştirmedi.

**Doğrulama:** İki işlem de reddedildi; etkin proje hâlâ `lab06-a`.

### Adım B7 — (İsteğe bağlı) `kubeadmin` gözüyle: yalnızca okuma

> **Uyarı — cluster-admin:** Yalnızca aşağıdaki okuma komutlarını çalıştırın, sonunda `developer`'a dönün.

```bash
oc config use-context crc-admin
oc get namespaces --no-headers | wc -l
oc get projects --no-headers | wc -l
oc get clusterrolebinding self-provisioners -o jsonpath='{.roleRef.name} {.subjects[*].name}{"\n"}'
oc get namespace lab06-a --show-labels
oc config use-context crc-developer
oc project lab06-a
oc whoami
```

**Açıklama:**

- `oc get namespaces --no-headers | wc -l`: `kubeadmin` bütün namespace'leri listeleyebilir; `wc -l` satırları sayar. Sayı, `openshift-*` sistem projeleri yüzünden 60'ın üzerindedir (provada 67; izleme açık kurulum, `lab06-a` ve `lab06-b` dahil).
- `oc get projects ... | wc -l`: cluster-admin için proje sayısı namespace sayısıyla aynıdır: hepsi aynı nesneler.
- `oc get clusterrolebinding self-provisioners ...`: `self-provisioner` rolünün kime verildiğini gösterir. Kimliği doğrulanmış (OAuth ile giriş yapmış) kullanıcıları temsil eden `system:authenticated:oauth` grubu.
- `--show-labels`: OpenShift'in projeye eklediği etiketleri gösterir (`kubernetes.io/metadata.name` ve Pod güvenlik etiketleri gibi).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (etiket satırı kısaltılmış)

```text
Switched to context "crc-admin".
67
67
self-provisioner system:authenticated:oauth
NAME      STATUS   AGE   LABELS
lab06-a   Active   8s    kubernetes.io/metadata.name=lab06-a,pod-security.kubernetes.io/audit-version=latest,pod-security.kubernetes.io/audit=restricted,...
Switched to context "crc-developer".
Now using project "lab06-a" on server "https://api.crc.testing:6443".
developer
```

![LAB-06-03 Adım B7: kubeadmin gözüyle sayımlar](images/LAB-06-03-adim-B7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `67` ve `67`: cluster-admin için namespace ve proje sayısı aynı; hepsi aynı nesneler.
2. **2 numaralı çerçeve** — `self-provisioner system:authenticated:oauth`: Proje açma izni, OAuth ile giriş yapan herkese veriliyor. `developer`'ın `can-i create projectrequests` sorusuna `yes` almasının nedeni budur.
3. **3 numaralı çerçeve** — `lab06-a` etiketleri: `pod-security.kubernetes.io/audit` ve `warn` = `restricted`; OpenShift bunları proje açılırken ekledi.
4. **4 numaralı çerçeve** — `developer`: Günlük kullanıcıya döndünüz; `oc project lab06-a` etkin projeyi de geri getirdi.

**Doğrulama:** İki sayı eşit; etkin proje `lab06-a`; son satır `developer`.

---

## Doğrulama

| Kontrol | ENV-00 | ENV-01 | Beklenen |
|---|---|---|---|
| Etkin proje | `oc project -q` | `oc project -q` | `<KULLANICI>-dev` / `lab06-a` |
| İki görünüm | `oc get project/namespace "$NS" -o jsonpath='{.apiVersion} {.kind}'` | Aynı, `lab06-a` | `project.openshift.io/v1 Project` ve `v1 Namespace` |
| Listeleme farkı | `oc get projects`; `oc get namespaces` | Aynı | İlki çalışır, ikincisi `Forbidden` |
| Proje oluşturma | `oc auth can-i create projectrequests`; `oc new-project` | Aynı | ENV-00: `no`, reddedildi · ENV-01: `yes`, oluşturuldu |
| Rol | `oc get rolebindings` | `oc describe rolebinding.rbac admin` | ENV-00: `edit` (+ `rbac-edit`) · ENV-01: `admin` |

Öğrenci şu soruyu yanıtlayabilmelidir: "Project ile Namespace arasındaki üç fark nedir ve Sandbox'ta `oc new-project` denemenizin sonucu neden öyleydi?"

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `error: You are not a member of project "X"` | O projeye erişiminiz yok veya adı yanlış yazdınız | `oc projects` ile erişebildiklerinizi görün |
| `Error from server (AlreadyExists): project.project.openshift.io "lab06-a" already exists` | Önceki denemenin temizliği yapılmadı | `oc project lab06-a` ile geçin veya önce Temizlik'i uygulayın |
| `oc new-project` sonrası komutlar "yanlış" projede çalıştı | `oc new-project` etkin projeyi değiştirir | `oc project -q`; `oc project DOĞRU_PROJE` |
| Silinen proje `Terminating`'de kaldı | İçerik temizleniyor | Birkaç saniye bekleyin; `oc get project AD` |
| Silinen projeye `oc get project` → `Forbidden` (NotFound değil) | Proje yok; `developer` artık onu göremiyor | Beklenen; `oc get projects` listesinde olmaması yeter |
| `invalid value ... a lowercase RFC 1123 label must consist of ...` | Proje adında büyük harf, alt çizgi veya nokta | Yalnızca küçük harf, rakam ve `-` kullanın; en fazla 63 karakter |
| Adım A5'te `rolebindings ... is forbidden` (Sandbox) | Sandbox şablonu değişmiş, `rbac-edit` verilmiyor olabilir | Bulguyu not edin; ders notu 5.4.4'teki `edit` tanımıyla açıklayın |
| Adım B7'de `kubeadmin` ile `default` projesinde kaldınız | `crc-admin` bağlamı `default`'ta | Bir şey oluşturmadıysanız sorun yok; `oc config use-context crc-developer` |

## Temizlik

**ENV-00:** Bu yolda nesne oluşturulmadı. Adım A4'teki deneme beklenmedik şekilde başarılı olduysa oradaki notu uygulayın. Projenizi **silmeyin**.

**ENV-01:**

> **Uyarı (yıkıcı işlem):** `oc delete project` projeyi ve içindeki her şeyi kalıcı olarak siler. Önce hangi cluster'da ve kim olarak çalıştığınızı kontrol edin.

```bash
oc whoami
oc whoami --show-server
oc delete project lab06-b
oc delete project lab06-a
oc get projects
```

**Açıklama:** İlk iki komut `developer` olduğunuzu ve `https://api.crc.testing:6443`'te olduğunuzu doğrular. `oc delete project` projeleri siler; projeler kısa bir süre `Terminating` görünür. Son komutta listede ikisi de olmamalıdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
developer
https://api.crc.testing:6443
project.project.openshift.io "lab06-b" deleted
project.project.openshift.io "lab06-a" deleted
No resources found
```

![LAB-06-03 Temizlik: projeleri silmek](images/LAB-06-03-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `developer`: Silmeden önce kim olduğunuzu doğruladınız.
2. **2 numaralı çerçeve** — İki proje `deleted`.
3. **3 numaralı çerçeve** — `No resources found`: `developer`'ın projesi kalmadı (provada silme komutundan ~20 sn sonra soruldu).

Challenge 1'de rol bağlaması eklediyseniz proje silinince o da silinir.

**Temizliği doğrulama:** `oc get projects` → `lab06-a` ve `lab06-b` yok (silinme sürerken `Terminating` görünebilir); `oc whoami` → `developer`.

## Challenge

1. **Projeyi paylaşın (en az yetki):** ENV-01'de `lab06-a` projesinde `kubeadmin` kullanıcısına yalnızca okuma yetkisi verin. ENV-00'da isterseniz aynı işi bir sınıf arkadaşınızın Sandbox kullanıcı adıyla yapın (arkadaşınız kendi `oc get pods -n <SİZİN_PROJENİZ>` komutuyla kanıtlasın). Hangi rolü seçtiniz, neden `edit` değil? Rol bağlamasının oluştuğunu iki farklı komutla gösterin; işiniz bitince bağlamayı kaldırın.
2. **Ad kuralları:** `oc new-project Lab06_Test` neden reddedilir? Hata mesajındaki kuralı kendi cümlelerinizle yazın ve kurala uyan bir adla tekrar deneyin (ENV-01; sonra silin).
3. **Görünen ad:** Console'da `lab06-a` projesinin **Details** sekmesinde görünen ad ile asıl ad nerede farklı görünüyor? `oc get projects` çıktısındaki hangi sütun görünen adı gösterir?

**İpucu 1:** `oc adm policy add-role-to-user ROL KULLANICI -n PROJE`; kaldırmak için `remove-role-from-user`. **İpucu 2:** RFC 1123 etiketi. **İpucu 3:** `DISPLAY NAME`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Yol A ~15 dk (A1–A3 ~6, A4 ~3, A5 ~4, A6 ~2); Yol B ~20 dk (B1–B3 ~8, B4–B5 ~7, B6 ~2, B7 ~3); temizlik ~3 dk. Zaman daralırsa Yol B'nin B7'si ve challenge atlanabilir.
- **Sınıf düzeni:** Sandbox öğrencileri ile ENV-01 öğrencilerini eşleştirin; Sandbox'taki `Forbidden` ile ENV-01'deki başarılı `oc new-project`'i yan yana karşılaştırmaları, bu labın en öğretici anıdır.
- **Vurgulanacak noktalar:** (1) Project = namespace + annotation'lar + erişim. (2) Proje oluşturan kişi `admin` olur. (3) `oc new-project` sizi sessizce yeni projeye geçirir. (4) Sandbox'ta `edit`'siniz, ENV-01'deki kendi projenizde `admin`.
- **Sınıfa sorular:** "Sandbox'ta neden `oc get namespaces` çalışmıyor ama `oc get projects` çalışıyor?" (cluster kapsamlı listeleme; proje listesi kullanıcıya göre süzülür). "Kurumunuzda herkes proje açabilmeli mi?" (`self-provisioner`, proje şablonu, kota; M10'a köprü).
- **Takılma noktaları:** Öğrenciler `oc new-project` sonrası etkin projenin değiştiğini fark etmez. Sandbox'ta proje silmeye çalışan olabilir; önceden uyarın. `rolebinding.rbac` yazımı kafa karıştırır; "standart RBAC türü" diye kısa geçin, ayrıntı M10.
- **Kapsam notu:** Bu labda `admin`/`edit`/`view` rolleri ve `oc get rolebindings` yalnızca **giriş düzeyinde** işlenir. `oc get roles/clusterroles/users/groups` ve en az yetki uygulaması M10'dadır.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): Yol B geçti (B1–B7, temizlik; Challenge 1 ve 2 de denendi). Yol A (ENV-00 Sandbox) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` (B7: `kubeadmin`, yalnızca okuma) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-06-03-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Project/namespace tanımı, `oc new-project` davranışı, `openshift-`/`kube-` yasağı, `admin` rolünün talep edene verilmesi ve `self-provisioner` `openshift-docs` (`enterprise-5.0`, `enterprise-4.22`) ile; Sandbox projesi, annotation'ları ve rolleri `codeready-toolchain/host-operator` `base1ns` şablonuyla karşılaştırıldı |
| Provada kapanan maddeler | `oc project default` ve `openshift-` / `kube-` hata metinleri; `self-provisioners` grubu `system:authenticated:oauth`; ENV-01 namespace/proje sayısı (67); `oc projects` listesinin yeni projeyi birkaç saniye geç göstermesi; proje yokken `oc project` mesajı |
| Açık engeller | Doğrulanmalı (ENV-00 Sandbox): `can-i create projectrequests` sonucu ve `oc new-project` hata metni; tek namespace'i `oc get namespace AD` ile okuyabilme; gerçek rol bağlaması adları |

## Kaynaklar

- Project ve namespace: `openshift/openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`, `modules/rbac-projects-namespaces.adoc` — 2026-12-08
- Proje oluşturma, ad kısıtları, `oc adm new-project`: `modules/creating-a-project-using-the-cli.adoc`, `applications/projects/working-with-projects.adoc` — 2026-12-08
- Proje şablonu, `admin` rolü, `self-provisioner`: `modules/about-project-creation.adoc` — 2026-12-08
- Varsayılan projeler: `snippets/default-projects.adoc` — 2026-12-08
- Varsayılan roller ve rol bağlamalarını görüntüleme: `modules/rbac-overview.adoc`, `modules/rbac-viewing-local-roles.adoc` — 2026-12-08
- `oc new-project` ve `oc project` bayrakları: <https://github.com/openshift/oc/tree/release-5.0/pkg/cli> (`requestproject`, `project`) — 2026-12-08
- Sandbox kullanıcı projesi ve rolleri: <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns> — 2026-12-08
