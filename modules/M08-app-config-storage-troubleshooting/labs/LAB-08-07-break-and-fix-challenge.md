# LAB-08-07 — Challenge: `CrashLoopBackOff` ve `ImagePullBackOff` Avı

Bu challenge'da bir betik projenize beş bozuk iş yükü kurar. Hangisinin neden bozuk olduğu size söylenmez: elinizde yalnızca kullanıcıların açtığı destek talepleri (ticket), teşhis sırası (ders notu 5.9) ve iki arıza el kitabı (runbook: `RB-018`, `RB-019`) vardır. Her biri için belirtiyi, kanıtı, kök nedeni ve düzeltmeyi yazacak, düzeltmeyi uygulayıp doğrulayacaksınız.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel kurulum ikincil) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED (VM'de prova edildi, 2026-12-10) |

## Amaç

Bu challenge sonunda:

- Söylenmemiş beş arızanın nedenini teşhis sırasıyla **bulup giderebileceksiniz**.
- `ImagePullBackOff` ile `CrashLoopBackOff`'u ve her birinin alt nedenlerini kanıtla **ayırt edebileceksiniz**.
- Her arıza için kök nedeni bir cümleyle **yazabilecek**, en küçük düzeltmeyi **uygulayıp doğrulayabileceksiniz**.
- Güvenlik kontrollerini gevşetmeden (SCC, root) **doğru çözümü seçebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** challenge (adımlar verilmez; yalnızca kurallar, ipuçları ve kabul ölçütleri)
- **Kurulum:** 3 dk · **Teşhis ve düzeltme:** ~35 dk (arıza başına ~7 dk) · **Rapor:** 5 dk · **Temizlik:** 2 dk

## Ön Koşullar

- [ ] LAB-08-06 tamamlandı; teşhis sırasını uyguladınız.
- [ ] Ders notunun 5.10, 5.11 bölümlerini ve [`RB-018`](../../../runbooks/RB-018-crashloopbackoff.md), [`RB-019`](../../../runbooks/RB-019-imagepullbackoff.md) runbook'larını okudunuz.
- [ ] Kurs reposu `~/openshift` dizininde ve güncel (`git -C ~/openshift pull`).
- [ ] Projenizde Sandbox kotasına yer var: önceki lablardan kalan `notes-*` nesneleri varsa LAB-08-05'in Temizlik bölümünü uygulayın (beş iş yükü ek ~5 Pod demektir).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get pods
bash ~/openshift/scripts/m08/break-and-fix.sh --help
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `--help`'in seçenekler bölümü kısaltıldı, ev dizini `/home/kullaniciadi` olarak gizlendi):**

![LAB-08-07 ön kontrol: kullanıcı, proje, mevcut Pod'lar ve betiğin yardım metni](images/LAB-08-07-on-kontrol.png)

**Görüntüde neye bakmalısınız?**

1. `developer`: yönetici olmayan kullanıcıyla çalışıyorsunuz.
2. `lab08-notes`: etkin proje. ENV-00'da burada `<KULLANICI>-dev` görürsünüz.
3. Provada LAB-08-05'ten kalan `notes-*` Pod'ları hâlâ çalışıyordu. ENV-01'de kota olmadığı için sorun olmadı; Sandbox'ta önce LAB-08-05'in Temizlik bölümünü uygulayın.
4. `Usage:` satırı betiğin bulunduğunu ve çalıştığını gösterir. Yardım metni beş kipi listeler: ön izleme, `--apply`, `--status`, `--delete`, `--help`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Betik yalnızca herkese açık image'lar kullanır, Secret oluşturmaz; beş iş yükü kotaya sığacak biçimde küçük kaynak istekleriyle gelir. Beş Route oluşturur (Route kotası 30). Bir image Docker Hub'ın bir aynasından (`mirror.gcr.io`) çekilir; ENV-01'den çekilebildiği görüldü (2026-12-10), Sandbox'tan erişim doğrulanmalı. Ağınız engelliyorsa betiğin `--help`'indeki `--legacy-image` seçeneği kullanılır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Kısıt yok. Kendi `curl` komutlarınız için `--resolve` gerekir (aşağıda); betiğin `--status`'u bunu `*.apps-crc.testing` adresleri için kendisi ekler (IP varsayılan `127.0.0.1`, farklıysa `--resolve-ip IP`). VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): kurulum, beş arıza, düzeltmeler, Doğrulama ve Temizlik çalıştı. `skopeo` VM'de kurulu değil (İpucu A'daki `podman` yolu). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | GCP VM ile aynı. |

