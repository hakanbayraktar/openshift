# M09 — Quiz Cevap Anahtarı

Bu belge, `quiz.md` sorularının cevaplarını, yanlış seçeneklerin neden yanlış olduğunu ve her sorunun ders notu ile lab karşılığını içerir. Öğrencilerle paylaşılmaz.

**Soru sayısı:** 31 (A 12, B 5, C 5, D 3 puanlı; E 6 puansız) · **Puan:** 100 · **Önerilen geçme notu:** 70
**Kaynak kısaltmaları:** `DN` = M09 `README.md` bölümü; `LAB` = lab adımı; `CS` = `instructor/challenge-solutions.md`.

> **Not — Durum:** Modül `DOCUMENTED`; lablar henüz gerçek bir cluster'da çalıştırılmadı. Sorulardaki bütün çıktılar ve ileti metinleri örnektir. İlk gerçek çalıştırmada `field-notes.md`'deki gerçek metinler soru metinleriyle karşılaştırılmalıdır.

## İçindekiler

- Puanlama özeti
- Bölüm A — Çoktan Seçmeli
- Bölüm B — Doğru / Yanlış
- Bölüm C — Komut Yazma
- Bölüm D — Sorun Giderme Senaryosu
- Bölüm E — Mülakat Soruları
- Hedef kapsama tablosu
- Eğitmen notları

---

## Puanlama özeti

| Bölüm | Soru | Puan/soru | Toplam |
|---|---|---|---|
| A — Çoktan seçmeli | 12 | 3 | 36 |
| B — Doğru/Yanlış | 5 | 3 (1,5 karar + 1,5 gerekçe) | 15 |
| C — Komut yazma | 5 (her biri 5 alt madde) | 5 (madde başına 1) | 25 |
| D — Senaryo | 3 | 8 (dört alt soru, 2'şer puan) | 24 |
| E — Mülakat | 6 | puansız | — |
| **Toplam** | **31** | | **100** |

Geçme notu 70'tir. 55–69 arası alan öğrenciye, yanlış yaptığı hedeflerin (soru etiketlerinden okunur) lablarını yeniden yapması önerilir. Bölüm E sözlü değerlendirmedir; puana katılmaz, eksik kalan hedefleri belirlemek için kullanılır.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: c** · H1 · DN 5.2 ("İpucu — Operator mı, operand mı?"); LAB-09-01 Adım 4
`openshift-kube-apiserver-operator` namespace'indeki Pod Operator'ın kendisidir (Deployment); operand'ı yönetir. İsteklere yanıt veren Pod `openshift-kube-apiserver` namespace'indedir.
- a) Yanlış: Yanıt veren Pod operand namespace'indedir; öğrencilerin en sık hatası bu karışıklıktır.
- b) Yanlış: Statik Pod olan operand'dır (`kube-apiserver-<node>`, sahibi `Node`); Operator sıradan bir Deployment'tır.
- d) Yanlış: Operator'ın etcd yedeğiyle ilgisi yoktur (yedek M19).

**A2. Doğru: a** · H9 · DN 3.2, 5.1, 5.14; LAB-09-01 Adım 1
5.0 hattı Kubernetes 1.36 ve RHEL 10.2 paketlerini kullanır; 4.22 hattı Kubernetes 1.35 ve RHEL 9.8.
- b) Yanlış: 4.22 Kubernetes 1.35'tir.
- c) Yanlış: 4.22'de RHCOS 10.2 Teknoloji Önizlemesi seçilse bile kubelet sürümü (`VERSION`) 1.35 kalır; RHCOS ile Kubernetes sürümü ayrı eksenlerdir.
- d) Yanlış: `VERSION` ve `OS-IMAGE` sütunları tabanı doğrudan gösterir (H9'un konusu budur); komut çıktısı iki hatta farklıdır.

**A3. Doğru: d** · H8, H1 · DN 5.4 (quorum tablosu ve 3/4/5 control plane notu); `architecture.md` D5
`⌊n/2⌋ + 1` → 4 üyede çoğunluk 3, tolerans 1. Çift sayı dayanıklılığı artırmaz; yalnızca 5 üye iki eşzamanlı kaybı tolere eder.
- a) Yanlış: İki kayıp için 5 üye gerekir.
- b) Yanlış: Fazladan üye yedek değil, çoğunluk eşiğini yükselten ek bir oydur.
- c) Yanlış: Çoğunluk 2 değil 3'tür; çoğunluk kaybedilirse yazmalar durur.

