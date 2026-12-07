# LAB-03-07 — `podman pod` ve Kubernetes YAML'ına İlk Bakış

Bu labda iki container'ı aynı ağ namespace'ini paylaşan bir Pod içinde çalıştırır, ikinci container'ın birinciye `localhost` üzerinden eriştiğini görür, Pod'un Kubernetes YAML tanımını `podman kube generate` ile üretip okur ve aynı dosyadan Pod'u yeniden oluşturursunuz. M04'teki Kubernetes'e köprüdür.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~20 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman) |
| **Öğrenci başına ortam** | Kendi Podman'ı; paylaşımlı makinede 8080 portu çakışır |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `podman pod create` ile bir Pod **oluşturabilecek** ve container'ları Pod'a **katabileceksiniz**.
- Pod içindeki container'ların ağ namespace'ini paylaştığını (`localhost`, aynı port alanı) **gösterebileceksiniz**; dosya sistemlerinin paylaşılmadığını **ayırt edebileceksiniz**.
- Infra container'ın rolünü **açıklayabileceksiniz**.
- `podman kube generate` ile bir Pod'un Kubernetes YAML tanımını **üretebilecek** ve temel alanlarını (`apiVersion`, `kind`, `metadata`, `spec.containers`) **okuyabileceksiniz**.
- `podman kube play` ile bir Pod'u dosyadan **yeniden oluşturabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 15 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Bu lab **atlanamaz**: M04'ün ilk dersi bu labda üretilen YAML'ı okuyarak başlar.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-06` tamamlandı: `localhost/hello-web:v3` yerelde. (Yoksa `localhost/hello-web:v2` ile de yapılabilir; komutlardaki `v3`'ü `v2` yapın.)
- [ ] M03 ders notunun 5.10 bölümünü okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman image exists localhost/hello-web:v3 && echo "hello-web:v3 hazir"
podman pod ps --filter name=m03- --format '{{.Name}}'
podman ps --format '{{.Ports}}' | grep -E ':8080->' || echo "8080 bos"
```

Beklenen: `rootless=true os=linux`; `hello-web:v3 hazir`; Pod listesi boş; `8080 bos`.

> **macOS / Windows:** Önce `podman machine start`. Windows'ta Git Bash ve `export MSYS_NO_PATHCONV=1`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless | DOCUMENTED | Yok |
| Diğer Linux | DOCUMENTED (beklenen uyum) | Eski Podman sürümlerinde komut `podman generate kube` / `podman play kube` biçimindedir |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | Üretilen YAML dosyası sizin bilgisayarınıza yazılır; `kube play` dosyayı Podman machine'e iletir (doğrulanmalı) |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | Git Bash ile doğrulanmalı |

## Senaryo

`hello-web`'in yanına küçük bir **yardımcı container** (sidecar) koymak istiyorsunuz: her 5 saniyede bir uygulamanın `/healthz` adresini yoklayıp sonucu loguna yazacak. İki container birbirine o kadar bağlı ki aynı yerde, aynı ağ üzerinde çalışmalılar. Bu tam olarak Kubernetes'teki **Pod** kavramıdır. Önce Podman ile kuracak, sonra Kubernetes'in anladığı dile (YAML) çevireceksiniz.

```mermaid
flowchart LR
    U["curl localhost:8080<br/>(ana makine)"] -- "-p 8080:8080<br/>(Pod'a yayımlandı)" --> P
    subgraph P["Pod m03-pod — ortak ağ namespace'i"]
        I["infra container"]
        W["m03-pod-web<br/>hello-web:v3 :8080"]
        S["m03-pod-probe<br/>ubi10/ubi: 5 sn'de bir<br/>curl localhost:8080/healthz"]
        S -- "localhost" --> W
    end
    P -- "podman kube generate" --> Y["~/m03/m03-pod.yaml<br/>apiVersion: v1<br/>kind: Pod"]
    Y -- "podman kube play" --> P2["Aynı Pod, dosyadan"]