## Senaryo

Bir e-ticaret şirketinin platform ekibinde ilk haftanızdasınız. Dün gece bir otomasyon hatası beş uygulamanın Deployment'ını bozuk ayarlarla yeniden yazmış. Sabah destek kuyruğunda beş ticket var. Ekip lideri sizden şunu istiyor: "Hepsini düzelt, ama her biri için ne olduğunu, nasıl bulduğunu ve neyi değiştirdiğini yaz. Pod silerek 'düzeldi' demek yok."

**Ticket'lar:**

| No | Uygulama | Kullanıcının yazdığı |
|---|---|---|
| T1 | `m08-catalog` | "Katalog sayfası dünden beri açılmıyor, 'Application is not available' diyor. Bu sabah image sürümünü yükselttik." |
| T2 | `m08-billing` | "Fatura servisi hiç ayağa kalkmadı. Image'ı kendi registry hesabımızdan çekiyoruz." Ekip notu: "Özel registry'nin kimlik bilgisi henüz platform ekibine iletilmedi. Bu arada ekip, aynı uygulamanın herkese açık `registry.access.redhat.com/ubi10/httpd-24:10.3` image'ıyla çalıştırılmasını kabul etti." |
| T3 | `m08-orders` | "Sipariş servisi açılıp kapanıyor. Hafta sonu yapılandırmasını biri elle güncellemiş." |
| T4 | `m08-legacy` | "Eski kampanya sayfasını Docker Hub'daki resmî httpd image'ıyla taşıdık; bizim bilgisayarımızda `podman run` ile çalışıyor, OpenShift'te çalışmıyor." Ekip notu: "Sayfanın içeriği önemli değil; OpenShift'e uygun bir httpd image'ıyla çalışması yeterli." |
| T5 | `m08-reports` | "Rapor sayfası birkaç dakika açılıyor, sonra kesiliyor, sonra tekrar açılıyor. Sağlık kontrolü sayfamız `/health`." |

---

## Kurallar

1. Arızaları **teşhis sırasıyla** inceleyin: durum → event'ler → loglar → içeri bakma → `oc debug`. Önce okuyun, sonra değiştirin.
2. Bir şeyi değiştirmeden önce kök nedeni **bir cümleyle** rapor tablosuna yazın.
3. Her arıza için **en küçük** düzeltmeyi yapın: tek bir alan, tek bir değer. Deployment'ı silip yeniden oluşturmak, Pod silmek veya betiği yeniden çalıştırmak "düzeltme" sayılmaz.
4. Güvenlik kontrollerini gevşetmek (`anyuid` SCC, root kullanıcı, `privileged`) **çözüm değildir**; zaten Sandbox'ta yapamazsınız.
5. Kimlik bilgisi, parola veya token yazmayın, paylaşmayın. T2'de gerçek bir registry kimliği yoktur ve gerekmez.
6. Betiğin dosyasını challenge bitmeden açıp okumayın; arızalar orada yazılıdır.

## Adımlar

### Adım 1 — Arızaları kurun

```bash
bash ~/openshift/scripts/m08/break-and-fix.sh
bash ~/openshift/scripts/m08/break-and-fix.sh --apply
```

**Açıklama:**

