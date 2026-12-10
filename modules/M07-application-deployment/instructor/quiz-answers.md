# M07 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.** Challenge çözümleri için `instructor/challenge-solutions.md` dosyasına bakın.

## Hedef kapsama özeti

| Hedef | Sorular | Adet |
|---|---|---|
| H1 — Hazır image'dan dağıtım, Service, güvenlik varsayılanı | A1, A2, C1, D1, E1 | 5 |
| H2 — Route, edge/passthrough/re-encrypt seçimi | A3, A4, B1, B2, C2, E2 | 6 |
| H3 — S2I build, BuildConfig/Build/ImageStream | A5, A6, A12, C3, E1 | 5 |
| H4 — Rollout, izleme, rollback, ölçekleme | A7, A8, B3, C4, D2, E3 | 6 |
| H5 — RollingUpdate/Recreate, Route ağırlıklarıyla mavi-yeşil/kanarya | A9, A10, C5, D2, E3 | 5 |
| H6 — Build/rollout hatasını log ve event ile teşhis | A11, A12, D1, D2, D3 | 5 |
| H7 — İstek yolu (Pod → Service → Route), router, NetworkPolicy | A11, B4, C1, D3, E2 | 5 |

Toplam 27 soru: A 12, B 4, C 5, D 3, E 3. Her hedef Bölüm A'da en az iki kez (H1: A1–A2, H2: A3–A4, H3: A5–A6 ve A12, H4: A7–A8, H5: A9–A10, H6: A11–A12), genel toplamda en az beş kez ölçülür. H7 Bölüm A'da yalnızca A11'de (H6 ile birlikte) bulunur; B4, C1, D3 ve E2 ile tamamlanır. Birden fazla hedefi ölçen sorular tabloda ilgili hedeflerin hepsinde sayılır.

**Puanlama önerisi (toplam 100 puan):**

- Bölüm A: soru başına 2 puan (12 × 2 = 24)
- Bölüm B: soru başına 4 puan, gerekçe dahil (4 × 4 = 16). Yalnızca "Doğru/Yanlış" yazıp gerekçe vermeyen öğrenciye yarım puan (2 puan) verin.
- Bölüm C: soru başına 6 puan (5 × 6 = 30). Alt maddeler eşit dağıtılır (C1: 4 madde × 1,5; C2–C5: 5 madde × 1,2). Küçük sözdizimi hatası (ör. eksik `--timeout` birimi) yarım madde puanı kırar; yanlış nesne veya yanlış komut ailesi madde puanını sıfırlar.
- Bölüm D: senaryo başına 10 puan (3 × 10 = 30). Dağılım ilgili senaryoda verilmiştir.
- Bölüm E: puanlanmaz; sözlü değerlendirme veya sınıf tartışmasında kullanılır (0).
- Toplam: 24 + 16 + 30 + 30 = 100. Geçme notu önerisi: 70.

> **Not — Doğrulama durumu:** Ders notu ve lablar OpenShift 4.22 ve 5.0 kaynak kodu ile dokümantasyonuna göre hazırlanmıştır (`DOCUMENTED`); komutlar gerçek bir cluster'da henüz çalıştırılmamıştır. B1'deki "düz HTTP isteğinin tam durum kodu" ders notunda "canlı provada doğrulanmalı" diye işaretlidir; cevap anahtarı ders notundaki ifadeyi (router'ın "Application is not available" sayfası, 503) izler. Canlı provada farklı bir kod çıkarsa bu belge ve B1 güncellenir.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** `oc new-app IMAGE` harici bir image için ImageStream, Deployment ve image'ın açtığı portlar için bir Service oluşturur; Deployment'a `image.openshift.io/triggers` annotation'ını ekler. `Route` oluşturmaz, çıktının sonunda `oc expose service/...` önerir.
Çeldiriciler: a) Service ve ImageStream da otomatik oluşur (bunları üretmeyen komut `oc create deployment`'tır); c) `BuildConfig` ve `Build` yalnızca Git kaynağından `new-app`'te oluşur, hazır image'da kaynak kod derlenmez; hiçbir durumda Route üretilmez; d) `oc new-app` varsayılan olarak `Deployment` üretir, `DeploymentConfig` yalnızca `--as-deployment-config` ile oluşur ve zaten kullanımdan kaldırılacaktır (deprecated).
Hedef: H1 · Ders notu 5.1.2, 5.1.3, 5.6 · LAB-07-01 Adım 6.

**A2. Doğru: b)** Normal kullanıcı projesinde Pod'lar `restricted-v2` SCC'si ile kabul edilir; container, image'daki `USER` ne olursa olsun projenin UID aralığından rastgele bir UID ile, birincil grubu `0` olarak çalışır. Bu yüzden image'ın yazacağı dizinleri root grubuna açması gerekir (`chgrp -R 0` + `chmod -R g=u`).
Çeldiriciler: a) `USER` satırı kullanılmaz; labda `uid=1000680000` görülür, 1001 değil; c) `restricted-v2` root çalışmayı yasaklar; root isteyen image çöker (D1); d) UID'yi SCC atar, kullanıcı veya yönetici elle yazmak zorunda değildir.
Hedef: H1 · Ders notu 5.2 · LAB-07-01 Adım 3 ve Eğitmen Notu sorusu.

