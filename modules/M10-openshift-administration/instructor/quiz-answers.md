# M10 — Quiz Cevap Anahtarı

Bu belge, `quiz.md` sorularının cevaplarını, yanlış seçeneklerin neden yanlış olduğunu ve her sorunun ders notu ile lab karşılığını içerir. Öğrencilerle paylaşılmaz. Modül iki bloktan oluşur; **Blok A (Kiracı Yönetimi)** aşağıda yazılıdır, **Blok B** için ayrılan bölüm en sonda yer tutucudur.

**Kaynak kısaltmaları:** `DN` = M10 `README.md` bölümü; `LAB` = lab adımı; `CS` = `instructor/challenge-solutions.md`.

> **Not — Durum:** Modül `DOCUMENTED`. LAB-10-01 … LAB-10-08 kursun GCP VM'inde prova edildi (OpenShift Local 5.0.0, 2026-12-10); bu lablardaki ileti metinleri (`must specify …`, `exceeded quota …`, `maximum cpu usage …`, SCC `FailedCreate` iletisi, `is attempting to grant RBAC permissions not currently held`, `pod node label selector conflicts with its project node label selector`, `no PriorityClass with name … was found`, `Error from server (Forbidden): <projectRequestMessage>`) gerçek çıktıyla aynıdır. Provada kapanan maddeler: PSA etiketinin `anyuid` sonrası değeri (`baseline`), `sudoer` kural metni, `edit` rolünün `appliedclusterresourcequotas` okuyabilmesi, context adları. Hâlâ açık olan ve bilerek ölçüt noktası yapılmayan maddeler: `FailedScheduling` iletilerinin sürümler arası biçimi (1.36'da araya `no new claims to deallocate,` giriyor; quiz'deki iletide bu parçanın olmaması puanlamayı etkilemez), Sandbox'taki proje rolü.

## İçindekiler

- Blok A
  - Puanlama özeti
  - Bölüm A — Çoktan Seçmeli
  - Bölüm B — Doğru / Yanlış
  - Bölüm C — Komut Yazma
  - Bölüm D — Sorun Giderme Senaryosu
  - Bölüm E — Mülakat Soruları
  - Hedef kapsama tablosu
  - Eğitmen notları
- Blok B (yer tutucu)

---

## Blok A — Kiracı Yönetimi

**Soru sayısı:** 37 (A 18, B 5, C 5, D 3 puanlı; E 6 puansız) · **Puan:** 100 · **Önerilen geçme notu:** 70

### Puanlama özeti

| Bölüm | Soru | Puan/soru | Toplam |
|---|---|---|---|
| A — Çoktan seçmeli | 18 | 2 | 36 |
| B — Doğru/Yanlış | 5 | 3 (1,5 karar + 1,5 gerekçe) | 15 |
| C — Komut yazma | 5 (her biri 5 alt madde) | 5 (madde başına 1) | 25 |
| D — Senaryo | 3 | 8 (dört alt soru, 2'şer puan) | 24 |
| E — Mülakat | 6 | puansız | — |
| **Toplam** | **37** | | **100** |

Geçme notu 70'tir. 55–69 arası alan öğrenciye, yanlış yaptığı hedeflerin (soru etiketlerinden okunur) lablarını yeniden yapması önerilir. Bölüm E sözlü değerlendirmedir; puana katılmaz, eksik kalan hedefleri belirlemek için kullanılır.

---

### Bölüm A — Çoktan Seçmeli

**A1. Doğru: c** · H2 · DN 5.3; LAB-10-02 Adım 6
İlk başarılı girişte OAuth sunucusu `Identity` (`developer:ayse`) ve `User` (`ayse`) oluşturur, ikisini eşler (`mappingMethod: claim`) ve token verir.
- a) Yanlış: `User` ilk girişte doğar; giriş yapmamış kullanıcı `oc get users`'ta görünmez (LAB-10-02 Adım 6'nın ilk satırı).
- b) Yanlış: İkisi de otomatik oluşur; `User`'ı elle açmak gerekmez.
- d) Yanlış: Grup üyeliği yalnızca `oc adm groups new` / `add-users` ile verilir; kimlik sağlayıcıdaki bir grup bilgisi bunu yapmaz (grup eşitleme M31'dir).

**A2. Doğru: a** · H2 · DN 5.4; LAB-10-02 Adım 2–5, "Sık Karşılaşılan Hatalar"
Yedekle, kopyaya `htpasswd -B -i` ile ekle, `oc set data … --from-file=htpasswd=…` ile uygula, yayılımı bekle.
- b) Yanlış: `-c` dosyayı sıfırdan oluşturur; `developer` ve `kubeadmin` satırları silinir. Operator eski satırları korumaz. Öğrencilerin en sık ve en pahalı hatasıdır.
- c) Yanlış: Anahtar adı **mutlaka** `htpasswd` olmalıdır; başka ad `authentication` Operator'ını `Degraded` yapar.
- d) Yanlış: Yön tersine çevrilmiştir; Operator `openshift-config`'teki Secret'ı kendi namespace'ine kopyalar, tersini yapmaz.

**A3. Doğru: d** · H2 · DN 5.4 (madde 5); LAB-10-02 Adım 9
Dosyadan silmek yeni girişi engeller; `User`, `Identity` ve eldeki token kalır. `User` silinince token da geçersiz olur (token doğrulayıcı her istekte `User` nesnesini arar).
- a) Yanlış: Yayılım token'ı iptal etmez; token kendi kaydıyla (süresi dolana kadar; OpenShift Local'da 365 gün) geçerlidir.
- b) Yanlış: `oc logout` bir yoldur ama tek yol değildir; `User` silinince token geçersiz olur.
- c) Yanlış: Token'ın geçerliliği `User` nesnesine bağlıdır; yalnızca `Identity` silmek `User`'ı ve token'ı kapatmaz. Üç adım birlikte uygulanır (dosya, `User`, `Identity`).

