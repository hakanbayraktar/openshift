# M06 — Değerlendirme Ölçütleri: LAB-06-06 Challenge Raporu ve Mini Proje

Bu belge, M06 modülündeki iki yazılı teslimi değerlendirmeniz için hazırlanmıştır:

- **A.** `LAB-06-06` Challenge raporu (`~/m06/lab-06-06/report.md`): Developer Sandbox (ve varsa OpenShift Local) yetki ve kota sınırlarının komut çıktılarıyla kanıtlanması. Model yanıtlar: `instructor/challenge-solutions.md` Bölüm 7.
- **B.** M06 mini projesi "Proje keşif raporu" (görev tanımı README Bölüm 13): `scripts/m06/seed-mini-project.sh` betiğiyle (veya eğitmen tarafından) projeye bırakılan iş yüklerinin yalnızca `oc` komutlarıyla incelenip 7 sorunun yanıtlanması.

> **Not:** Aşağıdaki geçme eşikleri modül düzeyinde önerilen değerlendirme eşikleridir; sınıfınızın genel değerlendirme politikasına göre uyarlayabilirsiniz.

## İçindekiler

- A. LAB-06-06 — Sandbox Sınırları Keşif Challenge'ı
  - A.1 Geçit ölçütleri (sır hijyeni dahil)
  - A.2 Ölçüt tablosu
  - A.3 Geçme eşiği önerisi
  - A.4 Değerlendirme süreci ve hızlı başvuru
  - A.5 Geri bildirim örnekleri
- B. Mini Proje — "Proje Keşif Raporu" (README Bölüm 13)
  - B.1 Geçit ölçütleri (sır hijyeni dahil)
  - B.2 Ölçüt tablosu (7 soru + kanıt düzeni)
  - B.3 Geçme eşiği önerisi
  - B.4 `scripts/m06/seed-mini-project.sh` için hızlı cevap anahtarı
  - B.5 Geri bildirim örnekleri

---

## A. LAB-06-06 — Sandbox Sınırları Keşif Challenge'ı

### A.1 Geçit ölçütleri

Herhangi bir geçit ölçütü sağlanmazsa raporu puanlamadan önce düzeltme isteyin.

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır ve kişisel tanımlayıcı hijyeni:** Raporda erişim token'ı (`sha256~` öneki dahil), parola, `~/.kube/config` içeriği, e-posta adresi veya gerçek Sandbox kullanıcı adı bulunmaz (kullanıcı adı yerine `<KULLANICI>` yazılır). | Rapor, teknik içeriği ne kadar iyi olursa olsun **geçmez**. Öğrenciye özel olarak bildirin; token sızdıysa hemen `oc logout` çalıştırmasını, dosyayı (ve bir Git reposuna koyduysa commit geçmişini) temizlemesini isteyin. |
| **Zorunlu görevlerin varlığı:** Görev 1, 2, 3 ve 4'ün tamamı raporda yer alır. (Görev 5 yalnızca ENV-01 kullanan öğrenciler için zorunludur; yalnız ENV-00 kullananlar için Görev 5 Soru 3'teki a–e kararları beklenir.) | Eksik görev "Yetersiz" sayılır; A.3 eşiğine göre yeniden teslim istenir. |
| **Kanıt zorunluluğu:** Yanıtlar tahmine değil, raporda açıkça yazılmış `oc` komutlarına ve gerçek çıktılara dayanır. | Komut olmadan yalnızca `yes`/`no` yazılmış raporlar yeniden düzenlenmek üzere geri gönderilir. |

Hızlı sır hijyeni taraması (rapor teslim edildiğinde çalıştırın):

```bash
grep -n -i -E 'sha256[~]|password|parola|token|certificate-authority-data|client-key-data|@' report.md || echo "no gate violation pattern found"
```

**Açıklama:** Desen; token önekini, parola/token sözcüklerini, kubeconfig sertifika/anahtar alanlarını ve e-posta adreslerini yakalar. Eşleşme çıkarsa satırı gözle inceleyin (ör. "token gizlidir" gibi zararsız bir açıklama cümlesi ihlal değildir).