**A3. Doğru: c)** Passthrough'ta router TLS'i çözmez, bağlantıyı aynı TLS oturumu olarak Pod'a geçirir; hangi Route'a gideceğini SNI'den anlar, istemci Pod'un sertifikasını görür. mTLS, uçtan uca şifreleme zorunluluğu ve HTTP olmayan TLS protokolleri passthrough'un tipik kullanım nedenleridir.
Çeldiriciler: a) edge'de TLS router'da sonlanır, istemci sertifikası router'da biter ve Pod'a düz HTTP gider; b) re-encrypt'te router içeriği çözer (ve yol, çerez, başlık kullanabilir); "router'da hiç çözülmeyecek" kuralını ihlal eder; d) Güvensiz Route trafiği şifrelemez; Pod'un TLS yapması Route'u TLS'siz bırakmaz, kullanıcı trafiği HTTP olur.
Hedef: H2 · Ders notu 5.5.1, 5.5.3 · LAB-07-03 (passthrough).

**A4. Doğru: b)** Re-encrypt'te router istemciyle kendi (varsayılan joker veya Route'a verilen) sertifikasıyla TLS konuşur, isteği çözer, sonra Pod'a yeni bir TLS bağlantısı açar. Router'ın Pod sertifikasına güvenmesi gerekir (`--dest-ca-cert` verilmezse varsayılan Service CA; Pod sertifikası bir service serving certificate ise ek bir şey gerekmez).
Çeldiriciler: a) passthrough'u anlatır; c) edge'i anlatır; d) Router içeriği çözdüğü için re-encrypt'te yol, çerez ve başlık özellikleri kullanılır, kısıt passthrough'a aittir.
Hedef: H2 · Ders notu 5.5.1, 5.5.4 · LAB-07-03 (re-encrypt).

**A5. Doğru: b)** `oc start-build` BuildConfig'ten yeni bir `Build` (`BUILDCONFIG-NUMARA` adıyla) oluşturur; build Pod'u builder image (`python:3.12-ubi9`) ile kaynağı birleştirip `assemble` çalıştırır, sonuç dahili registry'ye gider ve `output.to` olan `notes-api:latest` ImageStreamTag'i yeni digest'e taşınır. Deployment'taki `image.openshift.io/triggers` annotation'ı image alanını günceller ve yeni bir revizyonla rollout başlar.
Çeldiriciler: a) Deployment image'ı elle değil tetikleyiciyle güncellenir; c) BuildConfig silinmez, çıktı dahili registry'ye gider; d) Build image üretir, yalnızca commit okumaz.
Hedef: H3 · Ders notu 5.7.2, 5.7.5, 6(b) · LAB-07-04 Adım 5–6.

**A6. Doğru: b)** ImageStream bir registry değildir; image'lara işaret eden takma ad ve geçmiş tutar. `oc tag KAYNAK HEDEF` hedef etiketi kaynağın **şu anki** digest'ine bağlar; `latest` sonra yeni digest'e taşınsa da `v1` eski digest'te kalır. Bu, sürüm disiplininin ImageStream karşılığıdır.
Çeldiriciler: a) Etiketler bağımsızdır, yalnızca `latest` build çıktısıdır; c) Build çıktıları dahili registry'de durur, ImageStream bu image'ları gösterir; d) `oc tag` işaretçi oluşturur, image kopyalamaz.
Hedef: H3 · Ders notu 5.8.1–5.8.3 · LAB-07-04 Adım 6 (`oc tag`) ve Adım 8 (ikinci build).

