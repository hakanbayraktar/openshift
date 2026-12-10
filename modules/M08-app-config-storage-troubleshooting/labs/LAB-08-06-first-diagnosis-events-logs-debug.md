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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01, LAB-08-05'in Kustomize kurulumundan sonra; Adım 1'in komutları aynı görüntüde, image özeti kısaltıldı, ev dizini `/home/kullaniciadi` olarak gizlendi):**

![LAB-08-06 ön kontrol ve Adım 1](images/LAB-08-06-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `notes-api:latest` ImageStreamTag'i var (LAB-08-05'in build'i).
2. **2 numaralı çerçeve** — (Adım 1) Dört nesne oluştu: iki ConfigMap, iki Deployment.

**Hızlı kurulum (`notes-api:latest` yoksa):** Yalnızca image'ı build eder, uygulama kurmaz:

```bash
oc new-build python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
oc logs -f bc/notes-api
oc set image-lookup notes-api
```

**Açıklama:** `oc new-build`, `oc new-app`'in yalnızca build kısmıdır: `BuildConfig` ve `ImageStream` oluşturur, Deployment oluşturmaz (M07). Build 2–5 dk sürer (provada ENV-01'de 1 dk; `git`'siz VM'de iki `warning: Cannot … git` uyarısı çıkar, build yine çalışır). `oc set image-lookup notes-api`, ImageStream'in `lookupPolicy.local` alanını `true` yapar: projedeki Pod'lar kısa `notes-api:latest` adını Docker Hub'da değil bu ImageStream'de arar. LAB-08-05'in Kustomize/Helm ImageStream'i bu ayarla gelir; `oc new-build` koymaz (provada görüldü). LAB-08-01'deki `oc new-app` ImageStream'inde de ayar kapalı olabilir (doğrulanmadı); `notes-api:latest`'i LAB-08-01'den alıyorsanız `oc set image-lookup notes-api`'yi bir kez siz de çalıştırın, zararsızdır. Bu satırı atlarsanız Adım 1'den sonra fazladan bir `ImagePullBackOff` Pod'u görürsünüz (Sık Karşılaşılan Hatalar). Temizlikte bu nesneleri de sileceksiniz.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | `oc debug deployment/…` kendi projenizde bir Pod oluşturur; izin verilmesi beklenir (doğrulanmalı). İki iş yükünün kaynakları `LimitRange` ve kotaya sığar. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Kısıt yok. Adım 1–9, 11, Doğrulama, Temizlik ve Challenge 3 GCP VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). Adım 10 (Console) Mac tarayıcısından G.6 tüneliyle `kubeadmin` oturumunda prova edildi (4 görüntü). |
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

### Adım 2 — Sıra 1: Durum

```bash
oc get pods -l course-lab=lab-08-06
oc status --suggest
```

**Açıklama:**

- `-l course-lab=lab-08-06`: Yalnızca bu labın Pod'larını gösterir.
- `oc status --suggest`: Projenin özetini ve OpenShift'in fark ettiği sorunları (ör. "crash-looping") öneri olarak yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc status` çıktısının bu labla ilgisiz bölümleri kısaltıldı; sonunda aşağıdaki değişken komutları):**