**A4. Doğru: b** · H2 · DN 5.6 durak 6; LAB-09-02 Adım 2
`201 Created` yalnızca "istenen durum kaydedildi" demektir; istemcinin işi biter. ReplicaSet, Pod, atama, container sonradan gelir.
- a), c) Yanlış: Bunlar sonraki duraklardır (controller, scheduler, kubelet).
- d) Yanlış: Admission, etcd'ye yazmadan önce ve istek sürerken çalışır; kuyruğa alınıp sonra uygulanmaz.

**A5. Doğru: a** · H1, H2 · DN 5.5 (toplanmış API), DN 11 ikinci satır; LAB-09-01 Adım 7
`route.openshift.io` openshift-apiserver tarafından sunulur; o çökerse `oc get pods` çalışır, `oc get routes` hata verir.
- b) Yanlış: Scheduler API okumalarını etkilemez.
- c) Yanlış: etcd çökseydi `oc get pods` da hata verirdi.
- d) Yanlış: Route bir API nesnesidir; kubelet'le ilgisi yoktur.

**A6. Doğru: c** · H2, H3 · DN 5.7 ("Sıra"); `architecture.md` D7; LAB-09-02 Adım 7–9
Kimlik doğrulama → yetkilendirme → mutating → şema doğrulama → validating → etcd. Diğer seçeneklerde sıra bozuktur (yetkilendirme kimlik doğrulamadan önce olamaz; validating, mutating'den önce olamaz; admission yetkilendirmeden önce olamaz).

**A7. Doğru: d** · H3 · DN 5.7 (ret tablosundaki `failed quota` satırı); CS 5.2 Ek challenge 2
Kota bir kaynağı izliyor ama container o kaynak için istek yazmamışsa ve `LimitRange` varsayılan eklemiyorsa ileti `failed quota: …: must specify requests.cpu for: <container>` biçimindedir (Kubernetes 1.35). Ret ReplicaSet'in `FailedCreate` event'ine düşer. Ders: mutating evrede `LimitRanger` varsayılanları yazmasaydı validating evredeki `ResourceQuota` hiçbir Pod'u kabul etmezdi.
- a) Yanlış: `exceeded quota` istek yazılıp kalan kotayı aştığında görülür.
- b) Yanlış: `maximum … usage` bir `LimitRange` `max` kuralının iletisidir; projede `LimitRange` yok.
- c) Yanlış: Kota izlenen kaynakta istek yoksa Pod'u reddeder.

**A8. Doğru: b** · H4 · DN 5.9 (koşul tablosu ve matris); `architecture.md` D10; LAB-09-03 Adım 4
`Available=True, Degraded=True`: çalışıyor ama sağlıksız. İlk bakış: koşul mesajı, sonra `relatedObjects` → operand namespace'i.
- a) Yanlış: Çalışmama `Available=False` demektir; Operator Pod'unu silmek kanıtı götürür ve çözüm değildir.
- c) Yanlış: Güncelleme `Progressing=True` ile görülür; burada `Progressing=False`.
- d) Yanlış: Hizmet kesintisi yoktur; etcd geri yüklemesi (M19) aşırı bir tepkidir.

**A9. Doğru: c** · H5 · DN 5.9 (CVO ↔ OLM tablosu); LAB-09-03 Adım 6
OpenShift Virtualization, katalogdan `Subscription` → `ClusterServiceVersion` ile kurulur; `oc get co`'da satırı olmaz.
- a), b), d) Yanlış: etcd, ingress ve machine-config birer ClusterOperator'dır; CVO'nun release image'ından gelir.

