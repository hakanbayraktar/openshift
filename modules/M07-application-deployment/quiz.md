# M07 — Değerlendirme

Bu belge, M07 Uygulama Dağıtımı: Deployment, Service, Route ve Build modülünün öğrenme hedeflerini (H1–H7) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~55 dakika (A: ~15 dk; B: ~8 dk; C: ~15 dk; D: ~17 dk; E sözlü/tartışma) · **Soru sayısı:** 27 · **Puan:** 100 (önerilen geçme notu: 70)
**Not:** Soru metninin başındaki `(H3)` gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Hedefler ders notunun 2. bölümündedir. Verilen çıktılar temsilîdir (**Örnek çıktı**); adlar, IP'ler ve revizyon numaraları ortama göre değişir. Bu sınavda hiçbir gerçek token, parola veya kubeconfig içeriği kullanılmaz ve istenmez. Komut yazma sorularında yalnızca modülde öğretilen komut ve seçenekleri kullanın; prompt işareti (`$`) yazmayın.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (4 soru)
- Bölüm C — Komut Yazma (5 soru)
- Bölüm D — Sorun Giderme Senaryosu (3 senaryo)
- Bölüm E — Kısa Tartışma Soruları, Seviye 1 (3 soru)

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca bir doğru seçenek vardır.

**A1.** (H1) Aşağıdaki komutu çalıştırdığınızda OpenShift hangi nesneleri oluşturur?

```bash
oc new-app registry.access.redhat.com/ubi10/httpd-24:10.3 --name=hello-app
```

- a) Yalnızca bir `Deployment`; Service ve ImageStream için ayrı komutlar gerekir.
- b) Bir `ImageStream`, bir `Deployment` ve image'ın açtığı portlar için bir `Service`; `Route` oluşturmaz.
- c) Bir `BuildConfig`, bir `Build`, bir `ImageStream`, bir `Deployment`, bir `Service` ve edge TLS'li bir `Route`.
- d) Bir `DeploymentConfig`, bir `Service` ve HTTP bir `Route`.

**A2.** (H1) `hello-web:v3` image'ının `Containerfile`'ında `USER 1001` yazıyor. Bu image'ı normal bir kullanıcı olarak kendi projenize dağıttığınızda Pod hangi kimlikle çalışır?

- a) 1001 UID'iyle; OpenShift her zaman image'daki `USER` satırına uyar.
- b) Projenin `openshift.io/sa.scc.uid-range` aralığından rastgele bir UID ve `0` (root grubu) birincil grubuyla; Pod `restricted-v2` SCC'si ile kabul edilir.
- c) 0 UID'iyle (root); aksi halde image açılamaz.
- d) Pod'un hangi UID ile çalışacağını yalnızca cluster-admin Deployment'a yazdığı `runAsUser` belirler.

**A3.** (H2) Bir uygulama, istemci sertifikasını (mTLS) kendisi doğruluyor ve güvenlik politikası "şifreli trafik router'da hiçbir zaman çözülmeyecek" diyor. Hangi Route türü seçilmelidir?

- a) `edge`, çünkü sertifika tek yerde (router'da) yönetilir.
- b) `re-encrypt`, çünkü router isteği çözüp Pod'a yeniden şifreler.
- c) `passthrough`, çünkü router TLS'i çözmeden bağlantıyı Pod'a iletir ve istemci Pod'un sertifikasını görür.
- d) Güvensiz (HTTP) Route; TLS'i uygulama kendisi yaptığı için Route'un TLS ayarına gerek yoktur.

**A4.** (H2) `re-encrypt` Route'ta aşağıdakilerden hangisi doğrudur?

- a) İstemci Pod'un sertifikasını görür; router bağlantıyı olduğu gibi geçirir.
- b) İstemci router'ın sertifikasını görür; router isteği çözer ve Pod'a yeni bir TLS bağlantısı açar, bu yüzden Pod'un da TLS sunması gerekir.
- c) İstemci router'ın sertifikasını görür; router Pod'a düz HTTP ile bağlanır, Pod'un TLS bilmesi gerekmez.
- d) Router isteği çözemez, bu yüzden yol (`path`) ve çerez gibi HTTP özellikleri kullanılamaz.

