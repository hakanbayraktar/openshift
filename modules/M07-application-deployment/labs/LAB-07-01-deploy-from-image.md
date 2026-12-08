# LAB-07-01 — Hazır Image'dan Dağıtım ve Service

Bu labda hazır bir container image'ından OpenShift'te bir Deployment oluşturur, onu bir Service ile cluster içinde sabit bir adrese kavuşturur, cluster içindeki bir test Pod'undan Service adına `curl` ile erişir ve uygulamanın root olmayan, rastgele bir UID ile çalıştığını kanıtlarsınız. Son olarak aynı image'ı `oc new-app` ile dağıtıp iki yolun ürettiği nesneleri karşılaştırırsınız.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel ikincil) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Hazır bir image'dan `oc create deployment` ile bir Deployment **dağıtabileceksiniz**.
- `oc expose deployment` ile bir Service **oluşturabilecek** ve Service'in arkasındaki Pod IP'lerini `EndpointSlice` ile **görebileceksiniz**.
- Cluster içinden Service adına `curl` ile **erişebileceksiniz** (HTTP 200).
- Pod'un hangi SCC ile ve hangi UID ile çalıştığını **gösterebileceksiniz**.
- `oc new-app`'in aynı image'dan hangi ek nesneleri ürettiğini **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 5 dk · **Uygulama:** ~23 dk · **Temizlik:** 2 dk (LAB-07-02'ye devam ediyorsanız temizlik yok) · challenge (isteğe bağlı) 10–15 dk
- **Bekleme:** İlk image çekme 15–60 sn sürebilir (ölçülmedi).

## Ön Koşullar

- [ ] Ders notunun 5.1, 5.2, 5.3 ve 5.6 bölümlerini okudunuz.
- [ ] M06 tamamlandı: `oc` kurulu, giriş yapabiliyorsunuz (LAB-06-02).
- [ ] (Yol A için) `hello-web:v3` image'ınız herkese açık bir registry'de. Yoksa Yol B'yi kullanın (çalışan varsayılan yol). Herkese açık bir kurs image'ı (Yol A') **henüz yayımlanmadı — sahip onayı gerekir**; eğitmeniniz kendi adresini vermedikçe beklemeyin.
- [ ] Ön kontrol:

```bash
oc whoami
oc whoami --show-server
oc project -q
```

**Açıklama:** Doğru kullanıcıyla, doğru cluster'a bağlı ve doğru projede olduğunuzu doğrular (M06). ENV-01'de kullanıcı `developer` olmalıdır, `kubeadmin` değil.

> **İpucu:** Kurs reposu klonluysa `bash ~/openshift/scripts/m07/preflight.sh` bütün M07 ön koşullarını salt okunur denetler; önceki denemelerden kalıntıları görmek için `bash ~/openshift/scripts/m07/reset.sh` (varsayılan olarak yalnızca listeler, hiçbir şey silmez).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Kendi `<KULLANICI>-dev` projenizde çalışırsınız. Kota için önceki lablardan kalan uygulamaları silin. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Adım 0'da `lab07-web` projesi açılır. Komutlar VM'in içinde çalıştırılır. Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | GCP VM ile aynı. |

## Senaryo

Bir ekip arkadaşınız uygulamasını container image'ı olarak bir registry'ye koydu ve sizden "bunu OpenShift'te çalıştır, ekibin diğer servisleri de cluster içinden erişebilsin" istedi. Henüz dışarıya açmanız istenmedi (bu, LAB-07-02'nin işi). Önce en sade yolla (yalnızca Deployment + Service) kuracak, sonra OpenShift'in hızlı yolu `oc new-app`'in ne farklı yaptığını göreceksiniz.

```mermaid
flowchart LR
    REG["Registry<br/>APP_IMAGE"] -->|"image çekilir"| D["Deployment hello-web"]
    D --> RS["ReplicaSet"] --> P["Pod<br/>rastgele UID"]
    S["Service hello-web :8080"] --> P
    C["Pod m07-client<br/>(curl)"] -->|"http://hello-web:8080"| S
```

Oluşturulacaklar: `hello-web` Deployment ve Service, `m07-client` test Pod'u, karşılaştırma için geçici `hello-app` (ImageStream, Deployment, Service); ENV-01'de `lab07-web` projesi. `hello-app` Adım 6'da silinir; `hello-web` ve `m07-client` LAB-07-02 ve 03'te kullanılır.

---

## Adımlar

### Adım 0 — Projeyi hazırlayın

**ENV-00:** Kendi projenizde kalın ve önceki denemelerden kalıntı olmadığını kontrol edin:

```bash
oc get all -l 'app in (hello-web,hello-app,m07-client)'
oc describe quota | grep -E 'Name:|pods|requests.cpu|requests.memory'
```

**ENV-01 (VM'de):**

```bash
oc new-project lab07-web --display-name="M07 web labs"
```

**Açıklama:** `-l 'app in (a,b,c)'` küme tabanlı bir etiket seçicisidir: `app` etiketi bu değerlerden biri olan nesneleri listeler. ENV-00'da sonuç `No resources found` olmalıdır; kota satırları ne kadar yeriniz kaldığını gösterir (M06 5.8.4). ENV-01'de `oc new-project` yeni projeyi açar ve sizi oraya geçirir.

**Doğrulama:** `oc project -q` → ENV-00: `<KULLANICI>-dev`; ENV-01: `lab07-web`.

### Adım 1 — Image'ı seçin

Bu lab, kullanacağınız image'ı `APP_IMAGE` değişkenine koyar. **Birini** çalıştırın.

**Yol A — `hello-web:v3` image'ınız (kendi quay.io deponuz):**

> **Not — Yol A' (kurs image'ı):** Sınıfta herkesin kullanacağı herkese açık bir `hello-web:v3` kurs image'ı **henüz yayımlanmadı — sahip onayı gerekir**. Böyle bir adres yayımlanana kadar kendi image'ınız yoksa Yol B'yi kullanın; Yol B bu labın çalışan varsayılan yoludur.

```bash
APP_IMAGE=quay.io/KULLANICI/hello-web:v3
```

**Yol B — hazır yedek image (herkes için):**

```bash
APP_IMAGE=registry.access.redhat.com/ubi10/httpd-24:10.3
```

Ardından:

```bash
echo "$APP_IMAGE"
```

**Açıklama:** Yol A'da `KULLANICI` yerine quay.io kullanıcı adınızı yazın. quay.io yeni depoları **özel (private)** açar; deponun **Settings** sayfasından **public** yapmadıysanız OpenShift image'ı çekemez (`ImagePullBackOff`). Yol B, M04 ve M06'dan tanıdığınız, OpenShift'e hazır Apache image'ıdır. İki image da 8080 portunu dinler; bu yüzden sonraki adımlar aynıdır. Değişken yalnızca bu terminal oturumunda yaşar; yeni bir terminal açarsanız yeniden tanımlayın.

**Doğrulama:** `echo` seçtiğiniz tam image adını (registry + depo + tag) yazıyor.

### Adım 2 — Deployment'ı oluşturun

```bash
oc create deployment hello-web --image="$APP_IMAGE" --port=8080
oc rollout status deployment/hello-web --timeout=180s
oc get deployment,replicaset,pods -l app=hello-web
```

**Açıklama:**

- `oc create deployment AD --image=IMAGE --port=8080`: Yalnızca bir Deployment oluşturur (M04'teki `kubectl create deployment` ile aynı). Deployment'a ve Pod şablonuna `app=hello-web` etiketini koyar; `--port` container'ın dinlediği portu belgelemek için `containerPort` yazar.
- `oc rollout status ... --timeout=180s`: Deployment'ın bütün kopyaları hazır olana kadar bekler; 180 saniyede bitmezse hata verir.
- `oc get deployment,replicaset,pods -l app=hello-web`: Deployment → ReplicaSet → Pod zincirini tek komutta gösterir.

Komut çıktısında `PodSecurity` ile başlayan sarı bir **uyarı (Warning)** görebilirsiniz ("would violate PodSecurity restricted…"). Bu bir hata değildir: manifest'te güvenlik alanları yazılı olmadığı için uyarı verilir, ama OpenShift'in SCC'si Pod oluşturulurken bu alanları güvenli değerlerle doldurur (M05, M06).

**Örnek çıktı (son komut):**

```text
NAME                        READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/hello-web   1/1     1            1           40s

NAME                                   DESIRED   CURRENT   READY   AGE
replicaset.apps/hello-web-6d9f8c7b5d   1         1         1       40s

NAME                             READY   STATUS    RESTARTS   AGE
pod/hello-web-6d9f8c7b5d-x7k2p   1/1     Running   0          40s
```

**Doğrulama:** Deployment `READY 1/1`, Pod `Running`.

### Adım 3 — Pod hangi kimlikle çalışıyor?

```bash
POD=$(oc get pods -l app=hello-web -o jsonpath='{.items[0].metadata.name}')
oc get project "$(oc project -q)" -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc exec "$POD" -- id
```

**Açıklama:**

- `POD=$(...)`: İlk Pod'un adını bir değişkene alır. `jsonpath` nesnenin içinden tek bir alanı çeker.
- Birinci `oc get project`: Projenize ayrılmış UID aralığını yazar (ör. `1000680000/10000` → 1000680000'den başlayan 10000 UID). Annotation adındaki noktalar `jsonpath` içinde `\.` ile kaçırılır.
- `openshift.io/scc` annotation'ı: Pod'u kabul eden SCC'nin adı. Normal kullanıcı projesinde `restricted-v2` beklenir.
- `securityContext.runAsUser`: SCC'nin Pod'a atadığı UID; aralığın ilk değeri olmalıdır. Image'daki `USER` satırı (hello-web için 1001, httpd için 1001) **kullanılmaz**.
- `oc exec POD -- id`: Container içinde `id` komutunu çalıştırır. Image'da `id` komutu yoksa ("executable file not found") bu satırı atlayın; Yol A'da Adım 5'teki yanıtın `uid:` satırı aynı bilgiyi verir.

**Örnek çıktı:**

```text
1000680000/10000
restricted-v2
1000680000
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
```

**Yorum:** Container root değil, projeye özel rastgele bir UID ile çalışıyor; birincil grubu `0`. Image yazacağı dizinleri root grubuna açtığı için (M03, `chgrp -R 0` + `chmod -R g=u`) bu UID ile de çalışır.

**Doğrulama:** SCC `restricted-v2`; UID `0` değil ve projenin aralığında.

### Adım 4 — Service oluşturun

```bash
oc expose deployment hello-web --port=8080
oc get service hello-web -o wide
oc get endpointslices -l kubernetes.io/service-name=hello-web
oc get pods -l app=hello-web -o wide
```

**Açıklama:**

- `oc expose deployment hello-web --port=8080`: Deployment'ın Pod seçicisini (`app=hello-web`) kullanan, 8080'i dinleyip 8080'e ileten bir `ClusterIP` Service oluşturur.
- `oc get service ... -o wide`: `CLUSTER-IP`, `PORT(S)` ve `SELECTOR` sütunlarını gösterir.
- `oc get endpointslices -l kubernetes.io/service-name=hello-web`: Service'in arkasındaki hazır Pod IP'lerini gösterir.
- Son komut Pod'un IP'sini gösterir; `EndpointSlice`'taki IP ile aynı olmalıdır.

**Örnek çıktı (iki komut, kısaltılmış):**

```text
NAME        TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE   SELECTOR
hello-web   ClusterIP   10.217.5.120   <none>        8080/TCP   5s    app=hello-web

NAME              ADDRESSTYPE   PORTS   ENDPOINTS     AGE
hello-web-8xq2t   IPv4          8080    10.217.0.73   5s
```

**Doğrulama:** `EndpointSlice`'ta bir IP var ve Pod IP'siyle aynı.

### Adım 5 — Cluster içinden Service adına erişin

```bash
oc run m07-client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=m07-client --restart=Never
oc wait --for=condition=Ready pod/m07-client --timeout=120s
oc exec m07-client -- curl -s -o /dev/null -w '%{http_code}\n' http://hello-web:8080/
oc exec m07-client -- curl -s http://hello-web:8080/ | head -n 8
oc exec m07-client -- curl -s -o /dev/null -w '%{http_code}\n' "http://hello-web.$(oc project -q).svc.cluster.local:8080/"
```

**Açıklama:**

- `oc run m07-client --image=... --restart=Never`: Tek bir Pod başlatır (Deployment değil). `agnhost` image'ı argümansız çalışınca hiçbir şey yapmadan bekler ve içinde `curl` vardır; M04'teki `client` Pod'unun aynısıdır. `--labels` temizlik için etiket koyar.
- `oc wait --for=condition=Ready ...`: Pod hazır olana kadar bekler.
- `oc exec m07-client -- curl ...`: `curl`'ü test Pod'unun içinde çalıştırır; istek cluster'ın içinden Service adına gider. `-o /dev/null -w '%{http_code}\n'` yalnızca HTTP durum kodunu yazar.
- Dördüncü komut yanıtın ilk 8 satırını gösterir.
- Son komut tam nitelikli adı (`AD.PROJE.svc.cluster.local`) dener; başka bir projeden erişirken bu biçim gerekir.

**Örnek çıktı (Yol A, `hello-web:v3`):**

```text
200
Merhaba
version: v3
host: hello-web-6d9f8c7b5d-x7k2p
uid: 1000680000 gid: 0
visits: 1
200
```

**Örnek çıktı (Yol B, `httpd-24`; dördüncü komut bir HTML sayfasının başını gösterir):**

```text
200
<!doctype html>
<html>
  <head>
    <meta charset='utf-8'>
    <title>Test Page for the HTTP Server on Red Hat Enterprise Linux</title>
...
200
```

**Yorum:** Yol A'da yanıttaki `uid` Adım 3'teki UID ile aynıdır: uygulama kendi kimliğini söylüyor. `host` satırı yanıt veren Pod'un adıdır. Yol B'nin sayfa başlığı image sürümüne göre farklı olabilir.

**Doğrulama:** Durum kodu iki istekte de `200`.

### Adım 6 — Aynı image'ı `oc new-app` ile dağıtın ve karşılaştırın

```bash
oc new-app "$APP_IMAGE" --name=hello-app
oc get all -l app=hello-app
oc get imagestream hello-app
oc get deployment hello-app -o jsonpath='{.metadata.annotations.image\.openshift\.io/triggers}{"\n"}'
oc get deployment hello-web -o jsonpath='{.metadata.annotations}{"\n"}'
```

**Açıklama:**

- `oc new-app IMAGE --name=AD`: Image'ı inceler ve tek komutla bir `ImageStream`, bir `Deployment` ve bir `Service` oluşturur. Route oluşturmaz; çıktının sonunda `oc expose service/hello-app` önerisini görürsünüz.
- `oc get all -l app=hello-app`: Oluşan nesneleri gösterir. `oc new-app` nesnelere `app=hello-app` etiketini (ve `app.kubernetes.io/...` etiketlerini) koyar.
- `oc get imagestream hello-app`: Harici image'ı izleyen ImageStream (ders notu 5.8).
- `image.openshift.io/triggers` annotation'ı: Deployment'ın ImageStream etiketi değişince kendini güncellemesini sağlar (ders notu 5.8.4). `hello-web`'in annotation'larında bu yoktur.

**Örnek çıktı (ilk iki komut, kısaltılmış):**

```text
--> Found container image 9c1d2e3 (2 weeks old) from registry.access.redhat.com for "registry.access.redhat.com/ubi10/httpd-24:10.3"
    ...
--> Creating resources ...
    imagestream.image.openshift.io "hello-app" created
    deployment.apps "hello-app" created
    service "hello-app" created
--> Success

NAME                             READY   STATUS    RESTARTS   AGE
pod/hello-app-7f6c5d8b9c-2lmzq   1/1     Running   0          20s

NAME                TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)             AGE
service/hello-app   ClusterIP   10.217.4.33    <none>        8080/TCP,8443/TCP   21s

NAME                        READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/hello-app   1/1     1            1           21s

NAME                                   DESIRED   CURRENT   READY   AGE
replicaset.apps/hello-app-7f6c5d8b9c   1         1         1       20s

NAME                                       IMAGE REPOSITORY   TAGS   UPDATED
imagestream.image.openshift.io/hello-app   ...                10.3   20 seconds ago
```

`oc new-app` image'ın bildirdiği bütün portlar için Service portu açar; Yol B'de `8080/TCP,8443/TCP`, Yol A'da yalnızca `8080/TCP` beklenir. Port adları `8080-tcp` gibi olur. Nesne listesi ve adlar sürüme göre değişebilir (doğrulanmalı).

Şimdi iki yolu karşılaştırın ve tabloyu kendi notlarınıza doldurun:

| | `oc create deployment` + `oc expose` | `oc new-app` |
|---|---|---|
| Deployment | ✓ | ? |
| Service | ayrı komutla | ? |
| ImageStream | ✗ | ? |
| Image tetikleyicisi annotation'ı | ✗ | ? |
| Route | ✗ | ? |

Karşılaştırmadan sonra `hello-app`'i silin (LAB-07-02 yalnızca `hello-web`'i kullanır):

```bash
oc delete all -l app=hello-app
oc get all,imagestream -l app=hello-app
```

**Açıklama:** `oc delete all -l ...` etiketli Deployment, ReplicaSet, Pod, Service ve OpenShift'te `all` kategorisine giren `ImageStream`'i siler (M06 5.6.1). İkinci komut `No resources found` yazmalıdır.

**Doğrulama:** Tablo dolduruldu; `hello-app` nesnesi kalmadı.

### Adım 7 — (İsteğe bağlı) Console'da görün

Console'da **Workloads → Topology**'yi açın (Developer görünümünde **Topology**). `hello-web` dairesine tıklayın; sağdaki panelde **Resources** sekmesinde Pod'u ve Service'i görün. Route olmadığı için dairenin köşesinde "Open URL" simgesi yoktur. `m07-client` Pod'u Deployment'a bağlı olmadığı için Topology'de ayrı görünür veya hiç görünmeyebilir (doğrulanmalı).

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Deployment hazır | `oc get deployment hello-web` | `READY 1/1` |
| Root olmayan UID | `oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}'` | Proje aralığında, `0` olmayan bir sayı; SCC `restricted-v2` |
| Service uç noktası | `oc get endpointslices -l kubernetes.io/service-name=hello-web` | Pod IP'si listede |
| Cluster içi erişim | `oc exec m07-client -- curl -s -o /dev/null -w '%{http_code}\n' http://hello-web:8080/` | `200` |
| Karşılaştırma | Adım 6 tablosu | `new-app`: Deployment + Service + ImageStream + tetikleyici; Route yok |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Pod `ImagePullBackOff` / `ErrImagePull` (Yol A) | quay.io deposu özel, kullanıcı adı veya tag yanlış | `oc describe pod "$POD"` → Events. Depoyu public yapın veya Yol B'ye geçin; `oc set image deployment/hello-web '*'="$APP_IMAGE"` ile image'ı değiştirin (`'*'` bütün container'lar demektir; `oc create deployment` container'a image adından türetilmiş bir ad verir) |
| `error: failed to create deployment: deployments.apps "hello-web" already exists` | Önceki denemeden kalmış | Temizlik'i uygulayıp yeniden başlayın |
| `oc exec ... -- id` → `executable file not found` | Image'da `id` yok | Atlayın; Adım 5'teki `uid:` satırına veya Adım 3'teki `runAsUser`'a bakın |
| `oc exec m07-client -- curl ...` → `Could not resolve host: hello-web` | Service yok, adı farklı veya başka projedesiniz | `oc get svc`; `oc project -q` |
| `curl` → `Connection refused` veya `000` | Service portu yanlış veya Pod hazır değil | `oc get endpointslices -l kubernetes.io/service-name=hello-web` boş mu? `oc get pods` |
| `oc run` → `pods "m07-client" already exists` | Önceki denemeden kalmış | `oc delete pod m07-client` |
| `exceeded quota` (Sandbox) | Eski uygulamalar kotayı dolduruyor | `oc describe quota`; kullanmadıklarınızı silin |
| Yol B'de `oc exec … id` grubunda `1000680000` yok | Normal; ek gruplar image ve sürüme göre değişir | Önemli olan UID'nin `0` olmaması |

## Temizlik

> **LAB-07-02'ye devam edecekseniz bu bölümü atlayın.** `hello-web` ve `m07-client` sonraki iki labda kullanılır.

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

```bash
oc whoami
oc project -q
oc delete all -l 'app in (hello-web,hello-app,m07-client,root-nginx,broken-web)'
oc get all,imagestream -l 'app in (hello-web,hello-app,m07-client,root-nginx,broken-web)'
```

**Açıklama:** `oc delete all -l ...` labın (ve challenge'ın) uygulamalarının etiketli nesnelerini (Deployment, ReplicaSet, Pod, Service, ImageStream) siler. `m07-client` bir Pod olduğu için `all` kapsamındadır. Son komut `No resources found` yazmalıdır.

**ENV-01'de ek olarak (LAB-07-03'ü de bitirdiyseniz):**

```bash
oc whoami --show-server
oc delete project lab07-web
```

**Temizliği doğrulama:** `oc get all,imagestream -l 'app in (hello-web,hello-app,m07-client)'` → `No resources found`. ENV-01'de (proje silindiyse) `oc get project lab07-web` → `NotFound`.

## Challenge

1. **Root isteyen image:** Docker Hub'daki resmî `nginx` image'ını dağıtın: `oc create deployment root-nginx --image=docker.io/library/nginx:1.27`. Pod hangi duruma düşüyor? `oc logs --previous` ne diyor? Neden? Aynı işi yapan, OpenShift'e hazır bir image ile düzeltin. İşiniz bitince silin.
2. **Bozuk Service:** `oc create service clusterip broken-web --tcp=8080:9999` ile hedef portu yanlış bir Service oluşturun ve seçicisini `hello-web` Pod'larına eşleyin (`oc set selector service/broken-web app=hello-web`). `m07-client`'tan `curl` ne döndürüyor? `EndpointSlice`'ta ne görüyorsunuz? Sorunu yalnızca `oc` çıktılarıyla nasıl teşhis edersiniz?
3. **Önizleme:** `oc new-app "$APP_IMAGE" --name=preview -o yaml` komutu nesneleri oluşturur mu? Çıktıda hangi `kind`'ler var?

**İpucu 1:** nginx 80 portunu dinler ve `/var/cache/nginx` altına yazar (ders notu 5.2). Docker Hub hız sınırına takılırsanız (`toomanyrequests`) bu görevi atlayın. **İpucu 2:** `oc get endpointslices -l kubernetes.io/service-name=broken-web -o yaml` içindeki `ports` alanı. **İpucu 3:** `-o` verildiğinde `new-app` yalnızca yazdırır.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 0–1 ~5 dk, Adım 2 ~5 dk (image çekme), Adım 3 ~5 dk, Adım 4–5 ~8 dk, Adım 6 ~8 dk, temizlik 2 dk.
- **Image yolu:** Herkese açık kurs image'ı (Yol A') **henüz yayımlanmadı — sahip onayı gerekir**; bir adres yayımlanmadıkça sınıfa baştan Yol B'yi uygulatın. Öğrenci kendi quay.io deposunu derste public yapmaya çalışırken zaman kaybeder. Bir adres yayımlanırsa ders öncesi `podman pull` ile anonim çekilebildiğini deneyin.
- **Vurgulanacak noktalar:** (1) Image'daki `USER` değil, SCC'nin verdiği UID kullanılır. (2) Service'in sağlığını `EndpointSlice` söyler. (3) `oc new-app` bir ImageStream ve tetikleyici ekler; `oc create deployment` eklemez. (4) İkisi de Route oluşturmaz.
- **Sınıfa sorular:** "Image'da `USER 1001` yazıyor, Pod neden 1000680000 ile çalışıyor?" "`EndpointSlice` boş olsaydı `curl` ne derdi?"
- **Takılma noktaları:** Yol A'da özel quay.io deposu; yeni terminalde `APP_IMAGE`'ın boş kalması (`oc create deployment` "required flag(s) image" veya boş image hatası verir); `PodSecurity` uyarısını hata sanmak.
- **Kapsam notu:** Challenge 1 (root isteyen image) M08'deki `CrashLoopBackOff` teşhisine hazırlıktır; isterseniz Demo D1'de gösterip labda atlayın.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `ubi10/httpd-24:10.3`, `agnhost:2.68.0`, `hello-web:v3` (`applications/hello-web/Containerfile.v3`) |
| Kanıt | — (`evidence/LAB-07-01/` henüz yok) |
| Statik kontrol | `oc new-app`'in Deployment'a `image.openshift.io/triggers` eklemesi ve `--as-deployment-config` olmadan `Deployment` üretmesi `openshift/oc` (`release-4.22`) kaynak kodundan doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: `oc new-app`'in harici image için oluşturduğu nesneler ve etiketler; Service port adları; `restricted-v2`'nin `runAsUser`'ı container `securityContext`'ine yazması; `hello-web:v3` image'ının herkese açık bir kurs adresi; Topology'de tek Pod'un görünümü |

## Kaynaklar

- `oc new-app` bayrakları ve Deployment varsayılanı: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/newapp/newapp.go>; tetikleyici annotation'ı: <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/newapp/app/app.go> — 2026-12-08
- `oc new-app` kullanımı: `openshift/openshift-docs`, `enterprise-4.22`, `modules/cli-using-cli-new-app.adoc` — 2026-12-08
- Deployment'ta image tetikleyicisi: `modules/images-triggering-updates-imagestream-changes-kubernetes-about.adoc` — 2026-12-08
- `hello-web` uygulaması: [`applications/hello-web/README.md`](../../../applications/hello-web/README.md)
- `agnhost` test image'ı: <https://github.com/kubernetes/kubernetes/tree/master/test/images/agnhost> — 2026-12-08