**A10. Doğru: a** · H6 · DN 5.2 ("Neden kubelet ve CRI-O Pod değil?"); LAB-09-04 Adım 2
Pod'ları başlatan bileşenin kendisi bir Pod olamaz (başka container'lardan önce çalışmalıdır).
- b) Yanlış: `oc get pods -A | grep kubelet` boş döner; kubelet DaemonSet değildir.
- c) Yanlış: Ignition ilk açılışta bir kez çalışır ve kubelet'in başlamasıyla bu ilişkide değildir.
- d) Yanlış: Gerekçe SCC değil, başlatma sırasıdır.

**A11. Doğru: d** · H6 · DN 5.10 ("Sandbox container değildir"); LAB-09-04 Adım 3; LAB-09-02 Adım 10
`crictl pods` sandbox'ları, `crictl ps` container'ları listeler.
- a), b) Yanlış: Böyle bir kapsam farkı yoktur.
- c) Yanlış: Sayı farkı normaldir; CRI-O'yu yeniden başlatmak gerekmez (ve teşhis sırasında değiştirmeyin).

**A12. Doğru: b** · H7 · DN 5.12 (annotation'lar); LAB-09-04 Adım 5
Kararlı node: `currentConfig` = `desiredConfig` = havuzun rendered config'i, `state=Done`.
- a) Yanlış: Bu görünüm bir `MachineConfig` değişikliği sürerken olur.
- c) Yanlış: `currentConfig` MCD tarafından her zaman yazılır.
- d) Yanlış: `Rebooting`, yalnızca uygulama sırasında görülür; RHCOS günlük yeniden başlamaz.

**A seçenek dağılımı:** a: A2, A5, A10 · b: A4, A8, A12 · c: A1, A6, A9 · d: A3, A7, A11 (her harf 3 kez).

---

## Bölüm B — Doğru / Yanlış

Puan: karar 1,5 + gerekçe 1,5.

**B1. Yanlış** · H1, H2 · DN 5.4, 5.5; `architecture.md` D3
etcd'ye yalnızca API sunucuları bağlanır ve bunlar çoğuldur: kube-apiserver ile toplanmış API sunucuları openshift-apiserver (Route, Project…) ve oauth-apiserver (OAuth token, User…). İkisi de nesnelerini kube-apiserver üzerinden değil, etcd'de doğrudan saklar. Controller'lar, scheduler, kubelet ve `oc` yalnızca API'ye konuşur.

**B2. Yanlış** · H1 · DN 5.3 (madde 3); `notes.md` bölüm 4–5
Silinen yalnızca API'deki ayna kayıttır; kubelet dosyaya bakıp aynayı yeniden oluşturur ve süreç çalışmaya devam eder. Statik Pod'u durduran tek şey `/etc/kubernetes/manifests/` altındaki dosyanın değişmesi veya silinmesidir.

**B3. Yanlış** · H8 · DN 5.4 (tablo)
2 üyede çoğunluk 2'dir; bir üye giderse yazma durur. Tolerans 1 üyedeki gibi 0'dır ve arızalanabilecek makine sayısı artar; yani risk yükselir.

**B4. Yanlış** · H5, H4 · DN 5.9 ("Cluster yetenekleri")
Bir capability kapalıysa ilgili ClusterOperator `oc get co` listesinde hiç görünmez; bu bir kurulum kararı olabilir. Kontrol: `oc get clusterversion version -o jsonpath='{.status.capabilities.enabledCapabilities}'`. Capability sonradan etkinleştirilebilir, ama etkinleştirilen devre dışı bırakılamaz.

**B5. Yanlış** · H6, H9 · DN 3.2, 5.10, 5.14; LAB-09-04 Adım 4
Varsayılan OCI runtime iki sürümde de `crun`'dur; 5.0'da kullanımdan kaldırılmak üzere olan (deprecated) `runC`'dir. İfade ters çevrilmiştir.

---

## Bölüm C — Komut Yazma

Her alt madde 1 puan. Komutlar lab içeriğiyle aynıdır; eşdeğer ve doğru sözdizimli cevaplar kabul edilir. Prompt işareti puan kırmaz ama not edilir.