**A4. Doğru: b** · H3 · DN 5.5 (dört kombinasyon tablosu); LAB-10-03 Adım 3
`add-role-to-group` projede bir `RoleBinding` kurar; rolün kapsamını bağ belirler (en sık desen: `ClusterRole` + `RoleBinding`).
- a) Yanlış: Bu `add-cluster-role-to-group` komutunun sonucudur; `ClusterRoleBinding` kurar ve `-n`'yi yok sayar. İki komutun karıştırılması LAB-10-03'ün uyarı kutusudur.
- c) Yanlış: Yeni `Role` oluşmaz; mevcut `edit` ClusterRole'üne bağ kurulur.
- d) Yanlış: Bir `RoleBinding` `ClusterRole`'e başvurabilir; yanlış olan `Role` + `ClusterRoleBinding` birleşimidir.

**A5. Doğru: d** · H3 · DN 5.5 (varsayılan roller, "`edit` ve Secret" notu); LAB-10-03 Adım 1
`edit` Secret okur ve `pods/exec` ile komut çalıştırır; rolleri ve bağları göremez/değiştiremez. `view`'da Secret kuralı yoktur.
- a) Yanlış: `view` Secret'ları göremez (LAB-10-03 Adım 1'de `view: no secrets rule` beklenir).
- b) Yanlış: `admin` kota hariç her şeyi değiştirir; kota yönetimi cluster yöneticisindedir.
- c) Yanlış: `edit` rol bağlarını ne görebilir ne oluşturabilir; bunu `admin` yapar.

**A6. Doğru: a** · H4 · DN 5.6 (`who-can`), 5.7 (denetlenmesi gereken bağlar); LAB-10-03 Adım 6, 8
`who-can` listesinde kişi adı görmek alarm işaretidir; `zeynep`'e kişi olarak (LAB-10-03'te `m10-oops-edit` adlı `ClusterRoleBinding`) bağ verilmiş olabilir. Kişi avı: `oc get clusterrolebindings -o jsonpath='{range .items[?(@.subjects[0].kind=="User")]}…{end}'`.
- b) Yanlış: `view` yalnızca okur; silme fiili içermez.
- c) Yanlış: `who-can` kullanıcıları da grupları da listeler (`Users:` ve `Groups:`).
- d) Yanlış: Listeleme giriş yapmış olmaya bağlı değildir ve "rastgele" değildir; RBAC bağlarını okur.

**A7. Doğru: b** · H4, H1 · DN 5.2 (kimliğe bürünme sınırları); LAB-10-01 Adım 8; LAB-10-03 Adım 7
Bürünmede yalnızca `system:authenticated` eklenir; OpenShift `Group` üyelikleri ve `system:authenticated:oauth` eklenmez. Doğru soru: `oc auth can-i create deployments -n m10-a-dev --as=ayse --as-group=team-a-dev`.
- a) Yanlış: `--as` ile başkası adına sorulur.
- c) Yanlış: `can-i` yetkilendirmeyi sorar; `User` nesnesinin varlığı bu sorunun nedeni değildir.
- d) Yanlış: `edit`, `deployments.apps` üzerinde `create` fiilini içerir (LAB-10-03 Adım 1 çıktısı).

**A8. Doğru: d** · H1 · DN 5.2 ("Bürünme yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz"); LAB-10-01 Adım 8 uyarı kutusu
Parola, HTPasswd satırı veya token sorunları `--as` ile görünmez; bu yüzden her labda en az bir kontrol gerçek `oc login` ile yapılır.
- a), b), c) Yanlış: Üçü de yetkilendirme sorularıdır ve `--as`, `--as-group` ile sınanır (SA için `--as=system:serviceaccount:PROJE:SA`, LAB-10-04 Adım 2).

**A9. Doğru: a** · H1 · DN 5.2 ("Değiştirmek"); LAB-10-01 Adım 4
JSON patch yolunda anahtardaki `/` karakteri `~1` ile kaçırılır: `m10.course~1owner`.
- b) Yanlış: Bu yol `m10.course` anahtarının altında `owner` alt yolu arar; anahtar bölünür.
- c) Yanlış: `\.` kaçışı `jsonpath` sözdizimidir (`openshift\.io/scc`); JSON patch'te nokta kaçırılmaz ve `/` kaçırılmaz.
- d) Yanlış: Yüzde kodlaması JSON patch yolunda tanımlı değildir.

**A10. Doğru: c** · H5 · DN 5.8; LAB-10-04 Adım 3, 12
TokenRequest en az 10 dakika ister (Kubernetes `release-1.35` doğrulaması). Süresi dolan bound token kimlik doğrulama aşamasında `401` ile reddedilir (yaklaşık 60 sn saat kayması toleransı olduğu için tam 10. dakikada değil biraz sonra).
- a) Yanlış: OpenShift 4.16'dan beri SA için süresiz token Secret'ı otomatik üretilmez; `oc create token` hiçbir Secret oluşturmaz.
- b) Yanlış: Hem 5 dakika desteklenmez hem de süre dolumu `403` değil `401`'dir (yetkilendirmeye hiç gelinmez).
- d) Yanlış: Token isteği SA üzerinde ilgili yetkisi olan herkesin yapabileceği bir TokenRequest'tir; lab bunu cluster-admin ile yapar ama kural bu değildir.

