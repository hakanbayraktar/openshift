# LAB-08-06 — İlk Teşhis: Event, Log ve `oc debug`

Bu labda projenize çöken iki iş yükü kurulur ve her ikisini de ders notundaki beş adımlı teşhis sırasıyla incelersiniz: durum → event'ler → loglar → içeri bakma → `oc debug`. Birinci iş yükünün nedeni `oc logs --previous`'ta, ikincisininki ancak `oc debug` ile içeri bakınca ortaya çıkar. Bu labda arızaların nerede olduğu size **söylenir**; amaç yöntemi alışkanlık haline getirmektir. Kimsenin söylemediği arızalar LAB-08-07'dedir.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel kurulum ikincil) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir arızayı beş adımlı teşhis sırasıyla (durum, event'ler, loglar, içeri bakma, `oc debug`) **inceleyebileceksiniz**.
- `oc describe pod` çıktısında `State`, `Last State`, `Exit Code`, `Restart Count` ve `Events` alanlarını **yorumlayabileceksiniz**.
- `oc logs` ile `oc logs --previous` arasındaki farkı **açıklayabilecek**, çöken bir container'ın son sözlerini **okuyabileceksiniz**.
- Çöktüğü için `oc rsh` ile girilemeyen bir container'ın ortamını `oc debug` ile **inceleyebileceksiniz**.
- Kök nedeni bir cümleyle yazıp **tek bir değişiklikle** düzeltebilecek ve düzeltmeyi **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Hasta 1:** 10 dk · **Hasta 2:** 12 dk · **Teşhis notu:** 3 dk · **Temizlik:** 2 dk · Challenge (isteğe bağlı): 15 dk

## Ön Koşullar

- [ ] Ders notunun 5.9 ve 5.10 bölümlerini okudunuz.
- [ ] Projenizde `notes-api:latest` ImageStreamTag'i var (LAB-08-01 veya LAB-08-05'ten). Birinci iş yükü bu image'ı kullanır.
- [ ] Kurs reposu `~/openshift` dizininde ve güncel (`git -C ~/openshift pull`).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get istag notes-api:latest
ls ~/openshift/modules/M08-app-config-storage-troubleshooting/labs/files/lab-08-06/
```

**Açıklama:** `oc get istag notes-api:latest` ImageStreamTag'i gösterir (`istag` kısaltmasıdır). `NotFound` hatası alırsanız aşağıdaki hızlı kurulumu yapın.

**Örnek çıktı:**

```text
NAME               IMAGE REFERENCE                                                                    UPDATED
notes-api:latest   image-registry.openshift-image-registry.svc:5000/<PROJE>/notes-api@sha256:…        40 minutes ago
m08-diag-api.yaml  m08-diag-worker.yaml
```

**Hızlı kurulum (`notes-api:latest` yoksa):** Yalnızca image'ı build eder, uygulama kurmaz:

```bash
oc new-build python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
oc logs -f bc/notes-api
```

**Açıklama:** `oc new-build`, `oc new-app`'in yalnızca build kısmıdır: `BuildConfig` ve `ImageStream` oluşturur, Deployment oluşturmaz (M07). Build 2–5 dk sürer. Temizlikte bu nesneleri de sileceksiniz.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | `oc debug deployment/…` kendi projenizde bir Pod oluşturur; izin verilmesi beklenir (doğrulanmalı). İki iş yükünün kaynakları `LimitRange` ve kotaya sığar. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Kısıt yok. Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | GCP VM ile aynı. |

## Senaryo

Pazartesi sabahı ekip kanalına iki mesaj düşüyor: "Teşhis API'si açılmıyor" ve "Gece raporlarını üreten worker hiç çalışmadı". İkisi de hafta sonu birinin yaptığı küçük bir yapılandırma değişikliğinden sonra başlamış. Ekip lideri sizden "Pod'ları silip yeniden başlatmadan önce" ne olduğunu bulmanızı ve her biri için bir teşhis notu yazmanızı istiyor.

| Hasta | Ne yapıyor | Nerede arayacaksınız |
|---|---|---|
| `m08-diag-api` | `notes-api` image'ı, kendi ConfigMap'iyle | Loglar (`--previous`) |
| `m08-diag-worker` | Bir ConfigMap'teki Python betiğini çalıştıran worker | `oc debug` ile içeri bakma |

**Her adımda kullanacağınız teşhis sırası (ders notu 5.9):**

| Sıra | Soru | Komut |
|---|---|---|
| 1. Durum | Ne bozuk? | `oc get pods`, `oc status` |
| 2. Event'ler | Kubernetes ne denedi? | `oc describe pod AD`, `oc get events` |
| 3. Loglar | Uygulama ne söyledi? | `oc logs AD`, `oc logs AD --previous` |
| 4. İçeri bakma | Çalışan container'da ne var? | `oc rsh`, `oc exec` |
| 5. `oc debug` | Çöken container'ın ortamında ne var? | `oc debug deployment/AD` |

---

## Adımlar

### Adım 1 — Hastaları kurun

```bash
oc apply -f ~/openshift/modules/M08-app-config-storage-troubleshooting/labs/files/lab-08-06/
sleep 60
```

**Açıklama:** `oc apply -f DİZİN` dizindeki bütün YAML dosyalarını uygular. Her nesne `course-lab=lab-08-06` etiketini taşır; temizlik bu etiketle yapılır. Bir dakika beklemek, container'lara çökme fırsatı verir.

> **Not:** Bu labın başında dosyaları açıp okumayın; bir arıza bildirimi aldığınızda elinizde çoğu zaman kaynak YAML'ı olmaz, yalnızca cluster vardır. Lab bitince dosyaları okuyup bulduklarınızla karşılaştırın.

**Örnek çıktı:**

```text
configmap/m08-diag-api created
deployment.apps/m08-diag-api created
configmap/m08-diag-worker-script created
deployment.apps/m08-diag-worker created
```

### Adım 2 — Sıra 1: Durum

```bash
oc get pods -l course-lab=lab-08-06
oc status --suggest
```

**Açıklama:**

- `-l course-lab=lab-08-06`: Yalnızca bu labın Pod'larını gösterir.
- `oc status --suggest`: Projenin özetini ve OpenShift'in fark ettiği sorunları (ör. "crash-looping") öneri olarak yazar.

**Örnek çıktı:**

```text
NAME                               READY   STATUS             RESTARTS      AGE
m08-diag-api-6b8d9c7f5-x2k4p       0/1     CrashLoopBackOff   3 (25s ago)   62s
m08-diag-worker-7c9f6d8b4-q7m2n    0/1     CrashLoopBackOff   3 (20s ago)   62s
...
Errors:
  pod/m08-diag-api-6b8d9c7f5-x2k4p is crash-looping