**C1. (H4, H7, H8, H9)** · DN 9 ("Günlük operasyon"), 5.5, 5.9; LAB-09-01 Adım 1; LAB-09-04 Adım 5

```bash
# a
oc get --raw='/readyz?verbose' | tail -5
# b
oc get clusterversion
# c
oc get co
# d
oc get nodes -o wide
# e
oc get mcp
```

(a) için lab biçimi `oc get --raw='/readyz?verbose' | grep -E '^\[-\]|readyz check' || true` de kabul edilir. (d) `ROLES` sütunu topolojiyi gösterir: OpenShift Local'da `control-plane,master,worker` tek node.

**C2. (H1, H8)** · LAB-09-01 Adım 2, 3, 5, 6, 7; DN 5.3

```bash
# a
oc get pods -n openshift-kube-apiserver -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].kind,PHASE:.status.phase'
# b
oc get kubeapiserver cluster -o jsonpath='{.status.latestAvailableRevision}'
# c
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl endpoint status --cluster -w table
# d
oc get lease -n openshift-kube-scheduler
# e
oc get apiservices | grep -v Local
```

Sık hatalar: (a) tırnaksız `custom-columns`; (c) `-c etcdctl` unutmak; `etcdctl put/del` yazan öğrenci için uyarı verin (yalnızca `member list`, `endpoint health`, `endpoint status` ile bakılır).

**C3. (H2, H3)** · LAB-09-02 Adım 2, 4, 5, 7, Adım 9 ipucu

```bash
# a
oc create deployment journey --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080 -n "$PROJECT" -v=6 2>&1 | grep -E 'POST|deployment'
# b
oc auth can-i create deployments -n "$PROJECT" --as=developer
# c
oc get events -n "$PROJECT" --field-selector involvedObject.name="$POD" --sort-by=.lastTimestamp
# d
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
# e
oc apply --dry-run=server -f pod.yaml
```

