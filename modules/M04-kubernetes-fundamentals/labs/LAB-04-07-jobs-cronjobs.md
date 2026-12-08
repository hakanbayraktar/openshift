# LAB-04-07 — Job ve CronJob

Bu labda bir kez çalışıp biten işleri Job ile, düzenli tekrar eden işleri CronJob ile çalıştırırsınız: tamamlanma sayısını ve paralelliği ayarlar, başarısız bir işin kaç kez yeniden deneneceğini sınırlar, her dakika çalışan bir CronJob kurar ve onu elle tetikleyip askıya alırsınız.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~20 dk (CronJob'un ilk çalışmasını beklerken 1–2 dk bekleme dahil) |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` · ENV-00 Developer Sandbox · ENV-01 OpenShift Local |
| **Gerekli yetki** | Namespace düzeyi |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Bir Job'u buyurgan ve bildirimsel yolla **çalıştırabilecek**, `completions` ve `parallelism` alanlarının etkisini **gözlemleyebileceksiniz**.
- `backoffLimit` ile başarısız bir işin yeniden deneme sayısını **sınırlayabilecek** ve sonucu **teşhis edebileceksiniz**.
- Cron ifadesiyle bir CronJob **tanımlayabilecek**, onu elle **tetikleyebilecek** ve **askıya alabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 1 dk · **Uygulama:** 16 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-06` tamamlandı.
- [ ] Ders notunun 5.15 bölümünü okudunuz; M01'deki çıkış kodu kavramı.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all
```

Beklenen: `kind-m04`, `lab04`, `No resources found…`

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, `kind` v0.33.0 / Kubernetes v1.37.0, 2026-12-08) | Yok (`kind` node image'ında `Europe/Istanbul` saat dilimi verisi var) |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Paralel Job'lar kota nedeniyle sırayla çalışabilir. Askıya almayı unuttuğunuz bir CronJob kotanızı tüketir. |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | Yok |

## Senaryo

Bir ekip, her gece veritabanından rapor üreten bir betiği sunucudaki `cron` ile çalıştırıyor (M01). Sunucu kapanınca rapor da üretilmiyor; betik hata verince kimse fark etmiyor. Bu labda aynı tür işleri Kubernetes'e taşıyacaksınız: tek seferlik işler için Job, zamanlanmış işler için CronJob. İş yükü olarak küçük bir UBI minimal container'ı kullanılır; içindeki `sh`, `date` ve `sleep` komutları "rapor üretme" işini taklit eder.

Oluşturulacaklar: `hello`, `report`, `fail` Job'ları; `tick` CronJob'u ve onun ürettiği Job'lar; `~/m04/lab-04-07/` dizininde manifest'ler. Temizlikte hepsi silinir.

```mermaid
flowchart LR
    CJ["CronJob tick<br/>schedule: */1 * * * *"] -->|her dakika| J1["Job tick-29xxxxx"]
    CJ --> J2["Job tick-29yyyyy"]
    J1 --> P1["Pod (biter: Completed)"]
    J2 --> P2["Pod (biter: Completed)"]
    J["Job report<br/>completions 3, parallelism 2"] --> PA["Pod"] & PB["Pod"] & PC["Pod"]
```

## Adımlar

### Adım 1 — İlk Job: buyurgan yol

```bash
mkdir -p ~/m04/lab-04-07 && cd ~/m04/lab-04-07
kubectl create job hello --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sh -c 'echo "Merhaba, ben bir Job"; date; sleep 3; echo bitti'
kubectl get job hello -w
```

**Açıklama:** `kubectl create job AD --image=IMAGE -- KOMUT` bir Job oluşturur; `--` sonrası container'ın komutudur. Job bir Pod oluşturur, Pod komutu çalıştırıp biter. `-w` ile `COMPLETIONS` sütununun `0/1`'den `1/1`'e geçtiğini görünce `Ctrl+C` ile çıkın. ubi-minimal image'ı ilk kez indirilecekse biraz sürebilir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; yinelenen `Running` satırları çıkarıldı):**

```text
NAME    STATUS    COMPLETIONS   DURATION   AGE
hello   Running   0/1           0s         0s
hello   Running   0/1           5s         5s
hello   SuccessCriteriaMet   0/1           6s         6s
hello   Complete             1/1           6s         6s
```