...
```

**Yorum:** İkisi de `CrashLoopBackOff`: container başlıyor, çıkıyor, kubelet giderek artan aralıklarla yeniden deniyor. Bu bir belirtidir, neden değil. Pod adlarını bir sonraki adımlarda kullanmak için değişkenlere alın:

```bash
API_POD=$(oc get pods -l app=m08-diag-api -o jsonpath='{.items[0].metadata.name}')
WORKER_POD=$(oc get pods -l app=m08-diag-worker -o jsonpath='{.items[0].metadata.name}')
echo "$API_POD $WORKER_POD"
```

> **Uyarı:** Şu anda Pod'ları **silmeyin** ve Deployment'ı yeniden başlatmayın. Event'ler ve önceki container'ın logu kanıttır; silinen Pod bunları da götürür.

### Hasta 1 — `m08-diag-api`

#### Adım 3 — Sıra 2: Event'ler ve son durum

```bash
oc describe pod "$API_POD" | sed -n '/^Containers:/,/^Conditions:/p'
oc describe pod "$API_POD" | sed -n '/^Events:/,$p'
```

**Açıklama:** `oc describe pod` çıktısı uzundur; `sed -n '/A/,/B/p'` yalnızca `A` ile `B` satırları arasını yazdırır. Birinci komut container bölümünü, ikincisi en alttaki event'leri gösterir.

**Örnek çıktı (container bölümünden):**

```text
    State:          Waiting
      Reason:       CrashLoopBackOff
    Last State:     Terminated
      Reason:       Error
      Exit Code:    3
      Started:      Tue, 08 Dec 2026 13:02:11 +0300
      Finished:     Tue, 08 Dec 2026 13:02:13 +0300
    Ready:          False
    Restart Count:  4
    Environment Variables from:
      m08-diag-api  ConfigMap  Optional: false