Sık hatalar: (a) `2>&1` eksikliği (log stderr'e gider, `grep` görmez); `-v=8` veya `-v=9` yazmak (token sızar; puan kırmayın ama güvenlik uyarısı verin); (e) `--dry-run=client` (admission çalışmaz).

**C4. (H4, H5)** · LAB-09-03 Adım 1, 4, 5, 7; DN 5.9

```bash
# a
oc get co "$CO" -o jsonpath='{range .status.conditions[*]}{.type}={.status}  [{.reason}]  {.message}{"\n"}{end}'
# b
oc get co "$CO" -o jsonpath='{range .status.relatedObjects[*]}{.group}/{.resource}  {.namespace}  {.name}{"\n"}{end}'
# c
oc adm inspect clusteroperator/kube-apiserver --dest-dir ~/m09/lab-09-03/inspect-kube-apiserver
# d
oc get clusterversion version -o jsonpath='{.status.desired.image}{"\n"}'
# e
oc get clusterversion version -o jsonpath='{.status.capabilities.enabledCapabilities}'
```

Uzun `jsonpath` sözdizimini birebir hatırlamayan öğrenciye (a) ve (b)'de `range … end` yapısını ve doğru alanları (`.status.conditions`, `.status.relatedObjects`) yazdıysa 0,5 puan verin. (c) için `oc adm must-gather` yanlıştır (must-gather bu modülde çalıştırılmaz).

**C5. (H6, H7, H9)** · LAB-09-04 Adım 1, 2, 3, 5; DN 5.10, 5.11, 5.12

```bash
# a
oc debug node/"$NODE" -- chroot /host sh -c 'grep -E "^(NAME|VERSION|RHEL_VERSION|OSTREE_VERSION)=" /etc/os-release'
# b
oc debug node/"$NODE" -- chroot /host sh -c 'systemctl is-active kubelet crio'
# c
oc adm node-logs "$NODE" -u crio --tail=5
# d
oc debug node/"$NODE" -- chroot /host crictl pods
# e
oc get node "$NODE" -o jsonpath='{.metadata.annotations.machineconfiguration\.openshift\.io/currentConfig}{"\n"}'
```

Sık hatalar: `chroot /host` unutulur (`crictl: command not found`); (c)'de `oc debug` ile `journalctl` yazmak (kabul edilir ama API yolu istenmişti, 0,5 puan).

---

## Bölüm D — Sorun Giderme Senaryosu

**D1. Hafta sonundan sonra platform durumu** · H4, H5 · DN 5.9 (matris, "ilk bakılacak yer", capability); DN 11–12; LAB-09-03 Adım 4, 5

a) (2 puan) `kube-apiserver` arıza değildir: `Available=True, Progressing=True, Degraded=False` ve mesaj bir revizyon geçişini anlatıyor (`NodeInstallerProgressing`); `Progressing` bir değişikliğin sürdüğünü gösterir, arıza değildir. `etcd` sağlıklıdır. En yüksek öncelik `console` (`Available=False`: bileşen çalışmıyor, hemen müdahale). Aynı anda `authentication` `Degraded=True`: Web Console girişi OAuth sunucusuna yönlendirdiği için bu ikisi muhtemelen bağlantılıdır; kök neden için önce `authentication`'ın mesajı okunur. (Öncelik gerekçesini yazan öğrenci tam puan alır; "`console` önce, ama kök neden `authentication` olabilir" en iyi yanıttır.)
b) (2 puan) Bileşen bir süredir istenen duruma uymuyor; hizmet kalitesi düşmüş ama bileşen hâlâ kullanılabilir (ör. üç kopyadan biri çalışmıyor). "Çalışıyor ama sağlıksız."
c) (2 puan) (1) koşul mesajı: `oc get co authentication -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'`; (2) `relatedObjects`: `oc get co authentication -o jsonpath='{range .status.relatedObjects[*]}{.resource}/{.name} ns={.namespace}{"\n"}{end}'`; (3) operand namespace'inde (`openshift-authentication`) `oc get pods` ve `oc get events`; gerekirse Operator log'u ve `oc adm inspect clusteroperator/authentication`. Sıra ve komut kalıbı 1'er puan olarak değerlendirilir (en az komut kalıbının doğru olması).
d) (2 puan) Bir arıza olmayabilir: `insights` isteğe bağlı bir capability'dir (`Insights`); kapalıysa ClusterOperator satırı hiç görünmez. Doğrulama: `oc get clusterversion version -o jsonpath='{.status.capabilities.enabledCapabilities}'` (kapalıları görmek için `knownCapabilities` ile karşılaştırılır). Capability sonradan açılabilir, açılan kapatılamaz.

**D2. CI hesabının reddedilen isteği** · H2, H3 · DN 5.6 durak 4–5, DN 5.7 ("Ret nasıl görünür?"); LAB-09-02 Adım 7, 9 ve `--dry-run` ipucu; CS 2 (challenge 2)

a) (2 puan) Yetkilendirme (RBAC) durağı. Ayırt edici ifade: `User "ci-bot" cannot create resource "pods"`. Nesne etcd'ye yazılmadı; istek admission'a hiç ulaşmadı.
b) (2 puan) Admission, validating evre (`LimitRanger`). Ayırt edici ifade: `maximum cpu usage per Container is 500m, but limit is 1`: kimin ne yapabileceğini değil, projenin kuralını söylüyor. İsteği yapanın yetkisi yeterlidir; kural yüzünden reddedildi. Nesne etcd'ye yazılmadı.
c) (2 puan) `--dry-run=client` isteği sunucuya göndermez; yalnızca istemci tarafında nesneyi yazdırır, bu yüzden admission kuralları çalışmaz. `--dry-run=server` isteği kimlik doğrulama, yetkilendirme ve bütün admission zincirinden geçirir, yalnızca etcd'ye yazmaz; admission'ı sınamak için doğru yöntemdir.
d) (2 puan) Pod'daki `limits.cpu` değerini `500m` veya altına indirir (kendi iş yükünün tanımı). `LimitRange` ve `ResourceQuota` proje kurallarıdır ve yönetici kararıdır: proje `admin` rolü kota hariç her kaynağı değiştirebilir, ve Kubernetes'in varsayılan rolleri `limitranges` ile `resourcequotas`'ı proje rollerine yalnızca okuma izniyle verir (DN 5.7; CS 5.1 ek gözlem). Sınırın gerçekten artması gerekiyorsa yöneticiye gerekçeli talep gider. (Not: "cluster-admin istemek" yanlış ve rastgele yetki vermeye iter; 0 puan.)