### A.2 Ölçüt tablosu

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Görev 1 — On `can-i` sorusu** | İkiden fazla soru eksik, komut sözdizimi yanlış (ör. `-n` veya `--subresource=exec` kullanılmamış) veya `yes`/`no` sonucu komutla tutarsız | 10 sorunun tamamında doğru `oc auth can-i` komutu, tahmin ve gerçek `yes`/`no` sonucu var (en fazla 1 küçük sözdizimi hatası) | Tüm komutlar tam doğru (`-n openshift`, `-n openshift-console`, `--subresource=exec` dahil); tahminin yanıldığı satırlar için kısa bir açıklama eklenmiş |
| 2 | **Görev 2 — Kota ve `LimitRange` tablosu** | 8 satırdan azı dolu, kaynak nesne adları yazılmamış veya okunamayan satırlar boş bırakılmış; ek soru yanıtsız | En az 8 satır gerçek değerlerle dolu, kaynak nesne adları (`ResourceQuota`, `LimitRange`, `AppliedClusterResourceQuota`) yazılı, okunamayan satırlar "okunamadı: Forbidden" diye işaretli; ek soruda `LimitRange` bağlantısı doğru | 10 satırın tamamı eksiksiz; `NotTerminating` (uzun çalışan) ve `Terminating` (build) kapsam ayrımı ile LAB-06-04 `LimitRange` ilişkisi kendi cümleleriyle net açıklanmış |
| 3 | **Görev 3 — `Forbidden` mesajını parçalama** | Kendi `Forbidden` çıktısı veya 3c eksik; 5 parçadan (kim, fiil, kaynak, API grubu, kapsam) ikisi veya fazlası yanlış | En az bir kendi `Forbidden` çıktısı ve 3c (`ayse`/`team-shop`) 5 parçaya doğru ayrılmış; 3c için uygulanabilir bir eylem cümlesi yazılmış | `oc get resourcequota` okuma izninin silme izni anlamına gelmediği (`get` ≠ `delete`) vurgulanmış; 403 `Forbidden` ile 401 `Unauthorized` farkı doğru kurulmuş |
| 4 | **Görev 4 — Yetki ≠ kota** | `can-i` sonucu veya `LoadBalancer` denemesi eksik; "yetki yok" diye yanlış yorumlanmış | `oc auth can-i create services` (`yes`) ile `LoadBalancer` denemesinin sonucu (`exceeded quota`) raporlanmış ve "`can-i` yalnızca RBAC sorar, kotayı denetlemez" açıklaması doğru yazılmış | RBAC yetkilendirmesi ile kabul denetimi (`ResourceQuota` / `ClusterResourceQuota` / SCC) arasındaki iki aşamalı akış (README Bölüm 6) doğru özetlenmiş |
| 5 | **Görev 5 — Ortam karşılaştırması ve seçimi** | Ortam kararları (a–e) kanıtsız veya ikiden fazlası yanlış (ör. `oc get clusteroperators` için "Sandbox'ta yapılır" demek) | (a–e) işlerinden en az dördü doğru ortamla eşleştirilmiş ve Görev 1–4'teki bir satıra bağlanmış; ENV-01 kullananlarda iki sütunlu tablo ve `self-provisioner` / `LimitRange` farkı yazılmış | Beş kararın tamamı (a–e) kanıt satırıyla doğru; ENV-00 (`edit` + `rbac-edit`, kotalı) ile ENV-01 (`admin` + `self-provisioner`, kotasız) farkı somut örneklerle anlatılmış |

### A.3 Geçme eşiği önerisi

- A.1 geçit ölçütlerinin **tamamı** sağlanmış olmalı **ve**
- Ölçüt 1, 3 ve 4 en az **Yeterli** olmalı **ve**
- Beş ölçütten en fazla biri **Yetersiz** olmalı (eksik tek ölçüt geri bildirimle tamamlatılır).

### A.4 Değerlendirme süreci ve hızlı başvuru

1. Önce A.1'deki `grep` kontrolünü çalıştırın ve raporu gerçek kullanıcı adı açısından gözle tarayın.
2. Canlı Sandbox değerleri şablondan farklı olabilir; öğrencinin kendi terminal çıktısıyla rapor tablosunun **kendi içinde tutarlı** olmasına bakın.
3. Aşağıdaki sık yanılgıları kontrol edin:

| Öğrencinin yazdığı | Doğru mu? | Değerlendirme notu |
|---|---|---|
| "`oc auth can-i` `yes` dediği için her türlü Service açabilirim." | Yanlış | `can-i` yalnızca RBAC'ı kontrol eder; `LoadBalancer` kotası (`0`) kabul denetiminde reddeder. |
| "Hata `is forbidden` ile başlıyor, demek ki RBAC yetkim yok." | Eksik/Yanlış | Mesajın devamında `exceeded quota` varsa sorun yetki değil kotadır. |
| "Projemde `admin` rolündeyim, bu yüzden kotayı artırabilirim." | Yanlış | Ne `edit` ne `admin` proje kotasını değiştirebilir; ayrıca Sandbox'ta kullanıcı `edit` + `rbac-edit` rolündedir. |
| "`oc get pods -o wide` node adını gösterdi, demek ki node'ları listeleyebilirim." | Yanlış | Node adı Pod'un `spec.nodeName` alanıdır; `oc get nodes` cluster kapsamlıdır ve `Forbidden` döner. |
| "OpenShift Local'da da Sandbox'taki gibi `LimitRange` otomatik gelir." | Yanlış | ENV-01'de `developer`'ın yeni açtığı projede varsayılan `LimitRange` ve `ResourceQuota` yoktur. |