- Seçeneksiz çalıştırma yalnızca **ön izleme** yapar: hangi projeye, hangi adlarla, kaç nesne kurulacağını yazar, hiçbir şey oluşturmaz.
- `--apply`: Beş iş yükünü (her biri Deployment, Service ve edge Route; bazılarında ConfigMap) etkin projeye kurar. Bütün nesneler `course-lab=lab-08-07` etiketini taşır. Betik `cluster-admin` oturumunu ve sistem projelerini (`default`, `openshift-*`, `kube-*`) reddeder.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; boş satırlar çıkarıldı, ön izlemedeki uzun nesne satırları kısaltıldı):**

![LAB-08-07 Adım 1: ön izleme](images/LAB-08-07-adim-1a.png)

**Görüntüde neye bakmalısınız?**

1. `Mode: PREVIEW`: bu çalıştırma hiçbir nesne oluşturmaz.
2. Kurulacaklar: 21 nesne, Secret yok; Pod başına istek 10m CPU / 32Mi, limit 200m CPU / 128Mi.
3. Betiğin önerdiği komutlar repo köküne göre göreli yol kullanır (`bash scripts/m08/…`). Ev dizininden çalışıyorsanız `bash ~/openshift/scripts/m08/…` yazın.
4. `8 pass, 0 warn, 0 fail`: yetki denetimleri dahil hepsi geçti.

![LAB-08-07 Adım 1: --apply](images/LAB-08-07-adim-1b.png)

**Görüntüde neye bakmalısınız?**

1. `can create …` satırları: betik kurmadan önce `oc auth can-i` ile yetkinizi denetler.
2. 21 nesne `created`; betik iki dakika beklemenizi söyler ve `7 pass` ile biter. Çıktıda hiçbir arızanın adı geçmez.

İki dakika bekleyin, sonra genel durumu görün:

```bash
bash ~/openshift/scripts/m08/break-and-fix.sh --status
oc get pods -l course-lab=lab-08-07
```

**Açıklama:** `--status` her iş yükü için hazır Pod sayısını, yeniden başlatma sayısını ve Route'un döndürdüğü HTTP kodunu tablo halinde yazar; arızanın nedenini söylemez. Düzeltmelerinizi doğrulamak için de aynı komutu kullanacaksınız.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `--apply`'dan iki dakika sonra; sonda aşağıdaki `curl` denemesi; boş satırlar çıkarıldı):**

![LAB-08-07 Adım 1: iki dakika sonra --status, Pod listesi ve curl](images/LAB-08-07-adim-1c.png)

**Görüntüde neye bakmalısınız?**

1. Tablo: beş iş yükünün hiçbiri hazır değil, hepsi `503`; son satır `0 of 5`.
2. Pod listesinde iki ayrı grup var: `RESTARTS` sütunu `0` olanlar (container hiç başlamadı) ve sayısı artanlar (container başlayıp çıkıyor). Teşhise bu ayrımla başlayın. Aynı arıza farklı anlarda farklı durum adıyla görünebilir (`ErrImagePull` ↔ `ImagePullBackOff`, `CrashLoopBackOff` ↔ `Error`).
3. `curl` ile aynı sonuç: Route `503` döndürüyor, çünkü arkasında hazır Pod yok.

**Okuma:** Üstteki `PASS` satırları betiğin güvenlik denetimleridir (doğru proje, yönetici olmayan kullanıcı, OpenShift kümesi). Asıl bilgi tablodadır. `HTTP` sütununda `000` bağlantı kurulamadı, `-` Route yok, `n/a` `curl` kurulu değil demektir. Son satır, beş iş yükünden kaçının hem hazır hem `200` döndürdüğünü sayar; beşi de sağlıklıysa betik `0` çıkış koduyla biter.

> **Not:** `m08-reports` o an `1/1` ve `200` görünebilir. Ticket'ı okuyun: arıza zamanla ortaya çıkıyor. Provada bu iş yükü 2. dakikada `0/1`, `503`, 3. dakikada ise `1/1`, `200` göründü; `RESTARTS` ise her ölçümde artmıştı. Tek bir ölçüme güvenmeyin, birkaç dakika sonra tekrar bakın.

`curl` ile kendiniz denemek isterseniz:

```bash
HOST=$(oc get route m08-catalog -o jsonpath='{.spec.host}')
CURL_OPTS=()
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$HOST/"
```