**A11. Doğru: b** · H5, H3 · DN 5.8; LAB-10-04 Adım 2–5
İş yükü başına ayrı SA, rol yalnızca o projede ve yalnızca gereken fiillerle (`view`), kısa ömürlü token.
- a) Yanlış: `default` SA'ya verilen her yetki SA belirtmeyen **bütün** Pod'lara geçer (LAB-10-04 Adım 5).
- c) Yanlış: En az yetki ilkesine aykırıdır; sızan token cluster'ı ele geçirir.
- d) Yanlış: Süresiz token Secret'ı güvenlik açısından kötü yoldur ve 4.16'dan beri otomatik üretilmez; kısa ömürlü token tercih edilir.

**A12. Doğru: c** · H6 · DN 5.9 (varsayılan SCC tablosu); LAB-10-04 Adım 6
`restricted-v2` (ve `restricted-v3`) için `groups: []`; erişimi `system:openshift:scc:<scc>` ClusterRole'ünü `system:authenticated`'a bağlayan `ClusterRoleBinding` verir. `anyuid` ise `groups: [system:cluster-admins]` taşır.
- a) Yanlış: SCC nesnesinin `groups` alanı boştur.
- b) Yanlış: Proje başına bağ eklenmez; tek bir `ClusterRoleBinding` yeter.
- d) Yanlış: Erişim kimliği doğrulanmış herkesindir; `anyuid` yalnızca `system:cluster-admins` grubuna açıktır.

**A13. Doğru: d** · H6 · DN 5.9 ("Root isteyen image karar sırası"); LAB-10-04 Senaryo, Adım 7–9
Sıra: image'ı düzelt → özel SA + yalnızca o projede, en dar SCC'yi RBAC `use` ile ver → asla `default` SA'ya `anyuid`, asla `privileged`.
- a) Yanlış: Projedeki her iş yükü root çalışabilir hale gelir (README 5.9 "Asla" maddesi).
- b) Yanlış: Cluster-admin her SCC'yi kullanabilir (`anyuid` dahil), bu yüzden sonuç iş yükünün gerçek durumunu göstermez; LAB-10-04 Adım 8 ve hata tablosunun dersidir. Üstelik Deployment Pod'unu ReplicaSet oluşturur ve belirleyici olan SA'dır.
- c) Yanlış: `privileged` bu kursta hiçbir labda verilmez; yalnızca platform bileşenleri içindir.

**A14. Doğru: a** · H7 · DN 5.11; LAB-10-05 Adım 2
Kota bir hesaplama kaynağını izliyorsa, değer yazmayan container reddedilir: `failed quota: …: must specify <kaynak> for: <container>`. `oc run` Pod'u doğrudan oluşturduğu için ret ekrana gelir. (Deployment olsaydı ret ReplicaSet'in `FailedCreate` olayında olurdu.)
- b), c) Yanlış: Kota sayamayacağı bir şeye izin vermez; "yazılmadıysa say" diye bir davranış yoktur. `LimitRange` bu boşluğu varsayılanlarla doldurur (Adım 3).
- d) Yanlış: `maximum … usage` bir `LimitRange` `max` kuralının iletisidir; projede `LimitRange` yok.

**A15. Doğru: b** · H7, H10 · DN 5.12; LAB-10-05 Adım 5–6
`ClusterResourceQuota`, seçiciyle eşleşen bütün projelerin toplamına sınır koyar. Etiketi cluster-admin koyar; proje `admin`'i etiketi değiştiremez, yani kiracı kendini kotadan çıkaramaz.
- a) Yanlış: Her proje kendi kotasına bakar; iki proje 8 + 8 = 16 Pod'a ulaşabilir.
- c) Yanlış: `LimitRange` tek container'ı biçimlendirir; toplam sayı sınırlamaz.
- d) Yanlış: `PriorityClass` yerleşim önceliğidir; sayı sınırlamaz (kullanımını sınırlamak için kota kapsamı gerekir, M32).

**A16. Doğru: d** · H8 · DN 5.13 ("Üç kritik gerçek"); LAB-10-06 Adım 2, 5
Şablon yalnızca yeni `ProjectRequest`'lere uygulanır; `oc create namespace` Kubernetes yoludur ve şablonu atlar.
- a) Yanlış: Şablon geçmişe yansımaz; `m10-before` değişmez (LAB-10-06 Adım 5 son satır).
- b) Yanlış: `m10-plain` örneğidir; boş namespace oluşur.
- c) Yanlış: Şablon **mutlaka** `openshift-config` namespace'inde olmalıdır.

**A17. Doğru: c** · H9 · DN 5.14 ("Toleration Pod'u çekmez"); LAB-10-07 Adım 4
Toleration yalnızca girmesine izin verir. Node'u bir ekibe ayırmak için taint (başkalarını uzak tut) + `nodeSelector`/affinity (ekibi oraya çek) birlikte gerekir.
- a) Yanlış: Toleration zorunlu yerleştirme yapmaz.
- b) Yanlış: `NoSchedule` toleration'ı olmayan Pod'u node'a almaz (Pod `Pending` kalır).
- d) Yanlış: Eşleşen toleration kabul edilir.

**A18. Doğru: a** · H9 · DN 5.14 (PDB); LAB-10-07 Adım 8
`ALLOWED DISRUPTIONS` = hazır Pod (2) − `minAvailable` (2) = 0. Drain eviction API'sini kullanır; bütçe izin vermediği için bekler. Bakım pencerelerinde takılan drain'lerin en yaygın nedenidir (M19).
- b) Yanlış: 3 kopyada 1'dir; 2'de 0 olur.
- c) Yanlış: Kopya azalınca tolerans artmaz, azalır.
- d) Yanlış: PDB kendiliğinden silinmez.

