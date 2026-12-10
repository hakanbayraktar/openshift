# M09 — Değerlendirme

Bu belge, M09 OpenShift Mimarisi modülünün öğrenme hedeflerini (H1–H9) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~70 dakika (A: ~15 dk; B: ~8 dk; C: ~22 dk; D: ~25 dk) + Bölüm E için ~20 dk sözlü mülakat · **Soru sayısı:** 31 (puanlı 25: A 12, B 5, C 5, D 3; puansız mülakat 6: E) · **Puan:** 100 (geçme notu: 70)
**Not:** Soru metninin başındaki `(H3)` gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Hedefler ders notunun 2. bölümündedir. Verilen çıktılar temsilîdir (**Örnek çıktı**); adlar, IP'ler, süreler ve ileti metinleri ortama göre değişir. Bu sınavda hiçbir gerçek token, parola veya kubeconfig içeriği kullanılmaz ve istenmez. Komut yazma sorularında yalnızca modülde öğretilen komut ve seçenekleri kullanın; prompt işareti (`$`) yazmayın. Komutlarda `PROJECT`, `POD`, `NODE`, `CO` ve `ETCD_POD` değişkenlerinin lablardaki gibi tanımlı olduğunu varsayın.

> **Uyarı:** Bu sınavdaki sorular kavram sorgusudur. Statik Pod'ları silme, `/etc/kubernetes` altındaki dosyaları değiştirme veya `etcdctl put`/`del` çalıştırma denemelerini bir cluster'da yapmayın.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru, her biri 3 puan: 36)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (5 soru, her biri 3 puan: 15)
- Bölüm C — Komut Yazma (5 soru, her biri 5 alt madde, madde başına 1 puan: 25)
- Bölüm D — Sorun Giderme Senaryosu (3 senaryo, her biri 8 puan: 24)
- Bölüm E — Mülakat Soruları, Seviye 2 (6 soru, puansız; sözlü değerlendirme)

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca bir doğru seçenek vardır.

**A1.** (H1) Bir cluster'da `openshift-kube-apiserver-operator` namespace'indeki Pod hakkında hangisi doğrudur?

- a) `oc` komutlarınıza yanıt veren API sunucusudur; her control plane node'unda bir kopyası çalışır.
- b) kubelet'in `/etc/kubernetes/manifests/` dizinindeki dosyadan başlattığı bir statik Pod'dur.
- c) kube-apiserver'ın Operator'ıdır; operand'ı yönetir ve API isteklerinize yanıt vermez. Yanıt veren Pod `openshift-kube-apiserver` namespace'indedir.
- d) etcd'nin yedeğini alan yardımcı bir Pod'dur.

**A2.** (H9) Bir cluster'da `oc get nodes -o wide` çıktısında `VERSION` sütunu `v1.36.…` ve `OS-IMAGE` sütunu RHCOS 10.2 tabanını gösteriyor. Aşağıdakilerden hangisi doğrudur?

- a) Bu node, 5.0 hattındaki bir cluster'a aittir: 5.0 Kubernetes 1.36 ve RHEL 10.2 paketlerini kullanır.
- b) Bu node, 4.22 hattındaki bir cluster'a aittir: 4.22 Kubernetes 1.36 ile gelir.
- c) Bu node 4.22 hattındadır; RHCOS 10.2 Teknoloji Önizlemesi seçildiği için `VERSION` sütunu 1.36 görünür.
- d) Sütunlar sürüm hattını belirlemez; hat yalnızca `oc get clusterversion` ile öğrenilir ve node çıktısı 4.22 ile 5.0'da aynıdır.

**A3.** (H8, H1) Bare metal bir cluster'a dördüncü control plane node'u eklendi; etcd artık 4 üyeli. Hangisi doğrudur?

- a) Artık iki üyenin aynı anda kaybı tolere edilir.
- b) 4 üyeli etcd, 3 üyeliden daha dayanıklıdır; çünkü fazladan bir yedek üye vardır.
- c) Gereken çoğunluk 2'dir; bu yüzden hem yazma hem okuma 2 üyeyle sürer.
- d) Gereken çoğunluk 3'tür ve tolerans hâlâ 1 üyedir; 4 üyeli etcd, 3 üyeliden daha dayanıklı değildir.