**A7. Doğru: c)** Kopya sayısı (`spec.replicas`) Pod şablonunun parçası değildir; `oc scale` revizyon oluşturmaz (LAB-07-05 Adım 6'da `oc rollout history` aynı kalır).
Çeldiriciler: a) `oc set env` Pod şablonunu değiştirir; yeni revizyon; b) `oc set probe` de şablonu değiştirir (LAB-07-05 Adım 1'de revizyon oluşur); d) `oc rollout restart` şablona zaman damgası annotation'ı ekler; yeni revizyon.
Hedef: H4 · Ders notu 5.9.1–5.9.3 · LAB-07-05 Adım 1, 6.
Ek not (eğitmen): `oc new-app` ile oluşan Deployment'ta ilk gerçek image genellikle revizyon 2'dedir, çünkü revizyon 1 yer tutucu image'lıdır (bkz. B3).

**A8. Doğru: b)** `oc rollout undo` bir image etiketini değil, Pod şablonunun tamamını (image, ortam değişkenleri, probe) önceki revizyondaki haline döndürür. Geri dönüş yeni bir revizyon numarası alır; döndüğünüz eski numara listeden kalkar. `--to-revision=N` ile belirli bir revizyona dönülür.
Çeldiriciler: a) Yalnızca image'ı değil, bütün şablonu geri alır; image bir etiketle yazılıysa ve etiket taşındıysa önceki image'a gitmeyebilir; c) Kopya sayısı şablonda değildir, undo onu geri almaz; d) Eski ReplicaSet'ler silinmez, tam tersine geri dönüş için saklanır (varsayılan son 10).
Hedef: H4 · Ders notu 5.9.2 · LAB-07-05 Adım 5.

**A9. Doğru: a)** `maxSurge = 25% × 4 = 1` (yukarı yuvarlanır) → en çok 5 Pod. `maxUnavailable = 25% × 4 = 1` (aşağı yuvarlanır) → en az 3 Pod hazır kalır.
Çeldiriciler: b) iki değeri de 2 sanmak (%50) veya yuvarlamayı ters yapmaktır; c) `maxUnavailable`'ı 0 sanmak; bu, `replicas: 2` için doğru olurdu (0,5 → 0); d) `maxSurge`'ü 0 sanmak; varsayılan %25'tir.
Hedef: H5 · Ders notu 5.10.1 (hesap örneği) · LAB-07-05 Adım 3 "Düşünün", Challenge 2.

**A10. Doğru: b)** Ağırlıklar görecelidir (0–256); ilk yazılan Service birincil hedef (`spec.to`), diğerleri `alternateBackends` olur (en fazla 3 ek). Komut Deployment'ları ölçeklemez; yeni sürümün yeterli kopyası olduğundan emin olunmalıdır.
Çeldiriciler: a) Toplamın 100 olması gerekmez; 90/10 ile 9/1 aynı oranı verir; c) Ders notuna göre (router şablon kaynağından doğrulanmış) birden çok etkin hedefli Route'ta annotation yoksa router zaten ağırlıklı `roundrobin` yazar; `balance=roundrobin` annotation'ı bu durumda dağılımı değiştirmez (belgenin "varsayılan `random`" ifadesi tek hedefli Route içindir); d) `oc set route-backends` listeyi yeniden yazar; komutta adı geçmeyen Service Route'tan çıkar (LAB-07-07 Görev 5'te `v1`'in kaybolması buna örnektir).
Hedef: H5 · Ders notu 5.10.3 · LAB-07-06 Adım 6, LAB-07-07 Görev 3–5.
Ek not (eğitmen): `curl` çerez saklamadığı için ağırlıklara yakın dağılım görür; tarayıcı yapışkanlık çerezi nedeniyle hep aynı sürümde kalabilir (LAB-07-07 Challenge 2). `balance=source` ise tek makineden çalışan `curl` döngüsünü hep aynı arka uca götürür.

**A11. Doğru: b)** Pod `Running` ama Route 503 veriyorsa en sık neden Service ile Pod arasındaki bağın kopuk olmasıdır: seçici etiketlerle eşleşmiyor veya `targetPort` container'ın dinlediği portla uyuşmuyor. İsteğin yolu içten dışa izlenir; üçüncü halka `EndpointSlice`'tır: boş veya yanlış portlu ise 503 beklenir.
Çeldiriciler: a) DNS sorunu "Could not resolve host" veya zaman aşımı verir, router'ın "Application is not available" sayfasını değil; c) SCC, Pod'un oluşup oluşmayacağını belirler; Pod zaten `Running`'dir ve `anyuid` çözüm olarak önerilmez; d) Edge Route normal çalışır; edge'de 503 ancak düz HTTP + `insecureEdgeTerminationPolicy: None` gibi özel bir durumda görülür (B1).
Hedef: H6, H7 · Ders notu 5.3 (Uyarı), 5.4.6, 11 · LAB-07-02 (503 gözlemi), LAB-07-01 Challenge 2.