### A.5 Geri bildirim örnekleri

- **Sır hijyeni ihlali:** "Raporunuzun 1. görev çıktısında gerçek Sandbox kullanıcı adınız görünüyor. Lütfen tüm geçişleri `<KULLANICI>` ile değiştirin; eğer aynı dosyayı bir Git reposuna gönderdiyseniz geçmişten de temizleyip raporu yeniden teslim edin."
- **Yetki–kota karışıklığı:** "Görev 4'te `LoadBalancer` hatasını 'yetki eksikliği' olarak yorumlamışsınız. Oysa `oc auth can-i create services` çıktınız `yes` dönmüş; hata mesajındaki `exceeded quota` ifadesi sorunun RBAC değil kota sınırı olduğunu gösteriyor. Bu ayrımı bir cümleyle düzeltmenizi rica ederim."
- **Güçlü yan örneği:** "Görev 1'de tahmininizin yanıldığı 6. ve 7. satırları ayrıca not edip Sandbox'taki `rbac-edit` rolüyle ve `openshift` projesinin paylaşımlı yapısıyla açıklamanız çok yerinde olmuş."

---

## B. Mini Proje — "Proje Keşif Raporu" (README Bölüm 13)

Öğrenci, `scripts/m06/seed-mini-project.sh --apply` ile (veya eğitmen tarafından) projesine yerleştirilen iş yüklerini **yalnızca `oc` komutlarıyla** inceleyip 7 soruyu yanıtlayan bir Markdown raporu teslim eder.

### B.1 Geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır hijyeni (zorunlu geçit):** Raporda erişim token'ı, parola, kubeconfig içeriği, e-posta adresi veya gerçek Sandbox kullanıcı adı yoktur (`<KULLANICI>` yer tutucusu kullanılır). | Rapor, bulguları ne kadar doğru olursa olsun **geçmez** (README Bölüm 13). Öğrenciye özel olarak bildirin; token sızdıysa hemen `oc logout` yaptırın, dosyayı ve varsa repo geçmişini temizletip yeniden teslim alın. |
| **Salt `oc` kanıtı:** Her sorunun altında bulguyu elde etmek için kullanılan `oc` komutu ve çıktının ilgili bölümü yer alır. | Yalnızca düz metin yanıtı veya yalnızca Console ekran görüntüsü içeren teslimler tamamlanmak üzere geri gönderilir. |
| **Yedi sorunun tamamı:** README Bölüm 13'teki 7 sorunun hepsi için bir başlık ve yanıt bulunur. | Eksik soru "Yetersiz" sayılır. |

Hızlı sır hijyeni taraması:

```bash
grep -n -i -E 'sha256[~]|password|parola|token|certificate-authority-data|client-key-data|@' proje-kesif-raporu.md || echo "no gate violation pattern found"
```

### B.2 Ölçüt tablosu (7 soru + kanıt düzeni)

