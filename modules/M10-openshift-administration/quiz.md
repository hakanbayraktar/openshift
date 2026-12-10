# M10 — Değerlendirme

Bu belge, M10 OpenShift Yönetimi modülünün sınav sorularını içerir. Modül iki bloktan oluşur: **Blok A (Kiracı Yönetimi)** aşağıda yazılıdır; **Blok B (Platform Servisleri)** için ayrılan bölüm en sonda yer tutucu olarak durur. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

## İçindekiler

- Blok A — Kiracı Yönetimi (H1–H10)
  - Bölüm A — Çoktan Seçmeli (18 soru, her biri 2 puan: 36)
  - Bölüm B — Doğru / Yanlış, Gerekçesiyle (5 soru, her biri 3 puan: 15)
  - Bölüm C — Komut Yazma (5 soru, her biri 5 alt madde, madde başına 1 puan: 25)
  - Bölüm D — Sorun Giderme Senaryosu (3 senaryo, her biri 8 puan: 24)
  - Bölüm E — Mülakat Soruları, Seviye 2 (6 soru, puansız; sözlü değerlendirme)
- Blok B — Platform Servisleri (yer tutucu)

---

## Blok A — Kiracı Yönetimi

Bu bölüm, Blok A'nın öğrenme hedeflerini (H1–H10) ölçer. Hedefler ders notunun 2. bölümündedir.

**Süre:** ~95 dakika (A: ~27 dk; B: ~12 dk; C: ~25 dk; D: ~30 dk) + Bölüm E için ~20 dk sözlü mülakat · **Soru sayısı:** 37 (puanlı 31: A 18, B 5, C 5, D 3; puansız mülakat 6: E) · **Puan:** 100 (geçme notu: 70)

**Not:** Soru metninin başındaki `(H3)` gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Verilen çıktılar temsilîdir (**Örnek çıktı**); adlar, süreler, IP'ler ve ileti metinleri ortama göre değişir. Sorular iletinin birebir metnini değil, **ne anlama geldiğini** sorar. Bu sınavda hiçbir gerçek parola, token, parola özeti veya kubeconfig içeriği kullanılmaz ve istenmez. Komut yazma sorularında yalnızca lablarda öğretilen komut ve seçenekleri kullanın; prompt işareti (`$`) yazmayın. Komutlarda `PROJECT`, `NODE`, `FILES` ve `M10_PW` değişkenlerinin lablardaki gibi tanımlı olduğunu varsayın.

> **Uyarı:** Bu sınavdaki sorular kavram sorgusudur. `htpasswd -c` çalıştırmayı, `self-provisioners` bağını silmeyi, tek node'lu bir cluster'a taint koymayı veya varsayılan SCC'leri değiştirmeyi bir cluster'da denemeyin.

---

### Bölüm A — Çoktan Seçmeli

Her soru için yalnızca bir doğru seçenek vardır.

**A1.** (H2) HTPasswd kimlik sağlayıcınızın adı `developer`'dır. `ayse` satırı parola dosyasına eklendi ve Secret güncellendi; `ayse` henüz hiç giriş yapmadı. Şimdi ilk kez `oc login -u ayse` başarıyla çalışıyor. Hangisi doğrudur?

- a) Girişten önce de `oc get users` çıktısında `ayse` listelenir; giriş yalnızca token verir.
- b) Girişte yalnızca `developer:ayse` adlı bir `Identity` oluşur; `User` nesnesini yönetici elle açmalıdır.
- c) Girişte `developer:ayse` adlı `Identity` ile `ayse` adlı `User` oluşturulur ve ikisi eşlenir; kullanıcı bir erişim token'ı alır.
- d) Giriş, `ayse`'yi kimlik sağlayıcıdaki gruba göre `team-a-dev` grubuna da otomatik ekler.

**A2.** (H2) Mevcut HTPasswd Secret'ına beş yeni kullanıcı eklemek istiyorsunuz; `developer` ve `kubeadmin` girişleri bozulmamalı. Hangi yöntem doğrudur?