**A12. Doğru: b)** Log satırı Git depo adresine erişilemediğini gösterir (adres yanlış, depo özel veya cluster'dan GitHub'a erişim yok). Örnekteki adres `.gti` yazım hatası içerir. İlk adım adresi (`oc get bc notes-api -o jsonpath='{.spec.source.git.uri}{"  "}{.spec.source.contextDir}{"\n"}'`, `oc describe build notes-api-1`) ve deponun herkese açık olup olmadığını denetlemektir; sonra `oc start-build notes-api --follow`.
Çeldiriciler: a) Başarısız build Deployment'a dokunmaz; geri alınacak bir rollout yoktur; c) Sorun root yetkisi değildir; `anyuid` hiçbir koşulda ilk çözüm olmamalıdır; d) `targetPort` Service'e ait bir ayardır; build ile ilgisi yoktur.
Hedef: H3, H6 · Ders notu 5.7.3, 5.7.5, 11 (ilk iki satır) · LAB-07-04 Adım 3 ve Sık Karşılaşılan Hatalar.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

**B1. Yanlış.** `--insecure-policy=Redirect` verilmezse `insecureEdgeTerminationPolicy` varsayılan `None` olur: aynı host'a düz HTTP ile gelen istek Route'a hiç eşlenmez ve router'ın "Application is not available" sayfasını (ders notuna göre 503) alır; uygulamaya ulaşmaz. Yönlendirme için `oc create route edge ... --insecure-policy=Redirect` gerekir. (Tam durum kodu canlı provada doğrulanacaktır.)
Puan: Yanlış + `None`/Redirect gerekçesi 4; yalnızca "Yanlış" 2.
Hedef: H2 · Ders notu 5.5.2, 11 · LAB-07-02 Adım 5–6.

**B2. Doğru.** Passthrough'ta router şifreli bağlantıyı çözmediği için HTTP içeriğini (yol, çerez, başlık) göremez; yol tabanlı yönlendirme (`--path`) ve HTTP çerezleri kullanılamaz. Hangi Route'a gideceğini TLS el sıkışmasının başındaki SNI alanından anlar. Yük dengeleme varsayılanı `source`'tur.
Puan: Doğru + SNI gerekçesi 4; yalnızca "Doğru" 2.
Hedef: H2 · Ders notu 5.5.3 · LAB-07-03.

**B3. Yanlış.** `oc new-app`, image tetikleyicili container'ın image alanına önce tek bir boşluk (`" "`) yazar; Deployment denetleyicisi bu yer tutucu şablonla revizyon 1'i ve Pod üretemeyen bir ReplicaSet açar. Gerçek image genellikle revizyon 2'dedir; revizyon 1'e dönmek Pod üretmez. Revizyon numarasını ezberlemeyin, geri dönmeden önce `oc rollout history deployment/AD --revision=N` ile image'ı okuyun.
Puan: Yanlış + yer tutucu gerekçesi 4; yalnızca "Yanlış" 2.
Hedef: H4 · Ders notu 5.9.1 (Not) · LAB-07-04 Adım 7, LAB-07-05 Challenge 1, LAB-07-01 Adım 6 ("İki ReplicaSet neden var?").

**B4. Yanlış.** Router HostNetwork ile çalışıyorsa (platform `None`, bare metal, OpenShift Local) trafik Pod'lara node'un kendi ağından geliyormuş gibi görünür; OVN-Kubernetes bunu `openshift-host-network` projesi (`policy-group.network.openshift.io/host-network` etiketi) olarak değerlendirir. Bu projede `ingress` etiketi yoksa (eski sürümler, OCPBUGS-29299), yalnızca `ingress` etiketini seçen politika router'ın isteklerini reddeder; Route 503 veya zaman aşımı verir. Çözüm iki `namespaceSelector` maddesini birlikte yazmaktır. Not: Kursun OpenShift Local 5.0.0 provasında proje iki etiketi de taşıyordu ve tek seçicili politika Route'u bozmadı; öğrenci bunu gerekçe gösterip "benim ortamımda çalıştı" derse, sorudaki "etiketi taşımayan" koşulunu hatırlatın.
Puan: Yanlış + host-network gerekçesi 4; yalnızca "Yanlış" 2.
Hedef: H7 · Ders notu 5.4.7, 9 (Güvenlik), 11 · LAB-07-02 Ek-2.

---

## Bölüm C — Komut Yazma