**A4.** (H2) `oc create deployment journey --image=… --port=8080` komutu `201 Created` yanıtıyla döndü. O anda aşağıdakilerden hangisi kesin olarak olmuştur?

- a) Pod'un container'ı çalışmaya başlamıştır.
- b) Deployment nesnesi kimlik doğrulama, yetkilendirme ve admission'dan geçip etcd'ye yazılmıştır; container'ın çalışıyor olması gerekmez.
- c) ReplicaSet ve Pod oluşturulmuş ve Pod bir node'a atanmıştır.
- d) İstek kuyruğa alınmıştır; admission zinciri controller'lar çalıştıktan sonra uygulanacaktır.

**A5.** (H1, H2) Bir cluster'da `oc get pods` sorunsuz çalışıyor ama `oc get routes` hata veriyor. En olası bileşen hangisidir?

- a) openshift-apiserver; `route.openshift.io` grubunu toplanmış (aggregated) API olarak o sunar.
- b) kube-scheduler; Route nesneleri için node seçemiyordur.
- c) etcd'nin tamamı; çünkü Route nesneleri etcd'de saklanır.
- d) kubelet; Route'lar node üzerinde çalışır.

**A6.** (H2, H3) Aşağıdakilerden hangisi, bir isteğin API sunucusunda izlediği sırayı doğru verir?

- a) yetkilendirme → kimlik doğrulama → mutating admission → validating admission → şema doğrulama → etcd
- b) kimlik doğrulama → yetkilendirme → validating admission → mutating admission → şema doğrulama → etcd
- c) kimlik doğrulama → yetkilendirme → mutating admission → şema doğrulama → validating admission → etcd
- d) kimlik doğrulama → mutating admission → yetkilendirme → şema doğrulama → validating admission → etcd

**A7.** (H3) Bir projede `ResourceQuota` hem `requests.cpu` hem `requests.memory` değerini izliyor ve projede hiç `LimitRange` yok. Geliştirici, container için hiç `resources` yazmadan bir Deployment uyguluyor. Kubernetes 1.35'te ReplicaSet'in `FailedCreate` event'inde hangi türde bir ileti beklenir?

- a) `exceeded quota: …, requested: …, used: …, limited: …`; çünkü kota her zaman bu iletiyle reddeder.
- b) `maximum cpu usage per Container is …, but limit is …`; çünkü kota bir üst sınır tanımlar.
- c) Hiçbir ileti; Pod oluşur, çünkü kota yalnızca container'da istek yazılıysa uygulanır.
- d) `failed quota: <kota-adı>: must specify requests.cpu for: <container>; requests.memory for: <container>`; çünkü kota bir kaynağı izliyor ama container o kaynak için istek yazmamış.

**A8.** (H4) `oc get co` çıktısında bir ClusterOperator için `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=True` görüyorsunuz. Hangi yorum ve ilk adım doğrudur?

- a) Bileşen çalışmıyor; Operator Pod'u silinip yeniden oluşturulmalıdır.
- b) Bileşen hizmet veriyor ama istenen durumda değil; önce `Degraded` koşulunun `message` alanı okunur, ardından `relatedObjects` ile operand namespace'ine inilir.
- c) Bir güncelleme sürüyor; hiçbir şey yapmadan beklenmelidir.
- d) Cluster'ın tamamı kullanılamaz; etcd yedeğinden geri dönülmelidir.

**A9.** (H5) Aşağıdakilerden hangisi OLM ile yönetilen bir eklenti Operator'dır; yani CVO'nun release image ile getirdiği bir platform Operator'ı değildir?

- a) etcd Operator'ı
- b) Ingress Operator'ı
- c) OpenShift Virtualization
- d) Machine Config Operator

**A10.** (H6) kubelet ve CRI-O neden Pod olarak değil, node üzerinde systemd servisi olarak çalışır?

- a) Pod'ları başlatan bileşenlerin, başka container'lar çalışmadan önce host üzerinde çalışıyor olması gerekir; kendilerini başlatacak bir Pod mekanizması olamaz.
- b) Aslında kubelet bir DaemonSet'tir; `oc get pods -A` varsayılan olarak onu gizler.
- c) RHCOS üzerinde Pod çalıştırmak için önce bir Ignition dosyası gerekir ve kubelet bunu beklemez.
- d) SCC kuralları, bir Pod'un node'un systemd'sini yönetmesine izin vermediği için bu bileşenler Pod yapılamaz.

