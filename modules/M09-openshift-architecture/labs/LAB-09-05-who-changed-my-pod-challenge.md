# LAB-09-05 — Challenge: "Pod'umu Kim Değiştirdi, Kim Reddetti?"

Bu challenge'da kendi projenizde hazırlanmış dört küçük vakayı, yalnızca sıradan bir geliştiricinin yetkileriyle teşhis edersiniz. Her vakada sorunun bir isteğin yolunun **hangi durağında** (yetkilendirme, mutating admission, validating admission, scheduler, kubelet/uygulama) ortaya çıktığını bulur ve bunu bir kanıtla gösterirsiniz. Adım adım tarif yoktur; README 5.6–5.7 ve LAB-09-02'deki yöntemleri kullanırsınız.

| | |
|---|---|
| **Modül** | M09 — OpenShift Mimarisi |
| **Seviye** | Seviye 2 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | Kurulum ve sıfırlama: **cluster-admin** (`kubeadmin`; betik projede `LimitRange` ve `ResourceQuota` oluşturur). Teşhis ve düzeltme: **developer** (projenin `admin`'i) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı; kendi `m09-lab05-…` projesi |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova ve betik durumu:** Bu lab 2026-12-10'da kursun GCP VM'inde (OpenShift Local 5.0.0, izleme açık) baştan sona prova edildi: vakaları kuran betik `scripts/m09/pod-cases.sh` (`setup`, `check`, `reset`) gerçek cluster'da ilk kez çalıştırıldı ve beklendiği gibi çalıştı; dört vaka beklenen belirtiyi verdi. Aşağıdaki "Gerçek çıktı" blokları ve görüntüler bu provadandır. Kullanıcı adı `kullaniciadi` olarak maskelendi. Vakaların 4.22.14'te aynı belirtiyi verdiği prova edilmedi.

## Amaç

Bu challenge sonunda:

- Bir iş yükünün belirtisinden, isteğin yolunda hangi aşamanın onu değiştirdiğini veya durdurduğunu **teşhis edebileceksiniz** (H2, H3).
- Admission'ın sessiz değişikliklerini (mutating) ve retlerini (validating) çıktıdan **ayırt edebileceksiniz** (H3).
- Geliştirici yetkisiyle neyi düzeltebileceğinizi, neyin bir yönetici kararı gerektirdiğini **gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** challenge (rehbersiz)
- **Dağılım:** Kurulum ~3 dk · teşhis ~15 dk · düzeltme ve tablo ~5 dk · sıfırlama ~2 dk
- Süreler tahminidir. Sınıfta zaman daralırsa bu lab ödev olur.

## Ön Koşullar

- [ ] LAB-09-02 tamamlandı (admission izleri, iki 403 farkı, `crictl`).
- [ ] README 5.6 (istek yolu ve "teşhis haritası" ipucu) ve 5.7 (admission zinciri) okundu.
- [ ] OpenShift Local çalışıyor; `developer` ve `kubeadmin` ile giriş yapabiliyorsunuz.
- [ ] Kurs deposu `~/openshift` altında (betik için).

**Kurulum (`kubeadmin`):**

```bash
mkdir -p ~/m09/lab-09-05
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
REPO=~/openshift
bash "$REPO/scripts/m09/pod-cases.sh" setup
```

**Açıklama:**

- `pod-cases.sh setup`: Önce cluster-admin yetkiniz olup olmadığını denetler (`oc auth can-i '*' '*' --all-namespaces`). Sonra `m09-lab05-<Linux kullanıcı adınız>` adlı, `course-lab=lab-09-05` etiketli bir proje açar; projeye vakaların ihtiyaç duyduğu kuralları ve dört iş yükünü (`case-1-web`, `case-2-report`, `case-3-api`, `case-4-legacy`) kurar ve `developer` kullanıcısına **yalnızca bu projede** `admin` rolü veren bir RoleBinding oluşturur. Betik vakaları belirli bir sırayla kurar ve Pod'ların oluşmasını bekler (varsayılan en çok 180 saniye, `--timeout`); image'lar node'da yoksa bu birkaç dakika sürebilir (provada image'lar önbellekteydi ve kurulum ~3 sn sürdü). Cluster kapsamlı hiçbir nesne oluşturmaz. Her adımı `PASS`/`WARN`/`FAIL` satırıyla bildirir ve sonda `== Setup done: project … ==` yazar. Yeniden çalıştırmak güvenlidir: var olan nesnelere dokunmaz, eksikleri kurar.
- Seçenekleri görmek için: `bash "$REPO/scripts/m09/pod-cases.sh" --help`. İşlemciniz UBI 10 image'larını çalıştıramıyorsa (`x86-64-v3` yok) `setup --ubi9` kullanın. `reset` varsayılan olarak yalnızca listeler; projeyi `reset --yes` ile ve proje adını yazarak onayladığınızda siler (Temizlik).
- Betiğin içini **challenge bitene kadar okumayın**; vakaların çözümünü içerir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
== M09 LAB-09-05 setup ==
INFO  user: kubeadmin
INFO  API server: https://api.crc.testing:6443
INFO  project: m09-lab05-kullaniciadi
INFO  admin role for user: developer
INFO  images: registry.access.redhat.com/ubi10/httpd-24:10.3, registry.access.redhat.com/ubi10/ubi-minimal:10.3
PASS  cluster-admin rights (oc auth can-i '*' '*' --all-namespaces: yes)
PASS  project m09-lab05-kullaniciadi created and labelled course-lab=lab-09-05
PASS  project rules applied (LimitRange m09-lab05-limits, ResourceQuota m09-lab05-quota)
PASS  ClusterRole admin bound to user developer in m09-lab05-kullaniciadi only (RoleBinding m09-lab05-student-admin)
PASS  created: case-1-web case-3-api case-4-legacy 
INFO  waiting up to 180s for a Pod of each: case-1-web case-3-api case-4-legacy
PASS  a Pod exists for each of: case-1-web case-3-api case-4-legacy
PASS  created: case-2-report
== Setup done: project m09-lab05-kullaniciadi ==
Next: oc login -u developer <API server>; oc project m09-lab05-kullaniciadi
== Summary: 7 pass, 0 warn, 0 fail ==
```

![LAB-09-05 Kurulum](images/LAB-09-05-kurulum.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `PASS  project rules applied (LimitRange …, ResourceQuota …)`: Vakaların dayandığı proje kuralları kuruldu.
2. **2 numaralı çerçeve** — `INFO  waiting up to 180s for a Pod of each: …`: Betik üç iş yükünün Pod'unu bekliyor.
3. **3 numaralı çerçeve** — `PASS  created: case-2-report`: Dördüncü iş yükü en son kuruldu (sıra vaka için önemlidir).
4. **4 numaralı çerçeve** — `== Summary: 7 pass, 0 warn, 0 fail ==`: Kurulum hatasız bitti.

> **İpucu:** Teşhise başlamadan önce ~30 saniye bekleyin. Provada kurulumdan hemen sonra çalıştırılan `check`, bir iş yükünü container henüz başlarken bir an `READY` gösterdi; birkaç saniye sonra gerçek durumu ortaya çıktı.

Ardından geliştirici olun:

```bash
oc login -u developer https://api.crc.testing:6443
PROJECT="m09-lab05-${USER}"
oc project "$PROJECT"
```

**Açıklama:** Teşhisi, gerçek bir ekipte olduğu gibi, yalnızca kendi projesinin yöneticisi olan bir geliştirici olarak yaparsınız. Proje adı betiğin yazdığından farklıysa onu kullanın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
developer
Now using project "m09-lab05-kullaniciadi" on server "https://api.crc.testing:6443".
```

