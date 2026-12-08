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

> **Not — Betik durumu:** Vakaları kuran betik `scripts/m09/pod-cases.sh` kurs deposundadır ve statik olarak doğrulanmıştır (`STATICALLY_VALIDATED`: sahte `oc` ile denendi, gerçek cluster'da henüz çalıştırılmadı). Bu lab da gerçek bir cluster'da çalıştırılmadı; vakaların iki sürümde aynı belirtiyi verdiği ilk provada doğrulanacaktır.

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

- `pod-cases.sh setup`: Önce cluster-admin yetkiniz olup olmadığını denetler (`oc auth can-i '*' '*' --all-namespaces`). Sonra `m09-lab05-<Linux kullanıcı adınız>` adlı, `course-lab=lab-09-05` etiketli bir proje açar; projeye vakaların ihtiyaç duyduğu kuralları ve dört iş yükünü (`case-1-web`, `case-2-report`, `case-3-api`, `case-4-legacy`) kurar ve `developer` kullanıcısına **yalnızca bu projede** `admin` rolü veren bir RoleBinding oluşturur. Betik vakaları belirli bir sırayla kurar ve Pod'ların oluşmasını bekler (varsayılan en çok 180 saniye, `--timeout`); bu birkaç dakika sürebilir. Cluster kapsamlı hiçbir nesne oluşturmaz. Her adımı `PASS`/`WARN`/`FAIL` satırıyla bildirir ve sonda `== Setup done: project … ==` yazar. Yeniden çalıştırmak güvenlidir: var olan nesnelere dokunmaz, eksikleri kurar.
- Seçenekleri görmek için: `bash "$REPO/scripts/m09/pod-cases.sh" --help`. İşlemciniz UBI 10 image'larını çalıştıramıyorsa (`x86-64-v3` yok) `setup --ubi9` kullanın. `reset` varsayılan olarak yalnızca listeler; projeyi `reset --yes` ile ve proje adını yazarak onayladığınızda siler (Temizlik).
- Betiğin içini **challenge bitene kadar okumayın**; vakaların çözümünü içerir.

Ardından geliştirici olun:

```bash
oc login -u developer https://api.crc.testing:6443
PROJECT="m09-lab05-${USER}"
oc project "$PROJECT"
```

**Açıklama:** Teşhisi, gerçek bir ekipte olduğu gibi, yalnızca kendi projesinin yöneticisi olan bir geliştirici olarak yaparsınız. Proje adı betiğin yazdığından farklıysa onu kullanın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor. Kurulum betiği gerekir |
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

**Örnek çıktı:**

```text
== M09 LAB-09-05 check (read-only) ==
INFO  user: developer
INFO  API server: https://api.crc.testing:6443
INFO  project: m09-lab05-ayse
case-1-web      READY
case-2-report   READY
case-3-api      READY
case-4-legacy   NOT READY
project rules   UNCHANGED
PASS  all four workloads present; 3/4 READY
PASS  project rules unchanged (LimitRange m09-lab05-limits, ResourceQuota m09-lab05-quota)
INFO  every NOT READY workload needs either a fix or a written justification in your diagnosis table
PASS  diagnosis file found: /home/ayse/m09/lab-09-05/diagnosis.md
== Summary: 3 pass, 0 warn, 0 fail ==
```

Satırların biçimi betiğin kaynak kodundaki iletilerdir; kullanıcı, proje, dosya yolu ve hangi vakaların `READY` olduğu örnektir (çıktı gerçek bir çalıştırmadan alınmadı). Çıkış kodu: `0` = dört iş yükü yerinde ve kurallar değişmemiş; `1` = bir iş yükü eksik, kurallar değişmiş veya cluster'a erişilemiyor.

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
- **Betik:** `scripts/m09/pod-cases.sh` (`STATICALLY_VALIDATED`). İlk gerçek çalıştırmayı ders öncesi kendi instance'ınızda yapın. Betik çalışmazsa vakaları `instructor/challenge-solutions.md` Ek A'daki manifest'lerle elle kurun (betik aynı nesneleri oluşturur).
- Cevap anahtarı: `instructor/challenge-solutions.md`. Değerlendirme: `instructor/rubric.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14) |
| Kanıt | — (`evidence/LAB-09-05/` henüz yok) |
| Açık engeller | Çalışan cluster provası bekleniyor (T-259); `scripts/m09/pod-cases.sh` yalnızca statik olarak doğrulandı (`STATICALLY_VALIDATED`) |
| Gözlenmeli | Dört vakanın iki sürümde aynı belirtiyi vermesi; ret iletilerinin güncel metni (örnek çıktı uydurulmaz, provadan alınır); `pod-cases.sh setup/check/reset`'in gerçek cluster'daki çıktısı. Kaynaktan kapatıldı (2026-12-08): proje `admin` rolü `LimitRange`/`ResourceQuota` yazamaz |

## Kaynaklar

- Admission evreleri ve OpenShift varsayılan eklentileri: README 5.7 ve 15 — 2026-12-08
- `LimitRanger` ve `ResourceQuota` ileti şablonları: `kubernetes/kubernetes` `release-1.35` — 2026-12-08
- OpenShift proje rolleri (`admin`, `edit`, `view`): `docs/glossary.md`, M06 — 2026-12-08