**A seçenek dağılımı:** a: A2, A6, A9, A14, A18 (5) · b: A4, A7, A11, A15 (4) · c: A1, A10, A12, A17 (4) · d: A3, A5, A8, A13, A16 (5).

---

### Bölüm B — Doğru / Yanlış

Puan: karar 1,5 + gerekçe 1,5.

**B1. Doğru** · H2, H10 · DN 11 ("Rol verdim ama çalışmıyor" tablosu, grup satırı); LAB-10-06 "Sık Karşılaşılan Hatalar"
Grup üyeliği her istekte yeniden çözülür; yeniden giriş gerekmez. Bu, "kişiye değil gruba bağlayın" ilkesinin pratik nedenidir: ekibe katılan veya ayrılan biri için yalnızca grup üyeliği değişir, bağlar değişmez. Kısa bir önbellek gecikmesi olabilir (süresi doğrulanmadı); gerekçede "yeniden giriş gerekmez" yeterlidir. Bürünme (`--as`) ile karıştırmayın: orada grup bilgisi `--as-group` ile elle verilir.

**B2. Yanlış** · H5, H6 · DN 5.9 ("Asla" maddesi), 5.8; LAB-10-04 Adım 5, 10
SA belirtmeyen **bütün** Pod'lar `default` SA'yı kullanır; `anyuid` verilirse projedeki her iş yükü root çalışabilir hale gelir. Doğru yol: ayrı SA, yalnızca o projede, RBAC `use` ile `anyuid`. Ek puanlık gözlem: `legacy-app` SA'sını kullanan **her** Pod `anyuid` alır; istisna "kayar", bu yüzden SA yalnızca o iş yüküne ayrılır.

**B3. Doğru** · H7 · LAB-10-05 "Sık Karşılaşılan Hatalar" (son satır); DN 5.11
Kota yalnızca **yeni** oluşturmayı engeller; çalışan Pod'lar silinmez ve kendiliğinden ölçeklenmez. `oc describe quota`'da `Used` `Hard`'ı aşmış görünebilir.

**B4. Yanlış** · H8 · DN 5.13 ("Proje açma yetkisini sınırlamak"), 7 (`self-provisioners` bağını silmek: önerilmez); LAB-10-06 Adım 7
Silinen varsayılan bağ yeniden oluşturulur. Doğru yol: özneleri boşaltmak (`oc patch clusterrolebinding.rbac self-provisioners -p '{"subjects": null}'`), `rbac.authorization.kubernetes.io/autoupdate: "false"` annotation'ını koymak ve yetkiyi yalnızca seçilen gruba vermek (`add-cluster-role-to-group self-provisioner team-a-leads`). Annotation olmazsa API sunucusu özneleri başlangıçta geri koyar.

**B5. Doğru** · H9 · DN 5.14 (tablo, "Tek node'da" sütunu); LAB-10-07 Adım 5–6
`required…` anti-affinity bir filtredir; tek node'da ikinci kopyaya uygun node kalmaz → `Pending`. Topology spread "eşit dağıt" der; tek node'da yalnızca bir topoloji alanı olduğu için fark hep 0'dır ve üç kopya da aynı node'a yerleşir. Anti-affinity "asla birlikte", spread "eşit dağıt" der. (Bir yarım doğru için: yalnızca ilk yarıyı doğru gerekçelendirene 1,5 puan.)

---

### Bölüm C — Komut Yazma

Her alt madde 1 puan. Komutlar lab içeriğiyle aynıdır; eşdeğer ve doğru sözdizimli cevaplar kabul edilir. Prompt işareti puan kırmaz ama not edilir.

**C1. (H1, H4)** · DN 5.2; LAB-10-01 Adım 3, 4, 8

```bash
# a
oc get pods -A -o custom-columns='NS:.metadata.namespace,POD:.metadata.name,NODE:.spec.nodeName,SCC:.metadata.annotations.openshift\.io/scc'
# b
oc patch deployment web -n "$PROJECT" --type=merge -p '{"spec":{"replicas":2}}'
# c
oc get deployment web -n "$PROJECT" -o jsonpath='{.spec.replicas}{"\n"}'
# d
oc set resources deployment/pause -n "$PROJECT" --requests=cpu=10m,memory=32Mi --limits=cpu=100m,memory=64Mi
# e
oc get nodes --as=developer
```

Sık hatalar: (a) `openshift.io/scc`'de noktanın kaçırılmaması (`SCC` sütunu `<none>`); (a) tırnaksız `custom-columns`; (b) `--type=merge` yerine JSON patch biçimiyle yazılmış `-p`; (e) `--as` yerine `--user` yazmak. (e) için `oc auth can-i list nodes --as=developer` da kabul edilir.

**C2. (H2)** · DN 5.4; LAB-10-02 Adım 2, 4, 5, 7, 9

```bash
# a
oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to="$HOME/m10/backup" --confirm
# b
printf '%s\n' "$M10_PW" | htpasswd -B -i ~/m10/work/users.htpasswd ayse
# c
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"
# d
oc adm groups new team-a-dev ayse zeynep
# e
oc delete user gecici
oc delete identity developer:gecici
```

Notlar: (b) `htpasswd -c` yazan öğrenciye **0 puan** ve güvenlik uyarısı verin (mevcut kullanıcılar silinir); `-bB DOSYA ayse PAROLA` biçimi parolayı komut satırı argümanı yapar, lab bunu bilinçli olarak kullanmaz (`ps` ve kabuk geçmişi): 0,5 puan. (e) iki komutun ikisi de yazılırsa 1 puan; yalnızca biri 0,5.