**C1.** (H1, H7)
a) `oc create deployment hello-web --image=ghcr.io/hakanbayraktar/hello-web:v3 --port=8080` (lab `--image="$APP_IMAGE"` kullanır; değişken de kabul edilir)
b) `oc expose deployment hello-web --port=8080`
c) `oc get endpointslices -l kubernetes.io/service-name=hello-web`
d) `oc expose service hello-web`
Dikkat: d) için `oc expose deployment` yazan öğrenci ikinci bir Service denemesi yapar (zaten var). Route bir Service'e işaret eder; "Service olmadan Route olmaz". `oc create route edge` TLS'li Route'tur ve burada istenen değildir.
Hedef: H1, H7 · Ders notu 5.3, 5.4.3 · LAB-07-01 Adım 2, 4; LAB-07-02 Adım 2.

**C2.** (H2)
a) `oc create route edge hello-web-secure --service=hello-web --insecure-policy=Redirect`
b) `oc create route passthrough tls-app-passthrough --service=tls-app --port=https`
c) `oc create route reencrypt tls-app-reencrypt --service=tls-app --port=https`
d) `oc annotate service tls-app service.beta.openshift.io/serving-cert-secret-name=tls-app-cert`
e) `openssl s_client -connect HOST:443 -servername HOST </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer`
Dikkat: e) için `-servername` (SNI) unutulursa router doğru Route'u seçemez; `</dev/null` bağlantıyı hemen kapatır.
Hedef: H2 · Ders notu 5.4.3, 5.5.2–5.5.5, 5.5.7 · LAB-07-02 Adım 5; LAB-07-03.

**C3.** (H3)
a) `oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api`
b) `oc logs -f bc/notes-api`
c) `oc start-build notes-api --follow` (`-F` kısaltması da kabul edilir)
d) `oc tag notes-api:latest notes-api:v1`
e) `oc describe is notes-api`
Dikkat: a) için `~` işareti ve `--context-dir` kurs reposunda zorunludur (depo birden çok uygulama içerir). e) için `oc get istag` yalnızca etiketleri listeler, önceki digest'leri göstermez; kısmi puan.
Hedef: H3 · Ders notu 5.7.3, 5.7.5, 5.8.2, 5.8.3 · LAB-07-04 Adım 2, 3, 6, 8.

**C4.** (H4)
a) `oc set env deployment/notes-api APP_VERSION=v2`
b) `oc rollout status deployment/notes-api --timeout=120s`
c) `oc rollout history deployment/notes-api` ve `oc rollout history deployment/notes-api --revision=2`
d) `oc rollout undo deployment/notes-api --to-revision=2`
e) `oc scale deployment/notes-api --replicas=3`
Dikkat: Geri dönüş yeni bir numara alır (A8). Revizyon 2'ye dönmeden önce `--revision=2` ile içeriğin beklenen sürüm olduğunu doğrulamak iyi uygulamadır.
Hedef: H4 · Ders notu 5.9.1–5.9.3 · LAB-07-05 Adım 3, 5, 6.

**C5.** (H5)
a) `oc set route-backends notes notes-blue=90 notes-green=10`
b) `oc set route-backends notes`
c) `oc set route-backends notes --adjust notes-green=+40%`
d) `oc patch deployment/notes-blue --type=merge -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'`
e) `oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz` (labda `--period-seconds=2` de eklenir; zorunlu değildir)
Dikkat: d) için `rollingUpdate: null` olmadan API "Recreate için rollingUpdate verilemez" diyerek isteği reddeder. Geri almak için `{"spec":{"strategy":{"type":"RollingUpdate"}}}`.
Hedef: H5 · Ders notu 5.10.1–5.10.3 · LAB-07-06 Adım 3, 6; LAB-07-07 Görev 3.

---

## Bölüm D — Sorun Giderme Senaryosu

**D1. Senaryo 1 — Docker Hub'dan gelen image açılmıyor (H1, H6; 10 puan: her madde 2)**