**A11.** (H6) Bir node'da `oc debug node/"$NODE" -- chroot /host crictl pods` 30 satır, `crictl ps` ise 41 satır döndürüyor. Bu fark en iyi nasıl açıklanır?

- a) `crictl pods` yalnızca control plane Pod'larını listeler.
- b) `crictl ps`, CRI-O'nun kendi iç süreçlerini de sayar.
- c) Çıktılar tutarsızdır; CRI-O yeniden başlatılmalıdır.
- d) `crictl pods` Pod sandbox'larını, `crictl ps` container'ları listeler; bir Pod birden çok container içerebilir.

**A12.** (H7) Sağlıklı ve kararlı bir node'da Machine Config Daemon'ın yazdığı `machineconfiguration.openshift.io/…` annotation'ları için hangisi beklenir?

- a) `currentConfig` ile `desiredConfig` farklıdır; `state` `Working` görünür.
- b) `currentConfig` = `desiredConfig` = havuzun rendered config'i; `state` = `Done`.
- c) `currentConfig` boştur (yalnızca değişiklik sırasında dolar); `state` = `Done`.
- d) `state` = `Rebooting`; RHCOS her gün bir kez yeniden başlar.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **Doğru** veya **Yanlış** yazın ve **bir-iki cümleyle gerekçelendirin**. Gerekçesi olmayan yanıtlar eksik sayılır. Doğru/yanlış kararı 1,5, gerekçe 1,5 puandır.

**B1.** (H1, H2) etcd'ye yalnızca kube-apiserver bağlanır; openshift-apiserver ve oauth-apiserver Route, Project ve OAuth token gibi nesnelerini kube-apiserver üzerinden saklar.

**B2.** (H1) `openshift-kube-apiserver` namespace'indeki ayna Pod `oc delete` ile silinirse kube-apiserver süreci durur.

**B3.** (H8) etcd'yi 1 üyeden 2 üyeye çıkarmak dayanıklılığı artırır; 2 üyeli etcd bir üyenin kaybını tolere eder.

**B4.** (H5, H4) `oc get co` listesinde `console` satırının bulunmaması, Web Console'un çöktüğünün kanıtıdır.

**B5.** (H6, H9) OpenShift 5.0'da varsayılan OCI runtime `runC`'dir; `crun` kullanımdan kaldırılmak üzeredir (deprecated).

---

## Bölüm C — Komut Yazma

Her alt madde 1 puandır. Komutları lablarda kullandığınız biçimle yazın; node komutlarında `oc debug node/"$NODE" -- chroot /host …` kalıbını kullanın.

**C1.** (H4, H7, H8, H9) Güne başlarken kullandığınız sağlık özeti:
a) API sunucusunun hazırlık kontrollerini alt kontrol ayrıntısıyla (`verbose`) gösterin ve çıktının son 5 satırını alın.
b) `ClusterVersion` özetini gösterin.
c) Bütün ClusterOperator'ların `AVAILABLE`, `PROGRESSING`, `DEGRADED` durumunu gösterin.
d) Node'ları Kubernetes, RHCOS ve container runtime sürümleriyle (ve `ROLES` sütunuyla) gösterin.
e) Makine yapılandırma havuzlarını gösterin.

**C2.** (H1, H8) Control plane keşfi:
a) `openshift-kube-apiserver` namespace'indeki Pod'ları `NAME`, `OWNER` (ilk `ownerReferences` türü) ve `PHASE` sütunlarıyla listeleyin (`custom-columns`).
b) kube-apiserver Operator'ının nesnesinden `latestAvailableRevision` değerini okuyun.
c) `ETCD_POD` içinde etcd Pod'unun adı tutuluyor. `etcdctl` container'ında, bütün üyeler için durumu tablo olarak (lider sütunuyla) yazdırın.
d) kube-scheduler'ın liderlik kaydını (`Lease`) gösterin.
e) Toplanmış (aggregated) API'leri, yani `SERVICE` sütunu `Local` olmayan `APIService`'leri listeleyin.