- a) Secret'tan çıkarılan dosyanın bir kopyasına `htpasswd -B -i` ile kullanıcıları eklemek, sonra `oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd=DOSYA` ile uygulamak.
- b) `htpasswd -c -B -i` ile yalnızca yeni beş kullanıcıdan oluşan bir dosya üretip Secret'a yüklemek; eski satırlar Operator tarafından korunur.
- c) Dosyayı `--from-file=users.htpasswd=DOSYA` ile yüklemek; Secret'taki anahtar adı serbesttir.
- d) `openshift-authentication` namespace'indeki Secret'ı düzenlemek; Operator değişikliği `openshift-config`'e geri kopyalar.

**A3.** (H2) `gecici` kullanıcısının satırı `htpasswd -D` ile dosyadan silindi ve Secret güncellendi. Yayılım bitti; ama `gecici`'nin önceden aldığı token'la `oc whoami` hâlâ `gecici` yanıtını veriyor. Neden, ve hesabı gerçekten kapatmak için ne gerekir?

- a) Yayılım tamamlanınca eski token'lar kendiliğinden iptal olur; yalnızca beklemek gerekir.
- b) Token yalnızca `oc logout` ile iptal edilebilir; `oc delete user` token'ı etkilemez.
- c) `oc delete identity developer:gecici` tek başına yeterlidir; `User` nesnesi kalabilir.
- d) Dosyadan silmek yalnızca yeni girişi engeller; `User` ve `Identity` nesneleri kalır ve token süresi dolana kadar çalışır. Kapatmak için `oc delete user gecici` ve `oc delete identity developer:gecici` gerekir.

**A4.** (H3) Şu komutu çalıştırdınız: `oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev --rolebinding-name=team-a-dev-edit`. Hangisi doğrudur?

- a) `ClusterRoleBinding` oluşur; `edit` bütün projelerde `team-a-dev` grubuna verilir.
- b) `m10-a-dev` projesinde bir `RoleBinding` oluşur; `edit` ClusterRole'ünün kuralları yalnızca o projede geçerli olur.
- c) `m10-a-dev` projesinde `edit` adlı yeni bir `Role` oluşur.
- d) Hata alırsınız; bir `ClusterRole` yalnızca `ClusterRoleBinding` ile bağlanabilir.

**A5.** (H3) Varsayılan roller hakkında hangisi doğrudur?

- a) `view` rolü projedeki Secret'ları okuyabilir ama değiştiremez.
- b) `admin` rolü, proje kotasını (`ResourceQuota`) değiştirebilir.
- c) `edit` rolü, projedeki rol bağlarını (`RoleBinding`) oluşturabilir ama silemez.
- d) `edit` rolü projedeki Secret'ları okuyabilir ve Pod içinde komut çalıştırabilir, ama rolleri ve bağları göremez; `view` ise Secret'lara erişemez.

**A6.** (H4) `oc adm policy who-can delete deployments -n m10-a-prod` çıktısının `Users:` bölümünde `zeynep` kişi adı görünüyor. Prod'da `team-a-dev` grubuna yalnızca `view` verilmişti. En olası açıklama ve ilk adım hangisidir?

- a) Zeynep'e kişi olarak doğrudan bir bağ verilmiş olabilir (ör. bir `ClusterRoleBinding`); bağlar `oc get clusterrolebindings` çıktısında kişi avıyla aranır.
- b) `view` rolü Deployment silmeye izin verir; çıktı normaldir.
- c) `who-can` yalnızca grupları gösterir; kişi adı görünmesi bir komut hatasıdır.
- d) Zeynep henüz giriş yapmadığı için `who-can` onu rastgele listeler.

**A7.** (H4, H1) `oc auth can-i create deployments -n m10-a-dev --as=ayse` `no` döndü; oysa `ayse` gerçek girişle Deployment oluşturabiliyor. Yetki `team-a-dev` grubundaki `edit` bağından geliyor. Neden `no`?