a) `CrashLoopBackOff`'ta container sürekli çöküp yeniden başlar; şu anki çalıştırma henüz bir şey yazmamış olabilir. `oc logs POD --previous` bir önceki (çöken) çalıştırmanın logunu verir ve çökme nedenini gösterir.
b) OpenShift normal kullanıcı projesinde Pod'u `restricted-v2` SCC'si ile çalıştırır: rastgele bir UID ve birincil grup `0`. Resmî `nginx` image'ı root varsayar: 80 portunu dinler ve açılışta `/var/cache/nginx` altına dizin açmaya çalışır; bu dizin rastgele UID'e yazılabilir değildir, `Permission denied (13)`.
c) `anyuid` SCC'si cluster-admin yetkisi ister, güvenlik sınırını gevşetir ve sorunu gizler; Sandbox'ta zaten yapılamaz. Yalnızca istisnai durumlarda bir yöneticinin bilinçli kararıdır. Güvenlik kontrollerini sorunu gizlemek için gevşetmek kurs kurallarına aykırıdır.
d) Image'ı düzeltmek veya OpenShift'e hazır bir eşdeğerini seçmek: root gerektirmez, 1024 üstü port (genellikle 8080), yazılacak dizinler root grubuna ait ve grup yazılabilir (`chgrp -R 0` + `chmod -R g=u`), `/etc/passwd`'de kullanıcı adına güvenmez. Kursta bu koşulları sağlayanlar: `ghcr.io/hakanbayraktar/hello-web:v3` ve `registry.access.redhat.com/ubi10/httpd-24:10.3`. (UBI tabanlı Red Hat image'ları ve S2I builder'ları da.)
e) `oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'` (beklenen: `restricted-v2`) ve `oc exec "$POD" -- id` (UID `0` değil, projenin aralığında; `gid=0`). Alternatif: `oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'`.
Hedef: H1, H6 · Ders notu 5.2, 11 · LAB-07-01 Adım 3 ve Challenge 1 (sistematik `CrashLoopBackOff` teşhisi M08'dedir).

**D2. Senaryo 2 — Takılan rollout, kesinti var mı? (H4, H5, H6; 10 puan: a 3, b 2, c 2, d 3)**

a) Kopya sayısı 2 iken varsayılan `maxUnavailable` 25% × 2 = 0,5 → aşağı yuvarlanır → **0**; `maxSurge` yukarı yuvarlanarak 1 olur. Yeni Pod hazır olmadan hiçbir eski Pod kapatılmaz; yalnızca bir yeni Pod açıldı ve o hiç hazır olmadığı için Service'e eklenmedi. Eski iki Pod hizmet vermeye devam ettiği için döngüde yalnızca `200` ve `v2` görünür. (Readiness probe de gerekli: probe yoksa Pod başlar başlamaz hazır sayılırdı.)
b) Dönmez. Deployment kendiliğinden geri almaz; geçiş yerinde durur ve bekler. Varsayılan 600 saniye (`progressDeadlineSeconds`) sonra `Progressing` koşulunu `False` (`ProgressDeadlineExceeded`) yapar ve bekler; karar operatöre aittir. `oc rollout status` zaman aşımı hatası bu durumda beklenen sonuçtur.
c) `oc get pods -l deployment=notes-api` (hangi Pod `CrashLoopBackOff`), `oc logs notes-api-9b4f6d8c7a-zt5qp --previous` (logda `FAULT_MODE=crash: exiting on purpose ...`), `oc describe pod notes-api-9b4f6d8c7a-zt5qp` (Events, `Last State: Terminated`, Exit Code). Hatalı revizyonun şablonu için `oc rollout history deployment/notes-api --revision=N`.
d) `oc rollout undo deployment/notes-api` (gerekirse `--to-revision=N`), ardından `oc rollout status deployment/notes-api --timeout=120s`. Pod şablonunun tamamı (hem `APP_VERSION` hem `FAULT_MODE`) geri alınır. Tuzak: Deployment'ta image tetikleyicisi varsa ve farklı image'lı bir revizyona dönülürse tetikleyici image alanını ImageStreamTag'in gösterdiği image ile geri yazabilir; bu yüzden önce yalnızca image tetikleyicisini duraklatın: `oc set triggers deployment/notes-api --from-image=notes-api:latest -c notes-api --manual` (geri açmak için `--auto`). Bayrak `--from-image` olmadan `--manual` kullanılırsa Deployment `spec.paused: true` olur ve hiçbir değişiklik rollout başlatmaz (`oc rollout resume`). Puan: `undo` komutu 2, tetikleyici tuzağı 1.
Hedef: H4, H5, H6 · Ders notu 5.8.4, 5.9, 5.10.1, 11, 12 · LAB-07-05 Adım 3–5, Challenge 1–2.

**D3. Senaryo 3 — NetworkPolicy sonrası Route çalışmıyor (H6, H7; 10 puan: a 2, b 3, c 3, d 2)**