**C3. (H3, H4)** · DN 5.6; LAB-10-03 Adım 3, 4, 7, 8

```bash
# a
oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev --rolebinding-name=team-a-dev-edit
# b
oc adm policy add-role-to-group deployer team-a-ops -n m10-a-prod --role-namespace=m10-a-prod --rolebinding-name=team-a-ops-deployer
# c
oc auth can-i delete deployments -n m10-a-prod --as=zeynep --as-group=team-a-dev
# d
oc adm policy who-can delete secrets -n m10-a-prod
# e
oc get rolebindings -n m10-a-prod -o wide
```

Sık hatalar: (a) `-n` unutmak (bağ etkin projeye gider); (b) `--role-namespace` unutmak (bağ `ClusterRole deployer` arar); (c) `--as-group` unutmak; `add-cluster-role-to-group` yazmak (bütün cluster).

**C4. (H5, H6)** · DN 5.8, 5.9; LAB-10-04 Adım 2, 3, 8, 9

```bash
# a
oc create serviceaccount report-reader -n "$PROJECT"
# b
oc adm policy add-role-to-user view -z report-reader -n "$PROJECT" --rolebinding-name=report-reader-view
# c
TOKEN=$(oc create token report-reader -n "$PROJECT" --duration=10m)
# d
oc adm policy scc-subject-review -n "$PROJECT" -u system:serviceaccount:$PROJECT:legacy-app -f ~/m10/lab-10-04/legacy.yaml
# e
oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid -n "$PROJECT"
```