- a) `can-i` yalnızca komutu çalıştıran kişinin kendi yetkisini sorgular.
- b) Kimliğe bürünmede yalnızca `system:authenticated` grubu eklenir; `ayse`'nin OpenShift grup üyeliği taşınmaz. Grup yetkisini sınamak için `--as-group=team-a-dev` verilmelidir.
- c) `ayse` için `User` nesnesi yoktur.
- d) `edit` rolü `deployments` kaynağında `create` fiilini içermez.

**A8.** (H1) Aşağıdakilerden hangisi `oc auth can-i … --as=…` ile **sınanamaz**?

- a) Bir kullanıcıya `RoleBinding` ile verilen yetkinin çalışıp çalışmadığı.
- b) `--as-group` ile verilen bir gruptan gelen yetkinin çalışıp çalışmadığı.
- c) Bir ServiceAccount'un (`--as=system:serviceaccount:PROJE:SA`) yetkisi.
- d) Kullanıcının parolasıyla veya token'ıyla gerçekten giriş yapıp yapamadığı (kimlik doğrulama).

**A9.** (H1) Bir Deployment'a JSON patch ile `m10.course/owner` anahtarlı bir annotation eklemek istiyorsunuz. `path` değeri nasıl yazılır?

- a) `/metadata/annotations/m10.course~1owner`
- b) `/metadata/annotations/m10.course/owner`
- c) `/metadata/annotations/m10\.course/owner`
- d) `/metadata/annotations/m10.course%2Fowner`

**A10.** (H5) Bir yönetici CI için `oc create token report-reader -n m10-sa-scc --duration=5m` komutunu çalıştırıyor. Hangisi doğrudur?

- a) Komut, ServiceAccount'a bağlı kalıcı bir token Secret'ı oluşturur.
- b) Komut 5 dakikalık token üretir; süre dolunca istekler `403 Forbidden` ile döner.
- c) API sunucusu 10 dakikadan kısa süreyi reddeder; en az `--duration=10m` kullanılır. Süresi dolan token ise yetkilendirmeye gelmeden `401 Unauthorized` ile reddedilir.
- d) Token yalnızca `cluster-admin` tarafından üretilebilir.

**A11.** (H5, H3) Raporlama ekibinin aracı yalnızca kendi projesindeki Pod listesini okuyacak. En az yetkili düzen hangisidir?

- a) `default` ServiceAccount'a `view` rolünü bağlamak; ek SA oluşturmak gereksizdir.
- b) Ayrı bir ServiceAccount (`report-reader`) oluşturmak, `view` rolünü yalnızca o projede `-z` ile bağlamak ve kısa ömürlü token (`oc create token`) kullanmak.
- c) ServiceAccount'a `ClusterRoleBinding` ile `cluster-admin` vermek; böylece araç hiç `Forbidden` almaz.
- d) Süresiz bir token Secret'ı oluşturup araca vermek; kısa ömürlü token bakım yükü getirir.

**A12.** (H6) Kimliği doğrulanmış her kullanıcı ve ServiceAccount `restricted-v2` SCC'sini kullanabilir. Bu erişim nasıl sağlanır?

- a) `restricted-v2` nesnesinin `groups` alanında `system:authenticated` yazar.
- b) Her projeye `restricted-v2` için ayrı bir `RoleBinding` kurulum sırasında eklenir.
- c) SCC'nin `groups` alanı boştur; `system:openshift:scc:restricted-v2` adlı ClusterRole (`use` fiili) bir `ClusterRoleBinding` ile `system:authenticated` grubuna verilmiştir.
- d) Erişim yalnızca `cluster-admin` kullanıcılarındadır; diğerleri `anyuid` kullanır.