`SuccessCriteriaMet` ara durumu Kubernetes 1.37'de görünür: Job başarı koşulunu karşıladı, kalan Pod'ların kapanmasını bekliyor; hemen ardından `Complete` gelir.

```bash
kubectl get pods -l batch.kubernetes.io/job-name=hello
kubectl logs job/hello
```

**Açıklama:** Job, oluşturduğu Pod'lara `batch.kubernetes.io/job-name=AD` label'ını ekler; onunla süzebilirsiniz. `logs job/AD` Job'un Pod'larından birinin logunu gösterir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME          READY   STATUS      RESTARTS   AGE
hello-xdgbs   0/1     Completed   0          20s
Merhaba, ben bir Job
Tue Dec  8 08:20:05 UTC 2026
bitti
```

Pod `Completed` durumunda kalır, silinmez; böylece logunu okuyabilirsiniz. Deployment'ın aksine Job, biten Pod'u yeniden başlatmaz.

### Adım 2 — Birden çok tamamlama ve paralellik

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-07/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u report-job.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-07/report-job.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
cat > report-job.yaml <<'EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: report
spec:
  completions: 3
  parallelism: 2
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: report
        image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
        command: ["sh", "-c", "echo \"$HOSTNAME rapor parcasi hazirliyor\"; sleep 5; echo \"$HOSTNAME bitti\""]
        resources:
          requests:
            cpu: 50m
            memory: 32Mi
          limits:
            cpu: 100m
            memory: 64Mi
EOF
kubectl apply -f report-job.yaml
kubectl get pods -l batch.kubernetes.io/job-name=report -w
```

**Açıklama:**

- `apiVersion: batch/v1` Job ve CronJob'un API grubudur.
- `completions: 3`: Job, 3 Pod başarıyla bitince tamamlanmış sayılır.
- `parallelism: 2`: Aynı anda en çok 2 Pod çalışır. Sonuç: önce 2 Pod başlar, biri bitince üçüncüsü başlar.
- `backoffLimit: 2`: En çok 2 başarısız denemeye izin verilir (Adım 3).
- `restartPolicy: Never`: Job'larda `Never` veya `OnFailure` olmalıdır.
- `$HOSTNAME` Pod adıdır; hangi parçayı hangi Pod'un yaptığını görmek için kullanılır.

`-w` çıktısında önce iki Pod'un `Running`, sonra üçüncüsünün başladığını izleyin; üçü de `Completed` olunca `Ctrl+C`.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; yinelenen satırlar çıkarıldı):**

```text
NAME           READY   STATUS              RESTARTS   AGE
report-2kpsd   0/1     ContainerCreating   0          0s
report-5kk6h   0/1     ContainerCreating   0          0s
report-5kk6h   1/1     Running             0          1s
report-2kpsd   1/1     Running             0          1s
report-2kpsd   0/1     Completed           0          7s
report-5kk6h   0/1     Completed           0          7s
report-vkfkl   0/1     Pending             0          0s
report-vkfkl   0/1     ContainerCreating   0          0s
report-vkfkl   1/1     Running             0          1s
report-vkfkl   0/1     Completed           0          7s
```

```bash
kubectl wait --for=condition=Complete job/report --timeout=60s
kubectl get job report
kubectl logs -l batch.kubernetes.io/job-name=report
```