(İlk satır `oc whoami` çıktısıdır.)

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED (5.0.0 prova edildi) | Deneysel — desteklenmiyor. Kurulum betiği gerekir |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | Kurulum `LimitRange`/`ResourceQuota` oluşturmak için cluster-admin ister; Sandbox'ın kendi kotası vakaları değiştirir |

## Senaryo

Pazartesi sabahı destek kuyruğunuzda aynı projeden dört bilet var:

| Bilet | İş yükü | Geliştiricinin yazdığı |
|---|---|---|
| #1 | `case-1-web` | "Deployment'ımda hiç kaynak yazmadım ama Pod'umda CPU ve bellek sınırları var. Kim ekledi? Bunu kaldırabilir miyim?" |
| #2 | `case-2-report` | "Deployment'ı uyguladım, `created` dedi, ama hiç Pod yok. Hata da almadım!" |
| #3 | `case-3-api` | "Pod'um 10 dakikadır `Pending`. Cluster dolu mu?" |
| #4 | `case-4-legacy` | "Uygulamam başlıyor ve hemen çöküyor. Benim bilgisayarımda Podman'da çalışıyordu." |

Her bilet için kök nedeni, isteğin yolunun hangi aşamasında olduğunu ve kanıtını bulacak; geliştirici yetkisiyle düzeltilebilecekleri düzeltecek, düzeltilemeyenler için gerekçeli bir yanıt yazacaksınız.