**A5.** (H3) `notes-api` BuildConfig'i varken `oc start-build notes-api --follow` komutunu çalıştırdığınızda hangi zincir işler?

- a) Deployment'ın image alanı elle güncellenir; BuildConfig ve ImageStream bu işe katılmaz.
- b) BuildConfig'ten yeni bir `Build` (`notes-api-N`) oluşur, build Pod'u builder image ile kaynağı birleştirir, sonuç dahili registry'ye gönderilir ve `notes-api:latest` ImageStreamTag'i yeni digest'e taşınır; Deployment'taki image tetikleyicisi yeni bir rollout başlatır.
- c) Yeni bir `BuildConfig` oluşur ve eskisi silinir; image doğrudan Docker Hub'a gönderilir.
- d) Yalnızca Git deposunun son commit'i okunur; image üretilmez.

**A6.** (H3) `oc tag notes-api:latest notes-api:v1` komutundan sonra yeni bir `oc start-build notes-api` çalıştırıp build'in bitmesini beklediniz. Hangi ifade doğrudur?

- a) `v1` etiketi de kendiliğinden yeni image'a taşınır; iki etiket her zaman aynı digest'e işaret eder.
- b) `v1`, etiketlendiği andaki digest'te kalır; `latest` yeni digest'e taşınır. ImageStream image'ın kendisini değil, ona işaret eden etiketleri ve geçmişi tutar.
- c) ImageStream image katmanlarını kendi içinde saklar, bu yüzden bir registry'ye ihtiyaç yoktur.
- d) `oc tag` image'ı kopyalar; `v1` ile `latest` ayrı ayrı disk kaplar.

**A7.** (H4) Aşağıdaki komutlardan hangisi Deployment'ta **yeni bir revizyon oluşturmaz**?

- a) `oc set env deployment/notes-api APP_VERSION=v2`
- b) `oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz`
- c) `oc scale deployment/notes-api --replicas=3`
- d) `oc rollout restart deployment/notes-api`

**A8.** (H4) `oc rollout undo deployment/notes-api` komutu neyi geri alır?

- a) Yalnızca image etiketini, önceki sürümün etiketine çevirir; ortam değişkenleri ve probe olduğu gibi kalır.
- b) Pod şablonunun tamamını (image, ortam değişkenleri, probe) bir önceki revizyondaki haline döndürür; dönüş yeni bir revizyon numarası alır.
- c) Son `oc scale` komutunu geri alır ve kopya sayısını eski değerine getirir.
- d) Eski ReplicaSet'leri siler ve Deployment'ı baştan oluşturur.

**A9.** (H5) `replicas: 4` olan bir Deployment varsayılan RollingUpdate ayarlarıyla (`maxSurge: 25%`, `maxUnavailable: 25%`) güncelleniyor. Geçiş sırasında aynı anda en çok kaç Pod bulunabilir ve en az kaç Pod hazır kalır?

- a) En çok 5, en az 3
- b) En çok 6, en az 2
- c) En çok 5, en az 4
- d) En çok 4, en az 3

**A10.** (H5) `oc set route-backends notes notes-blue=90 notes-green=10` komutu hakkında hangi ifade doğrudur?

- a) Ağırlıkların toplamı 100 olmak zorundadır; aksi halde Route reddedilir.
- b) Ağırlıklar görecelidir (90 ve 10, trafiğin %90 ve %10'u demektir); ilk yazılan Service birincil hedef (`spec.to`) olur, diğeri `spec.alternateBackends`'e yazılır. Komut Deployment'ları ölçeklemez.
- c) Ağırlıklı dağılımın çalışması için Route'a ayrıca `haproxy.router.openshift.io/balance=roundrobin` annotation'ı eklemek zorunludur; yoksa router ağırlıkları yok sayar.
- d) Komutta adı geçmeyen, Route'a daha önce bağlı Service'ler eski ağırlıklarıyla Route'ta kalır.