| # | Ölçüt (README §13 sorusu) | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Soru 1 — İş yükleri (tür, ad)** | İş yüklerinden biri veya fazlası atlanmış ya da yanlış tür yazılmış | Projedeki bütün iş yükleri (tür ve ad) doğru listelenmiş (ör. `Deployment`: `m06-web`, `m06-api`, `m06-broken`; ayrıca `Service` ve `Route`) | `oc status` ve `oc get deployment,service,route` çıktıları birlikte yorumlanmış; `oc get all`'ın göstermediği türlere de (`configmap`, `secret`, `pvc`) bakıldığı belirtilmiş |
| 2 | **Soru 2 — Kullanılan image'lar** | Image adları veya etiketleri eksik/yanlış | Her iş yükünün tam image adı ve etiketi (`jsonpath`, `custom-columns` veya `describe` ile) doğru çıkarılmış | Tek komutla okunaklı tablo (`-o 'custom-columns=...'` veya `jsonpath`) kurulmuş; `m06-broken`'daki şüpheli `:does-not-exist` etiketi daha bu aşamada fark edilmiş |
| 3 | **Soru 3 — İstenen ve hazır kopya sayısı** | Kopya sayıları eksik veya `spec` ile `status` karıştırılmış | Her iş yükü için istenen ve hazır kopya sayısı doğru (`m06-web` 2/2, `m06-api` 1/1, `m06-broken` 0/1) | `READY` sütunu `spec.replicas` (istenen) ile `status.readyReplicas` (gerçek) ayrımı üzerinden net biçimde açıklanmış |
| 4 | **Soru 4 — Dış erişim (`Route`)** | Hangi iş yükünün dışarı açık olduğu yanlış veya Route adresi yok | `m06-web` için `Route` bulunduğu ve adresi belirtilmiş; `m06-api` (ve `m06-broken`) için `Route` olmadığı, yalnızca cluster içi erişildiği doğru yazılmış | `Route`'un TLS sonlandırması (`edge`, HTTP→HTTPS `Redirect`) ve `Service` hedefi (`m06-web:8080`) de raporlanmış; `curl` veya `oc describe route` ile doğrulanmış |
| 5 | **Soru 5 — Sağlıksız iş yükü teşhisi** | Sağlıksız iş yükü bulunamamış veya kök neden yanlış ("CrashLoopBackOff" demek) | `m06-broken` Pod'unun `ImagePullBackOff` / `ErrImagePull` durumunda olduğu, `oc describe pod` Events çıktısı ve `oc logs` durumu raporlanarak kök nedenin var olmayan image etiketi (`does-not-exist`) olduğu belirtilmiş | Container hiç başlayamadığı için `oc logs`'un boş/hata döndüğü ve bu yüzden asıl teşhisin `Events` üzerinden yapıldığı açıkça vurgulanmış; düzeltme önerisi (geçerli `10.3` etiketi) eklenmiş |
| 6 | **Soru 6 — Kota kullanımı** | Kota hiç sorgulanmamış veya ENV-01'de boş çıktı hata sanılmış | ENV-00'da `oc describe quota` ile `Used`/`Hard` okunup en çok dolan kalem belirtilmiş; ENV-01'de projede `ResourceQuota` bulunmadığı komut çıktısıyla raporlanmış | Hem `ResourceQuota` hem `LimitRange` (ve okunabiliyorsa `AppliedClusterResourceQuota`) incelenmiş; 3 iş yükünün toplam istek/limit etkisi (`70m/224Mi`, `700m/896Mi`) yorumlanmış |
| 7 | **Soru 7 — Rolünüz ve erişenler** | Hiç sorgulanmamış veya `view` rolünde `Forbidden` alınca boş bırakılmış | `oc get rolebindings` (veya `oc auth can-i`) ile kendi rolü ve projeye erişenler raporlanmış; rol bağlamaları görülemiyorsa (`view` senaryosu) bunun en az yetki gereği beklenen bir bulgu olduğu yazılmış | `system:*` servis hesabı bağlamaları ile kullanıcı bağlamaları (`admin` veya `edit` + `rbac-edit`) birbirinden ayrılmış |
| 8 | **Komut uygunluğu ve sunum** | Komutlar modül dışı, kopyalanamayacak kadar bozuk veya çıktılar ham ve okunaksız şekilde yığılmış | Her sorunun altında doğru `oc` komutu ve yalnızca ilgili çıktı satırları temiz biçimde verilmiş; `custom-columns` tek tırnakla yazılmış | Komutlar kısa, tekrarlanabilir ve güvenli; oturum başında `oc whoami` / `oc project -q` doğrulaması eklenmiş |

### B.3 Geçme eşiği önerisi

- B.1 geçit ölçütlerinin **tamamı** (özellikle sır hijyeni) sağlanmış olmalı **ve**
- Ölçüt 1, 4, 5 ve 8 en az **Yeterli** olmalı **ve**
- Sekiz ölçütten en fazla ikisi **Yetersiz** olmalı (eksik ölçütler geri bildirimle tamamlatılır).

### B.4 `scripts/m06/seed-mini-project.sh` için hızlı cevap anahtarı

Öğrenci mini projeyi `bash scripts/m06/seed-mini-project.sh --apply` ile kendi projesinde çalıştırdıysa beklenen teknik bulgular şunlardır (tüm kaynaklar `course-lab=m06-mini-project` etiketlidir):