```

Oluşturulacaklar: `m03-pod` Pod'u (infra container dahil); `m03-pod-web`, `m03-pod-probe` container'ları; `~/m03/m03-pod.yaml` dosyası. Temizlikte Pod ve container'lar silinir; YAML dosyası M04 için saklanabilir.

## Adımlar

### Adım 1 — Pod'u oluşturun

```bash
podman pod create --name m03-pod -p 8080:8080
podman pod ps
podman ps -a --pod --filter pod=m03-pod
```

**Açıklama:**

- `podman pod create` boş bir Pod oluşturur. `-p 8080:8080` port yayımlamayı **Pod düzeyinde** yapar: Pod'un içindeki hangi container 8080'i dinlerse ona ulaşılır. Container'ları Pod'a katarken ayrıca `-p` yazılmaz.
- `podman pod ps` Pod'ları listeler: ad, durum, container sayısı.
- `podman ps -a --pod` container'ları ait oldukları Pod ile birlikte gösterir.

**Örnek çıktı:**

```text
5a6b7c8d9e0f...
POD ID        NAME        STATUS      CREATED        INFRA ID      # OF CONTAINERS
5a6b7c8d9e0f  m03-pod     Created     3 seconds ago  6b7c8d9e0f1a  1
CONTAINER ID  IMAGE                                 COMMAND     CREATED        STATUS      PORTS                   NAMES               POD ID        PODNAME
6b7c8d9e0f1a  localhost/podman-pause:6.x.x-xxxxxx               3 seconds ago  Created     0.0.0.0:8080->8080/tcp  5a6b7c8d9e0f-infra  5a6b7c8d9e0f  m03-pod
```

Hiç container eklemediğiniz halde Pod'da **bir** container var: **infra container**. İşi, Pod'un ağ namespace'ini (ve port yayımlamasını) tutmaktır; kendisi uygulama çalıştırmaz. Diğer container'lar onun namespace'ine katılır. Image adı (`podman-pause`) ve sürüm biçimi doğrulanmalı. Kubernetes'teki karşılığı "pause" container'ıdır.

### Adım 2 — Uygulama container'ını Pod'a katın

```bash
podman run -d --pod m03-pod --name m03-pod-web localhost/hello-web:v3
sleep 1
curl -s http://localhost:8080/healthz
```

**Açıklama:** `--pod m03-pod` container'ı bu Pod'un namespace'lerine katar. `-p` yazmadık; port Pod'da yayımlı. Ana makineden `localhost:8080` Pod'a, oradan `hello-web`'e gider.

Beklenen: `ok (v3)`.

### Adım 3 — İkinci container: `localhost` üzerinden erişim

Önce tek seferlik bir deneme yapın:

```bash
podman run --rm --pod m03-pod registry.access.redhat.com/ubi10/ubi:10.3 curl -s http://localhost:8080/
```

**Açıklama:** Bu geçici container (`--rm`) Pod'a katıldığı için onun `localhost`'u **`hello-web` ile aynı** `localhost`'tur. LAB-03-03'te ayrı container'larda `localhost` her container'ın kendisiydi; Pod içinde ise paylaşılır.

**Örnek çıktı:**

```text
Merhaba
version: v3
host: m03-pod
uid: 1001 gid: 0
visits: 2
```

`host:` satırında artık container kimliği değil Pod'un adı görünür: Pod içindeki container'lar makine adını da (UTS namespace'i) paylaşır (varsayılan davranış; doğrulanmalı).

Şimdi sürekli çalışan yardımcı container'ı (sidecar) ekleyin:

```bash
podman run -d --pod m03-pod --name m03-pod-probe registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'while true; do echo "$(date +%T) healthz: $(curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/healthz)"; sleep 5; done'
sleep 12
podman logs m03-pod-probe
```

**Açıklama:** `while true; do ...; sleep 5; done` sonsuz bir döngüdür (M01): her 5 saniyede bir `/healthz`'e istek gönderir ve saat ile HTTP durum kodunu yazar. `$( ... )` komutun çıktısını metne yerleştirir. `sleep 12` birkaç ölçüm birikmesi için bekler.

**Örnek çıktı:**

```text
11:20:01 healthz: 200
11:20:06 healthz: 200
11:20:11 healthz: 200
```

**Doğrulama:** İkinci container birinciye `localhost` üzerinden erişiyor; satırlar `200` ile bitiyor.

### Adım 4 — Pod'da neler paylaşılır, neler paylaşılmaz?

```bash
podman ps --pod --filter pod=m03-pod --format '{{.Names}}  {{.Status}}'
podman exec m03-pod-web uname -n
podman exec m03-pod-probe uname -n
podman exec m03-pod-probe ls /app
```

**Açıklama:** İlk komut Pod'daki üç container'ı (infra, web, probe) listeler. İki container'da `uname -n` aynı adı yazar. Ama `m03-pod-probe` içinde `/app` dizini **yoktur**: o dizin `hello-web` image'ının dosya sistemindedir. Pod ağı (ve makine adını) paylaştırır, **dosya sistemini paylaştırmaz**.

**Örnek çıktı:**

```text
5a6b7c8d9e0f-infra  Up 2 minutes
m03-pod-web         Up 2 minutes
m03-pod-probe       Up 20 seconds
m03-pod
m03-pod
ls: cannot access '/app': No such file or directory
```

Aynı portu ikinci kez dinlemeye çalışırsanız ne olur? Pod'a ikinci bir `hello-web` ekleyin:

```bash
podman run -d --pod m03-pod --name m03-pod-web2 localhost/hello-web:v3
sleep 2
podman ps -a --filter name=m03-pod-web2 --format '{{.Names}} {{.Status}}'
podman logs m03-pod-web2 2>&1 | tail -n 2
podman rm -f m03-pod-web2
```

**Örnek çıktı:**

```text
m03-pod-web2 Exited (1) 1 second ago
    ...