**A11.** (H6, H7) `hello-web` Pod'u `1/1 Running` görünüyor; ama Route adresi "Application is not available" sayfasıyla 503 dönüyor. En olası neden ve ilk bakacağınız yer hangisidir?

- a) Joker DNS kaydı eksiktir; `getent hosts HOST` ile DNS'e bakılmalıdır.
- b) Service'in seçicisi Pod etiketleriyle eşleşmiyordur veya `targetPort` container'ın dinlediği portla uyuşmuyordur; `oc get endpointslices -l kubernetes.io/service-name=hello-web` çıktısının boş veya yanlış portlu olup olmadığına bakılmalıdır.
- c) Pod'a `restricted-v2` yerine `anyuid` SCC'si atanmıştır; SCC değiştirilmelidir.
- d) Route'un TLS türü `edge` olduğu için her zaman 503 döner.

**A12.** (H3, H6) `oc get builds` çıktısında `notes-api-1` `Failed` durumunda. `oc logs bc/notes-api` çıktısının son satırı şöyle (**Örnek çıktı**):

```text
fatal: unable to access 'https://github.com/hakanbayraktar/openshift.gti/': Could not resolve host
```

İlk olarak ne yaparsınız?

- a) `oc rollout undo deployment/notes-api` ile Deployment'ı önceki revizyona döndürürüm.
- b) BuildConfig'teki Git adresini kontrol ederim (adres yanlış yazılmış; depo özel veya erişilemez de olabilir) ve düzeltip `oc start-build notes-api --follow` ile yeniden başlatırım.
- c) Pod'a `anyuid` SCC'si vererek build'in root olarak çalışmasını sağlarım.
- d) Service'in `targetPort` değerini değiştiririm.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **Doğru** veya **Yanlış** yazın ve **bir-iki cümleyle gerekçelendirin**. Gerekçesi olmayan yanıtlar eksik sayılır.

**B1.** (H2) `oc create route edge hello-web-secure --service=hello-web` komutuyla (başka bayrak vermeden) oluşturulan Route'a düz HTTP ile gelen istekler otomatik olarak HTTPS'e yönlendirilir.

**B2.** (H2) Passthrough Route'ta router TLS'i çözmediği için yol (`/api` gibi) veya çerez tabanlı yönlendirme yapamaz; hangi Route'a gideceğini TLS el sıkışmasındaki SNI alanından anlar.

**B3.** (H4) `oc new-app` ile oluşturulan bir Deployment'ta ilk gerçek image her zaman revizyon 1'dedir; bu yüzden `oc rollout undo deployment/AD --to-revision=1` ile ilk sürüme güvenle dönülebilir.

**B4.** (H7) `allow-from-openshift-ingress` politikası yalnızca `policy-group.network.openshift.io/ingress` etiketli namespace'i seçiyorsa, router'ı HostNetwork kipinde çalışan ve `openshift-host-network` projesi `ingress` etiketini taşımayan bir cluster'da Route yine sorunsuz çalışır.

---

## Bölüm C — Komut Yazma

**C1.** (H1, H7)
a) Kurs image'ı `ghcr.io/hakanbayraktar/hello-web:v3` ile `hello-web` adında, 8080 portunu belirten bir Deployment oluşturan komutu yazın.
b) Bu Deployment için 8080 portlu bir Service oluşturan komutu yazın.
c) Service'in arkasındaki hazır Pod IP'lerini gösteren komutu yazın.
d) `hello-web` Service'i için TLS'siz bir Route oluşturan komutu yazın.

