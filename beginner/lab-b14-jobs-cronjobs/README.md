# B14 — Job ve CronJob

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `registry.access.redhat.com/ubi10/ubi-minimal:10.3` | Yok |

## Amaç

- Bir kez çalışıp biten işleri Job ile çalıştırmak.
- `completions` ve `parallelism` ile işi birden çok Pod'a bölmek.
- Başarısız bir işin `backoffLimit` sonunda nasıl durduğunu görmek.
- Zamanlanmış işleri CronJob ile kurmak, elle tetiklemek ve askıya almak.
- Takılan bir işi `activeDeadlineSeconds` ile süre sınırına bağlamak.
- `restartPolicy: OnFailure` ile `Never` arasındaki farkı görmek.
- Üst üste binen CronJob çalışmalarını `concurrencyPolicy: Forbid` ile önlemek.

## Ön Koşullar

- B04 ve B05 tamamlanmış olmalı (Pod, Deployment, `oc logs`).

## Mimari ve Çalışma Modeli

Deployment Pod'ları sürekli çalışır halde tutar. Job ise Pod'un işini bitirip `0` koduyla çıkmasını bekler; istenen sayıda başarılı Pod olunca tamamlanır. CronJob, verilen zamanlamaya göre her seferinde yeni bir Job oluşturur.

```mermaid
flowchart LR
    C["CronJob tick<br/>*/1 * * * *"] -->|her dakika| J1["Job tick-29951160"]
    C --> J2["Job tick-29951161"]
    C --> J3["Job tick-29951162"]
    J3 --> P["Pod<br/>Completed"]
    M["oc create job --from"] -.-> JM["Job tick-manual"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/beginner/lab-b14-jobs-cronjobs
```

```bash
oc new-project b14-jobs
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. İlk Job

```bash
oc create job hello --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sh -c 'echo Hello from a Job; sleep 3; echo done'
```

`--` sonrası container'ın çalıştıracağı komuttur.

```bash
oc wait --for=condition=Complete job/hello --timeout=180s
```

Job bitene kadar bekler. Image ilk kez indiriliyorsa biraz sürebilir.

```bash
oc get job hello
```

Beklenen:

```text
NAME    STATUS     COMPLETIONS   DURATION   AGE
hello   Complete   1/1           7s         7s
```

```bash
oc get pods -l batch.kubernetes.io/job-name=hello
```

Beklenen:

```text
NAME          READY   STATUS      RESTARTS   AGE
hello-m6j47   0/1     Completed   0          7s
```

Pod silinmez, `Completed` durumunda kalır; böylece logunu okuyabilirsiniz.

```bash
oc logs job/hello
```

Beklenen:

```text
Hello from a Job
done
```

### 3. İşi Pod'lara Bölme

```bash
cat starter/report-job.yaml
```

- `completions: 3`: Job, 3 Pod başarıyla bitince tamamlanır.
- `parallelism: 2`: Aynı anda en fazla 2 Pod çalışır.
- `restartPolicy: Never`: Hata olursa container yeniden başlatılmaz, yerine yeni Pod açılır.

```bash
oc apply -f starter/report-job.yaml
```

```bash
oc get pods -l batch.kubernetes.io/job-name=report
```

Beklenen:

```text
NAME           READY   STATUS    RESTARTS   AGE
report-9dbl6   1/1     Running   0          4s
report-tsj5n   1/1     Running   0          4s
```

İlk iki Pod birlikte çalışıyor; üçüncüsü bunlardan biri bitince açılır.

```bash
oc wait --for=condition=Complete job/report --timeout=120s
```

```bash
oc get pods -l batch.kubernetes.io/job-name=report
```

Beklenen:

```text
NAME           READY   STATUS      RESTARTS   AGE
report-9dbl6   0/1     Completed   0          17s
report-np5ds   0/1     Completed   0          8s
report-tsj5n   0/1     Completed   0          17s
```

`report-np5ds` 9 saniye sonra açıldı.

```bash
oc logs -l batch.kubernetes.io/job-name=report
```

Beklenen:

```text
report-9dbl6 started
report-9dbl6 done
report-np5ds started
report-np5ds done
report-tsj5n started
report-tsj5n done
```

### 4. Başarısız Job

```bash
cat starter/fail-job.yaml
```

Komut bir mesaj yazıp `exit 1` ile çıkıyor. `backoffLimit: 2`: iki yeniden denemeden sonra vazgeç.

```bash
oc apply -f starter/fail-job.yaml
```

```bash
oc wait --for=condition=Failed job/fail --timeout=180s
```

```bash
oc get pods -l batch.kubernetes.io/job-name=fail
```

Beklenen:

```text
NAME         READY   STATUS   RESTARTS   AGE
fail-hdgx9   0/1     Error    0          35s
fail-pr2n2   0/1     Error    0          4s
fail-srdgq   0/1     Error    0          24s
```

Bir ilk deneme ve iki yeniden deneme: 3 Pod. Denemeler arasındaki bekleme her seferinde uzar (10 s, 20 s).

```bash
oc describe job fail | sed -n '/Events:/,$p'
```

Beklenen:

```text
Events:
  Type     Reason                Age   From            Message
  ----     ------                ----  ----            -------
  Normal   SuccessfulCreate      35s   job-controller  Created pod: fail-hdgx9
  Normal   SuccessfulCreate      24s   job-controller  Created pod: fail-srdgq
  Normal   SuccessfulCreate      4s    job-controller  Created pod: fail-pr2n2
  Warning  BackoffLimitExceeded  0s    job-controller  Job has reached the specified backoff limit