Notlar: (a) `oc create sa` eşdeğerdir. (b) Kısa biçim `oc policy add-role-to-user` da tam puan alır (komut 5.0.0'da mevcut; ders notu ve lab `oc adm policy` yazar). (c) `echo "$TOKEN"` yazan öğrenciye güvenlik uyarısı verin. (d) `scc-subject-review -z` **kabul edilmez** (0 puan): `oc` bu bayrağı tam SA kimliğine çevirmez; `-u` olmadan soru çağıran adına sorulur ve cluster-admin için yanıt `anyuid` olur, iş yükü hakkında bir şey söylemez. `scc-review -z SA -f …` farklı bir sorudur ("hangi SA'lar bu Pod'u oluşturabilir?") ve bu madde için yanlıştır. (e) Dosyadan `oc apply -f "$FILES/role-use-anyuid.yaml"` yazılırsa 0,5 puan (soru "komutla oluşturun" der).

**C5. (H7, H8, H9)** · DN 5.11–5.14; LAB-10-05 Adım 1, 6; LAB-10-06 Adım 1, 7; LAB-10-07 Adım 2

```bash
# a
oc describe quota -n m10-quota-a
# b
oc create clusterquota m10-team-a --project-label-selector=team=a --hard=pods=8,requests.cpu=1500m
# c
oc adm create-bootstrap-project-template -o yaml > ~/m10/lab-10-06/bootstrap.yaml
# d
oc patch clusterrolebinding.rbac self-provisioners -p '{"subjects": null}'
# e
oc get events -n m10-sched --field-selector reason=FailedScheduling
```

Notlar: (b) `--project-annotation-selector` farklı bir seçicidir; soru etiketi (`team=a`) istiyor. (d) Yalnızca `-p '{"subjects": null}'` yazılması yeterlidir; `autoupdate=false` annotation'ı ayrı bir komuttur ve bu madde için gerekmez, ama sorulduğunda hatırlatın (B4). (e) lab'ın `-o custom-columns` biçimi de kabul edilir.

---

### Bölüm D — Sorun Giderme Senaryosu

**D1. "Rol verdim ama çalışmıyor"** · H1, H3, H4, H10 · DN 5.6, 5.7, 11; LAB-10-03 Adım 3, 6–9, "Sık Karşılaşılan Hatalar"

a) (2 puan) Kim: `ayse`; fiil: `create`; kaynak ve API grubu: `deployments`, `apps`; namespace: `m10-a-dev`. Kapı: yetkilendirme (RBAC): `403 … cannot create resource`. Kimlik doğrulama geçildi (`401` değil); admission'a hiç gelinmedi. Dört parçayı sayan 1,5, kapıyı doğru söyleyen 0,5 puan alır.
b) (2 puan) Kök neden: komutta `-n` yok; bağ etkin projeye (`default`) gitti, `m10-a-dev`'de yalnızca `admin` bağı var. Kanıt: `oc get rolebindings -n default -o wide` (veya `oc get rolebinding team-a-dev-edit -n default`) ve `oc get rolebindings -n m10-a-dev -o wide`. Düzeltme: `oc adm policy remove-role-from-group edit team-a-dev -n default`, ardından `oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev --rolebinding-name=team-a-dev-edit`. Kanıt komutu 1, iki düzeltme komutu 1 puan.
c) (2 puan) Kimliğe bürünmede `team-a-dev` grup üyeliği taşınmaz (yalnızca `system:authenticated` eklenir); yetki gruptan geldiği için `--as-group=team-a-dev` gerekir: `oc auth can-i create deployments -n m10-a-dev --as=ayse --as-group=team-a-dev` (1 puan). `--as` kimlik doğrulamayı sınamaz; parola/token/HTPasswd sorunu görünmez, bu yüzden en az bir kontrol gerçek girişle yapılır: `oc --kubeconfig="$HOME/m10/kc/ayse" auth can-i create deployments -n m10-a-dev` (1 puan).
d) (2 puan) `add-cluster-role-to-user` bir `ClusterRoleBinding` kurar: `edit` bütün projelerde (prod dahil) ve kişiye verilir; iki en az yetki kuralını (kişiye değil gruba, cluster'a değil projeye) birden çiğner. Sonradan bulma: `oc adm policy who-can delete deployments -n m10-a-prod` (listede kişi adı) ve `oc get clusterrolebindings -o jsonpath='{range .items[?(@.subjects[0].kind=="User")]}{.metadata.name}{"\t"}{.roleRef.name}{"\t"}{.subjects[*].name}{"\n"}{end}'`; bütün öznelere bakan biçim CS bölüm 3 Challenge 2'dedir. Gerekçe 1, iki komut 1 puan.

**D2. "Pending, Forbidden ve takılan drain"** · H9 · DN 5.14; LAB-10-07 Adım 2, 3, 8

a) (2 puan) `picky`'nin `nodeSelector`'ı (`m10-zone=blue`) hiçbir node'la eşleşmiyor; scheduler filtre adımında node'u eledi. Neden: `FailedScheduling` olayı (`oc get events … --field-selector reason=FailedScheduling`; `oc describe pod picky`'nin `Events`'i de olur); iletinin anatomisi: `0/1 nodes are available` + elenme nedeni (`didn't match Pod's node affinity/selector`). Çözüm: node'a etiket koymak (`oc label node "$NODE" m10-zone=blue`, cluster-admin işi) veya Pod'daki seçiciyi düzeltmek. Scheduler node değişince bekleyen Pod'ları yeniden dener; Pod'u silmek gerekmez. Neden (0,5) + komut (0,5) + yeniden oluşturma gerekmez (0,5) + kim yapar (0,5).
b) (2 puan) Preemption düşük öncelikli Pod'ları tahliye ederek **kaynak** açar; burada engel kaynak değil etiket olduğu için tahliye yer açmaz. Preemption yalnızca kaynak sıkışıklığında işe yarar. (İleti metninin sürümler arası biçimi doğrulanmalıdır; öğrenciden birebir metin istemeyin.)
c) (2 puan) Admission aşaması (kimlik doğrulama ve yetkilendirme geçildi; etcd'ye yazılmadı). Proje node seçicisi (`openshift.io/node-selector`) Pod'a eklenir ve çelişen seçici reddedilir. Kullanıcı projenin seçicisini Pod'undan kaldıramaz ve proje annotation'ını da değiştiremez (bunu cluster-admin yapar); kendi Pod'undaki çelişen `nodeSelector`'ı kaldırır (veya projenin seçicisiyle uyumlu yazar). Aşama 1 puan, kullanıcı sınırı 1 puan. (Proje `admin`'inin annotation'ı değiştirip değiştiremediği labda "doğrulanmalı" işaretlidir; soruda yalnızca "kullanıcı Pod'undan kaldıramaz" ölçülür.)
d) (2 puan) `ALLOWED DISRUPTIONS` = hazır Pod (2) − `minAvailable` (2) = 0. `oc adm drain` eviction API'siyle web Pod'unu tahliye edemez ve **bekler**; bakım pencerelerinde takılan drain'lerin en yaygın nedenidir. Çözüm: kopya sayısını artırmak (3'te 1) veya PDB'yi `maxUnavailable: 1` ile yazmak; PDB'yi silmek son çaredir. (Tek node'da drain çalıştırmayın.) Hesap ve davranış 1, iki çözüm 1 puan.

**D3. "Şablon etkin ama bazı projeler hazır doğmadı"** · H7, H8, H10 · DN 5.11–5.13; LAB-10-05 Adım 4–6; LAB-10-06 Adım 2, 5, 9; "Sık Karşılaşılan Hatalar"

a) (2 puan) Şablon yalnızca yeni `ProjectRequest`'lere (`oc new-project`) uygulanır. `m10-before` şablondan önce açıldı (geçmişe yansımaz); `m10-plain` `oc create namespace` ile açıldı (Kubernetes yolu `ProjectRequest`'ten geçmez, boş namespace oluşur). Varsayılanları kazandırmak için nesneler bu projelere ayrıca uygulanır (YAML/`oc apply`; ders notunda M10-B Kustomize ve M29 GitOps'a işaret edilir) veya projeler `oc new-project` ile yeniden açılır. Neden 1, çözüm 1 puan.
b) (2 puan) `oc scale` Deployment'ın `replicas` alanını değiştirir; bu kotaya takılmaz. Pod'u ReplicaSet denetleyicisi oluşturur ve ret ReplicaSet'in olaylarına (`FailedCreate`) yazılır: `oc get events … --field-selector reason=FailedCreate` veya `oc describe rs -l app=filler`. Doğrudan Pod oluşturmada (`oc run`) ret komutu çalıştıran kişinin ekranına gelir; Deployment'ta Deployment başarıyla oluşur ama kopya sayısına ulaşmaz (`READY 4/5`). Nedeni 1, yeri ve komutu 1 puan.
c) (2 puan) Devrede `ClusterResourceQuota` `m10-team-a` var: bir Pod'un oluşabilmesi için hem proje kotasına hem ekip kotasına sığması gerekir; ekip toplamı doldu (`pods 8/8`). İletideki kota adı (`m10-team-a`, proje kotası `m10-compute` değil) bunu söyler. Cluster-admin olarak `oc describe clusterquota m10-team-a`; proje içinden payı `oc describe appliedclusterresourcequota -n m10-quota-b` ile okursunuz (`edit` rolündeki geliştiricinin bunu okuyabilmesi labda "doğrulanmalı" işaretlidir; yönetici yanıtı beklenir). Neden ve nesne 1,5, komut 0,5 puan.
d) (2 puan) Etkin şablondaki hata bütün `oc new-project` çağrılarını bozar. Hemen geri alma: `oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null}}'` (merge patch'te `null` alanı siler). Önleme: etkinleştirmeden önce `oc process --local -f … -p …` ile nesneleri üretmek ve `oc apply --dry-run=client` / `oc create -f … --dry-run=server` ile sınamak; ayrıca ayarın yedeğini almak (LAB-10-06 Ön kontrol). Komut 1, iki denetim 1 puan. (Not: bu sınamalar bir NetworkPolicy'nin anlamca doğru olduğunu kanıtlamaz; onu trafikle sınarsınız. Kabul edilir ek.)