ENV-01'de `CURL_OPTS=()` yerine: `CURL_OPTS=(-k --resolve "$HOST:443:127.0.0.1")`.

### Adım 2 — Her ticket için teşhis ve düzeltme

Ticket'ları istediğiniz sırayla çalışın. Her biri için rapor tablosunun (Adım 3) bir satırını doldurun. Bu bölümde adım verilmez; yalnızca hangi aracın nerede işe yarayacağına dair ipuçları vardır.

**Genel ipuçları:**

- İlk ayrım: container **hiç başlamadı mı** (`ErrImagePull`, `ImagePullBackOff`, `CreateContainerConfigError`) yoksa **başlayıp çıkıyor mu** (`CrashLoopBackOff`, `RESTARTS` artıyor)? İlk gruptaysanız loglar boştur; cevap `oc describe pod`'un Events bölümündedir (RB-019). İkinci gruptaysanız `Last State`, `Exit Code` ve `oc logs --previous` (RB-018). Pod tam o anda `Error` durumundaysa `--previous` `unable to retrieve container logs` diyebilir; o zaman `--previous`'suz `oc logs` deneyin veya birkaç saniye sonra tekrarlayın.
- Event'teki image adını **tam olarak** kopyalayın ve kendi bilgisayarınızdan deneyin: `podman pull` veya `skopeo inspect docker://AD` (M03). Hata ifadesinin (`manifest unknown`, `unauthorized`, `not found`) ne dediği nedeni ayırır.
- `RESTARTS` artıyor ama uygulama logunda hata yoksa: kubelet'in container'ı neden öldürdüğünü Events söyler.
- Bir container çok hızlı çöküyorsa içeri `oc rsh` ile giremezsiniz: `oc debug deployment/AD`.
- Kullanılacak komutlar: `oc set image`, `oc set env`, `oc set data`, `oc set probe`, `oc set volume`, `oc patch`, `oc rollout restart`, `oc rollout status`. Hangisinin hangi ticket'a uyduğunu siz bulun.

**Düzeltme ipuçları (yalnızca takılırsanız, sırayla açın):**

<details>
<summary>İpucu A — image ile ilgili ticket'lar</summary>