| Soru | Beklenen bulgu | Önerilen `oc` komutu |
|---|---|---|
| 1. İş yükleri | 3 `Deployment`: `m06-web`, `m06-api`, `m06-broken` (ayrıca 2 `Service`: `m06-web`, `m06-api` ve 1 `Route`: `m06-web`) | `oc status` · `oc get deployment,service,route -l course-lab=m06-mini-project` |
| 2. Image'lar | `m06-web` → `registry.access.redhat.com/ubi10/httpd-24:10.3` · `m06-api` → `registry.k8s.io/e2e-test-images/agnhost:2.68.0` · `m06-broken` → `registry.access.redhat.com/ubi10/ubi-minimal:does-not-exist` | `oc get deployments -l course-lab=m06-mini-project -o 'custom-columns=AD:.metadata.name,IMAGE:.spec.template.spec.containers[0].image'` |
| 3. Kopya sayısı | `m06-web`: 2/2 · `m06-api`: 1/1 · `m06-broken`: 0/1 | `oc get deployments -l course-lab=m06-mini-project` |
| 4. Dış erişim | Yalnızca `m06-web` dışarıya açık (`Route/m06-web`, `tls.termination: edge`, `insecureEdgeTerminationPolicy: Redirect`). `m06-api` yalnızca `ClusterIP` Service ile iç erişimli; `m06-broken`'ın Service'i ve Route'u yok. | `oc get routes -l course-lab=m06-mini-project` · `oc describe route m06-web` |
| 5. Sağlıksız iş yükü | `m06-broken` Pod'u `ErrImagePull` / `ImagePullBackOff` durumunda. Container hiç başlamadığı için `oc logs` çıktı vermez (`ContainerCreating` / `Waiting`); `oc describe pod` Events bölümünde `registry.access.redhat.com/ubi10/ubi-minimal:does-not-exist` image'ının çekilemediği görünür. Olası neden: yanlış/var olmayan image etiketi. | `oc get pods -l course-lab=m06-mini-project` · `oc describe pod -l app=m06-broken` · `oc get events --sort-by=.lastTimestamp` |
| 6. Kota kullanımı | Betiğin 3 iş yükü toplamda `70m` CPU / `224Mi` bellek isteği ve `700m` CPU / `896Mi` bellek limiti tanımlar. ENV-00'da `oc describe quota` (`compute-deploy` vb.) ile en yüksek kullanım oranına sahip kalem raporlanır (projedeki diğer iş yüklerine bağlı). ENV-01'de `No resources found` (kota tanımlı değil) doğru bulgudur. | `oc describe quota` · `oc describe limitrange` |
| 7. Rol ve erişenler | ENV-00: `<KULLANICI>-edit` (`edit`) + `<KULLANICI>-rbac-edit` (`rbac-edit`) + `crtadmin-*` / `system:*`. ENV-01: `developer` için `admin` + `system:*`. Eğer eğitmen öğrenciye yalnızca `view` rolü açtıysa `oc get rolebindings` `Forbidden` döner ve bu durum "en az yetki ilkesi gereği erişim listesini göremiyorum" şeklinde doğru bir bulgu olarak kabul edilir. | `oc get rolebindings -o 'custom-columns=AD:.metadata.name,ROL:.roleRef.name,KIME:.subjects[*].name'` · `oc auth can-i --list` |

**Temizlik hatırlatması:** Değerlendirme bittikten sonra öğrenciden `bash scripts/m06/seed-mini-project.sh --delete` çalıştırıp `oc get all -l course-lab=m06-mini-project` çıktısının boş olduğunu doğrulamasını isteyin.

### B.5 Geri bildirim örnekleri

- **Sır hijyeni geçidi:** "Raporunuzun 1. bölümünde `oc whoami` çıktısındaki gerçek kullanıcı adınız ve kubeconfig dosya içeriğinden bir bölüm yer alıyor. Sır hijyeni geçit ölçütü gereği raporu puanlayamıyorum. Lütfen önce token sızıntısı ihtimaline karşı `oc logout` yapın, rapordaki hassas alanları `<KULLANICI>` ile değiştirip kubeconfig satırlarını çıkarın ve yeniden teslim edin."
- **Eksik teşhis (Soru 5):** "`m06-broken` Pod'unun sağlıksız olduğunu doğru tespit etmişsiniz ancak yalnızca `oc get pods` çıktısını koymuşsunuz. `oc describe pod` çıktısındaki `Events` bölümünü ekleyip sorunun `CrashLoopBackOff` değil, var olmayan `:does-not-exist` etiketinden kaynaklanan `ImagePullBackOff` olduğunu belirtirseniz bu ölçüt tam sağlanır."
- **Güçlü yan örneği:** "Soru 4'te yalnızca `Route` adresini yazmakla kalmayıp `m06-web` üzerindeki `edge` TLS yapılandırmasını ve `m06-api` için `Route` bulunmadığını kanıtlarıyla göstermeniz çok iyi; ekip içi ilk gün keşif raporu için tam beklenen netlikte."