---

### Bölüm E — Mülakat Soruları

Puansızdır. Her yanıt için öz değerlendirme: kavramı doğru mu, kanıt komutunu söyledi mi, yaygın yanlışı (aşağıda "Eksik sayılır") yaptı mı. Ayrıntılı model yanıtlar `challenge-solutions.md` bölüm 9'dadır.

**E1. (H3)** · CS 9 madde 1; DN 5.5
`Role` namespace'te tanımlanır ve yalnızca orada kullanılabilir; `ClusterRole` cluster kapsamlıdır, cluster kapsamlı kaynakları (node, namespace) da tanımlar ve birçok projede yeniden kullanılır. Kapsamı rol değil **bağ** belirler: `ClusterRole` + `RoleBinding` yalnızca o projede geçerlidir; `edit`/`view`/`admin` gibi standart rolleri yeniden yazmadan, yetkiyi proje ile sınırlı tutarak vermenin yolu budur. **Eksik sayılır:** "`ClusterRole` = bütün cluster'da yetki" demek (bağı unutmak); `Role` + `ClusterRoleBinding`'in geçersiz olduğunu bilmemek.

**E2. (H6)** · CS 9 madde 2; DN 5.9, 5.10
SCC: OpenShift'in, Pod'u oluşturan kullanıcının ve SA'nın erişebildiği kısıtlardan birini seçip Pod'u doğrulayan **ve gerekirse değiştiren** (mutasyon) kabul denetimi; erişim RBAC `use` fiiliyle. PSA: Kubernetes'in namespace etiketleriyle (`enforce`/`audit`/`warn`) çalışan, değiştirmeyen denetimi. OpenShift'te genel olarak PSA `privileged` enforce, `restricted` warn/audit modundadır; asıl engelleyici SCC'dir; etiket eşitleyici SA'ların SCC izinlerine göre warn/audit etiketlerini ayarlar. **Eksik sayılır:** SCC'nin yerini PSA'nın aldığını söylemek; RBAC ile SCC'yi aynı eksen sanmak.

**E3. (H7)** · CS 9 madde 3; DN 5.11, 11
Deployment oluşturmak kotaya takılmaz; Pod'u ReplicaSet oluşturur ve ret ReplicaSet'in olaylarına düşer. Sıra: `oc get deploy` (READY 0/N) → `oc describe rs -l app=…` veya `oc get events --field-selector reason=FailedCreate` → ileti `exceeded quota` mı (`oc describe quota`), `must specify …` mi (`LimitRange` yok), SCC reddi mi; cluster kotası varsa `AppliedClusterResourceQuota`. **Eksik sayılır:** Hatayı Pod'da aramak (Pod hiç oluşmadı).