**D3. Dün yapılan "küçük deneme"** · H6, H7 · DN 5.12, 7; CS 4 (challenge 3); LAB-09-04 Adım 5; `notes.md` bölüm 4 (S8)

a) (2 puan) Node'daki dosya, MCO'nun yönettiği yapılandırmadan saptı (yapılandırma kayması, configuration drift). Machine Config Daemon (MCD) diskteki durumun node'un `currentConfig`'iyle uyuşmadığını algıladı ve node'u `Degraded` işaretledi; havuz da `Degraded` oldu (`DEGRADEDMACHINECOUNT=1`).
b) (2 puan) Hayır; MCD dosyayı kendiliğinden geri yazmaz, insan müdahalesi ister. Havuz `Degraded` iken sonraki güncellemeler durur. (`architecture-machine-config-pools.adoc`; CS 4.3.)
c) (2 puan) `Working` (uygulanıyor), `Rebooting` (yeniden başlıyor), `Degraded` (uygulanamadı), `Unreconcilable` (istenen değişiklik bu node'da uygulanamaz); beşinci değer `Done` kararlı durumdur. Annotation adı `machineconfiguration.openshift.io/state`.
d) (2 puan) Kalıcı değişiklik bir `MachineConfig` olarak verilir (uygulama M45). Node bir sunucu değil cihaz gibi yönetilir: RHCOS'ta `/usr` salt okunur, `/etc` ve `/var` yalnızca MCO tarafından değiştirilir; elle yapılan değişiklik MCO'nun yönettiği durumu bozar ve sürüklenmeye (drift) yol açar. Node'a elle paket kurmak bir sonraki işletim sistemi güncellemesinde kaybolur. Salt okunur teşhis için `oc debug node` yeterlidir. Bu modül kurtarma adımlarını öğretmez (M45); bu yüzden "dosyayı geri alıp MachineConfig ile yapın" düzeyinde bir yanıt yeterlidir.

---

## Bölüm E — Mülakat Soruları

Puansızdır. Her yanıt için öz değerlendirme: kavramı doğru mu, kanıt komutunu söyledi mi, yaygın yanlışı (aşağıda "eksik sayılır") yaptı mı. Model yanıtların bir kısmı `challenge-solutions.md` bölüm 6'dadır.

**E1. (H2, H3)** · DN 5.6, 5.7
İstemci `oc` kubeconfig'ten sunucuyu okur → TLS → kimlik doğrulama (401) → yetkilendirme (403 `cannot create resource`) → mutating admission → şema doğrulama → validating admission (403 `exceeded quota` / `maximum … usage` / SCC) → etcd'ye yazma ve `201 Created` (istemcinin işi biter) → kube-controller-manager Deployment → ReplicaSet → Pod → Pod da admission'dan geçer (SCC, `LimitRange`) → scheduler `nodeName` yazar → kubelet CRI-O'dan sandbox ve container ister → durum raporu, EndpointSlice. Yirmi saniye: image çekme ve container başlatma. Kanıt: `-v=6`, `oc get events --field-selector involvedObject.name=<pod>`. Güçlü yanıt, Deployment için admission reddinin hata iletisini ReplicaSet'in event'inde (`FailedCreate`) aradığını söyler. **Eksik sayılır:** "`oc` doğrudan node'a gider" veya admission'ı etcd'den sonraya koymak.

**E2. (H1, H2)** · CS 6 madde 1; DN 5.6 ipucu, DN 11
Scheduler Pod'u henüz değerlendirmedi (değerlendirseydi `Scheduled` veya `FailedScheduling` event'i yazardı). Kanıt: `spec.nodeName` boş; `oc get events --field-selector involvedObject.name=<pod>` boş; `oc get co kube-scheduler`; `oc get pods -n openshift-kube-scheduler`; `oc get lease -n openshift-kube-scheduler` (güncel mi). **Eksik sayılır:** "Pending = kaynak yok" demek; event varlığı ile yokluğunu ayırmamak.