```

**Örnek çıktı (Events):**

```text
  Normal   Pulled     40s (x5 over 2m)  kubelet  Container image "image-registry.openshift-image-registry.svc:5000/…/notes-api@sha256:…" already present on machine
  Normal   Created    40s (x5 over 2m)  kubelet  Created container: m08-diag-api
  Normal   Started    40s (x5 over 2m)  kubelet  Started container m08-diag-api
  Warning  BackOff    10s (x9 over 2m)  kubelet  Back-off restarting failed container m08-diag-api in pod m08-diag-api-6b8d9c7f5-x2k4p_<PROJE>(…)
```

**Okuma:**

- `Last State: Terminated`, `Reason: Error`, `Exit Code: 3`: Container kendisi çıktı, `OOMKilled` değil, kubelet öldürmedi. Çıkış kodu `3`, ders notu 5.10'daki tabloya göre `notes-api`'de "gunicorn işçisi başlatılamadı" demektir.
- `Started` ile `Finished` arasında iki saniye var: uygulama açılışta düşüyor.
- Event'lerde image çekme sorunu yok (`Pulled`, `Created`, `Started` normal); probe hatası da yok. Demek ki neden uygulamanın kendisinde. Sıradaki yer loglar.
- `Environment Variables from: m08-diag-api ConfigMap`: Uygulama yapılandırmasını bir ConfigMap'ten alıyor. Aklınızda tutun.

#### Adım 4 — Sıra 3: Loglar (şimdiki ve önceki)

```bash
oc logs "$API_POD"
oc logs "$API_POD" --previous
```

**Açıklama:**

- `oc logs AD`: **Şimdiki** container'ın logu. `CrashLoopBackOff`'ta şimdiki container ya bekliyordur ya da yeni başlamıştır; çıktı boş veya yarım olabilir.
- `oc logs AD --previous` (`-p`): **Bir önceki**, yani çöken container'ın logu. Çöken bir uygulamanın son sözleri buradadır.

**Örnek çıktı (`--previous`):**

```text
[2026-12-08 10:02:11 +0000] [1] [INFO] Starting gunicorn 27.0.1
[2026-12-08 10:02:11 +0000] [1] [INFO] Listening at: http://0.0.0.0:8080 (1)
[2026-12-08 10:02:11 +0000] [1] [INFO] Using worker: gthread
[2026-12-08 10:02:11 +0000] [7] [INFO] Booting worker with pid: 7
[2026-12-08 10:02:12 +0000] [7] [ERROR] Exception in worker process
Traceback (most recent call last):
  ...