**E4. (H5)** · CS 9 madde 4; DN 5.8
Kısa ömürlü, hedef kitleli, mümkünse bir nesneye bağlı token (`oc create token --duration --audience --bound-object-…`; Pod'larda projected token); süresiz Secret token'ı yok; SA'ya yalnızca hedef projede ve gereken fiillerle rol; `default` SA yerine iş yüküne özel SA; token'ı log/ekrana basmamak; gerekmiyorsa `automountServiceAccountToken: false`. **Eksik sayılır:** Yetkiyi `cluster-admin` ile "kolaylaştırmak".

**E5. (H4)** · CS 9 madde 5; DN 5.6, 5.7
`oc auth can-i <fiil> <kaynak> -n <proje> --as=<kullanıcı> --as-group=<gruplar>` ile durumu doğrula; `oc adm policy who-can …` ile kimlerin yapabildiğini gör; kullanıcının gruplarını bul (`oc get groups`), projedeki ve cluster'daki bağları süz (`oc get rolebindings -n …`, `oc get clusterrolebindings -o jsonpath=…`), rolü `oc describe clusterrole` ile oku; sanal grupları (`system:authenticated`, `system:authenticated:oauth`) unutma; "kim kurdu" sorusu denetim günlüğüne gider. **Eksik sayılır:** `--as-group`'u unutmak; yalnızca `--as` ile "kanıtlandı" demek.

**E6. (H6)** · CS 9 madde 6; DN 5.9
Önce tedarikçiden root gerektirmeyen sürümü veya Red Hat sertifikalı image'ı ara; kendiniz türetebiliyorsanız dosya izinlerini grup 0'a uyarlayıp rastgele UID ile çalıştırın. Mümkün değilse özel SA + yalnızca o projede en dar SCC (sabit non-root UID için `nonroot-v2`, gerçekten root gerekiyorsa `anyuid`) RBAC `use` ile; karar ve gerekçe belgelenir; teşhis `oc adm policy scc-subject-review -u system:serviceaccount:PROJE:SA -f pod.yaml`. **Eksik sayılır:** `default` SA'ya `anyuid` veya herhangi bir SA'ya `privileged`; `-u` yerine `-z` önermek.

---

### Hedef kapsama tablosu

Puanlı sorularda her hedef en az 4 soruyla ölçülür; mülakat soruları ek kapsamdır.

| Hedef | Konu | Puanlı sorular | Puanlı sayı | + E | Toplam |
|---|---|---|---|---|---|
| H1 | `jsonpath`/`custom-columns`, patch, `--as` sınırları | A7, A8, A9, C1, D1 | 5 | — | 5 |
| H2 | HTPasswd, `User`/`Identity`/`Group`, silme | A1, A2, A3, B1, C2 | 5 | — | 5 |
| H3 | `Role`/`ClusterRole`/bağlar, varsayılan roller | A4, A5, A11, C3, D1 | 5 | E1 | 6 |
| H4 | `can-i`, `who-can`, bürünme, fazla yetki | A6, A7, C3, D1 | 4 | E5 | 5 |
| H5 | ServiceAccount, token | A10, A11, B2, C4 | 4 | E4 | 5 |
| H6 | SCC, PSA, root isteyen iş yükü | A12, A13, B2, C4 | 4 | E2, E6 | 6 |
| H7 | `ResourceQuota`, `LimitRange`, `ClusterResourceQuota` | A14, A15, B3, C5, D3 | 5 | E3 | 6 |
| H8 | Proje şablonu, `self-provisioner` | A16, B4, C5, D3 | 4 | — | 4 |
| H9 | Yerleşim, taint, PDB, `FailedScheduling` | A17, A18, B5, C5, D2 | 5 | — | 5 |
| H10 | Çok kiracılı model, ilkeler | A15, B1, D1, D3 | 4 | — | 4 |

**Soru türü sayıları:** çoktan seçmeli 18 · doğru/yanlış 5 · komut yazma 5 (25 alt madde) · sorun giderme senaryosu 3 · mülakat 6 (puansız) · **toplam 37**.

**README bölüm 14 mülakat listesiyle eşleme:** E1–E6, README bölüm 14'teki 1–6 numaralı sorularla aynıdır (aynı sırayla ve aynı metinle).

**LAB-10-08 challenge'ı ile ilişki:** D senaryoları Team B'nin kurulum sürecini (G1–G7) tekrar etmez; LAB-10-03, 05, 06 ve 07'nin hata/belirti çıktılarını okumayı ölçer. H10 (tasarım) için sınav yalnızca ilke düzeyini ölçer (kişiye değil gruba, cluster'a değil projeye, toplam sınır ≠ proje sınırı, şablonun kapsamı); uçtan uca tasarım LAB-10-08, mini proje ve `rubric.md` ile değerlendirilir.

---

### Eğitmen notları

- **Zaman:** A 27 dk, B 12 dk, C 25 dk, D 30 dk. Kısa zamanda D'den iki senaryo seçin (D1 ve D3'ü seçin; D2 LAB-10-07'yi iyi yapan sınıfta atlanabilir) ve puanı orantılayın. E sözlü yapılır (öğrenci başına 2–3 dk soru).
- **En sık hatalar:** A2/C2'de `htpasswd -c`; A3'te dosyadan silmenin yeterli sanılması; A4/C3'te `add-role-to-group` ile `add-cluster-role-to-group`'u karıştırmak, `-n` ve `--role-namespace` unutmak; A7/D1'de `--as-group` unutmak; A8'de `--as`'ın kimlik doğrulamayı da sınadığını sanmak; B2/A13'te "yalnızca o uygulama etkilenir" yanılgısı; C4(d)'de `scc-subject-review -z`; A14'te `oc run`'daki doğrudan ret ile Deployment'taki `FailedCreate`'i ayırt edememek; A16'da şablonun geçmişe uygulandığını sanmak; B4'te `self-provisioners` bağını silmek; A17'de toleration'ın Pod'u çektiğini sanmak.
- **Güvenlik:** Cevaplarda parola, token, parola özeti veya kubeconfig içeriği isteyen madde yoktur. `echo "$TOKEN"`, `oc whoami -t` çıktısı veya `cat users.htpasswd` yazan öğrenciyi uyarın (`oc logout` ve yeniden giriş; token en geç süresi dolunca geçersiz olur). `kubeadmin` parolası hiçbir cevapta gösterilmez; OpenShift Local'da `oc whoami` çıktısı `kubeadmin`, gerçek kurulumda `kube:admin`'dir (README 5.3).
- **`scc-subject-review` tuzağı:** C4(d) ve E6'da `-u system:serviceaccount:PROJE:SA` kalıbını zorunlu tutun; `-z` yanıltıcı sonuç verir ve `-u`'suz soru çağıran (cluster-admin) adına sorulur.
- **Doğrulama durumu:** Bütün çıktılar örnektir; komutlar lab içeriğiyle birebir uyumludur. İlk gerçek çalıştırmadan sonra `field-notes.md` ile D1–D3 çıktıları karşılaştırılmalı ve gerekirse ileti metinleri güncellenmelidir.
- **Bilinen sınırlar:** B1'deki grup üyeliğinin yeniden girişsiz çözülmesi kaynak koda ve README 11'e dayanır; olası kısa önbellek gecikmesinin süresi doğrulanmamıştır. A10'daki 401 davranışı kaynaktan kapatıldı, prova kanıtı değildir. D2(c) proje annotation'ını kimin değiştirebildiği doğrulanmamıştır; yalnızca kullanıcının kendi Pod'undaki seçiciyi düzeltebildiği ölçülür.

---

## Blok B — Platform Servisleri

Blok B soruları Blok B yazıldığında eklenecek.