**A13.** (H6) Üçüncü taraf bir uygulama root olarak çalışmak istiyor ve tedarikçi image'ı yakında düzeltmeyecek. Deployment oluşuyor ama Pod'lar `unable to validate against any security context constraint` ile reddediliyor. Hangi çözüm kurs ilkelerine uygundur?

- a) `default` ServiceAccount'a `anyuid` vermek; projedeki bütün iş yükleri çalışır.
- b) `kubeadmin` ile Pod'u doğrudan oluşturmak; cluster-admin `anyuid` aldığı için çalışır.
- c) Uygulamanın ServiceAccount'una `privileged` SCC'yi vermek; en geniş SCC her durumda çözer.
- d) Önce image'ı rastgele UID ile çalışacak biçimde düzeltmeyi denemek; olmazsa özel bir ServiceAccount oluşturup yalnızca ona, yalnızca o projede, RBAC `use` fiiliyle gereken en dar SCC'yi (`anyuid`) vermek.

**A14.** (H7) Bir projede `ResourceQuota` `requests.cpu`, `requests.memory`, `limits.cpu` ve `limits.memory` kaynaklarını izliyor; projede `LimitRange` yok. Geliştirici `oc run naked --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-quota-a --as=ayse --as-group=team-a-dev` komutunu çalıştırıyor. Ne olur?

- a) Pod doğrudan reddedilir; ileti `must specify <kaynak> for: naked` biçimindedir, çünkü kota izlenen kaynaklar için container'ın değer yazmasını şart koşar.
- b) Pod kabul edilir; kota yalnızca değer yazılmış container'ları sayar.
- c) Pod kabul edilir; `LimitRange` olmadığı için kota değerleri `0` sayılır.
- d) Pod `maximum cpu usage per Container is …` iletisiyle reddedilir.

**A15.** (H7, H10) Ekip A'nın `m10-quota-a` ve `m10-quota-b` adlı iki projesi var; ikisinde de kendi `ResourceQuota`'sı (6 Pod) bulunuyor. Platform ekibi, ekibin iki projedeki **toplam** Pod sayısının 8'i geçmemesini istiyor. Hangisi doğru araçtır?

- a) Her projeye ayrı bir `ResourceQuota` ile `pods: 8` yazmak; toplam otomatik olarak 8 ile sınırlanır.
- b) Projelere `team=a` etiketini (cluster-admin) koyup `oc create clusterquota m10-team-a --project-label-selector=team=a --hard=pods=8` ile bir `ClusterResourceQuota` tanımlamak.
- c) Her projeye `max` değeri düşük bir `LimitRange` koymak.
- d) Pod'lara `PriorityClass` vermek; öncelik toplam sayıyı sınırlar.

**A16.** (H8) Platform ekibi `project-request` şablonunu `openshift-config` namespace'ine yükleyip `projectRequestTemplate` ile etkinleştirdi. Hangisi doğrudur?

- a) Şablon, cluster'daki bütün mevcut projelere de uygulanır.
- b) `oc create namespace` ile açılan namespace'ler de kota, `LimitRange` ve NetworkPolicy'yi şablondan alır.
- c) Şablon `default` namespace'inde olmalıdır; `openshift-config` yalnızca yedek içindir.
- d) Şablon yalnızca yeni `oc new-project` (`ProjectRequest`) isteklerine uygulanır; önceden açılmış projeler ve `oc create namespace` ile açılan boş namespace'ler şablon nesnelerini almaz.

**A17.** (H9) Bir node'a `m10-dedicated=team-a:NoSchedule` taint'i konacak ve node'u yalnızca Team A kullanacak. Team A'nın Pod'larına yalnızca bir toleration eklenirse ne olur?

- a) Pod'lar zorunlu olarak o node'a yerleşir.
- b) Toleration olmayan Pod'lar yine node'a yerleşebilir; taint yalnızca öneridir.
- c) Pod'lar o node'a girebilir ama oraya çekilmez; başka node'lara da yerleşebilirler. Node'u ekibe ayırmak için taint'e ek olarak `nodeSelector` veya affinity gerekir.
- d) Toleration, taint ile eşleşse bile scheduler tarafından reddedilir.