## Adımlar

Bu bir challenge'dır: adımlar komut komut değil, görev olarak verilir.

1. **Teşhis:** Her vaka için aşağıdaki tabloyu `~/m09/lab-09-05/diagnosis.md` dosyasında doldurun. "Aşama" sütunu için şu seçeneklerden birini kullanın: `authz`, `mutating admission`, `validating admission`, `scheduler`, `kubelet/uygulama`, `sorun yok`.

   | Bilet | Belirti (sizin gözleminiz) | Aşama | Bileşen / eklenti | Kanıt (komut → ilgili satır) | Düzeltme veya gerekçeli yanıt |
   |---|---|---|---|---|---|
   | #1 | | | | | |
   | #2 | | | | | |
   | #3 | | | | | |
   | #4 | | | | | |

2. **Düzeltme:** Geliştirici yetkisiyle düzeltilebilecek vakaları düzeltin. Düzeltme, iş yükünün **kendi** tanımını değiştirmektir; projenin kurallarını değil.
3. **Gerekçeli yanıt:** Düzeltmenin bir yönetici kararı (ör. güvenlik istisnası, kota artışı) gerektirdiği vakada, geliştiriciye neden öyle olduğunu ve hangi seçeneklerin bulunduğunu iki üç cümleyle yazın.
4. **Ek gözlem (yetkilendirme):** Geliştirici olarak projenin kurallarından birini değiştirmeyi deneyin (ör. kotayı artırmak). Aldığınız iletiyi tabloya beşinci satır olarak ekleyin: bu hangi aşamada reddedildi?

**İzin verilen araçlar:** `oc get`, `oc describe`, `oc get … -o yaml` / `-o jsonpath`, `oc get events`, `oc logs` (`--previous` dahil), `oc explain`, `oc auth can-i`, `oc edit` / `oc patch` / `oc set` (yalnızca iş yüklerinizde). `kubeadmin`'e yalnızca kurulum ve sıfırlama için dönün.

**İpuçları (gerekirse açın):**

- README 5.6'daki "teşhis haritası" ipucu: `Pending` + event, `Pending` + event yok, Deployment var ama Pod yok, `CrashLoopBackOff` farklı duraklardır.
- Bir Deployment'ın Pod'u admission'a takıldığında hatayı Pod'u oluşturmaya çalışan nesnenin olaylarında ararsınız (README 5.7).
- Pod YAML'ındaki annotation'lar ve `securityContext` kimin neyi değiştirdiğini söyler (LAB-09-02 Adım 5).
- Projedeki kurallar: `oc get limitrange,resourcequota -o yaml`, `oc describe quota`.

## Doğrulama

Düzeltmelerinizden sonra durumu betikle denetleyin (`developer` ile de çalışır):

```bash
bash "$REPO/scripts/m09/pod-cases.sh" check
```

**Açıklama:** `check` her iş yükü için `READY`, `NOT READY` veya `MISSING` yazar ve proje kurallarının (`LimitRange`, `ResourceQuota`) değişip değişmediğini (`UNCHANGED` / `CHANGED`) bildirir. Hangi vakanın neden kaldığını, olayları veya ipuçlarını **yazmaz**. `NOT READY` bir hata sayılmaz: gerekçesi `diagnosis.md`'de yazılıysa geçerli bir sonuçtur. Betik ayrıca `~/m09/lab-09-05/diagnosis.md` dosyasının varlığına bakar (başka yerdeyse `--diagnosis DOSYA`). Salt okunurdur; `developer` ile çalışır. `kubeadmin` ile çalıştırırsanız teşhisi `developer` ile yapmanızı hatırlatan bir `WARN` satırı görürsünüz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (düzeltmelerden ve `diagnosis.md` yazıldıktan sonra)

```text
== M09 LAB-09-05 check (read-only) ==
INFO  user: developer
INFO  API server: https://api.crc.testing:6443
INFO  project: m09-lab05-kullaniciadi
case-1-web      READY
case-2-report   READY
case-3-api      READY
case-4-legacy   NOT READY
project rules   UNCHANGED
PASS  all four workloads present; 3/4 READY
PASS  project rules unchanged (LimitRange m09-lab05-limits, ResourceQuota m09-lab05-quota)
INFO  every NOT READY workload needs either a fix or a written justification in your diagnosis table
PASS  diagnosis file found: /home/kullaniciadi/m09/lab-09-05/diagnosis.md
== Summary: 3 pass, 0 warn, 0 fail ==
```