**E3. (H8, H1)** · CS 6 madde 2; DN 5.4, 5.13
Çoğunluk `⌊n/2⌋ + 1`: 2 üyede çoğunluk 2 → biri giderse yazma durur; tolerans 0, arıza yüzeyi iki makine. 4 üyede çoğunluk 3, tolerans 1: 3 üyeyle aynı dayanıklılık. Belge üretimde tam üç control plane node'u der; bare metal'de 4 veya 5'e çıkılabilir, iki eşzamanlı kaybı yalnızca 5 tolere eder. OpenShift Local tek üyelidir, tolerans 0; HA davranışı görülmez. İsteğe bağlı: Hosted Control Planes'te control plane bileşenleri yönetim cluster'ında Pod'dur (M38).

**E4. (H5, H4)** · CS 6 madde 3–4; DN 5.9
CVO platformu (release image'daki Operator'ları) kurar, uzlaştırır, günceller ve durumlarını `ClusterOperator` ile raporlar; OLM sonradan eklenen Operator'ları (`Subscription` → `ClusterServiceVersion`) kendi kanalından günceller; belgeye göre OLM cluster Operator'larını yönetmez. `oc get co`'da görünmeyen Operator: `oc get csv -n <ns>`, `oc get subscription -n <ns>`, Operator'ın kendi CR'si ve Pod'ları. `Available=True, Degraded=True`: hizmet veriyor ama istenen durumda değil; ilk iş `Degraded` mesajı, sonra `relatedObjects` ve operand Pod'ları/event'ler. `Available=False` en yüksek önceliktir.