**A18.** (H9) `web-pdb` adlı `PodDisruptionBudget` `minAvailable: 2` ve seçici `app=web` taşıyor. `web` Deployment'ı 3 kopyadan `oc scale deployment web -n m10-sched --replicas=2` ile 2 kopyaya indirildi. `oc get pdb -n m10-sched` ne gösterir ve sonuç ne olur?

- a) `ALLOWED DISRUPTIONS` `0` olur; `oc adm drain` o node'daki web Pod'unu tahliye edemez ve bekler.
- b) `ALLOWED DISRUPTIONS` `1` kalır; drain sorunsuz çalışır.
- c) `ALLOWED DISRUPTIONS` `2` olur; çünkü kopya sayısı azalınca bütçe genişler.
- d) PDB, kopya sayısı `minAvailable`'a eşit olunca otomatik silinir.

---

### Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **Doğru** veya **Yanlış** yazın ve **bir-iki cümleyle gerekçelendirin**. Gerekçesi olmayan yanıtlar eksik sayılır. Doğru/yanlış kararı 1,5, gerekçe 1,5 puandır.

**B1.** (H2, H10) `zeynep`, `team-a-dev` grubundan çıkarıldı. Grup üzerinden gelen yetkisinin kalkması için `zeynep`'in yeniden giriş yapması gerekir.

**B2.** (H5, H6) Bir projedeki eski uygulama root istiyor. Çözüm olarak `default` ServiceAccount'a `anyuid` vermek güvenlidir; çünkü yalnızca root isteyen o uygulama bunu kullanır.

**B3.** (H7) Bir projenin `ResourceQuota`'sı, mevcut kullanımın altına düşürüldü. Çalışan Pod'lar silinmez; kota yalnızca yeni nesne oluşturmayı engeller.

**B4.** (H8) Proje açma yetkisini yalnızca ekip liderlerine bırakmak için `self-provisioners` `ClusterRoleBinding`'ini silmek önerilen yoldur.

**B5.** (H9) Tek node'lu OpenShift Local'da, `requiredDuringSchedulingIgnoredDuringExecution` pod anti-affinity (`topologyKey: kubernetes.io/hostname`) taşıyan iki kopyalı bir Deployment'ın ikinci kopyası `Pending` kalır; `maxSkew: 1` ve `DoNotSchedule` ile topology spread taşıyan üç kopyalı bir Deployment'ın üç kopyası ise aynı node'a yerleşir.

---

### Bölüm C — Komut Yazma

Her alt madde 1 puandır. Komutları lablarda kullandığınız biçimle yazın. Eşdeğer ve doğru sözdizimli cevaplar kabul edilir.

**C1.** (H1, H4) Yönetici gözüyle `oc` (LAB-10-01):
a) Bütün namespace'lerdeki Pod'ları `NS`, `POD`, `NODE` ve `SCC` (`openshift.io/scc` annotation'ı) sütunlarıyla listeleyin (`custom-columns`).
b) `PROJECT` projesindeki `web` Deployment'ının kopya sayısını JSON birleştirme yaması (merge patch) ile `2` yapın.
c) Aynı Deployment'ın `spec.replicas` değerini `jsonpath` ile okuyup değişikliği doğrulayın.
d) `PROJECT` projesindeki `pause` Deployment'ına `cpu=10m,memory=32Mi` istek ve `cpu=100m,memory=64Mi` sınır yazın (`oc set`).
e) Node'ları `developer` kullanıcısı adına listelemeyi deneyin (`403` kanıtı için).