Hangi vakaların `READY` olduğu sizin düzeltmelerinize bağlıdır; bu çıktı provadaki sonuçtur. `diagnosis.md` henüz yoksa son `PASS` satırı yerine `WARN  diagnosis file not found: …` görürsünüz. Çıkış kodu: `0` = dört iş yükü yerinde ve kurallar değişmemiş; `1` = bir iş yükü eksik, kurallar değişmiş veya cluster'a erişilemiyor.

![LAB-09-05 Doğrulama: check](images/LAB-09-05-dogrulama.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `INFO  user: developer`: Denetim geliştirici kimliğiyle yapıldı.
2. **2 numaralı çerçeve** — `project rules   UNCHANGED`: `LimitRange` ve `ResourceQuota`'ya dokunulmamış.
3. **3 numaralı çerçeve** — `== Summary: 3 pass, 0 warn, 0 fail ==`: Dört iş yükü yerinde, kurallar değişmemiş, teşhis dosyası var.

**Başarı ölçütü:**

- [ ] `diagnosis.md` tablosunun dört satırı ve ek gözlem satırı dolu; her satırda **kendi** çıktınızdan bir kanıt var.
- [ ] Geliştirici yetkisiyle düzeltilebilen vakalar `READY`.
- [ ] `READY` olmayan vaka için gerekçeli yanıt yazılı (hangi aşama, neden geliştirici düzeltemez, hangi seçenekler var ve hangisi önerilmez).
- [ ] Projenin kuralları (`LimitRange`, `ResourceQuota`) değiştirilmedi.
- [ ] Dosyada token veya parola yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `bash: …/pod-cases.sh: No such file or directory` | `REPO` yanlış veya kurs deposu güncel değil | `ls "$REPO/scripts/m09/"`; depoyu güncelleyin (`git -C "$REPO" pull`) veya `REPO`'yu düzeltin |
| `setup` `error: setup needs cluster-admin rights …` veya `Forbidden` veriyor | `developer` ile çalıştırıldı | `oc login -u kubeadmin …` |
| `check` `FAIL  project m09-lab05-… not found or not visible` | Proje adı farklı veya `setup` çalışmadı | `setup`'ın yazdığı proje adını `--project` ile verin; `oc projects` |
| Teşhis sırasında her şeyi görebiliyorsunuz | Hâlâ `kubeadmin`'siniz | `oc whoami` → `developer` olmalı |
| Düzeltmeden sonra eski Pod hâlâ duruyor | Yeni ReplicaSet henüz devreye girmedi | `oc rollout status deployment/<ad>` ile bekleyin |
| `oc edit` sonrası değişiklik geri geldi | Pod'u değil Deployment'ı düzenlemeniz gerekir | Düzeltmeleri Deployment üzerinde yapın; Pod'lar ReplicaSet tarafından yeniden oluşturulur |
| Kotayı silerek "çözdünüz" (`check` → `project rules   CHANGED`) | `kubeadmin` ile çalıştınız; geliştiricinin yetkisi yok | Kuralları geri getirmek için `reset --yes` + `setup`; teşhisi `developer` ile yapın |

## Temizlik

```bash
oc login -u kubeadmin https://api.crc.testing:6443
bash "$REPO/scripts/m09/pod-cases.sh" reset
bash "$REPO/scripts/m09/pod-cases.sh" reset --yes
oc get project "m09-lab05-${USER}" 2>&1 | grep -E 'NotFound|not found|Terminating' || echo "project still exists"
```

**Açıklama:**

- `pod-cases.sh reset` (seçeneksiz): **Kuru çalıştırmadır** (dry run): neyin silineceğini listeler, hiçbir şeyi değiştirmez ve sonda `Re-run with 'reset --yes'` yazar.
- `pod-cases.sh reset --yes`: Proje adını yazmanızı ister (`Type the project name (m09-lab05-…) to delete it:`); adı doğru yazarsanız projeyi siler, silinmesini en çok 180 saniye bekler (`--timeout`) ve adında `m09-lab05` geçen cluster kapsamlı bir nesne kalmadığını denetler (betik zaten oluşturmaz; denetim güvenlik ağıdır). Yalnızca `course-lab=lab-09-05` etiketli projeyi siler; etkileşimli bir terminal ister. `kubeadmin` ile çalıştırın.
- Son satır projenin silindiğini veya silinmekte olduğunu doğrular; birkaç saniye sonra tekrar çalıştırdığınızda `NotFound` görmelisiniz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (kuru çalıştırma; silinecek nesne listesi kısaltıldı)

```text
== M09 LAB-09-05 reset (dry run) ==
INFO  user: kubeadmin
INFO  API server: https://api.crc.testing:6443
INFO  project: m09-lab05-kullaniciadi
PASS  cluster-admin rights (oc auth can-i '*' '*' --all-namespaces: yes)
INFO  would delete project m09-lab05-kullaniciadi and everything in it:
  deployment.apps/case-1-web
  …
  limitrange/m09-lab05-limits
  resourcequota/m09-lab05-quota
  rolebinding.rbac.authorization.k8s.io/admin
  rolebinding.rbac.authorization.k8s.io/m09-lab05-student-admin
  …
PASS  no cluster-scoped object named *m09-lab05* (clusterrolebindings, clusterroles, securitycontextconstraints, persistentvolumes, priorityclasses, mutatingwebhookconfigurations, validatingwebhookconfigurations)
== Dry run: nothing was changed. Re-run with 'reset --yes' to delete project m09-lab05-kullaniciadi. ==
== Summary: 2 pass, 0 warn, 0 fail ==
```

![LAB-09-05 Temizlik: kuru çalıştırma](images/LAB-09-05-temizlik-a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `INFO  would delete project …`: Silinecek proje ve içindeki nesneler listeleniyor.
2. **2 numaralı çerçeve** — `== Dry run: nothing was changed. …`: Hiçbir şey silinmedi; silmek için `reset --yes` gerekir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (`reset --yes` ve son kontrol; nesne listesi kısaltıldı)

```text
== M09 LAB-09-05 reset (delete) ==
INFO  user: kubeadmin
…
INFO  would delete project m09-lab05-kullaniciadi and everything in it:
  …
Type the project name (m09-lab05-kullaniciadi) to delete it: m09-lab05-kullaniciadi
INFO  deletion of project m09-lab05-kullaniciadi requested
INFO  waiting up to 180s for project m09-lab05-kullaniciadi to disappear
PASS  project m09-lab05-kullaniciadi deleted
PASS  no cluster-scoped object named *m09-lab05* (clusterrolebindings, clusterroles, securitycontextconstraints, persistentvolumes, priorityclasses, mutatingwebhookconfigurations, validatingwebhookconfigurations)
== Summary: 3 pass, 0 warn, 0 fail ==
Error from server (NotFound): namespaces "m09-lab05-kullaniciadi" not found
```

Provada proje adı betiğe girdi olarak verildi; terminalde ad, yazdığınız yerde (`Type the project name …:` isteminin sonunda) görünür. Görüntüde de o konuma yerleştirildi. Proje silinmesi birkaç saniye sürdü; son satırdaki `NotFound`, `oc get project`'in kubeadmin için verdiği yanıttır.

![LAB-09-05 Temizlik: reset --yes](images/LAB-09-05-temizlik-b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Type the project name (…) to delete it: m09-lab05-kullaniciadi`: Silme onayı; proje adını yazdınız.
2. **2 numaralı çerçeve** — `PASS  project m09-lab05-kullaniciadi deleted`: Proje silindi.
3. **3 numaralı çerçeve** — `Error from server (NotFound): …`: Son kontrol; proje yok.

Betik herhangi bir nedenle çalışmazsa eğitmen projeyi `oc delete project m09-lab05-<kullanıcı>` ile siler.

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge (ek)

1. **Beşinci vaka:** `case-4-legacy`'nin Deployment'ına `securityContext.runAsUser: 0` ekleseydiniz ne olurdu? Hangi aşama, hangi nesnenin olaylarında, hangi iletiyle? (`--dry-run=server` ile deneyebilirsiniz; Deployment'ın kendisi değil, Pod şablonu değerlendirilir mi? Gözleminizi yazın.)
2. **Sıra önemli mi?** Projede `LimitRange`'in varsayılan değerleri olmasaydı dört vaka nasıl görünürdü? Hangi Pod'lar oluşurdu, `case-2-report` hangi iletiyle reddedilirdi? İpucu: kotanın hangi kaynakları izlediğine (`oc describe quota`) ve her vakanın hangi istekleri yazdığına bakın. README 5.7'deki "mutating önce, validating sonra" sırasıyla açıklayın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** Kurulum 3 dk, teşhis 15 dk, düzeltme ve tablo 5 dk, sıfırlama 2 dk. Zaman daralırsa ödev olur; o durumda sınıfta yalnızca Bilet #2'yi birlikte çözün (en öğretici vaka: "hata yok ama Pod yok").
- **İpucu dozajı:** İlk 7 dakika ipucu vermeyin. Takılan öğrenciye önce "Pod var mı? Varsa hangi durumda? Yoksa onu kim oluşturacaktı?" diye sorun.
- **Beklenen hatalar:** Bilet #1'i "sorun" sanıp `LimitRange`'i silmeye çalışmak (geliştirici yapamaz, ek gözlem satırına dönüşür); Bilet #2'de Pod'da hata aramak (Pod yok; olay ReplicaSet'te); Bilet #3'te "cluster dolu" sonucuna varmak (event mesajı node seçicisini söyler); Bilet #4'te `anyuid` SCC'sini "çözüm" diye önermek (yönetici kararı, güvenlik istisnası, M10-A; önerilen yol uygulamayı root gerektirmeyecek hale getirmek).
- **Sınıf ortamı:** Her öğrenci kendi instance'ında. Paylaşımlı cluster'da kurulumu eğitmen öğrenci başına yapar: `pod-cases.sh setup --user <öğrenci>` projeyi `m09-lab05-<öğrenci>` adıyla açar ve `admin` rolünü o kullanıcıya verir (`check` ve `reset` aynı `--user` ile çalıştırılır; gerekirse `--project`). Öğrencilere yalnızca proje `admin` rolü verilir.
- **Betik:** `scripts/m09/pod-cases.sh`. 2026-12-10 provasında (OpenShift Local 5.0.0) `setup` ~3 sn (image'lar önbellekteydi), `check` ve `reset`/`reset --yes` sorunsuz çalıştı. Ders öncesi kendi instance'ınızda bir kez çalıştırıp image'ların önbelleğe alınmasını sağlayın. Betik çalışmazsa vakaları `instructor/challenge-solutions.md` Ek A'daki manifest'lerle elle kurun (betik aynı nesneleri oluşturur).
- **Prova gözlemi (2026-12-10):** Kurulumdan hemen sonra çalıştırılan `check`, `case-4-legacy`'yi container başlarken bir an `READY` gösterdi; birkaç saniye içinde `CrashLoopBackOff`'a düştü. Öğrencilere teşhise başlamadan ~30 sn beklemelerini söyleyin. Dört vakanın belirtileri ve gerçek iletiler `instructor/challenge-solutions.md` 5.1'de; düzeltmeden `READY`'ye geçiş ~2 sn sürdü. `reset --yes` etkileşimli terminal ister; betikle otomatik sıfırlama yapacaksanız bunu hesaba katın.
- Cevap anahtarı: `instructor/challenge-solutions.md`. Değerlendirme: `instructor/rubric.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (kurulum, dört bilet, düzeltmeler, ek gözlem, `check`, `reset` ve `reset --yes`; ek challenge 1 de çalıştırıldı). Ek challenge 2 (düşünce sorusu) ve 4.22.14 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, izleme açık; kurulum ve sıfırlama `kubeadmin` (`crc-admin` context'i), teşhis `developer` (`crc-developer` context'i) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-09-05-*.png`; vaka çıktıları `instructor/images/`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Betik | `scripts/m09/pod-cases.sh` `setup`/`check`/`reset` gerçek cluster'da ilk kez çalıştı: geçti (`reset --yes` etkileşimli terminal ister; provada girdi betiğe verildi) |
| Provada kapanan maddeler | Dört vakanın 5.0.0'daki belirtileri ve ret iletilerinin güncel metni (`instructor/challenge-solutions.md` 5.1); proje `admin` rolünün `ResourceQuota`'yı yamalayamaması (`Forbidden`) ve `LimitRange` silememesi (`can-i … no`) |
| Doğrulanmalı | Vakaların 4.22.14'te aynı belirtiyi vermesi |

## Kaynaklar

- Admission evreleri ve OpenShift varsayılan eklentileri: README 5.7 ve 15 — 2026-12-08
- `LimitRanger` ve `ResourceQuota` ileti şablonları: `kubernetes/kubernetes` `release-1.35` — 2026-12-08
- OpenShift proje rolleri (`admin`, `edit`, `view`): `docs/glossary.md`, M06 — 2026-12-08