**C3.** (H2, H3) Bir isteği izlemek:
a) `journey` Deployment'ını (`registry.access.redhat.com/ubi10/httpd-24:10.3`, port 8080) `PROJECT` projesinde, HTTP isteğini `-v=6` ile görecek ve yalnızca `POST` ile `deployment` içeren satırları bırakacak biçimde oluşturun.
b) `developer` kullanıcısı adına, `PROJECT` projesinde Deployment oluşturabilir mi diye sorgulayın.
c) `POD` adlı Pod'un yalnızca kendi event'lerini, son zamana göre sıralı gösterin.
d) `POD` adlı Pod'un `openshift.io/scc` annotation'ını yazdırın.
e) `pod.yaml` dosyasının admission dahil bütün zincirden geçip geçmeyeceğini, etcd'ye yazmadan sınayın.

**C4.** (H4, H5) ClusterOperator ve ClusterVersion okumak (`CO` değişkeni bir ClusterOperator adı tutuyor):
a) `CO` ClusterOperator'ının koşullarını `tür=durum [reason] mesaj` biçiminde, satır satır yazdırın (`jsonpath`).
b) `CO` ClusterOperator'ının `relatedObjects` listesini `group/resource namespace name` biçiminde yazdırın.
c) `kube-apiserver` ClusterOperator'ının tanılama verisini `~/m09/lab-09-03/inspect-kube-apiserver` dizinine toplayın.
d) CVO'nun hedeflediği release image adresini (`desired.image`) yazdırın.
e) Cluster'da etkin olan capability'leri yazdırın.

**C5.** (H6, H7, H9) Node'a güvenli bakış (hepsi tek seferlik komuttur):
a) `/etc/os-release` içinden `NAME`, `VERSION`, `RHEL_VERSION` ve `OSTREE_VERSION` satırlarını okuyun.
b) `kubelet` ve `crio` servislerinin `active` olup olmadığını denetleyin.
c) CRI-O'nun journald log'unun son 5 satırını, `oc debug` kullanmadan, API üzerinden okuyun.
d) Node'daki Pod sandbox'larını listeleyin.
e) Node'un `currentConfig` annotation'ını yazdırın.

---

## Bölüm D — Sorun Giderme Senaryosu

Her senaryoda yalnızca sonuca değil, kök nedene ve kullandığınız teşhis komutlarına yer verin. Her senaryo 8 puandır (alt sorular 2'şer puan).

**D1.** (H4, H5) **Senaryo 1 — Hafta sonundan sonra platform durumu**

Üç control plane node'lu bir cluster'da bir yönetici pazartesi sabahı şu çıktıyı alıyor (**Örnek çıktı**; ileti metinleri kısaltılmıştır):

```text
oc get co etcd kube-apiserver authentication console insights
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         True       14m     OAuthServerDeploymentDegraded: …
console          5.0.0     False       False         True       14m     …
etcd             5.0.0     True        False         False      30d
kube-apiserver   5.0.0     True        True          False      3m      NodeInstallerProgressing: 1 node is at revision 9; 2 nodes are at revision 10
Error from server (NotFound): clusteroperators.config.openshift.io "insights" not found
```

Sorular:
a) (2 puan) Hangi satır bir arıza **değildir** ve neden? Hangi satırı en yüksek öncelikle ele alırsınız?
b) (2 puan) `authentication` için `Available=True` iken `Degraded=True` olması ne anlama gelir?
c) (2 puan) `authentication` için ilk üç bakış yerinizi sırayla, kullanacağınız komut kalıbıyla yazın.
d) (2 puan) `insights` için `NotFound` bir arıza mıdır? Bunu hangi komutla doğrularsınız?

**D2.** (H2, H3) **Senaryo 2 — CI hesabının reddedilen isteği**

Bir CI hesabı (`ci-bot`) `team-a` projesine bir Pod uygulamak istiyor. Önce şunu görüyor (**Örnek çıktı**):

```text
oc apply -f pod.yaml -n team-a
Error from server (Forbidden): error when creating "pod.yaml": pods is forbidden: User "ci-bot" cannot create resource "pods" in API group "" in the namespace "team-a"
```

Yönetici `ci-bot`'a proje düzeyinde gerekli rolü verdikten sonra yönetici aynı dosyayı iki kez deniyor (**Örnek çıktı**):