**E5. (H6, H7)** · CS 6 madde 5; DN 5.11, 5.12
RHCOS'ta `/usr` salt okunur, işletim sistemi `rpm-ostree` ile bütün olarak (atomik) güncellenir; `dnf install` yoktur ve elle yapılan değişiklik MCO'nun yönettiği durumu bozar. Geçici teşhis: `oc debug node/<node> -- chroot /host …` (SSH'nin denetlenebilir alternatifi; API'den geçer, denetim günlüğüne yazılır) veya `toolbox` (5.0'da Toolbx) container'ı. Kalıcı değişiklik: `MachineConfig` (M45). Node'un yapılandırması: `currentConfig` / `desiredConfig` / `state` annotation'ları ve `oc get mcp` ile havuzun rendered config'i. **Eksik sayılır:** "SSH ile girip kurarım."

**E6. (H9)** · DN 3.2, 5.1, 5.14; LAB-09-01 Adım 1; CS 4 (challenge 1)
`oc get nodes -o wide`: `VERSION` (Kubernetes 1.35 ↔ 1.36), `OS-IMAGE` (RHCOS, RHEL 9.8 ↔ 10.2 tabanı); `CONTAINER-RUNTIME` CRI-O sürümü de bakılır (alt sürümün Kubernetes'i izlemesi "doğrulanmalı" olarak işaretlidir; kesin konuşmayın). Varsayılan OCI runtime iki sürümde `crun`; 5.0'da `runC` deprecated. Control plane bileşenleri, admission listesi ve ClusterOperator başvuru listesi iki sürümde aynıdır: mimari değişmez, taban değişir. Karışık RHCOS 9.x/10.2 node'lu 5.0 cluster desteklenmez.

---

## Hedef kapsama tablosu

Puanlı sorularda her hedef en az 4 soruyla ölçülür; mülakat soruları ek kapsamdır.

| Hedef | Konu | Puanlı sorular | Puanlı sayı | + E | Toplam |
|---|---|---|---|---|---|
| H1 | Bileşen ↔ Operator, statik Pod ↔ Deployment, etcd'ye kim bağlanır | A1, A3, A5, B1, B2, C2 | 6 | E2, E3 | 8 |
| H2 | İstek yolu ve kanıt | A4, A5, A6, B1, C3, D2 | 6 | E1, E2 | 8 |
| H3 | Admission: sıra, ret, iletiler | A6, A7, C3, D2 | 4 | E1 | 5 |
| H4 | `ClusterVersion`/`ClusterOperator` koşulları, `relatedObjects` | A8, B4, C1, C4, D1 | 5 | E4 | 6 |
| H5 | CVO ↔ OLM, capability | A9, B4, C4, D1 | 4 | E4 | 5 |
| H6 | `oc debug node`, `crictl`, `systemctl`, kubelet/CRI-O rolü | A10, A11, B5, C5, D3 | 5 | E5 | 6 |
| H7 | Ignition, MCO, `MachineConfig`, MCP, rendered config | A12, C1, C5, D3 | 4 | E5 | 5 |
| H8 | Topolojiler, etcd çoğunluğu | A3, B3, C1, C2 | 4 | E3 | 5 |
| H9 | 4.22 ↔ 5.0 tabanı | A2, B5, C1, C5 | 4 | E6 | 5 |

**Soru türü sayıları:** çoktan seçmeli 12 · doğru/yanlış 5 · komut yazma 5 (25 alt madde) · sorun giderme senaryosu 3 · mülakat 6 (puansız) · **toplam 31**.

**README bölüm 14 mülakat listesiyle eşleme:** README mülakat 1 → E2; 2 → E3; 3 → E4; 4 → E4 ve A8, D1; 5 → E5. E1 ve E6 yenidir.

**LAB-09-05 bilet kapsamı:** Bilet #1–#4 (varsayılan kaynak, kota ile `FailedCreate`, `nodeSelector` ile `Pending`, rastgele UID ile çökme) senaryo olarak kullanılmadı. A7 ve D2 aynı mekanizmaları (kota, `LimitRange`) farklı çıkışlarla sorar; A7, LAB-09-05'in Ek challenge 2'sine dayanır (bilet değildir).

---

## Eğitmen notları

- **Zaman:** A 15 dk, B 8 dk, C 22 dk, D 25 dk. Kısa zamanda D'den iki senaryo seçin (D1 ve D3'ü seçin; D2 LAB-09-02'yi iyi yapan sınıfta atlanabilir) ve puanı orantılayın. E sözlü yapılır (öğrenci başına 2–3 dk soru).
- **En sık hatalar:** A1'de Operator ile operand namespace'ini karıştırmak; B1'de "yalnızca kube-apiserver etcd'ye bağlanır"; B2'de ayna Pod silinince statik Pod'un durduğunu sanmak; A4'te `201 Created`'ı "Pod çalışıyor" sanmak; A8/D1'de `Progressing=True`'yu arıza veya `Degraded=True, Available=True`'yu "çalışmıyor" sanmak; C3'te `-v=8`; C5'te `chroot /host` unutmak; D2'de client dry-run'ın admission'ı denemeyeceğini bilmemek.
- **Güvenlik:** Cevaplarda parola, token veya kubeconfig içeriği isteyen madde yoktur. `-v=8/9` yazan veya `oc whoami -t` çıktısı yapıştıran öğrenciyi uyarın (`oc logout` ve yeniden giriş).
- **Doğrulama durumu:** Bütün çıktılar örnektir; komutlar lab içeriğiyle birebir uyumludur. "Doğrulanmalı" işaretli maddeler (CRI-O alt sürümünün Kubernetes'i izlemesi, `rpm-ostree` çıktı biçimi, tam ileti metinleri vb.) bilerek soruların ölçüt noktası yapılmadı. İlk gerçek çalıştırmadan sonra `field-notes.md`'deki gerçek ileti metinleriyle D1–D3 çıktıları karşılaştırılmalıdır.
- **Bilinen sınır:** D3(a)–(b) "MCD dosyayı geri yazmaz, node/havuz `Degraded` olur" bilgisi belge (`architecture-machine-config-pools.adoc`) ve `challenge-solutions.md` 4.3'e dayanır; cluster'da gözlenmedi.