```

```bash
oc logs fail-hdgx9
```

Pod adını kendi çıktınızdan alın. Beklenen:

```text
cannot connect to database
```

### 5. Takılan İş: activeDeadlineSeconds

Gece yedeği bir kilidi beklerken takılırsa hata vermez, saatlerce kaynak tutarak bekler. `backoffLimit` burada işe yaramaz, çünkü Pod hiç çıkmaz. Çözüm, Job'a toplam süre sınırı koymaktır:

```bash
cat starter/stuck-job.yaml
```

- `sleep 600`: Kilit bekleyen yedeği taklit eder.
- `activeDeadlineSeconds: 20`: Job, denemeler dahil en fazla 20 saniye çalışabilir.

```bash
oc apply -f starter/stuck-job.yaml
```

```bash
oc wait --for=condition=Failed job/stuck --timeout=120s
```

Yaklaşık 50 saniye sürer.

```bash
oc get job stuck
```

Beklenen:

```text
NAME    STATUS   COMPLETIONS   DURATION   AGE
stuck   Failed   0/1           51s        51s
```

```bash
oc get job stuck -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}{"\n"}'
```

`-o jsonpath`: Çıktıdan yalnız istenen alanı seçer; burada `Failed` koşulunun nedenini. Beklenen:

```text
DeadlineExceeded
```

```bash
oc get pods -l batch.kubernetes.io/job-name=stuck
```

Beklenen:

```text
No resources found in b14-jobs namespace.
```

4. adımdaki Pod'lar duruyordu; bu Pod silindi.

```bash
oc describe job stuck | sed -n '/Events:/,$p'
```

Beklenen:

```text
Events:
  Type     Reason            Age   From            Message
  ----     ------            ----  ----            -------
  Normal   SuccessfulCreate  73s   job-controller  Created pod: stuck-mjmbn
  Normal   SuccessfulDelete  54s   job-controller  Deleted pod: stuck-mjmbn
  Warning  DeadlineExceeded  23s   job-controller  Job was active longer than specified deadline
