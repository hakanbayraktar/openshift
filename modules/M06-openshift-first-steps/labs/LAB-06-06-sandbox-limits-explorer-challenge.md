# LAB-06-06 — Challenge: Yetki ve Kota Sınırlarını Keşfedin

Bu challenge'da Developer Sandbox'ta neyi yapıp neyi yapamayacağınızı tahminle değil **kanıtla** belirlersiniz: on "yapabilir miyim?" sorusunu `oc auth can-i` ile yanıtlar, projenizin kota ve varsayılan limit değerlerini bir tabloya çıkarır, bir "Forbidden" mesajını parçalarına ayırır ve yetki ile kotanın farklı şeyler olduğunu gösterirsiniz. OpenShift Local'ı da kullanıyorsanız aynı soruları `developer` ile sorup iki ortamı karşılaştırırsınız.

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk |
| **Tür** | challenge (rehbersiz; komut kalıpları verilir, yanıtlar verilmez) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox (birincil) · ENV-01 OpenShift Local, `developer` ile karşılaştırma (GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer. cluster-admin kullanılmaz |
| **Öğrenci başına ortam** | Kendi Sandbox'ı; isteğe bağlı kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu challenge sonunda:

- Bir işlemi denemeden önce `oc auth can-i` ile yetkinizi **sorgulayabileceksiniz**.
- `ResourceQuota`, `LimitRange` ve `AppliedClusterResourceQuota` çıktılarından projenizin sınırlarını **okuyabileceksiniz**.
- Bir "Forbidden" mesajında kimin, hangi fiille, hangi kaynak üzerinde, hangi API grubunda ve hangi kapsamda reddedildiğini **açıklayabileceksiniz**.
- "Yetkim var ama yine de yapamıyorum" durumunu (kota) yetki eksikliğinden **ayırt edebileceksiniz**.
- Bir labın Sandbox'ta mı, OpenShift Local'da mı yapılabileceğine kanıtla **karar verebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** challenge
- **Hazırlık:** 2 dk · **Görevler:** ~25 dk · **Temizlik:** 2 dk · ENV-01 karşılaştırması (Görev 6) +10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.8 bölümünü (Sandbox'ın yetki ve kota sınırları, `oc auth can-i`, "Forbidden" okuma) okudunuz.
- [ ] LAB-06-03 (rol bağlamaları) ve LAB-06-04 (S1 ve S8) tamamlandı.
- [ ] Ön kontrol:

```bash
oc whoami
oc whoami --show-server
oc project -q
mkdir -p ~/m06/lab-06-06
```

**Açıklama:** Kimliğinizi, cluster'ı ve projeyi doğrular; raporunuz için bir dizin oluşturur.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Birincil ortam. Ders notunda verilen kota ve rol değerleri Sandbox'ı işleten projenin şablonundan alınmıştır; canlı değerler farklı olabilir. Bu challenge'ın amacı tam da gerçek değerleri sizin bulmanızdır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Görev 6'da `developer` ile, kendi açtığınız `lab06-limits` projesinde. Projede kota ve `LimitRange` yoktur. `kubeadmin` kullanılmaz. Görev 6 (ve Görev 3a'daki okuma komutları) VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Görev 6 aynen geçerlidir. |

## Senaryo

Bir eğitim kurumu, öğrencilerinin bir sonraki dönemde Developer Sandbox'ı mı yoksa kurumun OpenShift Local makinelerini mi kullanacağına karar verecek. Sizden bir "yetenek raporu" istendi: Sandbox'ta normal bir kullanıcı neyi yapabilir, neyi yapamaz, ne kadar kaynağı vardır? Rapordaki her satır bir komut çıktısıyla kanıtlanmalıdır; "sanırım", "galiba" kabul edilmez.

Bu challenge'da kalıcı bir nesne **oluşturmazsınız**. Görev 4'teki tek deneme, kota tarafından reddedilmesi beklenen bir istektir.

> **Kural:** Bir işlemin yapılıp yapılamayacağını önce `oc auth can-i` ile sorun. Gerçekten denemeniz istenen tek yer Görev 3 (okuma işlemleri) ve Görev 4'tür. Sandbox paylaşımlı bir ortamdır; sınırları "zorlamak" için döngüyle nesne üretmeyin.

---

## Görevler

### Görev 1 — On soru, on kanıt

Aşağıdaki tabloyu `~/m06/lab-06-06/report.md` dosyasına kopyalayın. Her satır için önce tahmininizi yazın, sonra `oc auth can-i` ile kanıtlayın ve sonucu yazın. Komutu kendiniz kurun.

| # | Soru | Tahminim | Komut | Sonuç (`yes`/`no`) |
|---|---|---|---|---|
| 1 | Kendi projemde Deployment oluşturabilir miyim? | | | |
| 2 | Cluster'daki node'ları listeleyebilir miyim? | | | |
| 3 | Yeni proje talep edebilir miyim? | | | |
| 4 | Cluster'daki bütün namespace'leri listeleyebilir miyim? | | | |
| 5 | Projemdeki `ResourceQuota` nesnelerini silebilir miyim? | | | |
| 6 | Projemde `RoleBinding` oluşturabilir miyim (projemi başkasıyla paylaşabilir miyim)? | | | |
| 7 | `openshift` projesindeki `ImageStream`'leri okuyabilir miyim? | | | |
| 8 | `openshift-console` projesindeki Pod'ları listeleyebilir miyim? | | | |
| 9 | Cluster genelinde bir `ClusterRole` oluşturabilir miyim? | | | |
| 10 | Projemdeki bir Pod'da komut çalıştırabilir miyim (`exec`)? | | | |

**Komut kalıpları:**

```bash
oc auth can-i FİİL KAYNAK
oc auth can-i FİİL KAYNAK -n PROJE
oc auth can-i FİİL KAYNAK --subresource=ALT_KAYNAK
oc auth can-i FİİL KAYNAK --all-namespaces
oc auth can-i --list
```

**Açıklama:**

- `FİİL`: `get`, `list`, `watch`, `create`, `update`, `patch`, `delete`.
- `KAYNAK`: Çoğul kaynak adı (`deployments`, `nodes`, `namespaces`, `projectrequests`, `resourcequotas`, `rolebindings`, `imagestreams`, `pods`, `clusterroles`). Adın doğru yazılışını `oc api-resources` gösterir.
- `-n PROJE`: Başka bir projeyi sorar. Cluster kapsamlı kaynaklarda (node, namespace, ClusterRole) `-n` anlamsızdır.
- `--subresource=`: Bir kaynağın alt kaynağı; ör. Pod'un `exec` veya `log` alt kaynağı.
- `--all-namespaces`: Soruyu belirli bir proje için değil, bütün cluster için sorar.
- `--list`: Etkin projede yapabildiğiniz her şeyi listeler. Uzun bir çıktıdır; tabloyu doldurmak için tek tek sormanız beklenir, `--list`'i karşılaştırma için kullanın.

> **İpucu:** `oc auth can-i` yalnızca soru sorar; hiçbir şey oluşturmaz, silmez. Yanlış yazılmış bir kaynak adı için de yanıt verebilir ve bir uyarı ekleyebilir; uyarıyı okuyun.

> **İpucu — Cluster kapsamlı kaynaklar:** `Warning: resource '...' is not namespace scoped` uyarısı, sorduğunuz kaynağın cluster kapsamlı olduğunu söyler. Bu durumda `can-i`'nin yanıtı, sorunun hangi projeyle sorulduğuna bağlı olarak yanıltıcı olabilir. Cluster kapsamlı bir kaynak için verdiğiniz `yes`/`no` yanıtını `--all-namespaces` ile ve işlemi gerçekten deneyerek (yalnızca okuma işlemleri; Görev 3) karşılaştırın. Fark görürseniz raporunuza yazın.

### Görev 2 — Kota ve varsayılan limit tablosu

Projenizin sınırlarını okuyun ve aşağıdaki tabloyu raporunuza ekleyin.

| Kalem | Kaynak nesne (ad) | Kullanılan (`Used`) | Üst sınır (`Hard`) / değer |
|---|---|---|---|
| Uzun çalışan Pod'lar: CPU isteği toplamı | | | |
| Uzun çalışan Pod'lar: bellek isteği toplamı | | | |
| Uzun çalışan Pod'lar: CPU limiti toplamı | | | |
| Build gibi kısa ömürlü Pod'lar: bellek limiti toplamı | | | |
| PVC sayısı | | | |
| Varsayılan container CPU limiti (`resources` yazılmazsa) | | — | |
| Varsayılan container bellek isteği | | — | |
| Pod sayısı (cluster düzeyi kota) | | | |
| Route sayısı (cluster düzeyi kota) | | | |
| `LoadBalancer` türünde Service sayısı | | | |

**Komut kalıpları:**

```bash
oc get resourcequota
oc describe quota
oc describe limitrange
oc get appliedclusterresourcequota
oc describe appliedclusterresourcequota
```

**Açıklama:** `oc describe quota` her `ResourceQuota`'nın `Scopes` (hangi Pod'lara uygulandığı: `NotTerminating` uzun çalışanlar, `Terminating` kısa ömürlüler) ve `Used`/`Hard` sütunlarını gösterir. `oc describe limitrange` `Default Request` ve `Default Limit` sütunlarını gösterir. Cluster düzeyindeki nesne sayısı kotaları proje içinden `AppliedClusterResourceQuota` olarak okunur; bu tür okunamıyorsa (yetki) bunu da bir bulgu olarak yazın.

Ek soru (raporunuza bir cümleyle): LAB-06-04'te `resources` yazmadığınız Pod'ların limitleri nereden gelmişti? Bu tablodaki hangi satır?

### Görev 3 — Bir "Forbidden" mesajını parçalayın

**3a.** Aşağıdaki **okuma** işlemlerinden ikisini çalıştırın ve aldığınız hata mesajlarını raporunuza kopyalayın (kullanıcı adınızı `<KULLANICI>` ile değiştirin):

```bash
oc get nodes
oc get pods -n openshift-console
oc get clusterroles
oc get resourcequota compute-deploy -o yaml
```

**Açıklama:** Bunlar okuma işlemleridir; hiçbir şeyi değiştirmez. Bazıları `Forbidden` döner, bazıları çalışabilir. Hangisinin hangisi olduğunu Görev 1'deki tahminlerinizle karşılaştırın. Son komut kotanın kendisini okur; okuyabilmeniz silebileceğiniz anlamına gelir mi?

**3b.** Her `Forbidden` mesajı için şu tabloyu doldurun:

| Parça | Mesajda | Ne anlama geliyor |
|---|---|---|
| Kim | | |
| Fiil | | |
| Kaynak | | |
| API grubu | | |
| Kapsam (cluster / proje) | | |

**3c.** Bu mesajı da aynı şekilde parçalayın ve **ne yapmanız gerektiğini** bir cümleyle yazın:

```text
Error from server (Forbidden): routes.route.openshift.io "shop" is forbidden: User "ayse" cannot delete resource "routes" in API group "route.openshift.io" in the namespace "team-shop"
```

### Görev 4 — Yetki var, ama yine de olmuyor: kota

Kendi projenizde şu iki soruyu sorun, sonra bir `LoadBalancer` Service oluşturmayı **bir kez** deneyin:

```bash
oc auth can-i create services
oc describe quota | grep -i loadbalancer
oc describe appliedclusterresourcequota | grep -i loadbalancer
oc create service loadbalancer lb-test --tcp=80:8080
```

**Açıklama:** `oc create service loadbalancer AD --tcp=PORT:HEDEF_PORT`, `type: LoadBalancer` olan bir Service oluşturmayı dener. `grep -i` büyük/küçük harf ayırmadan arar.

Raporunuza yazın:

1. `can-i` yanıtı neydi?
2. Deneme sonucu neydi? Hata mesajında hangi ifade sorunun yetki değil kota olduğunu gösteriyor?
3. "`oc auth can-i` `yes` dedi, demek ki yapabilirim" cümlesi neden her zaman doğru değildir?

> **Not:** Deneme beklenmedik şekilde başarılı olursa (Sandbox kuralları değişmiş olabilir) Service'i hemen silin: `oc delete service lb-test`. Sonucu raporunuza yazın.

### Görev 5 — Ortam seçimi (herkes için)

Aşağıdaki işlerden hangileri Developer Sandbox'ta yapılamaz, hangileri yapılabilir? Her biri için kararınızı (yapılabilir / yapılamaz) ve **kanıtınızı** (Görev 1–4'teki bir satır veya komut çıktısı) raporunuza yazın:

- a) Kendi projesinde bir web uygulaması dağıtmak
- b) Bir cluster Operator'ının durumunu incelemek (`oc get clusteroperators`)
- c) Yeni bir proje açıp ona kota tanımlamak
- d) Projesini bir sınıf arkadaşıyla `view` yetkisiyle paylaşmak
- e) Bir node'a `oc debug node/...` ile bağlanmak