**C2.** (H2)
a) `hello-web` Service'ine, düz HTTP isteklerini HTTPS'e yönlendiren `hello-web-secure` adlı bir edge Route oluşturun.
b) `tls-app` Service'inin `https` adlı portuna giden `tls-app-passthrough` adlı passthrough Route'u oluşturun.
c) Aynı Service ve port için `tls-app-reencrypt` adlı re-encrypt Route'u oluşturun.
d) `tls-app` Service'ine, OpenShift'in `tls-app-cert` adlı bir serving certificate Secret'ı üretmesini sağlayan annotation'ı ekleyin.
e) `HOST` adresinin sunduğu sertifikanın konusunu (`subject`) ve imzalayanını (`issuer`) gösteren `openssl` komutunu yazın.

**C3.** (H3)
a) `python:3.12-ubi9` builder'ı ile `https://github.com/hakanbayraktar/openshift.git` deposundan, `applications/notes-app/api` alt dizinini kullanarak `notes-api` adında bir uygulama oluşturun.
b) Build'in logunu canlı izleyin.
c) Yeni bir build başlatıp logunu izleyin.
d) `notes-api:latest` etiketinin şu anki image'ına `notes-api:v1` adını verin.
e) `notes-api` ImageStream'inin her etiketinin şu anki ve önceki digest'lerini gösteren komutu yazın.

**C4.** (H4)
a) `notes-api` Deployment'ına `APP_VERSION=v2` ortam değişkenini ekleyin.
b) Rollout'un bitmesini en çok 120 saniye bekleyin.
c) Revizyon geçmişini listeleyin ve 2 numaralı revizyonun Pod şablonunu ayrıntılı gösterin (iki komut).
d) Deployment'ı 2 numaralı revizyona döndürün.
e) Kopya sayısını 3 yapın.

**C5.** (H5)
a) `notes` Route'unun trafiğini `notes-blue` Service'ine 90, `notes-green` Service'ine 10 ağırlıkla bölün.
b) Route'un güncel ağırlıklarını tablo olarak gösterin.
c) `notes-green`'in ağırlığını görece olarak %40 artırın.
d) `notes-blue` Deployment'ının stratejisini `Recreate` yapan `oc patch` komutunu yazın (`rollingUpdate` alanını da silmeyi unutmayın).
e) `notes-api` Deployment'ına `http://:8080/readyz` adresini kullanan bir readiness probe ekleyin.

---

## Bölüm D — Sorun Giderme Senaryosu

Her senaryoda yalnızca sonuca değil, kök nedene ve kullandığınız teşhis komutlarına yer verin.

**D1.** (H1, H6) **Senaryo 1 — Docker Hub'dan gelen image açılmıyor**

Bir geliştirici, Docker Hub'daki resmî `nginx` image'ını OpenShift'te çalıştırmak istiyor (**Örnek çıktı**):

```text
oc create deployment root-nginx --image=docker.io/library/nginx:1.27

oc get pods -l app=root-nginx
NAME                          READY   STATUS             RESTARTS      AGE
root-nginx-5c8d7f6b9d-k2xw4   0/1     CrashLoopBackOff   4 (30s ago)   2m

oc logs root-nginx-5c8d7f6b9d-k2xw4 --previous
nginx: [emerg] mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)
```

Sorular:
a) Container'ın çökmeden önceki logunu neden `--previous` ile okumanız gerekir?
b) Hatanın kök nedenini OpenShift'in güvenlik varsayılanıyla ilişkilendirerek açıklayın.
c) Geliştirici "Pod'a `anyuid` SCC'si verelim" diyor. Bu yaklaşımın sorunu nedir?
d) Doğru çözüm yaklaşımı nedir? Kursta kullandığınız hangi image'lar bu koşulları sağlar?
e) Düzelttiğiniz Pod'un root olarak çalışmadığını hangi iki komutla gösterirsiniz? (`POD` değişkeninde Pod adı tutulsun.)

**D2.** (H4, H5, H6) **Senaryo 2 — Takılan rollout, kesinti var mı?**