Image adı üç parçadır: registry, depo, etiket (tag). Event'te hangisinin yanlış olduğunu söyleyen bir ifade vardır. Registry'deki gerçek etiketleri kendiniz listeleyebilirsiniz: `skopeo list-tags docker://REGISTRY/DEPO`. `skopeo` kurulu değilse (provadaki VM'de yoktu) `podman` de etiket listeler: `podman search --list-tags --limit 1000 REGISTRY/DEPO | grep 'ARADIĞINIZ'`. `--limit` vermezseniz liste ilk birkaç düzine etikette kesilir ve aradığınız etiket görünmeyebilir. Bir Deployment'ın image'ını değiştirmek için container adını bilmeniz gerekir: `oc get deployment AD -o jsonpath='{.spec.template.spec.containers[*].name}'`.

</details>

<details>
<summary>İpucu B — "bizim bilgisayarımızda çalışıyor" ticket'ı</summary>

`podman run` sizin bilgisayarınızda image'ın kendi kullanıcısıyla (çoğu zaman root) çalışır; OpenShift ise rastgele, root olmayan bir UID atar (M03 5.8, M07 5.2). Root olmayan bir süreç 1024'ün altındaki bir portu açabilir mi? Image'ı değiştirdiğinizde uygulamanın dinlediği port da değişebilir: Service'in `targetPort`'unu kontrol edin (`oc get endpointslice -l kubernetes.io/service-name=AD`).

</details>

<details>
<summary>İpucu C — yapılandırma ve sağlık kontrolü ticket'ları</summary>

Uygulamanın beklediği değişken adı ile ConfigMap'teki anahtar adını harf harf karşılaştırın. Bir ConfigMap'i düzelttikten sonra ortam değişkeni olarak okunan değerin Pod'a nasıl ulaşacağını düşünün (ders notu 5.1.3). Sağlık kontrolü için: probe'un istediği yol ile uygulamanın gerçekten sunduğu yol aynı mı? Container'ın içinde hangi dosyalar var?

</details>

### Adım 3 — Rapor

`~/m08/lab-08-07-rapor.md` dosyasına aşağıdaki tabloyu doldurun (her satır bir ticket):

| Ticket | Belirti (`oc get pods` durumu, HTTP kodu) | Kanıt (komut + ilgili tek satır) | Kök neden (bir cümle) | Düzeltme (tek komut) | Doğrulama |
|---|---|---|---|---|---|
| T1 | | | | | |
| T2 | | | | | |
| T3 | | | | | |
| T4 | | | | | |
| T5 | | | | | |

Tablonun altına iki kısa paragraf ekleyin:

1. **T2 için kalıcı çözüm:** Özel registry'nin kimlik bilgisi geldiğinde bu Deployment'ı özgün image'ına nasıl döndürürdünüz? Komutları **kimlik bilgisi yazmadan**, yer tutucularla (`<KULLANICI>`, `<TOKEN>`) yazın (ders notu 5.2.4).
2. **Önleme:** Beş arızadan ikisini seçin; her biri için tekrar yaşanmaması için ne önerirsiniz (ör. image etiketinin yayından önce denetlenmesi, ConfigMap'in Kustomize ile yönetilmesi, probe'un yayın öncesi bir ortamda denenmesi)?

> **Uyarı:** Rapora `oc get secret -o yaml` çıktısı, token, parola veya kubeconfig içeriği koymayın. Sandbox kullanıcı adınızı `<KULLANICI>` ile değiştirin.

---

## Doğrulama

Kabul ölçütleri:

| No | Ölçüt | Nasıl denetlenir |
|---|---|---|
| K1 | Beş iş yükü de hazır | `bash ~/openshift/scripts/m08/break-and-fix.sh --status` → her satırda `READY 1/1` |
| K2 | Beş Route da yanıt veriyor | Aynı çıktıda her satırda `HTTP 200`; son satır `== Summary: 5 of 5 workloads READY with HTTP 200 ==` |
| K3 | Yeniden başlatma durdu | 5 dakika arayla iki kez `--status`: `RESTARTS` sütunu artmıyor |
| K4 | Güvenlik gevşetilmedi | `oc get pods -l course-lab=lab-08-07 -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.metadata.annotations.openshift\.io/scc}{"\n"}{end}'` → hepsi `restricted-v2` (kullanıcı ad alanı kullanan bir kümede `restricted-v3` de görülebilir; ikisi de kısıtlı SCC'dir) |
| K5 | Düzeltmeler en küçük | Deployment'lar silinip yeniden oluşturulmadı: `oc get deployment -l course-lab=lab-08-07` → `AGE`, betiği çalıştırdığınız andan beri geçen süreyle uyumlu |
| K6 | Rapor tam | Beş satır, altı sütun dolu; iki paragraf var; sır yok |

**Açıklama (K4):** OpenShift her Pod'a hangi güvenlik bağlamı kısıtının (Security Context Constraint, SCC) uygulandığını `openshift.io/scc` annotation'ıyla yazar. `restricted-v2`, kimlik doğrulanmış kullanıcıların varsayılanıdır: root yok, rastgele UID (M07).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; beş düzeltmeden sonra; ikinci `--status` 5 dakika sonra alındı, başlığı kısaltıldı):**

![LAB-08-07 Doğrulama: K1-K5](images/LAB-08-07-dogrulama.png)

**Görüntüde neye bakmalısınız?**

1. K1 ve K2: beş satırda da `1/1` ve `200`; özet `5 of 5 workloads READY with HTTP 200`.
2. K4: beş Pod da `restricted-v2` ile çalışıyor; hiçbir güvenlik ayarı gevşetilmedi.
3. K5: Deployment'ların `AGE` değeri betiğin kurulduğu andan beri geçen süre (4 dk 35 sn); hiçbiri silinip yeniden oluşturulmadı.
4. K3: 5 dakika sonraki ikinci ölçümde `RESTARTS` hâlâ `0`; betik `0` çıkış koduyla bitti (`exit=0` satırı provada çıkış kodunu görmek için eklendi).

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `break-and-fix.sh: No such file or directory` | Repo güncel değil veya farklı yerde | `git -C ~/openshift pull`; `ls ~/openshift/scripts/m08/` |
| Betik `refusing to run as cluster-admin` diyor | `kubeadmin` kimliğiyle oturum açıksınız (ENV-01) | `oc login -u developer https://api.crc.testing:6443` ve ardından `oc project lab08-notes`; `oc whoami` → `developer`, `oc project -q` → `lab08-notes`. (`oc config use-context crc-developer` de kimliği değiştirir ama o bağlamda proje boştur; mutlaka `oc project lab08-notes` ile devam edin.) |
| Betik `refusing to operate in system/default project 'default'` diyor | Etkin proje `default` (ör. `crc-developer` bağlamına geçildi, proje seçilmedi) | `oc project lab08-notes` (ENV-00'da `oc project <KULLANICI>-dev`) |
| `--apply` sonrası bazı Pod'lar `Pending`, event'te `exceeded quota` | Projede önceki lablardan kalan nesneler | LAB-08-05 Temizlik; `oc describe quota` |
| Düzelttim ama `--status` hâlâ `0/1` gösteriyor | Rollout bitmedi veya ikinci bir neden var | `oc rollout status deployment/AD`; teşhis sırasına baştan dönün |
| `oc set image` "unable to find container named …" | Container adı yanlış | İpucu A'daki `jsonpath` komutu |
| Bir arızayı düzeltince başka bir hata çıktı | Arızalar katmanlı olabilir (ör. image düzelince port sorunu görünür) | Bu normaldir; yeni belirtiyle teşhise devam edin |
| `oc logs --previous` → `unable to retrieve container logs for cri-o://…` | Pod tam o anda `Error` durumunda; önceki container'ın kaydı o an okunamıyor (provada görüldü) | `--previous`'suz `oc logs`; birkaç saniye sonra Pod `CrashLoopBackOff`'a geçince `--previous` da çalışır |
| `skopeo: command not found` | `skopeo` kurulu değil | `podman search --list-tags --limit 1000 REGISTRY/DEPO` (İpucu A) |
| Düzeltmeden hemen sonra `oc logs deployment/AD` eski hatayı gösteriyor, üstte `Found 2 pods, using pod/…` | Eski Pod henüz kapanmadı; komut onu seçti | `oc rollout status deployment/AD` bittikten sonra tekrar deneyin veya yeni Pod'un adını verin |

## Temizlik

```bash
bash ~/openshift/scripts/m08/break-and-fix.sh --delete
oc get all,configmap,route -l course-lab=lab-08-07
```

**Açıklama:** `--delete` önce silinecek nesneleri listeler, onayınızı alır ve **yalnızca `course-lab=lab-08-07` etiketli** nesneleri siler; projeye ve başka nesnelere dokunmaz. Son komut `No resources found` döndürmelidir. Hemen çalıştırırsanız bir Pod'u birkaç saniye `Terminating` görebilirsiniz; yarım dakika kadar bekleyip tekrar deneyin.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; provada onay sorusu `--yes` ile atlandı; 21 nesnelik liste ve silme satırları kısaltıldı; son kontrol ikinci prova turundan):**

![LAB-08-07 Temizlik](images/LAB-08-07-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. `Mode: DELETE`: yalnızca etiketli nesneler silinir, `lab08-notes` projesi kalır.
2. Betik silme sonrası kalan nesne olmadığını denetler ve Pod'ların kısa süre `Terminating` görünebileceğini hatırlatır.
3. Silme biter bitmez `m08-orders` Pod'u `Terminating` görünüyordu; provada 11 saniye sonraki kontrolde de öyleydi. Bu bir hata değildir; Pod kapanma süresini bekliyor.
4. İkinci turda kontrol: `No resources found in lab08-notes namespace.`. `oc get all` OpenShift 5.0'da üstte `DeploymentConfig is deprecated` uyarısını da yazar; bu lab'la ilgisi yoktur.

Raporunuzu (`~/m08/lab-08-07-rapor.md`) silmeyin; mini projede kullanabilirsiniz.

**Bütün M08'i bitirdiyseniz:** Projenizde `oc get all,configmap,secret,pvc` ile kalan modül nesnelerini kontrol edin ve ilgili labların Temizlik bölümlerini uygulayın. ENV-01'de `lab08-notes` projesini silebilirsiniz:

```bash
oc whoami --show-server
oc delete project lab08-notes
```

> **Uyarı (yıkıcı işlem):** Proje silme, içindeki her şeyi (PVC'ler dahil) siler. ENV-00'da projenizi silmeyin.

## Challenge

Bu lab zaten bir challenge'dır. Ek görevler:

1. **Altıncı arızayı kendiniz tasarlayın:** Sınıf arkadaşınız için `notes-api` üzerinde, bu modülde görmediğiniz bir neden içeren bir arıza tasarlayın (ör. `CreateContainerConfigError` üreten eksik bir Secret anahtarı). Ticket metnini yazın, arkadaşınız teşhis etsin.
2. **Uyarı kuralı düşünce deneyi:** OpenShift'in varsayılan `KubePodCrashLooping` uyarısı yalnızca platform projelerini kapsar. Kendi projenizdeki `CrashLoopBackOff`'u fark etmek için hangi metriği izlerdiniz? (İpucu: RB-018 bölüm 13; kullanıcı iş yükü izleme M24.)

## Eğitmen Notu

- **Cevap anahtarı:** `instructor/challenge-solutions.md` → "LAB-08-07". Kök nedenleri ve düzeltme komutlarını öğrencilere vermeyin; takılan öğrenciye önce teşhis sırasını sorun ("Hangi adımdasın? Events ne diyor?"), sonra lab içindeki ipucu kutularına yönlendirin.
- **Puanlama:** `instructor/rubric.md` → "LAB-08-07".
- **Süre dağılımı:** Kurulum 3 dk; arıza başına ~7 dk; rapor 5 dk. Sınıfın yarısı 3 arızayı bitirdiğinde (yaklaşık 25. dakika) 2 dakikalık bir ara toplantı yapın: "En hızlı ayırt edici ipucu neydi?"
- **Ders öncesi:** Betiği her ortam türünde (Sandbox, ENV-01) bir kez `--apply` → `--status` → `--delete` döngüsüyle deneyin; özellikle T4'teki Docker Hub aynası kurum ağında engelli olabilir. Engelliyse `--apply`'ı `--legacy-image docker.io/library/httpd:2.4` ile çalıştırın (Docker Hub'daki aynı resmî image; anonim çekme hız sınırına dikkat, kalabalık sınıfta paylaşılan çıkış IP'si sınıra takılabilir). ENV-01'de Route adresleri `127.0.0.1` dışında bir IP'ye gidiyorsa `--status`'a `--resolve-ip IP` verin.
- **Sık hatalar:** Pod silmek (kural 3); T2'de "pull secret oluşturayım" diye uydurma kimlik denemek (kural 5; ticket'taki ekip notunu okumalarını isteyin); T4'te `anyuid` aramak (kural 4); T3'te ConfigMap'i düzeltip `rollout restart` unutmak; T5'te probe'u silmek (probe'u silmek düzeltme değildir, yanlış yolu düzeltmek düzeltmedir).
- **Değerlendirme notu:** Doğru sonuca ulaşıp raporda kanıt satırı olmayan öğrenciye tam puan vermeyin; bu labın asıl çıktısı yöntemdir.
- **Provadan (ENV-01, 2026-12-10):** Kurulumdan düzeltmelerin sonuna kadar beş arızanın hepsi tasarlandığı gibi davrandı; eğitmen görüntüleri `instructor/images/LAB-08-07-*.png`, açıklamaları `instructor/challenge-solutions.md` → "Prova". Sınıfta işe yarayacak gözlemler: (1) T3'te Pod `Error` durumundayken `oc logs --previous` hata verebilir; öğrenci "log yok" derse `--previous`'suz denemesini isteyin. (2) T5 tek bir `--status` ölçümünde sağlıklı görünebilir; iki ölçüm arasında `RESTARTS`'ın arttığını göstermek ticket'ı anlamanın anahtarıdır. (3) T4 katmanlıdır: image düzelince Route hâlâ `503`; EndpointSlice portu `80` görünür. (4) VM'de `skopeo` yoktu; `podman search --list-tags` varsayılan sınırda `10.3`'ü göstermedi, `--limit 1000` gerekti. (5) Düzeltilmiş `m08-orders` silinirken yarım dakikaya kadar `Terminating` kalabilir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (ön kontrol, Adım 1, beş ticket'ın teşhisi ve model düzeltmeleri, Doğrulama K1–K5, Temizlik). T3 `--previous` davranışı için ikinci bir turda tekrarlandı. Adım 3 (rapor), K6, Challenge 1–2 ve `--legacy-image` seçeneği çalıştırılmadı; onay sorusu `--yes` ile atlandı. ENV-00 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer`, proje `lab08-notes` |
| Ürün sürümleri | `apps/v1` `Deployment`; `v1` `Service`, `ConfigMap`; `route.openshift.io/v1` `Route`; `registry.access.redhat.com/ubi10/httpd-24:10.3`, `registry.access.redhat.com/ubi9/python-312:9.9`, `mirror.gcr.io/library/httpd:2.4` |
| Kanıt | Lab metnindeki "Gerçek çıktı" görüntüleri `images/LAB-08-07-*.png`; teşhis ve düzeltme görüntüleri yalnızca eğitmen dosyalarında; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `ubi10/httpd-24:10.3` ve `ubi9/python-312:9.9` etiketlerinin varlığı Red Hat kataloğundan (2026-12-08); SCC annotation'ı ve `restricted-v2` M07 kaynaklarından; betik sahte `oc` ile statik olarak denetlendi |
| Provada kapanan maddeler | `mirror.gcr.io/library/httpd:2.4` ENV-01'den çekildi; event metinleri `manifest unknown` (T1) ve `unauthorized: access to the requested resource is not authorized` (T2) görüldü (CRI-O bunları uzun bir `unable to pull image or OCI artifact: …` sarmalamasıyla yazıyor); T4 log metni birebir; T5'te ilk yeniden başlatma ~1 dk'da, 3. dakikada `RESTARTS 3`; `--status` biçimi ve `0` çıkış kodu; `--delete`'in yalnızca etiketli nesneleri silmesi |
| Provada farklı çıkan | 2. dakikada `m08-reports` da `0/1 503` göründü (örnek çıktıda `1/1 200`); T3'te Pod `Error` durumundayken `oc logs --previous` `unable to retrieve container logs` verdi; VM'de `skopeo` yok, `podman search --list-tags` `--limit` olmadan hedef etiketi göstermedi; silmeden sonra bir Pod `Terminating` kaldı. Metin bunlara göre düzeltildi |
| Açık engeller | Doğrulanmalı: Sandbox'tan `mirror.gcr.io` erişimi ve Sandbox kotasına sığma; `--legacy-image` yolu; ENV-00 |

## Kaynaklar

- Pod sorunlarını inceleme: `openshift/openshift-docs`, `enterprise-4.22`, `support/troubleshooting/investigating-pod-issues.adoc` — 2026-12-08
- Image çekme secret'ları: `openshift/openshift-docs`, `enterprise-4.22`, `openshift_images/managing_images/using-image-pull-secrets.adoc` — 2026-12-08
- SCC: `openshift/openshift-docs`, `enterprise-4.22`, `authentication/managing-security-context-constraints.adoc` — 2026-12-08
- Runbook'lar: [`RB-018`](../../../runbooks/RB-018-crashloopbackoff.md), [`RB-019`](../../../runbooks/RB-019-imagepullbackoff.md)