**Açıklama:** `kubectl wait --for=condition=Complete` Job tamamlanana kadar bekler; betiklerde kullanışlıdır. `logs -l` label'a uyan bütün Pod'ların loglarını birlikte basar (varsayılan olarak her Pod'dan son 10 satır).

Beklenen: `job.batch/report condition met`, `COMPLETIONS 3/3` ve üç farklı Pod adıyla altı log satırı.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
job.batch/report condition met
NAME     STATUS     COMPLETIONS   DURATION   AGE
report   Complete   3/3           18s        25s
report-2kpsd rapor parcasi hazirliyor
report-2kpsd bitti
report-5kk6h rapor parcasi hazirliyor
report-5kk6h bitti
report-vkfkl rapor parcasi hazirliyor
report-vkfkl bitti
```

### Adım 3 — Başarısız iş ve `backoffLimit`

```bash
cat > fail-job.yaml <<'EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: fail
spec:
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: fail
        image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
        command: ["sh", "-c", "echo 'veritabanina baglanilamadi'; exit 1"]
EOF
kubectl apply -f fail-job.yaml
kubectl wait --for=condition=Failed job/fail --timeout=180s
kubectl get pods -l batch.kubernetes.io/job-name=fail
kubectl get job fail -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}{"\n"}'
```

**Açıklama:**

- Container her seferinde `exit 1` ile, yani hatayla biter.
- `restartPolicy: Never` olduğu için Job her denemede **yeni bir Pod** oluşturur. Denemeler arasında bekleme süresi giderek uzar; bu yüzden sonucun gelmesi yarım dakikadan uzun sürebilir.
- `backoffLimit: 2`: ilk deneme + 2 yeniden deneme = toplam 3 başarısız Pod, sonra Job `Failed` olur ve yeni Pod açmaz.
- `jsonpath` içindeki `[?(@.type=="Failed")]` bir süzgeçtir: `conditions` listesinden yalnızca türü `Failed` olanı seçer.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `wait` 33 saniye sürdü):**

```text
job.batch/fail condition met
NAME         READY   STATUS   RESTARTS   AGE
fail-bcnpp   0/1     Error    0          3s
fail-k8mtk   0/1     Error    0          23s
fail-ntlrk   0/1     Error    0          33s
BackoffLimitExceeded
```

```bash
kubectl logs -l batch.kubernetes.io/job-name=fail --prefix
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
[pod/fail-k8mtk/fail] veritabanina baglanilamadi
[pod/fail-ntlrk/fail] veritabanina baglanilamadi
[pod/fail-bcnpp/fail] veritabanina baglanilamadi
```

**Açıklama:** `--prefix` her log satırının başına hangi Pod'dan ve container'dan geldiğini yazar (`[pod/AD/CONTAINER]`). Üç denemenin de aynı hatayı verdiğini görürsünüz; sorun geçici değil, kalıcı. `backoffLimit` olmasaydı (varsayılan 6) cluster aynı hatayı daha uzun süre denemeye devam ederdi.

> **İpucu:** `restartPolicy: OnFailure` seçseydiniz Job yeni Pod açmak yerine **aynı Pod'un** container'ını yeniden başlatırdı (`RESTARTS` artardı). Logları ve hatalı Pod'ları ayrı ayrı incelemek için öğrenme aşamasında `Never` daha anlaşılırdır.

### Adım 4 — CronJob

```bash
cat > tick-cronjob.yaml <<'EOF'
apiVersion: batch/v1
kind: CronJob
metadata:
  name: tick
spec:
  schedule: "*/1 * * * *"
  timeZone: "Europe/Istanbul"
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 1
  concurrencyPolicy: Forbid
  jobTemplate:
    spec:
      backoffLimit: 1
      template:
        spec:
          restartPolicy: OnFailure
          containers:
          - name: tick
            image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
            command: ["sh", "-c", "echo \"tick: $(date '+%Y-%m-%d %H:%M:%S')\""]
EOF
kubectl apply -f tick-cronjob.yaml
kubectl get cronjob tick
```

**Açıklama:**

- `schedule: "*/1 * * * *"` her dakika demektir (ders notu 5.15'teki beş alan). Gerçek işlerde bu kadar sık bir zamanlama nadirdir; gözlemi hızlandırmak için seçilmiştir.
- `timeZone` zamanlamanın hangi saat dilimine göre yorumlanacağını belirler. Container içindeki `date` ise container'ın kendi saat dilimini (genellikle UTC) kullanır; iki saat farklı görünebilir.
- `successfulJobsHistoryLimit: 3` ve `failedJobsHistoryLimit: 1` saklanacak eski Job sayısıdır (bunlar varsayılan değerlerdir; burada açıkça yazılmıştır).
- `concurrencyPolicy: Forbid` bir önceki Job hâlâ çalışıyorsa yenisini başlatmaz; uzun süren işlerin üst üste binmesini engeller.
- `jobTemplate`, her seferinde oluşturulacak Job'un şablonudur; içi Adım 2'deki Job'un `spec`'i ile aynı yapıdadır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
cronjob.batch/tick created
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   False     0        <none>          0s
```

İlk çalışmayı bekleyin (en çok bir dakika, ilk dakika başında):

```bash
kubectl get jobs -w
```