notes_api.config.ConfigError: LOG_LEVEL must be one of DEBUG, INFO, WARNING, ERROR, got 'VERBOSE'
[2026-12-08 10:02:12 +0000] [7] [INFO] Worker exiting (pid: 7)
[2026-12-08 10:02:13 +0000] [1] [ERROR] Worker (pid:7) exited with code 3
[2026-12-08 10:02:13 +0000] [1] [ERROR] Shutting down: Master
[2026-12-08 10:02:13 +0000] [1] [ERROR] Reason: Worker failed to boot.
```

**Okuma:** Yığın izinin (traceback) **son satırı** asıl hatadır: `LOG_LEVEL` değeri `VERBOSE` ve uygulama yalnızca `DEBUG, INFO, WARNING, ERROR` kabul ediyor. Kalan satırlar bu hatanın sonucudur: işçi başlatılamadı, gunicorn kapandı, çıkış kodu 3.

Değerin nereden geldiğini doğrulayın:

```bash
oc set env deployment/m08-diag-api --list
oc get deployment m08-diag-api -o jsonpath='{.spec.template.spec.containers[0].envFrom}{"\n"}'
oc get configmap m08-diag-api -o yaml
```

**Örnek çıktı (ilk iki komut):**

```text
# deployments/m08-diag-api, container m08-diag-api
[{"configMapRef":{"name":"m08-diag-api"}}]
```

**Okuma:** `oc set env --list` yalnızca container'ın `env` listesindeki değişkenleri yazar; `envFrom` ile toplu gelenleri **hiç göstermez**. Burada yalnızca başlık satırı çıktı, yani "değişken yok" sanabilirsiniz. Gerçek kaynak `envFrom`'dadır (ikinci komut veya Adım 3'teki `Environment Variables from:` satırı); değerleri ConfigMap'in kendisinde görürsünüz: `LOG_LEVEL: VERBOSE`.

**Kök neden (bir cümle):** "`m08-diag-api`, ConfigMap'teki `LOG_LEVEL` değeri geçersiz (`VERBOSE`) olduğu için açılışta yapılandırma hatasıyla çıkıyor."

#### Adım 5 — Düzeltin ve doğrulayın

```bash
oc set data configmap/m08-diag-api LOG_LEVEL=INFO
oc rollout restart deployment/m08-diag-api
oc rollout status deployment/m08-diag-api --timeout=120s
oc get pods -l app=m08-diag-api
oc logs deployment/m08-diag-api | grep 'starting on'
```

**Açıklama:**

- `oc set data configmap/m08-diag-api LOG_LEVEL=INFO`: Tek bir değişiklik, kök nedenin kendisi.
- `oc rollout restart`: Değer ortam değişkeni olarak okunur (ders notu 5.1.3). Kubelet değişkenleri her container başlatılışında ConfigMap'ten yeniden ürettiği için `CrashLoopBackOff`'ta bekleyen container bir sonraki denemesinde yeni değeri **okur** (Kubernetes kaynak kodundan doğrulandı). Ama back-off süresi 5 dakikaya kadar uzayabilir; `restart` bütün Pod'larda sonucu hemen ve kesin olarak verir.
- Son komut uygulamanın açılış satırını arar. Bu satırı gunicorn değil uygulamanın kendisi yazar; biçimi `tarih saat,milisaniye DÜZEY kaydedici: ileti` şeklindedir (gunicorn'un kendi satırları ise Adım 4'teki gibi `[tarih] [pid] [DÜZEY]` biçimindedir).

**Örnek çıktı:**

```text
configmap/m08-diag-api data updated
deployment.apps/m08-diag-api restarted
deployment "m08-diag-api" successfully rolled out
NAME                            READY   STATUS    RESTARTS   AGE
m08-diag-api-58c7d9f6b4-v8n2k   1/1     Running   0          20s
2026-12-08 10:09:41,512 INFO notes_api: notes-api v1 (env=diag) starting on m08-diag-api-58c7d9f6b4-v8n2k; storage: in-memory (data is lost on restart and not shared between replicas)
```

**Doğrulama:** `1/1 Running`, `RESTARTS` 0; bir dakika sonra hâlâ 0.

> **Not:** Sınıfa (veya kendinize) soru: "Adım 2'deki uyarıyı dinlemeyip Pod'u silseydiniz ne olurdu?" Yeni Pod aynı ConfigMap'le aynı hatayı verirdi; sildiğiniz şey yalnızca event'ler ve önceki log olurdu.

### Hasta 2 — `m08-diag-worker`

#### Adım 6 — Sıra 1–3: Durum, event'ler, loglar

```bash
oc describe pod "$WORKER_POD" | sed -n '/^Containers:/,/^Conditions:/p'
oc logs "$WORKER_POD" --previous
```

**Örnek çıktı:**

```text
    Command:
      python3
      /opt/worker/worker.py
    State:          Waiting
      Reason:       CrashLoopBackOff
    Last State:     Terminated
      Reason:       Error
      Exit Code:    2
    ...
    Mounts:
      /opt/app-scripts from worker-script (ro)
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-… (ro)
python3: can't open file '/opt/worker/worker.py': [Errno 2] No such file or directory
```

**Okuma:** Container `python3 /opt/worker/worker.py` komutunu çalıştırıyor ve Python bu dosyayı bulamıyor (çıkış kodu 2). Log tek satır ve nedeni söylüyor ama **neden** dosyanın orada olmadığını söylemiyor. Dosya nerede? Bunu görmek için container'ın içine bakmanız gerekir.

#### Adım 7 — Sıra 4: İçeri bakmayı deneyin

```bash
oc rsh "$WORKER_POD"
```

**Açıklama:** `oc rsh` çalışan bir container'da kabuk açar. Bu container ise iki saniye bile çalışmıyor.

**Örnek çıktı:**

```text
error: unable to upgrade connection: container not found ("m08-diag-worker")
```

(Mesaj, denediğiniz andaki duruma göre değişir; container o an bekliyorsa bağlantı kurulamaz, yeni başlamışsa kabuk açılır ve hemen kapanır.) `oc rsh` ve `oc exec` çöken bir container'da güvenilir değildir.

#### Adım 8 — Sıra 5: `oc debug`

```bash
oc debug deployment/m08-diag-worker
```

**Açıklama:** `oc debug`, Deployment'ın Pod şablonundan bir **kopya Pod** başlatır: aynı image, aynı ortam değişkenleri, aynı volume'ler; ama container'ın komutu bir kabukla (`/bin/sh`) değiştirilir ve probe'lar kaldırılır. Uygulama başlamadığı için çökmez; siz de onun tam ortamında dolaşırsınız.

**Örnek çıktı:**

```text
Starting pod/m08-diag-worker-debug-7k2xq, command was: python3 /opt/worker/worker.py
Pod IP: 10.217.0.104
If you don't see a command prompt, try pressing enter.
sh-5.1$
```

İlk satır, normalde çalışacak komutu da yazar. Kabukta şu komutları sırayla çalıştırın:

```bash
id
ls -l /opt/worker
ls -l /opt/app-scripts
python3 /opt/app-scripts/worker.py
```

**Açıklama:**

- `id`: Hangi kullanıcıyla çalıştığınızı gösterir: OpenShift'in atadığı rastgele UID (M07).
- `ls -l /opt/worker`: Komutun aradığı dizin.
- `ls -l /opt/app-scripts`: ConfigMap'in gerçekten bağlandığı dizin (Adım 6'daki `Mounts` satırı).
- `python3 /opt/app-scripts/worker.py`: Betiği doğru yoldan elle çalıştırır; düzeltmeden önce hipotezinizi sınar.

**Örnek çıktı:**

```text
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
ls: cannot access '/opt/worker': No such file or directory
total 0
lrwxrwxrwx. 1 root 1000680000 16 Dec  8 10:12 worker.py -> ..data/worker.py
m08-diag-worker started; listening on :8080
m08-diag-worker heartbeat
```

**Okuma:** `/opt/worker` diye bir dizin yok; betik `/opt/app-scripts/worker.py` olarak bağlanmış ve oradan çalıştırınca sorunsuz başlıyor. `->  ..data/worker.py` bağlantısı, ConfigMap volume'lerinin güncellenebilmek için kullandığı yapıdır (ders notu 5.1.3).

Betiği `Ctrl+C` ile durdurun ve kabuktan çıkın:

```bash
exit
```

**Örnek çıktı:**

```text
Removing debug pod ...
```

**Kök neden (bir cümle):** "`m08-diag-worker`'ın betiği içeren ConfigMap volume'ü `/opt/app-scripts`'e bağlanmış, komut ise betiği `/opt/worker`'da arıyor."

> **İpucu:** Kabuk açmadan tek bir komut da çalıştırabilirsiniz: `oc debug deployment/m08-diag-worker -- ls -l /opt/app-scripts`. Komut bitince kopya Pod silinir.

#### Adım 9 — Düzeltin ve doğrulayın

İki doğru çözüm var: ya komutu `/opt/app-scripts/worker.py`'ye çevirmek ya da volume'ü komutun beklediği yere bağlamak. Bu labda komutu değil bağlama noktasını düzeltirsiniz: komut ekibin belgelerinde `/opt/worker` olarak geçiyor.

```bash
oc set volume deployment/m08-diag-worker
oc set volume deployment/m08-diag-worker --add --overwrite --name=worker-script --mount-path=/opt/worker
oc rollout status deployment/m08-diag-worker --timeout=120s
oc get pods -l app=m08-diag-worker
oc logs deployment/m08-diag-worker --tail=3
```

**Açıklama:**

- `oc set volume deployment/AD` (başka seçenek olmadan): Deployment'taki volume'leri ve bağlama noktalarını listeler; volume'ün adını (`worker-script`) buradan alırsınız.
- `--add --overwrite --name=worker-script --mount-path=/opt/worker`: Var olan `worker-script` volume'ünün kaynağını (ConfigMap) korur, yalnızca bağlama noktasını değiştirir. `--overwrite` olmadan komut "volume already exists" hatası verir.
- `oc logs … --tail=3`: Logun son üç satırı. Worker açılışta bir satır yazar, ilk `heartbeat` satırını ise açılıştan **30 saniye sonra** yazar. Rollout biter bitmez çalıştırırsanız yalnızca açılış satırını görürsünüz; 30 saniye sonra tekrar çalıştırın.

**Örnek çıktı:**

```text
Deployment m08-diag-worker
  configMap/m08-diag-worker-script as worker-script
    mounted at /opt/app-scripts