a) Aynı proje içinden `m07-client` ile `http://hello-web:8080/` isteğinin `200` dönmesi Pod'un çalıştığını, Service'in seçicisinin ve portunun doğru olduğunu ve `EndpointSlice`'ın dolu olduğunu gösterir (isteğin yolu içten dışa izlenir; içeriden sağlamsa sorun Route'ta, router'da veya ağ politikasındadır). İsterseniz `oc get endpointslices -l kubernetes.io/service-name=hello-web` ile doğrulanır.
b) Router'ın `endpointPublishingStrategy` türü `HostNetwork`. Router trafiği Pod'lara node ağından geliyormuş gibi gelir (OVN-Kubernetes bunu `openshift-host-network` projesi sayar). Senaryodaki sürümde bu proje `ingress` etiketini taşımaz; politika yalnızca `policy-group.network.openshift.io/ingress` etiketini seçtiği için router'ın bağlantıları reddedilir; aynı projeden gelen istek `allow-same-namespace` ile geçer. Sonuç Route'ta 503 (veya zaman aşımı).
c)
```yaml
ingress:
- from:
  - namespaceSelector:
      matchLabels:
        policy-group.network.openshift.io/ingress: ""
  - namespaceSelector:
      matchLabels:
        policy-group.network.openshift.io/host-network: ""
```
`from` altındaki maddeler "veya" ile bağlandığı için iki router biçimini de kapsar.
d) Başka projedeki Pod'un isteği iki politikanın hiçbiriyle eşleşmez (aynı proje değil, router projesi değil, host ağı değil); engellenir (`curl -m 5` zaman aşımına uğrar, çıkış kodu sıfırdan farklı veya `000`). Route ise router üzerinden geçtiği için çalışır (`200`). Kurs, NetworkPolicy tasarımını (varsayılan reddetme, mikro segmentasyon) M14'e bırakır.
Hedef: H6, H7 · Ders notu 5.4.6, 5.4.7, 11 (satır "NetworkPolicy ekledikten sonra...") · LAB-07-02 Ek-1, Ek-2.

---

## Bölüm E — Kısa Tartışma Soruları (Seviye 1)

Beklenen ana noktalar (puanlanmaz; sözlü geri bildirim için):

**E1. (H1, H3)**
- Git kaynağından `oc new-app` bir `ImageStream`, bir `BuildConfig` (ve hemen ilk `Build`'i), image tetikleyicili bir `Deployment` ve bir `Service` oluşturur; **Route oluşturmaz**. Hazır image'dan oluşturduğunda `BuildConfig` ve `Build` yoktur, ImageStream harici image'ı izler.
- Builder image'ın kendisi ayrı bir ImageStream olarak kopyalanmaz; `openshift` projesindeki ImageStream'e başvurulur (`python:3.12-ubi9`).
- ImageStream registry değildir: image'ı saklamaz, cluster içinde ona işaret eden etiketler ve geçmiş tutar; build çıktıları dahili registry'de durur.
- `BuildConfig` webhook sırlarını içerir; `oc get bc -o yaml` çıktısı paylaşılmaz.
Referans: Ders notu 5.1.2, 5.7.3–5.7.4, 5.8.1 · LAB-07-04.

**E2. (H2, H7)**
- edge: TLS router'da biter, istemci router'ın (varsayılan joker veya özel) sertifikasını görür, router → Pod düz HTTP; varsayılan tercih.
- passthrough: router TLS'i çözmez, SNI ile yönlendirir; istemci Pod'un sertifikasını görür; mTLS ve uçtan uca şifreleme için.
- re-encrypt: istemci router'ın sertifikasını görür, router çözüp Pod'a yeni TLS açar; hem uçtan uca şifreleme hem HTTP özellikleri gerektiğinde.
- Router: Ingress Operator'ın yönettiği HAProxy tabanlı Ingress Controller (`openshift-ingress` projesi); Route'ları izler, host adı/SNI'ye göre isteği `EndpointSlice`'taki Pod IP'lerine doğrudan gönderir (Service sanal IP'sine değil); joker DNS (`*.apps...`) router'ı gösterir.
Referans: Ders notu 5.4.1, 5.5, 6(a) · LAB-07-02, LAB-07-03.

**E3. (H4, H5)**
- `oc rollout undo`: Pod şablonunun tamamını (image, env, probe) önceki revizyona döndürür; yeni revizyon numarası alır; kopya sayısı şablonun parçası olmadığı için geri alınmaz.
- RollingUpdate'te kesintisizliği readiness probe ve `maxUnavailable` sağlar: yeni Pod hazır olmadan eski kapatılmaz; iki sürüm bir süre birlikte çalışır (N-1 uyumluluğu gerekir). Recreate'te kısa bir kesinti kesindir; iki sürümün birlikte çalışamadığı veya `ReadWriteOnce` volume paylaşıldığı durumlarda kullanılır.
- Mavi-yeşil: yeni sürüm yan yana hazır ve denenmiş; Route hedefi tek hamlede çevrilir; geri dönüş tek hamle; geçici olarak iki katı kaynak. Kanarya: trafiğin küçük payı (%10) yeni sürüme verilir, ölçüm yapılır, pay kademeli artırılır (%50, %100); hatalı sürüm yalnızca küçük payı etkiler. İkisi de `oc set route-backends` ile yapılır; ağırlıklı dağılımda router varsayılan olarak `roundrobin` kullanır; tarayıcı çerezi yapışkanlığı nedeniyle `curl` ile ölçülür.
Referans: Ders notu 5.9.2, 5.10, 12 · LAB-07-05, LAB-07-06, LAB-07-07.