```text
oc apply --dry-run=server -f pod.yaml -n team-a
Error from server (Forbidden): error when creating "pod.yaml": pods "batch" is forbidden: maximum cpu usage per Container is 500m, but limit is 1

oc apply --dry-run=client -f pod.yaml -n team-a
pod/batch created (dry run)
```

Sorular:
a) (2 puan) İlk ret isteğin yolunun hangi durağında verildi? İletideki hangi ifade bunu söylüyor? Nesne etcd'ye yazıldı mı?
b) (2 puan) İkinci ret hangi durakta ve hangi evrede verildi? İlk retten ayırt eden ifade nedir?
c) (2 puan) `--dry-run=client` neden başarılı göründü? Hangi seçenek yönetici için doğru yöntemdir?
d) (2 puan) `ci-bot` bu retten sonra ne yapabilir? Projedeki `LimitRange` sınırını değiştirmek geliştiricinin işi midir? Gerekçeleyin.

**D3.** (H6, H7) **Senaryo 3 — Dün yapılan "küçük deneme"**

Üç control plane node'lu bir cluster'da bir meslektaşınız dün `oc debug node/cp-1` ile node'a girip `/etc/kubernetes/kubelet.conf` dosyasını elle düzenledi. Bugün şu çıktıyı görüyorsunuz (**Örnek çıktı**; sütunlar kısaltılmıştır):

```text
oc get mcp master
NAME     CONFIG                                             DEGRADED   MACHINECOUNT   DEGRADEDMACHINECOUNT
master   rendered-master-1638c1aea398413bb918e76632f20799   True       3              1

oc get node cp-1 -o jsonpath='{"state="}{.metadata.annotations.machineconfiguration\.openshift\.io/state}{"\n"}'
state=Degraded
```

Sorular:
a) (2 puan) Ne oldu? Bunu hangi bileşen, nasıl algıladı?
b) (2 puan) Bu bileşen dosyayı kendiliğinden geri yazar mı? Havuz `Degraded` iken sonraki yapılandırma güncellemelerine ne olur?
c) (2 puan) Yukarıdaki `state` annotation'ının `Done` dışında alabileceği dört değeri yazın.
d) (2 puan) Dosyada kalıcı bir değişiklik gerçekten gerekliyse doğru yol nedir (hangi nesne, hangi modülde işlenir)? Neden elle düzenleme veya node'a paket kurma desteklenmez?

---

## Bölüm E — Mülakat Soruları, Seviye 2

Bu bölüm sözlü mülakat veya öz değerlendirme içindir; puanlamaya katılmaz. Beklenen düzey: kıdemsiz (junior) cluster yöneticisi adayı. Her soruyu 2–3 dakikada, kanıt komutlarını da söyleyerek yanıtlayın.

**E1.** (H2, H3) "Bir geliştirici `oc apply` yazıyor, komut bir saniyede dönüyor ama Pod'un çalışması yirmi saniye sürüyor. Arada ne olduğunu, cluster'ın içinden geçtiği duraklarla anlatın. İstek hangi durakta reddedilebilir ve bunu iletiden nasıl anlarsınız?"

**E2.** (H1, H2) "Bir Pod `Pending` durumunda ve hiç event'i yok. Hangi bileşen henüz işini yapmadı? Nasıl kanıtlarsınız?"

**E3.** (H8, H1) "etcd'yi 2 üyeyle çalıştırmak neden 1 üyeden daha güvenli değildir? 4 üye neden önerilmez? OpenShift Local'ın etcd'si hakkında ne söylersiniz?"

**E4.** (H5, H4) "CVO ile OLM arasındaki fark nedir? `oc get co` listesinde görünmeyen bir Operator'ın durumuna nereden bakarsınız? Bir ClusterOperator `Available=True, Degraded=True` gösteriyorsa ne anlama gelir ve ilk ne yaparsınız?"

**E5.** (H6, H7) "Bir node'a teşhis aracı kurmanız gerekiyor. RHCOS'ta bunu nasıl yaparsınız, neden `dnf install` değil? Node'un hangi yapılandırmada olduğunu nasıl gösterirsiniz?"

**E6.** (H9) "Müşteriniz 4.22 kullanıyor ve 5.0'a geçmeyi düşünüyor. İki cluster'ın tabanındaki farkı hangi komutla ve hangi sütunlardan gösterirsiniz? Control plane mimarisi değişir mi?"