OSError: [Errno 98] Address already in use
```

**Açıklama:** Pod içindeki container'lar **tek bir port alanını** paylaşır; 8080'i zaten `m03-pod-web` dinliyor. İkinci uygulama başlayamaz ve `Exited (1)` ile biter. Kubernetes'te bir Pod içindeki container'ların farklı portları dinlemesi gerekir.

### Adım 5 — Kubernetes YAML'ını üretin

```bash
podman kube generate m03-pod -f ~/m03/m03-pod.yaml
cat ~/m03/m03-pod.yaml
```

**Açıklama:** `podman kube generate POD` çalışan Pod'un Kubernetes'in anladığı YAML tanımını üretir; `-f DOSYA` çıktıyı ekrana değil dosyaya yazar. (Eski Podman sürümlerinde komut `podman generate kube` idi; ders notu 5.10.)

**Örnek çıktı (kısaltılmış; alanların sırası ve bazı ayrıntılar sürüme göre değişir):**

```yaml
# Save the output of this file and use kubectl create -f to import
# it into Kubernetes.
#
# Created with podman-6.x.x
apiVersion: v1
kind: Pod
metadata:
  creationTimestamp: "2026-12-07T08:22:30Z"
  labels:
    app: m03-pod
  name: m03-pod
spec:
  containers:
  - image: localhost/hello-web:v3
    name: m03-pod-web
    ports:
    - containerPort: 8080
      hostPort: 8080
  - args:
    - bash
    - -c
    - while true; do echo "$(date +%T) healthz: $(curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/healthz)"; sleep 5; done
    image: registry.access.redhat.com/ubi10/ubi:10.3
    name: m03-pod-probe