### Görev 6 — (İsteğe bağlı, ENV-01) Aynı sorular, başka ortam

OpenShift Local'da `developer` ile:

```bash
oc whoami
oc new-project lab06-limits
```

Görev 1'deki on soruyu bu projede tekrar sorun ve raporunuza ikinci bir sütun ekleyin: **ENV-01 sonucu**. Ardından Görev 2'nin ilk komutlarını çalıştırın.

Raporunuza şu iki soruyu yanıtlayın:

1. Hangi sorularda iki ortam farklı yanıt verdi? Her fark için nedenini (rol: `edit` mi `admin` mi; `self-provisioner`; kota) yazın.
2. ENV-01'de kota ve `LimitRange` var mı? Bu, aynı manifest'in iki ortamda farklı davranmasına nasıl yol açar?

---

## Doğrulama

Raporunuz (`~/m06/lab-06-06/report.md`) şunları içerdiğinde challenge tamamdır:

| Kontrol | Beklenen |
|---|---|
| Görev 1 | 10 satır; her satırda **komut** ve `yes`/`no` |
| Görev 2 | Tablonun en az 8 satırı dolu; kaynak nesne adları yazılı; okunamayan satırlar "okunamadı: Forbidden" diye işaretli |
| Görev 3 | En az bir kendi `Forbidden` mesajınız ve 3c mesajı beş parçaya ayrılmış; 3c için bir eylem cümlesi |
| Görev 4 | `can-i` yanıtı, deneme sonucu ve "yetki ≠ kota" açıklaması |
| Görev 5 | Beş senaryo (a–e) için yapılabilir/yapılamaz kararı ve Görev 1–4'ten kanıt |
| Görev 6 (ENV-01 varsa) | İki sütunlu karşılaştırma ve iki sorunun yanıtı |
| Sır hijyeni | Raporda token, parola, kubeconfig içeriği yok; Sandbox kullanıcı adı `<KULLANICI>` |