**Açıklama:** CronJob'un ürettiği Job'ların adı `tick-` ile başlar ve zamanlanma anından türetilen bir sayıyla devam eder: bu sayı, zamanlanma anının Unix başlangıcından (1 Ocak 1970, UTC) bu yana geçen **dakika** sayısıdır. Aşağıdaki provada görülen `29945302`, 8 Aralık 2026 saat 11:22'ye (İstanbul; 08:22 UTC) karşılık gelir (`TZ=Europe/Istanbul date -d @$((29945302*60))` ile kontrol edebilirsiniz); her dakika bir artar. Sizin göreceğiniz sayı çalıştırdığınız ana göre farklıdır. İki `tick-...` Job'u gördükten sonra `Ctrl+C`.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; yinelenen `Running` satırları çıkarıldı):**

```text
NAME     STATUS     COMPLETIONS   DURATION   AGE
fail     Failed     0/1           33s        33s
hello    Complete   1/1           6s         79s
report   Complete   3/3           18s        59s
tick-29945302   Running    0/1                      0s
tick-29945302   SuccessCriteriaMet   0/1           3s         3s
tick-29945302   Complete             1/1           3s         3s
tick-29945303   Running              0/1                      0s
tick-29945303   SuccessCriteriaMet   0/1           3s         3s
tick-29945303   Complete             1/1           3s         3s
```

Listede önceki adımların Job'ları da görünür; `-w` yalnızca sonradan gelen değişiklikleri ekler.

```bash
kubectl logs -l batch.kubernetes.io/job-name --prefix | grep tick
kubectl get cronjob tick
```

**Açıklama:** `-l batch.kubernetes.io/job-name` (değersiz) "bu label'a sahip olan" bütün Pod'ları seçer. `LAST SCHEDULE` sütunu son çalışmanın ne kadar önce olduğunu gösterir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
[pod/tick-29945303-k8psj/tick] tick: 2026-12-08 08:23:00
[pod/tick-29945302-fsnrl/tick] tick: 2026-12-08 08:22:00
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   False     0        43s             2m20s
```

Saat farkına dikkat edin: Job `11:22`'de (İstanbul) zamanlandı, container içindeki `date` ise `08:22` yazdı, çünkü container UTC kullanır.

### Adım 5 — Elle tetikleme ve askıya alma

```bash
kubectl create job tick-manual --from=cronjob/tick
kubectl wait --for=condition=Complete job/tick-manual --timeout=60s
kubectl logs job/tick-manual
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
job.batch/tick-manual created
job.batch/tick-manual condition met
tick: 2026-12-08 08:23:58
```

**Açıklama:** `--from=cronjob/AD` CronJob'un `jobTemplate`'inden **hemen** bir Job oluşturur. Zamanlamayı beklemeden bir işi denemek veya bir raporu elle yeniden üretmek için kullanılır. `kubectl`, bu Job'a sahip olarak CronJob'u yazar (`ownerReferences`); yani `tick-manual` da CronJob'a aittir ve CronJob silinince onunla birlikte silinir. Kontrol edin:

```bash
kubectl get job tick-manual -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
CronJob/tick
```

Şimdi CronJob'u askıya alın:

```bash
kubectl patch cronjob tick -p '{"spec":{"suspend":true}}'
kubectl get cronjob tick
```

**Açıklama:** `kubectl patch` bir nesnenin yalnızca verilen alanlarını değiştirir; burada `spec.suspend` değerini `true` yaparsınız. Askıdaki CronJob yeni Job oluşturmaz; çalışan Job'lara dokunmaz. Bildirimsel yolda aynı şey dosyaya `suspend: true` yazıp `apply` etmektir. Dosyanızda `suspend` alanı hiç yok; `apply` yalnızca dosyada yönettiği alanları değiştirdiği için bu ayar bir sonraki `apply`'dan sonra da kalır (provada doğrulandı, aşağıdaki nota bakın). Yine de "cluster'da olan ile dosyada yazan farklı" durumu istenmez: kalıcı ayarları dosyada yapın.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
cronjob.batch/tick patched
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   True      1        1s              2m38s
```

Beklenen: `SUSPEND True`. `ACTIVE 1` görürseniz şaşırmayın: askıya almadan hemen önce başlamış bir Job hâlâ çalışıyordur; askıya alma ona dokunmaz. Bir dakika bekleyip `kubectl get jobs` ile yeni bir `tick-...` Job'u oluşmadığını doğrulayın.