```

YAML'ı okuyun (ayrıntılar M04'te):

| Alan | Anlamı | Bu labdaki karşılığı |
|---|---|---|
| `apiVersion: v1` | Bu tanımın hangi Kubernetes API sürümüne göre yazıldığı | Pod, Kubernetes'in çekirdek (`v1`) API'sindedir |
| `kind: Pod` | Tanımlanan nesnenin türü | `podman pod` |
| `metadata.name` | Nesnenin adı | `--name m03-pod` |
| `metadata.labels` | Nesneyi gruplamak ve seçmek için etiketler | Podman otomatik `app: m03-pod` ekledi |
| `spec.containers` | Pod'daki container'ların **listesi**; her biri `-` ile başlar | `m03-pod-web` ve `m03-pod-probe` |
| `image` | Container'ın image'ı | `podman run`'daki image adı |
| `args` | Image'ın varsayılan komutunun yerine geçen argümanlar | `podman run`'daki `bash -c '...'` |
| `ports.containerPort` / `hostPort` | Uygulamanın portu / ana makineye yayımlanan port | `-p 8080:8080` |

İnfra container'ın YAML'da **olmadığına** dikkat edin: Kubernetes onu kendisi oluşturur. Ayrıca `image: localhost/hello-web:v3` satırı, bu dosyanın bir Kubernetes cluster'ında olduğu gibi çalışmayacağını gösterir: cluster sizin makinenizdeki `localhost/` image'ını göremez; image'ın bir registry'de olması gerekir (LAB-03-05). CAP-00'da bu satırı registry adresiyle değiştireceksiniz.

> **Not:** Bu dosya **bildirimsel** (declarative) bir tanımdır: "şu komutları sırayla çalıştır" demez, "istediğim durum budur" der. Kubernetes ve OpenShift'te her şey böyle tanımlanır (M04).

### Adım 6 — Dosyadan yeniden oluşturun: `podman kube play`

```bash
podman pod rm -f m03-pod
podman pod ps --filter name=m03-pod --format '{{.Name}}' | grep . || echo "m03-pod yok"
podman kube play ~/m03/m03-pod.yaml
sleep 6
podman pod ps --filter name=m03-pod
podman ps --pod --filter pod=m03-pod --format '{{.Names}}  {{.Status}}'
curl -s http://localhost:8080/healthz
```

**Açıklama:**

- `podman pod rm -f` Pod'u bütün container'larıyla siler.
- `grep .` boş olmayan bir satır bulursa başarılı olur; Pod silindiyse `m03-pod yok` yazılır.
- `podman kube play DOSYA` YAML'daki tanıma göre Pod'u ve container'ları **yeniden oluşturur**. Tek bir komutla, hiçbir `podman run` seçeneğini hatırlamadan.

**Örnek çıktı:**

```text
m03-pod
m03-pod yok
Pod:
7c8d9e0f1a2b...
Containers:
8d9e0f1a2b3c...
9e0f1a2b3c4d...