![LAB-08-06 Adım 2: iki hasta CrashLoopBackOff, oc status --suggest](images/LAB-08-06-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki Pod da `0/1 CrashLoopBackOff`, `RESTARTS` artıyor.
2. **2 numaralı çerçeve** — `oc status --suggest` sorunu fark etti: `is crash-looping`. Hemen altında `oc logs … -c …` önerisi var; Adım 4'te bunu yapacaksınız.
3. **3 numaralı çerçeve** — Aynı metin, root olarak çalışamayan image'lar için genel bir öneri de ekler: `oc adm policy add-scc-to-user anyuid …`. **Bunu uygulamayın.** Bu öneri, `oc status`'un her çöken Pod için yazdığı kalıp bir metindir; nedenin güvenlik kısıtı olduğunu göstermez. Komut bir cluster yöneticisi yetkisi ister ve projenin bütün Pod'larının root olarak çalışmasına izin vererek güvenliği zayıflatır. Bu iki hastanın hiçbiri root istemiyor; nedeni ilerleyen adımlarda bulacaksınız.

Çıktının başındaki `DeploymentConfig is deprecated` uyarısı OpenShift 5.0'da `oc status` ve `oc get all` komutlarında her seferinde görünür; bu labla ilgisi yoktur.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; container kimliği ve image özeti kısaltıldı):**

![LAB-08-06 Adım 3: container bölümü, Exit Code 3](images/LAB-08-06-adim-3a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `State: Waiting / CrashLoopBackOff`; `Last State: Terminated`, `Reason: Error`, `Exit Code: 3`; `Started` ve `Finished` aynı saniyede.
2. **2 numaralı çerçeve** — `Environment Variables from: m08-diag-api ConfigMap`.

![LAB-08-06 Adım 3: event'ler](images/LAB-08-06-adim-3b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İlk denemede bir `Startup probe failed: … connection refused` event'i: süreç portu dinlemeye başlamadan öldüğü için probe bağlanamadı. Bu bir **sonuçtur**, neden değil.
2. **2 numaralı çerçeve** — `Back-off restarting failed container`: kubelet yeniden denemeyi erteliyor.

`Pulling` / `Successfully pulled` satırları her yeniden başlatmada tekrar eder: bu Deployment'ın image'ı `:latest` etiketiyle tanımlandığı için çekme politikası `Always`'tır ve kubelet image'ı her seferinde iç registry'den yeniden ister (yaklaşık 130–150 ms). Image çekme **başarılı**; sorun orada değil.

**Okuma:**

- `Last State: Terminated`, `Reason: Error`, `Exit Code: 3`: Container kendisi çıktı, `OOMKilled` değil, kubelet öldürmedi. Çıkış kodu `3`, ders notu 5.10'daki tabloya göre `notes-api`'de "gunicorn işçisi başlatılamadı" demektir.
- `Started` ile `Finished` aynı saniyede (en fazla bir iki saniye): uygulama açılışta düşüyor.
- Event'lerde image çekme sorunu yok (`Pulled`, `Created`, `Started` normal). Tek probe event'i, süreç ölürken oluşan `Startup probe failed: … connection refused`; liveness veya readiness hatası yok, `OOMKilled` yok. Demek ki neden uygulamanın kendisinde. Sıradaki yer loglar.
- `Environment Variables from: m08-diag-api ConfigMap`: Uygulama yapılandırmasını bir ConfigMap'ten alıyor. Aklınızda tutun.

#### Adım 4 — Sıra 3: Loglar (şimdiki ve önceki)

```bash
oc logs "$API_POD"
oc logs "$API_POD" --previous
```

**Açıklama:**

- `oc logs AD`: **Şimdiki** container'ın logu. `CrashLoopBackOff`'ta şimdiki container ya bekliyordur ya da yeni başlamıştır; çıktı boş veya yarım olabilir.
- `oc logs AD --previous` (`-p`): **Bir önceki**, yani çöken container'ın logu. Çöken bir uygulamanın son sözleri buradadır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; yığın izinin ortası kısaltıldı):**

![LAB-08-06 Adım 4: oc logs --previous, ConfigError](images/LAB-08-06-adim-4a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Asıl hata: `notes_api.config.ConfigError: LOG_LEVEL must be one of DEBUG, INFO, WARNING, ERROR, got 'VERBOSE'`. Uygulama aynı iletiyi bir satır altında bir kez daha yazar.
2. **2 numaralı çerçeve** — Sonuç: `Worker (pid:9) exited with code 3.`, gunicorn kapanıyor.

> **Not (prova gözlemi):** Provada `oc logs "$API_POD"` (şimdiki container) da aynı çöküş logunu gösterdi: container `CrashLoopBackOff`'ta beklerken "şimdiki" container, son çöken container'dır. Siz bir yeniden başlatmanın ortasına denk gelirseniz şimdiki log boş veya yarım olabilir; `--previous` her durumda bir önceki tam çöküşü gösterir.

**Okuma:** Yığın izinin (traceback) **son satırı** asıl hatadır: `LOG_LEVEL` değeri `VERBOSE` ve uygulama yalnızca `DEBUG, INFO, WARNING, ERROR` kabul ediyor. Kalan satırlar bu hatanın sonucudur: işçi başlatılamadı, gunicorn kapandı, çıkış kodu 3.

Değerin nereden geldiğini doğrulayın:

```bash
oc set env deployment/m08-diag-api --list
oc get deployment m08-diag-api -o jsonpath='{.spec.template.spec.containers[0].envFrom}{"\n"}'
oc get configmap m08-diag-api -o yaml
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ConfigMap YAML'ı tam):**

![LAB-08-06 Adım 4: değer envFrom ile ConfigMap'ten geliyor](images/LAB-08-06-adim-4b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `oc set env --list` yalnızca başlık satırını yazdı.
2. **2 numaralı çerçeve** — Değişkenler `envFrom` ile `m08-diag-api` ConfigMap'inden geliyor.
3. **3 numaralı çerçeve** — Kanıt: `LOG_LEVEL: VERBOSE`.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; sonuna 30 sn sonraki `oc get pods` eklendi):**

![LAB-08-06 Adım 5: düzeltme ve doğrulama](images/LAB-08-06-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Yeni Pod `1/1 Running`, `RESTARTS` 0 (eski Pod `Terminating`).
2. **2 numaralı çerçeve** — Uygulamanın kendi açılış satırı: `… INFO notes_api: notes-api v1 (env=diag) starting on …; storage: in-memory …`.
3. **3 numaralı çerçeve** — 30 saniye sonra hâlâ `1/1`, `RESTARTS` 0.

**Doğrulama:** `1/1 Running`, `RESTARTS` 0; bir dakika sonra hâlâ 0.

> **Not:** Sınıfa (veya kendinize) soru: "Adım 2'deki uyarıyı dinlemeyip Pod'u silseydiniz ne olurdu?" Yeni Pod aynı ConfigMap'le aynı hatayı verirdi; sildiğiniz şey yalnızca event'ler ve önceki log olurdu.

### Hasta 2 — `m08-diag-worker`

#### Adım 6 — Sıra 1–3: Durum, event'ler, loglar

```bash
oc describe pod "$WORKER_POD" | sed -n '/^Containers:/,/^Conditions:/p'
oc logs "$WORKER_POD" --previous
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; container kimliği ve image özeti kısaltıldı):**

![LAB-08-06 Adım 6: worker'ın komutu, çıkış kodu 2, bağlama noktası](images/LAB-08-06-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Komut: `python3 /opt/worker/worker.py`.
2. **2 numaralı çerçeve** — `Exit Code: 2`.
3. **3 numaralı çerçeve** — ConfigMap volume'ü (`worker-script`) `/opt/app-scripts`'e bağlanmış.
4. **4 numaralı çerçeve** — Önceki container'ın tek log satırı: `python3: can't open file '/opt/worker/worker.py': [Errno 2] No such file or directory`.

**Okuma:** Container `python3 /opt/worker/worker.py` komutunu çalıştırıyor ve Python bu dosyayı bulamıyor (çıkış kodu 2). Log tek satır ve nedeni söylüyor ama **neden** dosyanın orada olmadığını söylemiyor. Dosya nerede? Bunu görmek için container'ın içine bakmanız gerekir.

#### Adım 7 — Sıra 4: İçeri bakmayı deneyin

```bash
oc rsh "$WORKER_POD"
```

**Açıklama:** `oc rsh` çalışan bir container'da kabuk açar. Bu container ise iki saniye bile çalışmıyor.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; komut 7 sn arayla iki kez denendi):**

![LAB-08-06 Adım 7: oc rsh çöken container'a bağlanamıyor](images/LAB-08-06-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — İki denemede de `error: unable to upgrade connection: container not found ("m08-diag-worker")`.

(Mesaj, denediğiniz andaki duruma göre değişir; container o an bekliyorsa bağlantı kurulamaz, yeni başlamışsa kabuk açılır ve hemen kapanır.) `oc rsh` ve `oc exec` çöken bir container'da güvenilir değildir.

#### Adım 8 — Sıra 5: `oc debug`

```bash
oc debug deployment/m08-diag-worker
```

**Açıklama:** `oc debug`, Deployment'ın Pod şablonundan bir **kopya Pod** başlatır: aynı image, aynı ortam değişkenleri, aynı volume'ler; ama container'ın komutu bir kabukla (`/bin/sh`) değiştirilir ve probe'lar kaldırılır. Uygulama başlamadığı için çökmez; siz de onun tam ortamında dolaşırsınız.

Kopya Pod açılınca ilk satır, normalde çalışacak komutu da yazar. Kabukta şu komutları sırayla çalıştırın:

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

**Okuma:** `/opt/worker` diye bir dizin yok; betik `/opt/app-scripts/worker.py` olarak bağlanmış ve oradan çalıştırınca sorunsuz başlıyor. `->  ..data/worker.py` bağlantısı, ConfigMap volume'lerinin güncellenebilmek için kullandığı yapıdır (ders notu 5.1.3).

Betiği `Ctrl+C` ile durdurun ve kabuktan çıkın:

```bash
exit
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; yukarıdaki `oc debug`, dört komut ve `exit` aynı oturumda; komutlar sırasıyla gönderilen girdilerdir, terminal yankısı kayda düşmediği için istem satırlarına sonradan yazıldı):**

![LAB-08-06 Adım 8: oc debug ile worker'ın ortamı](images/LAB-08-06-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Kopya Pod başladı; normalde çalışacak komut: `python3 /opt/worker/worker.py`.
2. **2 numaralı çerçeve** — `oc` bu sürümde oturumdaki her şeyin container loguna kaydedileceğini hatırlatır: debug kabuğuna parola veya token yazmayın.
3. **3 numaralı çerçeve** — `/opt/worker` diye bir dizin yok.
4. **4 numaralı çerçeve** — Betik `/opt/app-scripts/worker.py` olarak bağlı (`..data/worker.py` bağlantısı).
5. **5 numaralı çerçeve** — Doğru yoldan elle çalıştırınca betik açılıyor ve `heartbeat` yazıyor. `Ctrl+C` sonrası görünen `KeyboardInterrupt` yığın izi normaldir.

İstem satırı bu image'da `((app-root) ) sh-5.1$` biçimindedir (Python sanal ortamının adı başa eklenir). `exit` sonrası görünen `Session ended, resume using …` satırını dikkate almayın: kopya Pod zaten silindi (`Removing debug pod ...`).

**Kök neden (bir cümle):** "`m08-diag-worker`'ın betiği içeren ConfigMap volume'ü `/opt/app-scripts`'e bağlanmış, komut ise betiği `/opt/worker`'da arıyor."

> **İpucu:** Kabuk açmadan tek bir komut da çalıştırabilirsiniz: `oc debug deployment/m08-diag-worker -- ls -l /opt/app-scripts`. Komut bitince kopya Pod silinir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; İpucu'daki komut):**

![LAB-08-06 Adım 8: oc debug ile tek komut](images/LAB-08-06-adim-8-ipucu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Komutun çıktısı ve hemen ardından `Removing debug pod ...`: kabuk açılmadı, kopya Pod iş bitince silindi.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; provada 30 sn beklenip log yeniden okundu ve sonunda liste komutu tekrarlandı):**

![LAB-08-06 Adım 9: bağlama noktası düzeltildi](images/LAB-08-06-adim-9.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Liste başlığı ` m08-diag-worker`: tür alanı boş geliyor, yalnızca ad yazılıyor (başta bir boşlukla).
2. **2 numaralı çerçeve** — Önce: `mounted at /opt/app-scripts`.
3. **3 numaralı çerçeve** — Yeni Pod `1/1 Running`, `RESTARTS` 0. İlk `oc logs deployment/…` komutu `Found 2 pods, using pod/…` yazdı: eski Pod henüz kapanıyordu; `oc` yeni Pod'u seçti.
4. **4 numaralı çerçeve** — 30 saniye sonra `m08-diag-worker heartbeat`.
5. **5 ve 6 numaralı çerçeveler** — Sonra: `mounted at /opt/worker`.

**Doğrulama:** `1/1 Running`, `RESTARTS` 0, logda açılış satırı; 30 saniye sonra `oc logs deployment/m08-diag-worker --tail=3` en az bir `m08-diag-worker heartbeat` satırı gösterir.

### Adım 10 — Console karşılıkları ve teşhis notu

Aynı bilgilerin Console'da nerede olduğunu bir kez görün (Developer veya birleşik görünümde **Topology** → iş yükü → Pod):

| Sıra | Console'da |
|---|---|
| 1. Durum | Topology'de Pod halkasının rengi; Pod listesi (`Status`, `Restarts`) |
| 2. Event'ler | Pod → **Events** sekmesi |
| 3. Loglar | Pod → **Logs** sekmesi; önceki container'ın logu için sağ üstteki **Current log** listesinden **Previous log** (`oc logs --previous`) |
| 4. İçeri bakma | Pod → **Terminal** sekmesi (yalnızca çalışan container) |
| 5. `oc debug` | Console'da birebir karşılığı yok; CLI kullanın |

**Console'da (OpenShift Local 5.0.0, crc-host, 2026-12-10, `kubeadmin` ile; iki hasta kurulu ve düzeltilmemiş haldeyken):**

![LAB-08-06 Adım 10: lab08-notes projesinin Topology görünümü](images/LAB-08-06-konsol-01-topology.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Project: lab08-notes`: Hastaların kurulu olduğu proje (ENV-00'da kendi `<KULLANICI>-dev` projeniz).
2. **2 numaralı çerçeve** — `m08-diag-worker`: Dairenin halkası **kırmızı**, Pod çalışmıyor. Halka rengi teşhis sırasının 1. adımıdır (`oc get pods`'taki `STATUS`).
3. **3 numaralı çerçeve** — `m08-diag-api`: Bu halka da kırmızı. Köşedeki yeşil onay işareti build'in başarılı olduğunu söyler: image sorunsuz üretildi, sorun çalışma anında.

![LAB-08-06 Adım 10: m08-diag-api panelinde Pod durumu](images/LAB-08-06-konsol-02-panel.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Pods**: Pod `CrashLoopBackOff`. Pod adına tıklayınca Pod sayfası açılır; aşağıdaki **Events** ve **Logs** sekmeleri oradadır.
2. **2 numaralı çerçeve** — **Builds**: `notes-api` BuildConfig'i ve `Build #1 was complete`. Build tamam; demek ki image'da değil, yapılandırmada arayacaksınız.

![LAB-08-06 Adım 10: Pod Events sekmesi](images/LAB-08-06-konsol-03-events.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Events** sekmesi: `oc describe pod` altındaki Events bölümünün Console karşılığı; yeni event'ler canlı akar (**Streaming events...**).
2. **2 numaralı çerçeve** — `Pulling image ...` ve `14 times in the last 42 minutes`: Her yeniden başlatmada image yeniden çekilir. Console aynı event'leri tek kartta sayar.
3. **3 numaralı çerçeve** — `Back-off restarting failed container m08-diag-api ...`: Bu, `CrashLoopBackOff`'un nedeni değil sonucudur. Nedeni loglarda arayacaksınız.

![LAB-08-06 Adım 10: Pod Logs sekmesi ve Previous log seçeneği](images/LAB-08-06-konsol-04-logs.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — **Logs** sekmesi: `oc logs AD` karşılığı. Mor bant `53 lines - Log stream ended.` der; container yine durdu.
2. **2 numaralı çerçeve** — Kök nedeni söyleyen satır: `ConfigError: LOG_LEVEL must be one of DEBUG, INFO, WARNING, ERROR, got 'VERBOSE'`. Adım 4'te CLI ile bulduğunuz satırın aynısıdır.
3. **3 numaralı çerçeve** — **Current log / Previous log**: Önceki (çökmüş) container'ın logu için **Previous log**'u seçin; `oc logs AD --previous` karşılığıdır.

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
- `edit`/`admin` rolündeki bir kullanıcıyla bazı kaynaklar için yetki hatası görürsünüz. ENV-01 provasında (`developer`, proje yöneticisi) üç kaynak listelenemedi: `egressfirewalls.k8s.ovn.org`, `egressqoses.k8s.ovn.org` ve `servicemonitors.monitoring.coreos.com`. Komut yine de veriyi yazar (`Wrote inspect data to …`), ama sonunda `error: inspection completed with the errors occurred while gathering data` ile sıfırdan farklı bir çıkış koduyla biter. Bu hata, toplanan kanıtın işe yaramadığı anlamına gelmez.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; hata satırı kısaltıldı, ev dizini `/home/kullaniciadi` olarak gizlendi):**

![LAB-08-06 Adım 11: oc adm inspect ve dizin yapısı](images/LAB-08-06-adim-11.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Yetki hataları; dizin yine de yazıldı.
2. **2 numaralı çerçeve** — Dökümde `core/secrets.yaml` dosyası da var. Her Pod için ayrıca YAML ile `current.log`, `previous.log` dosyaları yazılır. (Provada dosyaların içeriği açılmadı.)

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
| Adım 1'den sonra **iki** `m08-diag-api` Pod'u var: biri `CrashLoopBackOff`, diğeri `ImagePullBackOff`; ikincisinin event'inde `Failed to pull image "notes-api:latest": … reading manifest latest in docker.io/library/notes-api: requested access to the resource is denied` | Hızlı kurulumda `oc set image-lookup notes-api` atlandı. Deployment ilk oluşturulduğunda Pod `notes-api:latest` adıyla açılır ve bu ad Docker Hub'da aranır; tetikleyici image'ı hemen doldurup ikinci bir ReplicaSet açar, ama yeni Pod hazır olmadığı için eski Pod kapatılmaz (provada iki kez görüldü) | `oc set image-lookup notes-api`, sonra Temizlik'in ilk komutuyla silip Adım 1'i tekrarlayın. Ya da teşhise `CrashLoopBackOff` Pod'uyla devam edin; Adım 5'teki düzeltmeden sonra eski Pod kendiliğinden kapanır |
| `oc status --suggest` `oc adm policy add-scc-to-user anyuid …` öneriyor | Her çöken Pod için yazılan kalıp metin (provada görüldü); neden SCC değil | Uygulamayın; Adım 3–4'teki gibi event ve loglara bakın |
| `oc adm inspect` `error: inspection completed with the errors …` ile bitiyor | `developer` bazı kaynakları listeleyemiyor (`egressfirewalls`, `egressqoses`, `servicemonitors`) | Beklenen durum; dizin yine de yazıldı |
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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; Doğrulama tablosunun iki komutu ve Temizlik; Challenge 3'ten hemen sonra çalıştırıldı):**

![LAB-08-06 Doğrulama ve Temizlik](images/LAB-08-06-dogrulama-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `m08-diag-api` `1/1 Running`, `RESTARTS` 0 (yanındaki `Terminating` Pod, Challenge 3'ün geri alınmasından kalan eski Pod'dur).
2. **2 numaralı çerçeve** — ConfigMap'teki değer `INFO`.
3. **3 numaralı çerçeve** — Temizlik sonrası `No resources found`.

## Challenge

1. **Yalnızca Console ile:** `oc set env deployment/m08-diag-api FAULT_MODE=crash` ile üçüncü bir arıza üretin (bu sefer nedeni biliyorsunuz). Teşhisi CLI'ı kapatıp yalnızca Console ile yapın: Topology'den Pod'a, oradan Events ve Logs sekmelerine. Önceki container'ın logunu Console'da nasıl gördünüz? CLI'a göre neyi daha kolay, neyi daha zor buldunuz? Sonra `FAULT_MODE-` ile geri alın.
2. **Yavaş açılış mı, arıza mı?** `oc set env deployment/m08-diag-api STARTUP_DELAY_SECONDS=90` ile yavaş açılan bir sürüm yayınlayın. Pod ne kadar süre `0/1` kalıyor, `RESTARTS` artıyor mu? Event'lerde ne görüyorsunuz? Bunun bir arıza olmadığını hangi kanıtla söylersiniz? Bu Deployment'ın probe'ları neye bakıyor (`oc describe deployment`)?
3. **Hatayı canlı görmek:** Hasta 1'i yeniden bozun (`oc set data configmap/m08-diag-api LOG_LEVEL=TRACE` ve `oc rollout restart`). Bu kez `oc debug deployment/m08-diag-api` kabuğunda uygulamanın modülünü elle içe aktararak (`python3 -c 'import wsgi'`, çalışma dizini `/opt/app-root/src`) aynı hatayı yığın iziyle doğrudan görün. Bu yöntem hangi durumda `--previous`'tan daha kullanışlıdır? Sonra düzeltin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Provadan (ENV-01, 2026-12-10):** İki hasta metindeki gibi davrandı (Exit Code 3 ve 2; `rsh` hata metni birebir). Dikkat: `oc status --suggest` her çöken Pod için `oc adm policy add-scc-to-user anyuid` önerir; öğrencinin bunu "çözüm" sanmasını önleyin (Adım 2, 3 numaralı çerçeve). `oc debug` artık oturumun container loguna kaydedildiğini yazıyor; sır yazmama alışkanlığı için iyi bir an. `oc adm inspect` `developer` ile üç kaynakta yetki hatası verip sıfırdan farklı kodla bitiyor.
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
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (ön kontrol, Adım 1–9, 11, Doğrulama, Temizlik, Challenge 3). Adım 10 Console görüntüleri `kubeadmin` oturumuyla alındı (Topology, panel, Events, Logs; **Previous log** seçeneği görüldü). `notes-api:latest` LAB-08-05'in Kustomize build'inden geldi. Hızlı kurulum, modül sonunda LAB-08-06'nın bozuk durumunu yeniden kurmak için ayrıca çalıştırıldı (build 1 dk, `build=notes-api` etiketleri görüldü); `oc set image-lookup` satırı bu provadan sonra eklendi ve eklenmiş haliyle denendi. Adım 8'deki etkileşimli `oc debug` oturumu bir sözde terminalle (pty) sürüldü. Adım 10 (Console ve teşhis notu), Challenge 1–2 çalıştırılmadı. ENV-00 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` |
| Ürün sürümleri | `apps/v1` `Deployment`; `v1` `ConfigMap`; `notes-api:latest` (S2I, `python:3.12-ubi9`); `registry.access.redhat.com/ubi9/python-312:9.9` |
| Kanıt | Lab metnindeki "Gerçek çıktı" görüntüleri `images/LAB-08-06-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `oc debug` davranışı (komutun `/bin/sh` ile değişmesi, probe'ların ve etiketlerin kaldırılması, `--` ile tek komut, çıkışta Pod'un silinmesi) ve `oc set volume --add --overwrite` ile yalnızca bağlama noktasının değişmesi `openshift/oc` `release-4.22` kaynağından; `notes-api`'nin geçersiz `LOG_LEVEL` hata metni ve çıkış kodu `notes-app` kaynak kodundan; `ubi9/python-312:9.9` etiketinin varlığı Red Hat kataloğundan (2026-12-08) doğrulandı |
| Provada kapanan maddeler | İki manifest kümede uygulandı ve tasarlandığı gibi çöktü; `oc status --suggest`'in `is crash-looping` metni; `oc rsh` hata metni (`unable to upgrade connection: container not found`); `notes-api` açılış satırının biçimi; worker'ın ilk `heartbeat` satırının 30 sn sonra gelmesi; `oc set volume` liste başlığı (` m08-diag-worker`, tür boş); `oc adm inspect ns/…`'nin `developer` ile `egressfirewalls`, `egressqoses`, `servicemonitors` için yetki hatası vermesi; Challenge 3'teki yöntem |
| Provada farklı çıkan | `oc status --suggest` her çöken Pod için `add-scc-to-user anyuid` önerisi ekliyor; event'lerde her yeniden başlatmada `Pulling`/`Successfully pulled` (çekme politikası `Always`) ve bir `Startup probe failed` var; `Started`–`Finished` aynı saniyede; `oc logs` (şimdiki) de tam çöküş logunu gösterdi; `oc debug` oturum kaydı uyarısı yazıyor; `oc adm inspect` sıfırdan farklı kodla bitiyor. Metin bunlara göre düzeltildi |
| Provada ek gözlem | Hızlı kurulumla build edilen `notes-api` ImageStream'inde `lookupPolicy.local` kapalı olduğu için Adım 1'den sonra fazladan bir `ImagePullBackOff` Pod'u (`docker.io/library/notes-api: requested access to the resource is denied`) kaldı; `oc set image-lookup notes-api` sonrası yeniden uygulayınca tek Pod. Hızlı kuruluma ve sık hatalara eklendi |
| Açık engeller | Doğrulanmalı: Sandbox'ta `oc debug`; ENV-00 |

## Kaynaklar

- Uygulama sorunlarını teşhis etme: `openshift/openshift-docs`, `enterprise-4.22`, `support/troubleshooting/investigating-pod-issues.adoc` — 2026-12-08
- `oc debug`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/debug/debug.go> — 2026-12-08
- `oc set volume`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/volume.go> — 2026-12-08
- `oc adm inspect`: `openshift/openshift-docs`, `enterprise-4.22`, `support/gathering-cluster-data.adoc`; davranış <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/admin/inspect/resource.go>, `namespace.go`, `secret.go` — 2026-12-08
- Kubelet'in ortam değişkenlerini her container başlatılışında yeniden üretmesi: <https://github.com/kubernetes/kubernetes/blob/release-1.35/pkg/kubelet/kubelet_pods.go> — 2026-12-08
- `oc status --suggest` metni: <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/graph/kubegraph/analysis/pod.go> — 2026-12-08
- Pod yaşam döngüsü ve container durumları: <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/> — 2026-12-08
- `notes-app` hata davranışı: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 10