```

Pod, açıldıktan yaklaşık 20 saniye sonra silindi. Job, Pod tamamen kapanana kadar bekledi ve yaklaşık 50. saniyede `Failed` oldu. `backoffLimit: 2` olduğu hâlde yeniden deneme yapılmadı: Süre sınırı dolunca deneme hakkı kalsa bile Job durur.

```bash
oc logs job/stuck
```

Beklenen:

```text
error: timed out waiting for the condition
```

Pod silindiği için okunacak log yok; `oc` bir süre Pod bekler ve vazgeçer. Süre sınırı koyduğunuz işlerde logları Pod dışına (merkezi log sistemine) gönderin.

### 6. OnFailure ile Never Farkı

4. adımda `restartPolicy: Never` kullandınız: Her denemede yeni Pod açıldı ve üç Pod'un logu da okunabilir kaldı. Aynı işi `OnFailure` ile çalıştırın:

```bash
cat starter/fail-onfailure-job.yaml
```

Tek fark `restartPolicy: OnFailure`: Hata olunca aynı Pod içinde container yeniden başlatılır.

```bash
oc apply -f starter/fail-onfailure-job.yaml
```

```bash
oc get pods -l batch.kubernetes.io/job-name=fail-onfailure -w
```

Beklenen (kısaltılmış):

```text
NAME                   READY   STATUS        RESTARTS      AGE
fail-onfailure-5krtb   0/1     Error         1 (6s ago)    13s
fail-onfailure-5krtb   1/1     Terminating   2 (15s ago)   23s
```

Tek Pod var, `RESTARTS` 1'e, sonra 2'ye çıkıyor. `backoffLimit: 2` bu kez container yeniden başlatmalarını saydı; sınır dolunca Pod silindi. `Ctrl+C` ile çıkın.

```bash
oc get job fail-onfailure
```

Beklenen:

```text
NAME             STATUS   COMPLETIONS   DURATION   AGE
fail-onfailure   Failed   0/1           34s        34s
```

Pod silinmeden hemen önce bakarsanız `STATUS` kısa bir süre `FailureTarget` görünür: Job başarısız sayıldı, Pod'un kapanması bekleniyor.

```bash
oc logs job/fail-onfailure
```

Beklenen:

```text
error: timed out waiting for the condition
```

Bu kez de okunacak log yok; 5. adımdaki gibi `oc` bir süre bekleyip vazgeçti. Hatanın nedeni Pod'la birlikte gitti. Bir işin neden çöktüğünü ararken `restartPolicy: Never` kullanın; her deneme ayrı Pod olarak kalır.

### 7. CronJob

```bash
cat starter/tick-cronjob.yaml
```

- `schedule: "*/1 * * * *"`: cron biçimi (dakika, saat, gün, ay, haftanın günü); her dakika.
- `timeZone`: Zamanlamanın hangi saat dilimine göre yorumlanacağı.
- `concurrencyPolicy: Forbid`: Önceki çalışma bitmediyse yenisini başlatma.
- `successfulJobsHistoryLimit: 3`: Başarılı Job'lardan yalnız son 3'ünü tut.

```bash
oc apply -f starter/tick-cronjob.yaml
```

```bash
oc get cronjob tick
```

Beklenen:

```text
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   False     0        <none>          0s
```

Dört dakika kadar bekleyin, sonra:

```bash
oc get jobs
```

Beklenen (kısaltılmış; `stuck` ve `fail-onfailure` da listede `Failed` olarak görünür):

```text
NAME            STATUS     COMPLETIONS   DURATION   AGE
fail            Failed     0/1           5m23s      5m23s
hello           Complete   1/1           7s         5m47s
report          Complete   3/3           17s        5m40s
tick-29951160   Complete   1/1           4s         2m10s
tick-29951161   Complete   1/1           3s         70s
tick-29951162   Complete   1/1           3s         10s
```

- Job adındaki sayı, çalışmanın planlandığı an (1970'ten bu yana geçen dakika).
- Dört çalışma oldu ama 3 `tick` Job'u kaldı: en eskisi `successfulJobsHistoryLimit` yüzünden silindi.

```bash
oc logs job/tick-29951162
```

Job adını kendi çıktınızdan alın. Beklenen:

```text
tick: 2026-12-12 10:02:01
```

Saat UTC'dir: `timeZone` yalnız zamanlamayı etkiler, container'ın saat dilimini değiştirmez.

### 8. Elle Tetikleme ve Askıya Alma

```bash
oc create job tick-manual --from=cronjob/tick
```

CronJob'un şablonuyla hemen bir Job açar. Zamanlamayı beklemeden işi denemek için kullanılır.

```bash
oc wait --for=condition=Complete job/tick-manual --timeout=60s
```

```bash
oc logs job/tick-manual
```

Beklenen:

```text
tick: 2026-12-12 10:02:11
```

```bash
oc patch cronjob tick -p '{"spec":{"suspend":true}}'
```

```bash
oc get cronjob tick
```

Beklenen:

```text
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   True      0        13s             4m39s
```

`SUSPEND True`: Yeni Job açılmaz; mevcut Job'lar ve geçmiş yerinde kalır. Devam ettirmek için aynı komutu `false` ile çalıştırın.

### 9. Üst Üste Binen Çalışmalar: concurrencyPolicy

Gece `pg_dump` yedeği beklenenden uzun sürerse, bir sonraki çalışma öncekinin üstüne başlayabilir: İki döküm aynı anda veritabanını yorar ve aynı dosyaya yazar. Bunu bilerek oluşturun. Bu adım yaklaşık 5-6 dakika sürer.

```bash
cat starter/slow-cronjob.yaml
```

- `schedule: "*/1 * * * *"`: Her dakika.
- `sleep 150`: Her çalışma 2,5 dakika sürer, yani aralıktan uzun.
- `concurrencyPolicy: Allow`: Varsayılan değer; önceki çalışma sürse de yenisi başlar.

```bash
oc apply -f starter/slow-cronjob.yaml
```

```bash
oc get cronjob slow -w
```

Beklenen (kısaltılmış):

```text
NAME   SCHEDULE      TIMEZONE   SUSPEND   ACTIVE   LAST SCHEDULE   AGE
slow   */1 * * * *   <none>     False     1        9s              20s
slow   */1 * * * *   <none>     False     2        9s              80s
slow   */1 * * * *   <none>     False     3        10s             2m21s
```

`ACTIVE` 1'den 2'ye, sonra 3'e çıktı: Aynı anda üç çalışma var. Yaklaşık 4 dakika izleyip `Ctrl+C` ile çıkın.

```bash
oc get jobs
```

Beklenen (kısaltılmış, `slow` satırları):

```text
NAME            STATUS     COMPLETIONS   DURATION   AGE
slow-29951683   Complete   1/1           2m34s      2m51s
slow-29951684   Running    0/1           111s       111s
slow-29951685   Running    0/1           51s        51s
```

İki `slow` Job'u aynı anda `Running`. Şimdi üst üste binmeyi yasaklayın:

```bash
oc patch cronjob slow -p '{"spec":{"concurrencyPolicy":"Forbid"}}'
```

```bash
oc get cronjob slow -w
```

Beklenen (kısaltılmış):

```text
NAME   SCHEDULE      TIMEZONE   SUSPEND   ACTIVE   LAST SCHEDULE   AGE
slow   */1 * * * *   <none>     False     2        71s             4m22s
slow   */1 * * * *   <none>     False     1        112s            5m3s
slow   */1 * * * *   <none>     False     1        52s             6m3s
```

`Forbid` çalışan Job'ları durdurmaz; onlar bitince `ACTIVE` 1'e iner ve öyle kalır. Bir çalışma sürerken gelen zamanlar atlanır, yenisi ancak önceki bitince başlar. `Ctrl+C` ile çıkın. 7. adımdaki `tick` CronJob'u en baştan `Forbid` kullanıyordu; veritabanı yedeği gibi işlerde varsayılan `Allow`'u bırakmayın.

```bash
oc delete cronjob slow
```

CronJob ile birlikte `slow-...` Job'ları ve Pod'ları da silinir.

### 10. Aynısı Web Console'da

Console'da sol menüden **Workloads → Jobs**'u açın (Project: `b14-jobs`):

![Job listesi](images/01-console-jobs.png)

1. `fail`: **Completions** `0 of 1`. Üç deneme de başarısız oldu, Job durdu (4. adım).
2. `report`: `3 of 3`, **Type** `Fixed completion count`. `completions: 3` olan Job (3. adım).

Sol menüden **Workloads → CronJobs → tick**'i açın ve sağ üstten **Actions**'a tıklayın:

![tick CronJob'ı](images/02-console-cronjob.png)

1. **Start Job**: `oc create job tick-manual --from=cronjob/tick` karşılığı. CronJob şablonundan hemen bir Job oluşturur.
2. **Schedule**, **Suspend** ve **Concurrency policy**: `starter/tick-cronjob.yaml`'daki alanlar. `Suspend: True` olunca yeni Job oluşmaz (8. adım).

### 11. Kendiniz Deneyin

1. "Her gece 02:30'da İstanbul saatiyle çalışan, üst üste binmeyen, 30 dakikada bitmezse öldürülen ve son 7 başarılı çalışmayı tutan" bir CronJob için gereken alanları YAML olarak yazın. `oc apply --dry-run=server -f <dosya>` ile kümeye göndermeden kontrol edin. Gerçek bir `pg_dump` CronJob'u için `projects/p03-notes-operations` projesine bakın.
2. `report` Job'unu `completions: 6` ve `parallelism: 3` ile yeni bir adla çalıştırın. Aynı anda en fazla kaç Pod gördünüz, Job ne kadar sürdü?
3. `hello` Job'una benzer bir Job'a `ttlSecondsAfterFinished: 30` ekleyin. Job bittikten bir dakika sonra `oc get jobs` ve `oc get pods` ne gösteriyor?

## Temizlik

```bash
oc delete project b14-jobs
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete cronjob/tick cronjob/slow job/hello job/report job/fail job/stuck job/fail-onfailure job/tick-manual --ignore-not-found
```

CronJob silinince onun açtığı `tick-...` ve `slow-...` Job'ları ve Pod'ları da silinir.