Değerlendirme ölçütleri ve model yanıtlar eğitmen klasöründedir.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Warning: the server doesn't have a resource type 'X'` | Kaynak adı yanlış (tekil yazıldı veya grup gerekiyor) | `oc api-resources` çıktısında `grep -i` ile doğru adı bulun |
| `oc auth can-i` her şeye `yes` diyor | Yanlış bağlamdasınız (ENV-01'de `kubeadmin`) | `oc whoami`; `oc config use-context crc-developer` |
| `oc describe quota` boş | ENV-01 projesindesiniz veya yanlış projedesiniz | `oc project -q`; ENV-01'de beklenen |
| `appliedclusterresourcequotas ... is forbidden` | Bu tür sizin rolünüzle okunamıyor | Bulgu olarak yazın; ders notu 5.8.2'deki şablon değerleriyle karşılaştırın |
| Görev 4'te Service oluştu | Sandbox kuralları değişmiş olabilir | `oc delete service lb-test`; sonucu rapora yazın |
| `grep` sonuç vermiyor | Kota satırının adı farklı (`services.loadbalancers`) | `oc describe quota` ve `oc describe appliedclusterresourcequota` çıktısını tam okuyun |

## Temizlik

```bash
oc get service lb-test --ignore-not-found
```

**Açıklama:** Görev 4'teki Service'in oluşmadığını doğrular; çıktı boş olmalıdır. Oluştuysa `oc delete service lb-test`.

**ENV-01 (Görev 6'yı yaptıysanız):**

> **Uyarı (yıkıcı işlem):** Önce `oc whoami` ve `oc whoami --show-server` ile kontrol edin.

```bash
oc whoami
oc whoami --show-server
oc delete project lab06-limits
```

Rapor dosyanız sır içermiyorsa saklayın; mini projede ve M06'nın quiz'inde işinize yarar.

**Temizliği doğrulama:** `oc get service lb-test --ignore-not-found` boş; ENV-01'de `oc get projects` listesinde `lab06-limits` yok.

## Challenge (ek)

1. `oc auth can-i --list` çıktısında `rolebindings` satırını bulun. Hangi fiillere izniniz var? Bu izin hangi rol bağlamasından geliyor (LAB-06-03 Adım A5)?
2. Bir sınıf arkadaşınızın Sandbox projesinde Pod listeleyebilir misiniz? Önce sorun, sonra arkadaşınız size `view` rolü verdikten sonra tekrar sorun. Değişikliği hangi komutla kanıtlarsınız?

**İpucu:** `oc auth can-i list pods -n ARKADAŞIN_PROJESİ`; rol vermek için `oc adm policy add-role-to-user view KULLANICI -n PROJE` (veren kişi çalıştırır, işiniz bitince `remove-role-from-user`).

(Çözüm ve model rapor: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Neden atlanamaz:** H6'nın tek uygulamalı ölçümüdür ve bütün kursta sürekli işe yarayan bir alışkanlık kazandırır: "denemeden önce sor". Süre daralırsa Görev 6'yı ödeve bırakın, Görev 1–5'i derste yaptırın.
- **Süre dağılımı:** Görev 1 ~10 dk, Görev 2 ~6 dk, Görev 3 ~4 dk, Görev 4 ~3 dk, Görev 5 ~3 dk, Görev 6 (ENV-01) ~10 dk.
- **Sınıf düzeni:** Tahmin sütunu önemli: önce herkes tahmin etsin, sonra kanıtlasın. En çok yanlış tahmin edilen sorular (genellikle 6 ve 7) sınıf tartışmasına iyi bir başlangıçtır.
- **Paylaşımlı ortam uyarısı:** Sandbox paylaşımlıdır. "Sınırı görmek için" döngüyle Pod/Deployment üretmeye çalışan öğrenciyi durdurun; kota sınırını görmek için Görev 4'teki tek deneme yeterlidir.
- **Beklenen sonuçlar:** Model yanıtlar `instructor/challenge-solutions.md`'dedir; Sandbox'taki gerçek değerler şablondan farklıysa model yanıtı güncelleyin ve `field-notes.md`'ye yazın.
- **Sınıfa soru:** "Kurumunuzda geliştiricilere `admin` mi, `edit` mi vermeli? Neden?" (en az yetki; M10'a köprü).
- Ayrıntılı zaman planı: `instructor/notes.md`; puanlama: `instructor/rubric.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): kısmen. Görev 6 (ENV-01 `developer`, `lab06-limits`), Görev 3a'nın okuma komutları ve temizlik geçti; sonuçlar ve görüntüler eğitmen klasöründedir (`instructor/challenge-solutions.md`). Görev 1–5'in birincil ortamı olan ENV-00 (Sandbox) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` |
| Kanıt | `instructor/challenge-solutions.md` bölüm 7 ve `instructor/images/LAB-06-06-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Beklenen değerler `codeready-toolchain/host-operator` `base1ns` şablonundan (`ns_dev.yaml`, `cluster.yaml`, `spacerole_admin.yaml`) ve `openshift-docs` varsayılan rol tanımlarından (`rbac-overview.adoc`) çıkarıldı |
| Provada kapanan maddeler | ENV-01 `developer` için on `can-i` sorusunun yanıtı; `--subresource=exec` sorgusunun çalışması; cluster kapsamlı kaynaklarda `can-i`'nin proje bağlamında yanıltıcı `yes` verebilmesi (İpucu kutusu eklendi) |
| Açık engeller | Canlı Sandbox'ta doğrulanmalı: `can-i create projectrequests`; `openshift` projesindeki ImageStream okuma izni; `appliedclusterresourcequotas` okuma izni; `LoadBalancer` reddinin mesaj metni; Sandbox'ta `oc get clusterroles`'ün sonucu |

## Kaynaklar

- Sandbox kullanıcı projesi şablonu (roller, kotalar, LimitRange, nesne sayısı kotaları, boşta bekletme): <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns> — 2026-12-08
- Varsayılan cluster rolleri: `openshift/openshift-docs`, `enterprise-5.0`, `modules/rbac-overview.adoc` — 2026-12-08
- Proje oluşturma ve `self-provisioner`: `modules/about-project-creation.adoc` — 2026-12-08
- `kubectl auth can-i` başvurusu: <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_auth/kubectl_auth_can-i/>
- Sandbox koşulları: <https://developers.redhat.com/developer-sandbox/faq> (`versions.yaml`, 2026-12-07)