**C2.** (H2) HTPasswd ve gruplar (LAB-10-02):
a) `htpass-secret` Secret'ının `htpasswd` anahtarını `$HOME/m10/backup` dizinine yedekleyin (`oc extract`; var olan dosyanın üzerine yazmaya izin verin).
b) `M10_PW` değişkenindeki parolayı komut satırı argümanı yapmadan (standart girdiden) `~/m10/work/users.htpasswd` dosyasına `ayse` kullanıcısı olarak ekleyin.
c) Çalışma kopyasını `htpass-secret` Secret'ına uygulayın (`oc set data`).
d) `ayse` ve `zeynep` üyeli `team-a-dev` grubunu oluşturun.
e) Silinen `gecici` kullanıcısının `User` ve `Identity` nesnelerini silin (iki komut).

**C3.** (H3, H4) Rol matrisi (LAB-10-03):
a) `team-a-dev` grubuna `m10-a-dev` projesinde `edit` rolünü, bağ adı `team-a-dev-edit` olacak biçimde verin.
b) `team-a-ops` grubuna, `m10-a-prod` projesindeki `deployer` **Role**'ünü (ClusterRole değil), bağ adı `team-a-ops-deployer` olacak biçimde verin.
c) `zeynep`'in `team-a-dev` grubu üyesi olarak `m10-a-prod` projesinde Deployment silip silemeyeceğini sorgulayın.
d) `m10-a-prod` projesinde Secret silebilen kullanıcı ve grupları listeleyin.
e) `m10-a-prod` projesindeki RoleBinding'leri rol ve özneleriyle (geniş sütunlarla) listeleyin.

**C4.** (H5, H6) ServiceAccount ve SCC (LAB-10-04):
a) `PROJECT` projesinde `report-reader` adlı ServiceAccount oluşturun.
b) `report-reader`'a `view` rolünü yalnızca `PROJECT` projesinde, bağ adı `report-reader-view` olacak biçimde verin (`-z` kullanın).
c) `report-reader` için 10 dakikalık bir token üretip `TOKEN` kabuk değişkenine alın (ekrana yazdırmayın).
d) `~/m10/lab-10-04/legacy.yaml` Pod şablonunu `legacy-app` ServiceAccount'u adına `PROJECT` projesinde hangi SCC'nin kabul edeceğini sorgulayın.
e) `PROJECT` projesinde yalnızca `anyuid` SCC'sine `use` fiili veren `use-scc-anyuid` adlı Role'ü komutla oluşturun.

**C5.** (H7, H8, H9) Kota, şablon ve yerleşim (LAB-10-05, LAB-10-06, LAB-10-07):
a) `m10-quota-a` projesindeki kotayı `Used` / `Hard` değerleriyle gösterin.
b) Etiketi `team=a` olan projeleri kapsayan, en fazla 8 Pod ve 1500m CPU isteğine izin veren `m10-team-a` adlı ClusterResourceQuota'yı oluşturun.
c) Yerleşik proje şablonunu YAML olarak `~/m10/lab-10-06/bootstrap.yaml` dosyasına yazın.
d) `self-provisioners` `ClusterRoleBinding`'inin öznelerini silmeden boşaltın (`oc patch`).
e) `m10-sched` projesindeki `FailedScheduling` nedenli olayları listeleyin.

---

### Bölüm D — Sorun Giderme Senaryosu