POD ID        NAME        STATUS      CREATED        INFRA ID      # OF CONTAINERS
7c8d9e0f1a2b  m03-pod     Running     6 seconds ago  0f1a2b3c4d5e  3
0f1a2b3c4d5e-infra       Up 6 seconds
m03-pod-m03-pod-web      Up 6 seconds
m03-pod-m03-pod-probe    Up 6 seconds
ok (v3)
```

`kube play` container adlarına Pod adını önek olarak ekler (`m03-pod-m03-pod-web`); ad biçimi doğrulanmalı.

Dosyadan oluşturduğunuz Pod'u yine dosyayla kaldırın:

```bash
podman kube down ~/m03/m03-pod.yaml
```

**Açıklama:** `podman kube down` dosyada tanımlı Pod'ları durdurup siler. M04'te bunun karşılığı `kubectl apply -f` ve `kubectl delete -f` olacak.

## Doğrulama

Adım 6'dan sonra Pod silindiği için doğrulamayı yeniden oynatarak yapın:

```bash
podman kube play ~/m03/m03-pod.yaml
sleep 11
podman logs "$(podman ps --filter pod=m03-pod --filter name=probe --format '{{.Names}}')" | tail -n 2
grep -E '^kind:|^apiVersion:' ~/m03/m03-pod.yaml
grep -cE '^    name: ' ~/m03/m03-pod.yaml
podman kube down ~/m03/m03-pod.yaml
```

**Açıklama:** `--filter name=probe` adında `probe` geçen container'ı bulur; `$( ... )` adı `podman logs`'a verir. Üçüncü `grep` YAML'da container düzeyindeki `name:` satırlarını (tam olarak dört boşlukla girintili) sayar; her container'ın bir adı vardır. Pod'un kendi adı (`metadata.name`) iki boşlukla girintili olduğu için sayılmaz.

| Kontrol | Beklenen |
|---|---|
| Probe logu | `healthz: 200` ile biten satırlar |
| YAML türü | `apiVersion: v1` ve `kind: Pod` |
| Container sayısı | `2` (infra container YAML'da yok) |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error: ... invalid config provided: published or exposed ports must be defined when the pod is created` | `--pod` ile birlikte container'a `-p` yazıldı | Portu `podman pod create -p` ile Pod'da yayımlayın |
| Probe logunda `healthz: 000` | `hello-web` henüz başlamadı veya çöktü | `podman logs m03-pod-web`; birkaç saniye bekleyin |
| İkinci uygulama `Exited (1)`, logda `Address already in use` | Pod içinde aynı port iki kez dinleniyor | Beklenen davranış (Adım 4); farklı port kullanılmalı |
| `podman kube generate` → `no such pod` | Pod adı yanlış veya Pod silinmiş | `podman pod ps -a` |
| `podman kube play` → `pod m03-pod already exists` | Aynı adla Pod var | Önce `podman pod rm -f m03-pod` veya `podman kube down DOSYA` |
| `podman kube play` image çekmeye çalışıp `localhost/hello-web` için hata veriyor | Image yerelde yok (silinmiş) veya farklı tag | `podman images localhost/hello-web`; LAB-03-06'yı tamamlayın |
| `unrecognized command` (`kube generate`) | Çok eski Podman | `podman generate kube` biçimini deneyin; Podman'ı güncelleyin |
| `bind: address already in use` (Pod oluştururken) | 8080 başka container'da | `podman ps --format '{{.Names}} {{.Ports}}'` |

## Temizlik

```bash
podman kube down ~/m03/m03-pod.yaml 2>/dev/null
podman pod rm -f m03-pod 2>/dev/null
podman volume rm m03-pod-data 2>/dev/null
podman pod ps --filter name=m03-
podman ps -a --filter name=m03-
podman volume ls --filter name=m03-pod-data
```

**Açıklama:** Pod hangi yolla oluşturulmuş olursa olsun silinir; zaten silinmişse hata mesajları gizlenir. `podman volume rm m03-pod-data` yalnızca Challenge 3'te oluşturduğunuz paylaşımlı volume'u siler; Pod silindikten sonra çalıştığı için volume artık kullanımda değildir. Challenge'ı yapmadıysanız volume yoktur ve mesaj gizlenir.

Beklenen: Üç liste de yalnızca başlık satırı.

**YAML dosyası:** `~/m03/m03-pod.yaml` dosyasını M04'ün ilk labında Kubernetes YAML'ı ile karşılaştırmak için saklayabilirsiniz. Silmek için: `rm -f ~/m03/m03-pod.yaml`.

**Pause image'ı:** Podman'ın infra container için oluşturduğu `localhost/podman-pause:...` image'ını silmeyin; Podman gerektiğinde yeniden oluşturur ama silmenin bir faydası yoktur.

## Challenge