> **Not:** Provada askıya almadan 70 saniye sonra yeni bir `tick-...` Job'u oluşmadı; tersine en eski `tick-...` Job'u listeden kayboldu. Bunun nedeni geçmiş sınırıdır (`successfulJobsHistoryLimit: 3`): `tick-manual` da CronJob'a ait olduğu için bu üç kişilik geçmişe sayılır ve yeni biten Job en eskisini dışarı iter. Ardından `kubectl apply -f tick-cronjob.yaml` çalıştırıldığında çıktı `cronjob.batch/tick unchanged` oldu ve `spec.suspend` `true` olarak kaldı: dosyada olmayan alanı `apply` geri almaz.

## Doğrulama

```bash
kubectl get job report -o jsonpath='{.status.conditions[?(@.type=="Complete")].status}{"\n"}'
kubectl get jobs -o name | grep -c 'tick-'
kubectl logs job/tick-manual
kubectl get cronjob tick -o jsonpath='{.spec.suspend}{"\n"}'
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
True
3
tick: 2026-12-08 08:23:58
true
```

| Kontrol | Beklenen |
|---|---|
| `report` Job'u tamamlandı | `True` |
| CronJob'un ürettiği Job sayısı (`tick-manual` dahil) | 2 veya daha fazla |
| Elle tetiklenen Job'un logu | `tick: 2026-...` biçiminde bir satır |
| CronJob askıda | `true` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `spec.template.spec.restartPolicy: Required value: valid values: "OnFailure", "Never"` | Job şablonunda `restartPolicy` yazılmadı veya `Always` yazıldı (1.37 her iki durumda bu metni verir) | `Never` veya `OnFailure` yazın |
| `error: resource mapping not found for name: "tick" ... no matches for kind "CronJob" in version "batch/v1beta1"` ve `ensure CRDs are installed first` | Eski bir örnekten kopyalandı; `batch/v1beta1` artık yok. İkinci satır yanıltıcıdır: CRD eksik değil, `apiVersion` eski | `apiVersion: batch/v1` |
| Job hiç bitmiyor, Pod `Running` kalıyor | Container'ın komutu sonlanmıyor (ör. sunucu süreci) | Job için biten bir komut kullanın; zaman sınırı için `activeDeadlineSeconds` |
| CronJob hiç Job üretmiyor | `suspend: true`, geçersiz zamanlama veya henüz zamanı gelmedi | `kubectl get cronjob` (`SUSPEND`, `LAST SCHEDULE`); `kubectl describe cronjob tick` |
| `spec.timeZone: Invalid value: "Europe/Istambul": unknown time zone Europe/Istambul` | Saat dilimi adı yanlış yazıldı | IANA adını kullanın: `Europe/Istanbul` |
| `kubectl logs job/...` → `No resources found` veya Pod bulunamadı | Eski Job'lar geçmiş sınırı nedeniyle silindi | `successfulJobsHistoryLimit` değerini artırın veya logu daha erken okuyun |
| Eski `Completed` Pod'lar birikiyor | Job'lar silinmiyor | `ttlSecondsAfterFinished` kullanın veya Job'u silin |
| `exceeded quota` (Sandbox) | Biten Pod'lar da kota sayımına girebilir | Eski Job'ları silin; CronJob'u askıya alın |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce context'i kontrol edin. CronJob'u silmeyi unutursanız her dakika yeni Pod üretmeye devam eder (askıya aldıysanız durur, ama yine silin).

```bash
kubectl config current-context
cd ~/m04/lab-04-07
kubectl delete -f tick-cronjob.yaml -f report-job.yaml -f fail-job.yaml --ignore-not-found
kubectl delete job hello tick-manual --ignore-not-found
kubectl get cronjobs,jobs,pods
```

**Açıklama:** CronJob silinince onun oluşturduğu Job'lar (ve Pod'ları) sahiplik zinciri sayesinde silinir; `--from=cronjob/tick` ile oluşturduğunuz `tick-manual` da CronJob'a ait olduğu için onlarla birlikte gider. İkinci satırdaki `tick-manual`, çöp toplama henüz bitmediyse veya Job'u farklı bir yolla oluşturduysanız diye bir güvenlik önlemidir; `--ignore-not-found` Job yoksa hata vermemesini sağlar. `hello` Adım 1'deki buyurgan Job'dur ve hiçbir nesneye ait değildir. İlk satırdaki `--ignore-not-found`, Challenge 1'i yaptıysanız gereklidir: `ttlSecondsAfterFinished` `report` Job'unu zaten silmiş olur ve bu bayrak olmadan `kubectl delete` `NotFound` hatası verir.