Her senaryoda yalnızca sonuca değil, kök nedene ve kullandığınız teşhis komutlarına yer verin. Her senaryo 8 puandır (alt sorular 2'şer puan). Çıktılar **Örnek çıktı**dır.

**D1.** (H1, H3, H4, H10) **Senaryo 1 — "Rol verdim ama çalışmıyor"**

`kubeadmin` oturumundaki yönetici, ekip lideri `can`'in isteği üzerine `team-a-dev` grubuna `m10-a-dev` projesinde `edit` rolünü vermek için aşağıdaki komutu çalıştırıyor. Ardından `ayse` gerçek girişle Deployment oluşturmayı deniyor:

**Örnek çıktı:**

```text
oc project -q
default

oc adm policy add-role-to-group edit team-a-dev --rolebinding-name=team-a-dev-edit
clusterrole.rbac.authorization.k8s.io/edit added: "team-a-dev"

oc --kubeconfig="$HOME/m10/kc/ayse" create deployment hello --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-a-dev
error: failed to create deployment: deployments.apps is forbidden: User "ayse" cannot create resource "deployments" in API group "apps" in the namespace "m10-a-dev"

oc get rolebindings -n m10-a-dev -o name
rolebinding.rbac.authorization.k8s.io/admin
```

Yönetici bağı düzeltip aşağıdaki kontrolü yapıyor ve sonuçtan şüphelenip "o zaman `ayse`'ye `edit`'i doğrudan, bütün cluster'da verelim" diyor:

**Örnek çıktı:**

```text
oc auth can-i create deployments -n m10-a-dev --as=ayse
no
```

Sorular:
a) (2 puan) `Forbidden` iletisinin dört parçasını (kim, hangi fiil, hangi kaynak ve API grubu, hangi namespace) yazın. İsteğin hangi kapıda reddedildiğini söyleyin.
b) (2 puan) Bağ neden `m10-a-dev`'de yok? Kök nedeni ve bunu kanıtlayacak komutu yazın; yanlış yerdeki bağı kaldıracak ve doğrusunu kuracak komutları yazın.
c) (2 puan) Bağ düzeltildikten sonra `can-i` neden hâlâ `no` döndü? Aynı soruyu doğru nasıl sorarsınız? Bu kontrol yetkilendirmenin yanında neyi hâlâ sınamaz?
d) (2 puan) Yöneticinin önerdiği `oc adm policy add-cluster-role-to-user edit ayse` neden kabul edilemez? Böyle bir bağın sonradan bulunmasını sağlayan iki komutu veya komut kalıbını yazın.

**D2.** (H9) **Senaryo 2 — "Pending, Forbidden ve takılan drain"**

Bir geliştirici (`ayse`, `m10-sched` projesinde `edit`) `picky` adlı Pod'u `nodeSelector: m10-zone: blue` ile oluşturdu. Cluster tek node'ludur ve node'da `m10-zone` etiketi yoktur. Ayrıca `m10-sched-ns` projesi `--node-selector='m10-zone=blue'` ile açılmıştı. Bir bakım öncesi de `web-pdb` bütçesine bakılıyor (**Örnek çıktı**; ileti metinleri sürüme göre değişir):

```text
oc get pod picky -n m10-sched -o wide
NAME    READY   STATUS    RESTARTS   AGE   IP       NODE     NOMINATED NODE   READINESS GATES
picky   0/1     Pending   0          5s    <none>   <none>   <none>           <none>

oc get events -n m10-sched --field-selector reason=FailedScheduling -o custom-columns='OBJECT:.involvedObject.name,MESSAGE:.message'
OBJECT   MESSAGE
picky    0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector. preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.

oc run green -n m10-sched-ns --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"nodeSelector":{"m10-zone":"green"}}}'
Error from server (Forbidden): pods "green" is forbidden: pod node label selector conflicts with its project node label selector

oc get pdb -n m10-sched
NAME      MIN AVAILABLE   MAX UNAVAILABLE   ALLOWED DISRUPTIONS   AGE
web-pdb   2               N/A               0                     10s
```

Sorular:
a) (2 puan) `picky` neden `Pending`? Nedeni hangi çıktıdan okursunuz ve ne yapılırsa Pod yerleşir? Pod'un silinip yeniden oluşturulması gerekir mi? Bu düzeltmeyi kim yapabilir?
b) (2 puan) İletideki `Preemption is not helpful for scheduling` ifadesi ne anlatır?
c) (2 puan) `green` Pod'unun reddi isteğin hangi aşamasında verildi? Kullanıcı projenin node seçicisini kendi Pod'undan kaldırabilir mi, projenin seçicisini kaldırabilir mi?
d) (2 puan) `web-pdb` için `ALLOWED DISRUPTIONS` neden `0`? Bu durumda `oc adm drain` ne yapar? İki çözüm yolu yazın.