`notes-api` 2 kopyayla çalışıyor ve readiness probe'u tanımlı. Bir geliştirici yeni sürümü yayımlıyor; ikinci terminalde `curl` döngüsü her saniye `/api/version` adresine istek gönderiyor (**Örnek çıktı**):

```text
oc set env deployment/notes-api APP_VERSION=v3 FAULT_MODE=crash
oc rollout status deployment/notes-api --timeout=60s
Waiting for deployment "notes-api" rollout to finish: 1 out of 2 new replicas have been updated...
error: timed out waiting for the condition

oc get pods -l deployment=notes-api
NAME                         READY   STATUS             RESTARTS      AGE
notes-api-5d7c8f9b6c-m8wfd   1/1     Running            0             4m
notes-api-5d7c8f9b6c-r4ntk   1/1     Running            0             4m
notes-api-9b4f6d8c7a-zt5qp   0/1     CrashLoopBackOff   3 (20s ago)   75s
```

Döngü hâlâ yalnızca `200` ve `"version": "v2"` yazıyor.

Sorular:
a) Kullanıcılar bozuk sürümü neden görmüyor? `maxSurge` ve `maxUnavailable` değerleriyle açıklayın.
b) Deployment kendiliğinden eski sürüme döner mi? Döner veya dönmezse sonuç ne olur?
c) Çöken Pod'un nedenini hangi komutlarla bulursunuz?
d) Deployment'ı çalışan sürüme nasıl döndürürsünüz? Deployment'ta bir image tetikleyicisi varsa, farklı image'lı bir revizyona dönmeden önce hangi tuzağa dikkat etmelisiniz?

**D3.** (H6, H7) **Senaryo 3 — NetworkPolicy sonrası Route çalışmıyor (HostNetwork router, eski sürüm)**

Router'ı HostNetwork ile çalışan eski sürümlü bir cluster'da (`openshift-host-network` projesinde yalnızca `host-network` politika grubu etiketi var, `ingress` etiketi yok) `lab07-web` projesine iki `NetworkPolicy` eklendi: `allow-same-namespace` ve yalnızca `policy-group.network.openshift.io/ingress` etiketli namespace'i seçen `allow-from-openshift-ingress`. Sonuçlar (**Örnek çıktı**):

```text
oc exec m07-client -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://hello-web:8080/
200

curl -k -s -m 5 -o /dev/null -w '%{http_code}\n' https://hello-web-secure-lab07-web.apps-crc.testing/
503

oc get ingresscontroller default -n openshift-ingress-operator -o jsonpath='{.status.endpointPublishingStrategy.type}'
HostNetwork
```

Sorular:
a) Pod, Service ve `EndpointSlice` halkalarının sağlam olduğunu hangi çıktı gösteriyor?
b) Aynı proje içinden `200`, Route üzerinden `503` gelmesinin nedeni nedir?
c) Sorunu giderecek `ingress:` bölümünü (iki `namespaceSelector` maddesiyle) yazın.
d) Başka bir projedeki Pod'dan `hello-web.lab07-web.svc:8080` adresine `curl` çalıştırırsanız düzeltmeden sonra ne beklersiniz? Route'un durumu değişir mi?

---

## Bölüm E — Kısa Tartışma Soruları (Seviye 1)

Bu bölüm sözlü tartışma veya öz değerlendirme içindir; her soruyu 1–2 dakikada, örnek vererek yanıtlayın.

**E1.** (H1, H3) "`oc new-app` bir Git adresinden hangi nesneleri oluşturur? Hazır image'dan oluşturduğu nesnelerden farkı nedir? ImageStream bir registry midir?"

**E2.** (H2, H7) "Edge, passthrough ve re-encrypt arasındaki fark nedir; istemci hangi sertifikayı görür? Router'ın (Ingress Controller) isteğin yolundaki rolü nedir?"

**E3.** (H4, H5) "`oc rollout undo` neyi geri alır? RollingUpdate'te kesintisizliği ne sağlar? Mavi-yeşil ile kanarya arasındaki fark nedir?"