deployment.apps/m08-diag-worker volume updated
deployment "m08-diag-worker" successfully rolled out
NAME                               READY   STATUS    RESTARTS   AGE
m08-diag-worker-5f8b7c6d9-p3w8r    1/1     Running   0          15s
m08-diag-worker started; listening on :8080
```

(İlk satırdaki başlığın biçimi kaynak koda göre `Tür Ad`'dır; tür alanı boş gelebilir. Canlıda görülen biçimi `field-notes.md`'ye yazın.)

**Doğrulama:** `1/1 Running`, `RESTARTS` 0, logda açılış satırı; 30 saniye sonra `oc logs deployment/m08-diag-worker --tail=3` en az bir `m08-diag-worker heartbeat` satırı gösterir.

### Adım 10 — Console karşılıkları ve teşhis notu

Aynı bilgilerin Console'da nerede olduğunu bir kez görün (Developer veya birleşik görünümde **Topology** → iş yükü → Pod):

| Sıra | Console'da |
|---|---|
| 1. Durum | Topology'de Pod halkasının rengi; Pod listesi (`Status`, `Restarts`) |
| 2. Event'ler | Pod → **Events** sekmesi |
| 3. Loglar | Pod → **Logs** sekmesi (önceki container'ın logu için sekmedeki seçenekler; doğrulanmalı) |
| 4. İçeri bakma | Pod → **Terminal** sekmesi (yalnızca çalışan container) |
| 5. `oc debug` | Console'da birebir karşılığı yok; CLI kullanın |

Sonra iki hasta için teşhis notunuzu `~/m08/teshis-notu.md` dosyasına (veya `field-notes.md`'ye) yazın:

| Alan | `m08-diag-api` | `m08-diag-worker` |
|---|---|---|
| Belirti | | |
| Kullandığım komutlar (sırasıyla) | | |
| Kanıt (ilgili tek satır) | | |
| Kök neden (bir cümle) | | |
| Tek değişiklik | | |
| Doğrulama | | |

Son olarak `files/lab-08-06/` altındaki iki YAML dosyasını açın ve bulduklarınızla karşılaştırın.

### Adım 11 — (İsteğe bağlı) Kanıtı toplu almak: `oc adm inspect`

```bash
oc adm inspect ns/$(oc project -q) --dest-dir="$HOME/m08/inspect-diag"
find "$HOME/m08/inspect-diag" -maxdepth 4 | head -30
```

**Açıklama:**

- `oc adm inspect ns/PROJE`: Projenin (ad alanının) kaynaklarını, Pod YAML'larını, event'lerini ve container loglarını bir dizine toplar; bir arızayı başka bir ekibe veya desteğe iletirken kullanılır. `$(oc project -q)` etkin projenin adını yerine koyar.
- Neden `deployment/m08-diag-worker` değil? Tek bir Deployment'ı inceletirseniz `oc adm inspect` **yalnızca o Deployment'ın YAML'ını** yazar; Pod'ları, logları ve event'leri toplamaz (ilişkili nesneleri yalnızca ClusterOperator gibi `status.relatedObjects` alanı olan nesnelerde izler). Teşhis kanıtı için ad alanını inceletin.
- `--dest-dir`: Çıktının yazılacağı dizin.
- `edit` rolündeki bir kullanıcıyla bazı kaynaklar için yetki uyarısı görebilirsiniz; hangilerinde göründüğü canlıda doğrulanmadı. Gördüklerinizi `field-notes.md`'ye yazın.

> **Uyarı:** `oc adm inspect` Secret'ların `data` değerlerini dökümden çıkarır. Ama Deployment ve Pod YAML'larındaki **düz `env` değerleri** (`value:` ile yazılmış bir parola veya token), ConfigMap içerikleri ve uygulama logları olduğu gibi kalır ve sır içerebilir. Paylaşmadan önce dizini inceleyin; işiniz bitince silin: `rm -rf ~/m08/inspect-diag`.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Hasta 1 | `oc get pods -l app=m08-diag-api` | `1/1 Running`, `RESTARTS` 0 |
| Hasta 1 kök neden | `oc get configmap m08-diag-api -o jsonpath='{.data.LOG_LEVEL}'` | `INFO` (veya geçerli başka bir değer) |
| Hasta 2 | `oc get pods -l app=m08-diag-worker` | `1/1 Running`, `RESTARTS` 0 |
| Hasta 2 kök neden | `oc set volume deployment/m08-diag-worker` | `mounted at /opt/worker` |
| Yöntem | Teşhis notu (Adım 10) | Her hasta için altı alan dolu; kök neden bir cümle |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Adım 1'den sonra `m08-diag-api` `ImagePullBackOff` / `InvalidImageName` | Projede `notes-api:latest` ImageStreamTag'i yok; image tetikleyicisi image'ı dolduramadı | Ön koşuldaki hızlı kurulum; build bitince Pod kendiliğinden düzelir |
| `oc logs --previous`: `previous terminated container … not found` | Container henüz bir kez bile çökmedi veya Pod yeni oluşturuldu | 30 sn bekleyip tekrar deneyin; Pod'u silmediğinizden emin olun |
| `oc logs` boş | Şimdiki container yeni başladı | `--previous` |
| Adım 5'ten sonra hâlâ `CrashLoopBackOff` | ConfigMap'te başka geçersiz değer veya `oc rollout restart` yapılmadı | `oc logs --previous` ile yeni hatayı okuyun |
| `oc debug`: `Forbidden` veya Pod oluşmuyor | Projede Pod oluşturma izni ya da kota yok | `oc auth can-i create pods`; `oc describe quota` |
| `oc debug` kabuğu açılmıyor, `If you don't see a command prompt` sonrası bekliyor | Kabuk açıldı ama istem görünmedi | Enter'a basın |
| `oc set volume`: `volume 'worker-script' already exists. Use --overwrite to replace` | `--overwrite` unutuldu | Komutu `--overwrite` ile tekrarlayın |
| `oc set volume` yeni bir `emptyDir` volume'ü ekledi | `--name` yanlış yazıldı | `oc set volume deployment/m08-diag-worker`; yanlış volume'ü `--remove --name=…` ile kaldırın |