---

## Kapsama tablosu (soru bazında)

| Soru | Tür | Hedef | Ders notu | Lab |
|---|---|---|---|---|
| A1 | Çoktan seçmeli | H1 | 5.1.2, 5.6 | LAB-07-01 Adım 6 |
| A2 | Çoktan seçmeli | H1 | 5.2 | LAB-07-01 Adım 3 |
| A3 | Çoktan seçmeli | H2 | 5.5.1, 5.5.3 | LAB-07-03 |
| A4 | Çoktan seçmeli | H2 | 5.5.1, 5.5.4 | LAB-07-03 |
| A5 | Çoktan seçmeli | H3 | 5.7.2, 5.7.5 | LAB-07-04 Adım 5–6 |
| A6 | Çoktan seçmeli | H3 | 5.8 | LAB-07-04 Adım 6, 8 |
| A7 | Çoktan seçmeli | H4 | 5.9.1–5.9.3 | LAB-07-05 Adım 1, 6 |
| A8 | Çoktan seçmeli | H4 | 5.9.2 | LAB-07-05 Adım 5 |
| A9 | Çoktan seçmeli | H5 | 5.10.1 | LAB-07-05 Adım 3 |
| A10 | Çoktan seçmeli | H5 | 5.10.3 | LAB-07-06 Adım 6, LAB-07-07 |
| A11 | Çoktan seçmeli | H6, H7 | 5.3, 5.4.6, 11 | LAB-07-02 |
| A12 | Çoktan seçmeli | H3, H6 | 5.7.3, 11 | LAB-07-04 |
| B1 | Doğru/Yanlış | H2 | 5.5.2 | LAB-07-02 |
| B2 | Doğru/Yanlış | H2 | 5.5.3 | LAB-07-03 |
| B3 | Doğru/Yanlış | H4 | 5.9.1 (Not) | LAB-07-04 Adım 7 |
| B4 | Doğru/Yanlış | H7 | 5.4.7 | LAB-07-02 Ek-2 |
| C1 | Komut yazma | H1, H7 | 5.3, 5.4.3 | LAB-07-01, 02 |
| C2 | Komut yazma | H2 | 5.5 | LAB-07-02, 03 |
| C3 | Komut yazma | H3 | 5.7, 5.8 | LAB-07-04 |
| C4 | Komut yazma | H4 | 5.9 | LAB-07-05 |
| C5 | Komut yazma | H5 | 5.10 | LAB-07-06, 07 |
| D1 | Sorun giderme | H1, H6 | 5.2 | LAB-07-01 Challenge 1 |
| D2 | Sorun giderme | H4, H5, H6 | 5.8.4, 5.9, 5.10.1 | LAB-07-05 |
| D3 | Sorun giderme | H6, H7 | 5.4.7, 11 | LAB-07-02 Ek |
| E1 | Tartışma | H1, H3 | 5.1.2, 5.7, 5.8 | LAB-07-04 |
| E2 | Tartışma | H2, H7 | 5.4.1, 5.5 | LAB-07-02, 03 |
| E3 | Tartışma | H4, H5 | 5.9, 5.10 | LAB-07-05–07 |

**Tür sayıları:** Çoktan seçmeli 12 · Doğru/Yanlış 4 · Komut yazma 5 · Sorun giderme 3 · Tartışma (mülakat tarzı, Seviye 1) 3 = 27.

## Eğitmen için notlar

- **En sık yanlış:** A9 (yuvarlama yönü), A7 (probe'un revizyon oluşturması, `scale`'in oluşturmaması), A10 d) (listenin yeniden yazılması), B1 (`None` varsayılanı).
- **Mülakat bağlantısı:** Ders notu bölüm 14'teki yedi mülakat sorusu E1–E3 ve D3'te toplanmıştır; "Route 503, Pod `Running`: ilk üç kontrol" sorusunun model yanıtı A11 + D3 a)'dır (Pod, `EndpointSlice` ve Service/targetPort; sonra Route hedefi ve NetworkPolicy).
- **Doğrulanmamış noktalar:** Revizyon numaraları ve çıktılar örnektir; B1'in durum kodu ve yer tutucu ReplicaSet'in canlı görünümü ilk provada kapatılacaktır (ders notu bölüm 16).