1. `m03-pod.yaml` dosyasını bir editörle açın ve probe container'ının bekleme süresini 5'ten 2 saniyeye düşürün. Pod'u dosyadan yeniden oluşturup değişikliğin uygulandığını loglarla gösterin.
2. `podman kube generate`'e `--service` seçeneği ekleyerek dosyayı yeniden üretin. Dosyaya ne eklendi? Yeni nesnenin `kind`'ı nedir ve sizce ne işe yarar? (Cevabı M04'te doğrulayacaksınız.)
3. Pod'daki container'ların **paylaşımlı bir dizini** olması için ne gerekir? `hello-web`'in ziyaret sayacını probe container'ından okuyabilecek şekilde Pod'u (önce komutlarla) yeniden kurun.

**İpucu 1:** `sleep 5` → `sleep 2`; `podman kube play --replace DOSYA` var olan Pod'u değiştirir (doğrulanmalı) ya da önce `kube down`.
**İpucu 2:** `podman kube generate --service m03-pod`; çıktıda `---` ile ayrılmış ikinci bir belge arayın.
**İpucu 3:** İki container'a aynı volume'u (`-v m03-pod-data:/app/data`) bağlayın (LAB-03-03 Challenge 2). `hello-web` UID 1001 ile yazar; volume izinleri doğrulanmalı.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~4 dk, Adım 3 ~4 dk, Adım 4 ~3 dk, Adım 5 ~5 dk (YAML'ı sınıfla birlikte okuyun; tabloyu tahtaya yazın), Adım 6 ~4 dk.
- **Atlanamaz:** Adım 3 (Pod içi `localhost`) ve Adım 5 (YAML). M04'ün ilk dersi bu dosyayı açarak başlar.
- **Vurgu:** Port yayımlama Pod düzeyindedir; Pod ağı paylaştırır, dosya sistemini paylaştırmaz; aynı port iki kez dinlenemez; `localhost/...` image adı cluster'da çalışmaz (registry gerekir, LAB-03-05).
- **Takılma noktaları:** `--pod` ile birlikte `-p` yazmak; probe komutunun tırnaklarını bozmak (tek tırnak dışta, çift tırnak içte); YAML girintisini editörde bozmak (Challenge 1).
- **Sınıf sorusu:** "Container içindeki `localhost` ile Pod içindeki `localhost` farkı nedir?" ve "YAML'da infra container neden yok?"
- **Docker karşılaştırması:** Zaman daralırsa ders notu 5.11 burada iki dakikada sözlü geçilebilir; `podman pod` Docker'da olmayan bir özelliktir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | Podman 6.1.x / 6.2.x (beklenen); `localhost/hello-web:v3`; `ubi10/ubi:10.3` (`curl` içerdiği katman dosya listesinden doğrulandı, 2026-12-07) |
| Kanıt | — (`evidence/LAB-03-07/` henüz yok) |
| Açık engeller | Infra image adı (`podman-pause`) ve sürüm biçimi; Pod içinde UTS (makine adı) paylaşımının varsayılan olması; `kube generate` çıktısının tam biçimi (alan sırası, `args`/`command` ayrımı, etiketler); `kube play` ile oluşan container adları; `--pod` ile `-p` birlikte kullanıldığında hata metni; `kube play --replace` — doğrulanmalı |

## Kaynaklar

- `podman-pod-create(1)`, `podman-pod(1)`: <https://docs.podman.io/en/latest/markdown/podman-pod-create.1.html> (2026-12-07)
- `podman-kube-generate(1)` (`-f`, `--service`, `--type`): <https://docs.podman.io/en/latest/markdown/podman-kube-generate.1.html> (2026-12-07)
- `podman-kube-play(1)`, `podman-kube-down(1)`: <https://docs.podman.io/en/latest/markdown/podman-kube-play.1.html> (2026-12-07)
- Kubernetes, "Pods": <https://kubernetes.io/docs/concepts/workloads/pods/> (2026-12-07)