**D3.** (H7, H8, H10) **Senaryo 3 — "Şablon etkin ama bazı projeler hazır doğmadı"**

Platform ekibi proje şablonunu etkinleştirdi. Ekip A'nın iki projesi `team=a` etiketlidir ve `team=a` etiketli projeleri kapsayan `m10-team-a` ClusterResourceQuota'sı (en fazla 8 Pod) vardır. Çıktılar (**Örnek çıktı**):

```text
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
{"projectRequestTemplate":{"name":"project-request"}}

oc get quota,limitrange,networkpolicy -n m10-tpl-a -o name | wc -l
6
oc get quota,limitrange,networkpolicy -n m10-plain -o name | wc -l
0
oc get quota,limitrange,networkpolicy -n m10-before -o name | wc -l
0

oc get deployment filler -n m10-quota-b
NAME     READY   UP-TO-DATE   AVAILABLE   AGE
filler   4/5     4            4           2m

oc get events -n m10-quota-b --field-selector reason=FailedCreate --sort-by=.lastTimestamp | tail -1
5s   Warning   FailedCreate   replicaset/filler-7b9c8d6f5   Error creating: pods "filler-7b9c8d6f5-xyz12" is forbidden: exceeded quota: m10-team-a, requested: pods=1, used: pods=8, limited: pods=8

oc describe quota m10-compute -n m10-quota-b | grep pods
pods   4   6
```

`m10-tpl-a` yeni `oc new-project` ile, `m10-plain` `oc create namespace` ile, `m10-before` ise şablondan önce açılmıştı.

Sorular:
a) (2 puan) `m10-plain` ve `m10-before` neden şablon nesnelerini almadı? Bu iki projeye varsayılanları nasıl kazandırırsınız?
b) (2 puan) `oc scale` komutu neden hatasız döndü? Hata nerede görünür ve bu belirtiyi doğrudan Pod oluşturmadaki belirtiden ne ayırır?
c) (2 puan) `m10-quota-b`'nin kendi kotası dolu değil (`pods 4/6`); yeni Pod neden oluşmadı? Hangi nesne devrede ve hangi kota adı bunu söyler? Bu kotanın projenizdeki payını hangi komutla okursunuz?
d) (2 puan) Bir sonraki şablon güncellemesinde şablona hatalı bir nesne yazıldı ve `oc new-project` herkes için hata vermeye başladı. Etkiyi hemen geri alan komutu yazın. Bu hatayı daha şablon etkinleşmeden yakalamak için hangi iki denetimi yaparsınız?

---

### Bölüm E — Mülakat Soruları, Seviye 2

Bu bölüm sözlü mülakat veya öz değerlendirme içindir; puanlamaya katılmaz. Beklenen düzey: kıdemsiz (junior) cluster yöneticisi adayı. Her soruyu 2–3 dakikada, kanıt komutlarını da söyleyerek yanıtlayın. Sorular ders notunun 14. bölümündeki mülakat listesiyle aynıdır.

**E1.** (H3) "`Role` ile `ClusterRole` arasındaki fark nedir? `ClusterRole` + `RoleBinding` deseni neden en sık kullanılan desendir?"

**E2.** (H6) "SCC ile Pod Security Admission arasındaki fark nedir? OpenShift'te ikisi nasıl birlikte çalışır?"

**E3.** (H7) "Projede kota var, Deployment başarıyla oluştu ama Pod yok. Nereye bakarsınız?"

**E4.** (H5) "Bir ServiceAccount token'ını nasıl dar tutarsınız?"

**E5.** (H4) "Bir kullanıcının bir işlemi neden yapabildiğini nasıl bulursunuz?"

**E6.** (H6) "Root olarak çalışmak isteyen bir üçüncü taraf image'ı için seçenekleriniz ve tercihiniz nedir?"

---

## Blok B — Platform Servisleri

Blok B soruları Blok B yazıldığında eklenecek.