Beklenen: `No resources found in lab04 namespace.`

## Challenge

1. Adım 2'deki `report` Job'una `ttlSecondsAfterFinished: 30` ekleyin, yeniden çalıştırın ve Job'un tamamlandıktan yaklaşık 30 saniye sonra kendiliğinden silindiğini gösterin.
2. En çok 10 saniye sürmesine izin verilen ama 30 saniye `sleep` yapan bir Job yazın. Job hangi nedenle (`reason`) başarısız olur?
3. Her pazartesi 09:00'da (İstanbul saati) çalışan bir CronJob'un `schedule` ve `timeZone` alanlarını yazın; çalıştırmadan `kubectl apply --dry-run=server` ile doğrulayın.

**İpucu 1:** Ders notu 5.15'teki tablo.
**İpucu 2:** `kubectl explain job.spec.activeDeadlineSeconds`; sonucu Adım 3'teki `jsonpath` süzgeciyle okuyun.
**İpucu 3:** Beş alanın sırası: dakika, saat, ayın günü, ay, haftanın günü.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~6 dk, Adım 3 ~4 dk (bekleme süresinde `backoffLimit`'i anlatın), Adım 4–5 ~7 dk (CronJob beklemesinde cron ifadesi alıştırması yapın: "her gün 02:30?", "her 15 dakikada?").
- **Vurgu:** Deployment ile Job farkı: "bitmesi gereken iş" ve "çalışmaya devam etmesi gereken iş". Sınıfa sorun: "Bir veritabanı göçü (migration) için Deployment mı Job mu?"
- **M01 bağlantısı:** Linux `cron` ile CronJob karşılaştırması: sunucu kapanınca `cron` çalışmaz; CronJob cluster ayakta olduğu sürece çalışır ve her çalışmanın kaydı (Job, Pod, log) API'de görünür.
- **Takılma noktaları:** CronJob'un saat dilimi ile container saatinin farklı görünmesi; askıya almayı unutup Sandbox kotasını doldurmak; `logs job/AD` yalnızca tek Pod gösterir (paralel Job'larda `-l` kullanın).
- **RHEL 10 provası (2026-12-08):** Bütün adımlar ve üç challenge kopyala-yapıştır çalıştı. Sınıfta beklenecek iki şey: (1) `kubectl get jobs` `STATUS` sütununda kısa bir süre `SuccessCriteriaMet` görünür, sonra `Complete` olur; (2) Challenge 1'i yapan öğrencinin temizlikte `report` için `NotFound` almaması için temizlik komutuna `--ignore-not-found` eklendi.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0, 2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM (ENV-01 benzeri), rootless Podman 6.1.4, `kind` v0.33.0 |
| Ürün sürümleri | Kubernetes v1.37.0 (`kindest/node:v1.37.0`), `kubectl` v1.37.3, `ubi10/ubi-minimal:10.3` |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-07.md` dosyası yok) |
| Çözülen engeller | `Europe/Istanbul` saat dilimi node image'ında var (Job adı İstanbul saatine göre üretildi); Job durumları 1.37'de `SuccessCriteriaMet` → `Complete`; `Failed` koşulunun nedeni `BackoffLimitExceeded` (Adım 3) ve `DeadlineExceeded` (Challenge 2); `patch` sonrası `apply` `unchanged` der ve `suspend: true` kalır |
| Açık engeller | Developer Sandbox'ta kota davranışı denenmedi |

## Kaynaklar

- Job (`completions`, `parallelism`, `backoffLimit` varsayılan 6, `ttlSecondsAfterFinished`, `activeDeadlineSeconds`): <https://kubernetes.io/docs/concepts/workloads/controllers/job/> (2026-12-07)
- CronJob (zamanlama sözdizimi, `timeZone`, geçmiş sınırları 3/1, `concurrencyPolicy`, `suspend`): <https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/> (2026-12-07)
- `kubectl create job`, `kubectl wait`, `kubectl patch`: <https://kubernetes.io/docs/reference/kubectl/generated/> (2026-12-07)
- Önerilen ve iyi bilinen label'lar (`batch.kubernetes.io/job-name`): <https://kubernetes.io/docs/reference/labels-annotations-taints/> (2026-12-07)