## Temizlik

```bash
oc delete all,configmap -l course-lab=lab-08-06
oc get all,configmap -l course-lab=lab-08-06
rm -rf ~/m08/inspect-diag
```

**Açıklama:** `all` Deployment, ReplicaSet, Pod ve Service'i kapsar; ConfigMap `all`'a dahil olmadığı için ayrıca yazılır. Son `oc get` `No resources found` döndürmelidir.

Ön koşuldaki hızlı kurulumla yalnızca build yaptıysanız ve modülü burada bırakıyorsanız:

```bash
oc delete buildconfig,imagestream -l build=notes-api
```

> **Not:** `oc new-build` nesnelerine `build=notes-api` etiketini koyar (`openshift/oc` kaynağından doğrulandı; isterseniz `oc get bc,is --show-labels` ile görün). LAB-08-05'ten gelen kurulumu kullandıysanız onu LAB-08-05'in Temizlik bölümüyle kaldırın; LAB-08-07 bu nesnelere ihtiyaç duymaz.

**Temizliği doğrulama:** `oc get pods -l course-lab=lab-08-06` → `No resources found`.

## Challenge

1. **Yalnızca Console ile:** `oc set env deployment/m08-diag-api FAULT_MODE=crash` ile üçüncü bir arıza üretin (bu sefer nedeni biliyorsunuz). Teşhisi CLI'ı kapatıp yalnızca Console ile yapın: Topology'den Pod'a, oradan Events ve Logs sekmelerine. Önceki container'ın logunu Console'da nasıl gördünüz? CLI'a göre neyi daha kolay, neyi daha zor buldunuz? Sonra `FAULT_MODE-` ile geri alın.
2. **Yavaş açılış mı, arıza mı?** `oc set env deployment/m08-diag-api STARTUP_DELAY_SECONDS=90` ile yavaş açılan bir sürüm yayınlayın. Pod ne kadar süre `0/1` kalıyor, `RESTARTS` artıyor mu? Event'lerde ne görüyorsunuz? Bunun bir arıza olmadığını hangi kanıtla söylersiniz? Bu Deployment'ın probe'ları neye bakıyor (`oc describe deployment`)?
3. **Hatayı canlı görmek:** Hasta 1'i yeniden bozun (`oc set data configmap/m08-diag-api LOG_LEVEL=TRACE` ve `oc rollout restart`). Bu kez `oc debug deployment/m08-diag-api` kabuğunda uygulamanın modülünü elle içe aktararak (`python3 -c 'import wsgi'`, çalışma dizini `/opt/app-root/src`) aynı hatayı yığın iziyle doğrudan görün. Bu yöntem hangi durumda `--previous`'tan daha kullanışlıdır? Sonra düzeltin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Demo bağlantısı:** Bu labdan önce `demo-script.md` D4'ü (`oc debug` ile eksik dosyayı göstermek) yapın, ama farklı bir iş yüküyle; Hasta 2'nin çözümünü sınıfta göstermeyin.
- **Süre dağılımı:** Adım 1–2 4 dk; Hasta 1 10 dk; Hasta 2 12 dk; Adım 10 4 dk. Adım 11 isteğe bağlı.
- **En önemli alışkanlık:** Adım 2'deki uyarı. Öğrencilerin refleksi Pod'u silmektir; ilk beş dakikada birinin sildiğini görürseniz sınıfa gösterin: "Şimdi `--previous` ne diyor?"
- **En çok takılınan yer:** Adım 4'te `--previous` olmadan boş log görüp "log yok" demek; Adım 8'de `oc debug` kabuğunun içinde olduklarını unutup cluster komutları çalıştırmak (kabukta `oc` yok). Kabuktan çıkınca kopya Pod'un silindiğini gösterin.
- **Vurgulanacak noktalar:** (1) Önce oku, sonra değiştir. (2) Yığın izinin son satırı. (3) `oc debug` uygulamayı değil ortamı başlatır. (4) Tek değişiklik, sonra doğrulama.
- **Sınıfa sorular:** "Çıkış kodu 3 ile 137'yi nasıl ayırırsınız?" "Hasta 2'de komutu mu değiştirirdiniz, bağlama noktasını mı? Neden?" (İkisi de doğru; ekip sözleşmesine göre seçilir.)
- **Hazırlık:** `files/lab-08-06/` manifest'leri ve `notes-api:latest` ön koşulu. LAB-08-05'i bitirmemiş öğrenciler için hızlı kurulum build'ini (2–5 dk) derse girerken başlatmalarını söyleyin.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `apps/v1` `Deployment`; `v1` `ConfigMap`; `notes-api:latest` (S2I, `python:3.12-ubi9`); `registry.access.redhat.com/ubi9/python-312:9.9`; `oc` 4.22 |
| Kanıt | — (`evidence/LAB-08-06/` henüz yok) |
| Statik kontrol | `oc debug` davranışı (komutun `/bin/sh` ile değişmesi, probe'ların ve etiketlerin kaldırılması, `--` ile tek komut, çıkışta Pod'un silinmesi) ve `oc set volume --add --overwrite` ile yalnızca bağlama noktasının değişmesi `openshift/oc` `release-4.22` kaynağından; `notes-api`'nin geçersiz `LOG_LEVEL` hata metni ve çıkış kodu `notes-app` kaynak kodundan; `ubi9/python-312:9.9` etiketinin varlığı Red Hat kataloğundan (2026-12-08) doğrulandı |
| Açık engeller | `files/lab-08-06/m08-diag-api.yaml` ve `m08-diag-worker.yaml` yazıldı ve statik olarak denetlendi; kümede henüz uygulanmadı. Bütün çıktılar örnektir. Kaynaktan kapatılanlar: `oc status --suggest`'in "is crash-looping" metni; bekleyen container'ın düzeltilmiş ConfigMap'i bir sonraki denemede okuması (kubelet); `oc new-build` etiketi `build=<ad>`; `oc adm inspect`'in tek nesnede yalnızca YAML yazması. Canlıda doğrulanmalı: `oc rsh` hata metni; Console'da önceki container logunun nasıl seçildiği; `oc adm inspect ns/…`'nin `edit` rolüyle hangi kaynaklarda uyarı verdiği; `oc set volume` liste başlığının biçimi; Sandbox'ta `oc debug` |

## Kaynaklar

- Uygulama sorunlarını teşhis etme: `openshift/openshift-docs`, `enterprise-4.22`, `support/troubleshooting/investigating-pod-issues.adoc` — 2026-12-08
- `oc debug`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/debug/debug.go> — 2026-12-08
- `oc set volume`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/volume.go> — 2026-12-08
- `oc adm inspect`: `openshift/openshift-docs`, `enterprise-4.22`, `support/gathering-cluster-data.adoc`; davranış <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/admin/inspect/resource.go>, `namespace.go`, `secret.go` — 2026-12-08
- Kubelet'in ortam değişkenlerini her container başlatılışında yeniden üretmesi: <https://github.com/kubernetes/kubernetes/blob/release-1.35/pkg/kubelet/kubelet_pods.go> — 2026-12-08
- `oc status --suggest` metni: <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/graph/kubegraph/analysis/pod.go> — 2026-12-08
- Pod yaşam döngüsü ve container durumları: <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/> — 2026-12-08
- `notes-app` hata davranışı: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 10
