# RB-019 — ImagePullBackOff

Bu arıza el kitabı (runbook), bir Pod'un container image'ı çekilemediği için başlayamadığında (`ErrImagePull`, `ImagePullBackOff`) izlenecek teşhis ve çözüm yolunu anlatır. Bütün bilgi event'lerdedir: container hiç başlamadığı için uygulama logu yoktur.

| | |
|---|---|
| **Runbook** | RB-019 |
| **Kategori** | İş yükleri |
| **Hedef sürüm** | OpenShift 4.22 (5.0'da komutlar aynı) |
| **İlgili modüller** | M03 (image adları, registry), M07 (ImageStream, build), M08 (ilk sürüm), M10/M12 (cluster pull secret, registry yapılandırması), M36 (break-and-fix) |
| **İlgili runbook'lar** | RB-018 CrashLoopBackOff · RB-040 Registry kimlik doğrulama hatası (planlandı) · RB-013 DNS arızası (planlandı) · RB-016 Firewall engeli (planlandı) |
| **Gerekli yetki** | Teşhis: projede `view` (bölüm 6.3'teki Secret listeleme ve okuma adımları `edit` ister; `view` Secret okuyamaz); proje düzeyi düzeltme: projede `edit` (`edit` rolü Secret oluşturmayı ve ServiceAccount'u güncellemeyi kapsar; `oc secrets link` için yeterlidir). Başka projeye rol bağlama (N9): kaynak projede `admin`. Node ve cluster düzeyi adımlar (bölüm 6.5, N6–N8): `cluster-admin` |
| **Durum** | `DOCUMENTED` (ilk sürüm; gerçek bir olayda veya labda çalıştırılarak doğrulanmadı) |
| **Son güncelleme** | 2026-12-08 |

## İçindekiler

1. [Olay tanımı](#1-olay-tanımı)
2. [Belirtiler](#2-belirtiler)
3. [Önem derecesi](#3-önem-derecesi)
4. [Olası nedenler](#4-olası-nedenler)
5. [Bağımlılık haritası](#5-bağımlılık-haritası)
6. [Teşhis komutları](#6-teşhis-komutları)
7. [Çıktı yorumlama](#7-çıktı-yorumlama)
8. [Kök neden analizi](#8-kök-neden-analizi)
9. [Çözüm](#9-çözüm)
10. [Geri alma](#10-geri-alma)
11. [Kurtarma doğrulaması](#11-kurtarma-doğrulaması)
12. [Önleme](#12-önleme)
13. [İzleme önerileri](#13-izleme-önerileri)
14. [Eskalasyon kriterleri](#14-eskalasyon-kriterleri)
15. [Resmî kaynaklar](#15-resmî-kaynaklar)
16. [Eğitim kullanımı](#16-eğitim-kullanımı)

## 1. Olay tanımı

Pod bir node'a yerleşti; kubelet, container runtime (CRI-O) aracılığıyla container image'ını registry'den çekmeye çalıştı ve başaramadı. İlk başarısızlıkta container'ın bekleme nedeni `ErrImagePull` olur. Kubelet yeniden dener; denemeler arasında giderek artan bir süre bekler ve bu bekleme sırasında neden `ImagePullBackOff` olarak görünür. Image adı sözdizimsel olarak geçersizse neden `InvalidImageName`'dir ve yeniden deneme yapılmaz.

Container hiç başlamadığı için `oc logs` çıktı vermez (hata mesajı döndürür). Kanıt `oc describe pod`'un Events bölümündedir.

**OpenShift'e özgü geçici durum:** Deployment'ın image'ı bir ImageStreamTag'den image tetikleyicisiyle geliyorsa (`image.openshift.io/triggers` annotation'ı) ve ilk build henüz bitmediyse, Pod geçici olarak `ImagePullBackOff` veya `InvalidImageName` gösterebilir. Build tamamlanınca tetikleyici Deployment'ı günceller ve durum kendiliğinden düzelir. Önce `oc get builds` ile bu durumu eleyin.

## 2. Belirtiler

- `oc get pods`: `STATUS` `ErrImagePull` veya `ImagePullBackOff` (bazen `InvalidImageName`); `READY` `0/1`; `RESTARTS` `0` (container hiç başlamadı).
- Yeni bir yayından sonra rollout bitmiyor; eski Pod'lar çalışmaya devam ediyor (readiness'li Deployment'larda kullanıcı etkisi olmayabilir).
- İlk kurulumda Route `503 Application is not available`.
- `oc logs AD`: `container "X" in pod "AD" is waiting to start: trying and failing to pull image` benzeri bir mesaj.
- Console Topology'de Pod halkası sarı/kırmızı; Pod'un **Events** sekmesinde `Failed to pull image`.

## 3. Önem derecesi

| Seviye | Tanım | Bu olay için örnek |
|---|---|---|
| SEV1 | Üretimde kritik bir hizmet tamamen kullanılamıyor | Node'lar yenilendi; yeni node'larda kritik uygulamanın image'ı çekilemiyor, hiçbir kopya ayakta değil |
| SEV2 | Üretimde önemli bozulma veya yedeklilik kaybı | Ölçek büyütme/yeniden zamanlama sırasında yeni kopyalar başlayamıyor; mevcutlar yük altında |
| SEV3 | Tek, kritik olmayan iş yükü; veya yeni yayın takıldı ama eski sürüm hizmet veriyor | Hatalı etiketli yayın, readiness sayesinde eski Pod'lar ayakta |
| SEV4 | Geliştirme/test ortamı | Lab projesinde yanlış etiket |

**Not:** Birçok projede aynı anda başlayan image çekme hataları (registry, ağ, cluster pull secret) cluster düzeyinde bir sorundur; en az SEV2 kabul edilir ve bölüm 14'e göre eskale edilir.

## 4. Olası nedenler

| No | Neden | Event'te aranacak ifade (örnek) |
|---|---|---|
| N1 | Yanlış etiket (tag) veya digest | `manifest unknown`, `not found`, `reading manifest … manifest unknown` |
| N2 | Yanlış depo veya registry adı; depo yok | `name unknown`, `repository … not found`; bazı registry'ler (ör. quay.io) var olmayan depo için de `unauthorized` döndürür |
| N3 | Özel depo; kimlik bilgisi yok veya yanlış | `unauthorized`, `authentication required`, `denied`, `access to the requested resource is not authorized` |
| N4 | Pull secret var ama Pod'un servis hesabına bağlı değil veya yanlış registry adresi için | N3 ile aynı ifadeler; `oc get sa default -o yaml`'da `imagePullSecrets` yok |
| N5 | Hız sınırı (ör. Docker Hub anonim çekme) | `toomanyrequests`, `rate limit` |
| N6 | Ağ, DNS, proxy veya güvenlik duvarı | `no such host`, `i/o timeout`, `connection refused`, `dial tcp` |
| N7 | Sertifika (kurum içi registry, aracı proxy) | `x509: certificate signed by unknown authority` |
| N8 | Registry cluster politikasıyla engellenmiş (izin verilen/engellenen registry listesi) | Engelli registry (`blockedRegistries`, node'da `registries.conf` içinde `blocked = true`): `registry X is blocked in /etc/containers/registries.conf or /etc/containers/registries.conf.d`. İzin listesi dışı (`allowedRegistries`, node'da `policy.json` red kuralı): `Running image docker://X is rejected by policy.` (CRI-O çıktısında genellikle `Source image rejected:` önekiyle). Metinler `containers/image` kaynak kodundan; canlı event metni doğrulanmadı. `is not allowed` ifadesi Pod çekiminde değil, ImageStream içe aktarmada (`allowedRegistriesForImport`) görülür |
| N9 | Başka projedeki ImageStream; çekme izni yok | Dahili registry adresi (`image-registry.openshift-image-registry.svc:5000/…`) ve `unauthorized` |
| N10 | Mimari uyumsuzluğu | `no matching manifest for linux/amd64`; veya image çekilir ama container `exec format error` ile çöker (RB-018) |
| N11 | Geçersiz image adı (büyük harf, boşluk, eksik parça) | Durum `InvalidImageName`, event'te `Failed to apply default image tag` / `invalid reference format` |
| N12 | Node'da disk dolu | `no space left on device`; node `DiskPressure` |

## 5. Bağımlılık haritası

```mermaid
flowchart LR
    DEP["Deployment<br/>spec.containers[].image"] --> POD["Pod"]
    IST["ImageStreamTag + tetikleyici<br/>(OpenShift)"] -.->|image alanını doldurur| DEP
    SA["ServiceAccount<br/>imagePullSecrets"] --> POD
    PS["Pull secret<br/>(proje)"] --> SA
    GPS["Cluster pull secret<br/>(openshift-config)"] --> NODE
    POD --> KUBELET["kubelet / CRI-O<br/>(node)"]
    NODE["Node: registries.conf,<br/>proxy, CA, disk"] --> KUBELET
    POL["image.config.openshift.io<br/>(izinli/engelli registry, ayna)"] --> NODE
    KUBELET -->|DNS, ağ, TLS| REG["Registry<br/>(quay.io, registry.redhat.io,<br/>docker.io, dahili registry)"]
```

Okuma: Proje kullanıcısı soldaki kutuları (Deployment, ServiceAccount, proje pull secret'ı) düzeltebilir; node, cluster pull secret'ı ve cluster image politikası `cluster-admin`'in alanıdır.

## 6. Teşhis komutları

Bütün komutlar **salt okunurdur**. `AD` yerine Pod veya Deployment adını yazın.

> **Uyarı:** Pod'u silerek yeniden denemeyin. Image adı yanlışsa yeni Pod da aynı hatayı alır; silinen Pod'un event'leri kanıttır.

### 6.1 Durum ve tam image adı

```bash
oc get pods
oc get pod AD -o jsonpath='{range .spec.containers[*]}{.name}{"\t"}{.image}{"\n"}{end}'
oc get deployment AD -o jsonpath='{.metadata.annotations.image\.openshift\.io/triggers}{"\n"}'
oc get builds
```

**Açıklama:** İkinci komut her container'ın adını ve **tam** image adını yazar; registry, depo ve etiketi buradan okursunuz. Üçüncü ve dördüncü komut OpenShift'e özgü geçici durumu (tetikleyici + bitmemiş build) eler.

### 6.2 Event'ler

```bash
oc describe pod AD | sed -n '/^Events:/,$p'
oc events --for=pod/AD --types=Warning
oc get events --field-selector involvedObject.name=AD --sort-by=.lastTimestamp
```

**Açıklama:** `Failed to pull image "…": …` satırındaki **hata ifadesi** nedeni ayırır (bölüm 7).

### 6.3 Kimlik ve servis hesabı

```bash
oc get pod AD -o jsonpath='{.spec.serviceAccountName}{"\n"}'
oc get serviceaccount default -o jsonpath='{.imagePullSecrets}{"\n"}'
oc get secrets --field-selector type=kubernetes.io/dockerconfigjson
oc get secret PULL_SECRET -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d | jq -r '.auths | keys[]'
```

**Açıklama:** Pod hangi servis hesabıyla çalışıyor, o hesaba hangi pull secret'lar bağlı, projede hangi registry kimlik secret'ları var. Son komut bir pull secret'ın **yalnızca registry adreslerini** (`auths` nesnesinin anahtarlarını) yazar; kimlik bilgilerini (`auth`, `username`, `password` değerlerini) yazdırmaz. `jq` kurulu değilse aynı işi Python yapar:

```bash
oc get secret PULL_SECRET -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d | python3 -c 'import json,sys; print("\n".join(json.load(sys.stdin)["auths"]))'
```

> **Not:** `grep` ile `"auth"` aramaya dayanan kısa yollar güvenilir değildir: `oc create secret docker-registry` çıktısında her registry'nin altında önce `username`, sonra `password` ve `auth` gelir; anahtar sırasına bağlı bir `grep` hiçbir şey bulamayabilir.

> **Uyarı:** `oc get secret -o yaml` veya `.dockerconfigjson`'un tamamını ekrana, ticket'a ya da sohbete koymayın: base64 şifreleme değildir.

### 6.4 Registry'yi dışarıdan denemek

```bash
skopeo inspect docker://REGISTRY/DEPO:ETİKET
skopeo list-tags docker://REGISTRY/DEPO
podman pull REGISTRY/DEPO:ETİKET
```

**Açıklama:** Event'teki tam image adını kendi bilgisayarınızdan (veya bir yardımcı makineden) deneyin (M03). `skopeo inspect` image'ı indirmeden üst verisini ve desteklenen mimarileri, `list-tags` gerçek etiketleri gösterir. Sizin bilgisayarınızda çalışıp cluster'da çalışmıyorsa fark kimlik (N3/N4) veya ağdadır (N6–N8).

### 6.5 Node düzeyi (yalnızca `cluster-admin`, N6–N8 ve N12 şüphesinde)

```bash
oc get pod AD -o jsonpath='{.spec.nodeName}{"\n"}'
oc debug node/NODE -- chroot /host crictl pull REGISTRY/DEPO:ETİKET
oc debug node/NODE -- chroot /host journalctl -u crio --since "-30m" --no-pager
oc debug node/NODE -- chroot /host df -h /var/lib/containers
oc get image.config.openshift.io/cluster -o yaml
```

**Açıklama:** Node'un kendi gözünden çekme denemesi, CRI-O logu ve image deposunun disk kullanımı; son komut cluster'ın registry politikasını (izinli/engelli registry'ler, ek CA'lar) gösterir. Cluster pull secret'ının (`openshift-config/pull-secret`) içeriği yazdırılmaz.

## 7. Çıktı yorumlama

**Örnek çıktı (Events):**

```text
  Normal   Scheduled  60s                default-scheduler  Successfully assigned PROJE/web-7d9c6b5f8-k2m4p to NODE
  Normal   Pulling    20s (x3 over 60s)  kubelet            Pulling image "registry.example.com/team/web:1.4.2"
  Warning  Failed     19s (x3 over 59s)  kubelet            Failed to pull image "registry.example.com/team/web:1.4.2": … manifest unknown
  Warning  Failed     19s (x3 over 59s)  kubelet            Error: ErrImagePull
  Normal   BackOff    5s (x4 over 58s)   kubelet            Back-off pulling image "registry.example.com/team/web:1.4.2"
  Warning  Failed     5s (x4 over 58s)   kubelet            Error: ImagePullBackOff
```

| Hata ifadesi | Anlamı | Neden |
|---|---|---|
| `manifest unknown`, `not found` (etiket için) | Registry'ye ulaşıldı, depo var, bu etiket yok | N1 |
| `name unknown`, `repository not found` | Depo yok veya adı yanlış | N2 |
| `unauthorized`, `authentication required`, `denied` | Registry kimlik istiyor veya verilen kimlik yetersiz; quay.io'da depo hiç yoksa da görülebilir | N3, N4, N2, N9 |
| `toomanyrequests` | Hız sınırı | N5 |
| `no such host` | DNS adı çözülemedi (registry adı yanlış yazılmış olabilir) | N2 veya N6 |
| `i/o timeout`, `connection refused` | Ağ, proxy, güvenlik duvarı | N6 |
| `x509: …` | TLS güveni | N7 |
| `no matching manifest for …` | Image bu mimari için yok | N10 |
| `invalid reference format` / `InvalidImageName` | Ad sözdizimi geçersiz | N11 |
| `no space left on device` | Node diski dolu | N12 |
| `is blocked in /etc/containers/registries.conf…`, `rejected by policy` | Cluster image politikası registry'yi engelliyor veya izin listesinde değil | N8 |

> **Not:** Hata metinleri registry'ye, CRI-O sürümüne ve OpenShift sürümüne göre değişir. Tablodaki ifadeler aranacak anahtar sözcüklerdir, birebir çıktı değildir.

**İpucu — üç soru:** (1) Registry'ye **ulaşılabildi mi?** (Ağ ifadeleri yoksa evet.) (2) Registry **kim olduğumu** kabul etti mi? (`unauthorized` yoksa evet.) (3) İstediğim **şey orada mı?** (`manifest unknown` yoksa evet.) Hangi soruda "hayır" çıktığı, nedenin grubunu verir.

## 8. Kök neden analizi

1. **Ne değişti?** Image alanı son yayında mı değişti (`oc rollout history deployment/AD`)? Yeni bir node mu eklendi? Registry tarafında depo/etiket silindi mi, erişim ayarı değişti mi?
2. **Kapsam:** Tek bir Deployment mı, aynı registry'den çeken her şey mi, aynı node'daki her şey mi?
3. **Kanıt:** Event'teki hata ifadesi ve tam image adı; dışarıdan `skopeo inspect` sonucu.
4. **Kök neden cümlesi:** "AD, image `X`'in `Y` etiketi registry'de bulunmadığı için başlayamıyor" ya da "…, depo özel olduğu ve servis hesabına bağlı bir pull secret bulunmadığı için…".
5. **"Neden"i bir kez daha sorun:** Etiket nereden geldi (elle yazım, otomasyon, silinen etiket)? Kimlik neden eksik (yeni proje, döndürülmüş token)? Bölüm 12'nin girdisi.

## 9. Çözüm

> **Uyarı:** Aşağıdaki adımlar iş yükünü veya projeyi değiştirir. Önce bölüm 10'u okuyun. Tek değişiklik yapın ve bölüm 11 ile doğrulayın.

### N1, N2, N11 — Ad veya etiket düzeltmesi

```bash
oc get deployment AD -o jsonpath='{.spec.template.spec.containers[*].name}{"\n"}'
oc set image deployment/AD CONTAINER=REGISTRY/DEPO:DOĞRU_ETİKET
```

**Açıklama:** `oc set image` belirtilen container'ın image'ını değiştirir ve yeni bir rollout başlatır. Image bir ImageStreamTag tetikleyicisiyle geliyorsa doğrudan image'ı değil ImageStream'i/etiketi düzeltin; aksi halde tetikleyici değişikliğinizi geri yazabilir.

### N3, N4 — Özel registry için pull secret

Kimlik bilgisini komut satırına düz yazmamak için önce bir kimlik dosyası oluşturun (yalnızca kendi makinenizde, repo dışında):

```bash
mkdir -p -m 700 "$HOME/.config/m-pull"
podman login --authfile "$HOME/.config/m-pull/auth.json" REGISTRY
oc create secret generic REGISTRY-pull \
  --from-file=.dockerconfigjson="$HOME/.config/m-pull/auth.json" \
  --type=kubernetes.io/dockerconfigjson
oc secrets link default REGISTRY-pull --for=pull
rm -f "$HOME/.config/m-pull/auth.json"
oc rollout restart deployment/AD
```

**Açıklama:**

- `mkdir -p -m 700`: Kimlik dosyası için yalnızca sizin okuyabileceğiniz bir dizin oluşturur.
- `podman login --authfile DOSYA REGISTRY`: Kullanıcı adı ve parolayı/token'ı etkileşimli sorar ve kimliği yalnızca belirtilen dosyaya yazar.
- `oc create secret generic … --type=kubernetes.io/dockerconfigjson`: Dosyadan bir image çekme secret'ı oluşturur. (Alternatif: `oc create secret docker-registry AD --docker-server=… --docker-username=… --docker-password=…`; parola komut geçmişine düşer, önerilmez.)
- `oc secrets link default AD --for=pull`: Secret'ı `default` servis hesabının `imagePullSecrets` listesine ekler; o hesapla çalışan Pod'lar bu kimlikle çeker. Pod başka bir servis hesabı kullanıyorsa onun adını yazın. `--for=pull` verilmezse varsayılan olarak `mount` için bağlanır ve çekmede kullanılmaz.
- `oc rollout restart`: Bekleyen Pod'ların yeni kimlikle hemen yeniden denemesi için.
- Okuma yetkisi yalnızca gereken depoya sınırlı bir **robot hesabı / salt okunur token** kullanın; kişisel parolanızı kullanmayın.

### N5 — Hız sınırı

Kimlikli çekme kullanın (N3 adımları); image'ı kurumun kendi registry'sine veya bir aynaya alın; ya da hız sınırı olmayan bir kaynaktan (ör. Red Hat registry'lerindeki UBI tabanlı image'lar) eşdeğer bir image kullanın.

### N9 — Başka projedeki ImageStream

```bash
oc policy add-role-to-user system:image-puller system:serviceaccount:HEDEF_PROJE:default -n KAYNAK_PROJE
```

**Açıklama:** `HEDEF_PROJE`'deki `default` servis hesabına `KAYNAK_PROJE`'nin dahili registry'deki image'larını çekme izni verir. Kaynak projede `admin` yetkisi gerektirir. (Komut biçimi OpenShift 4.22 belgesindeki örnekle aynıdır: `modules/images-allow-pods-to-reference-images-across-projects.adoc`.)

### N6, N7, N8, N12 — Ağ, sertifika, politika, disk

Proje kullanıcısının çözebileceği bir şey değildir; bölüm 14'e göre eskale edin. Cluster yöneticisinin araçları: cluster proxy ayarı, `image.config.openshift.io/cluster` (ek güvenilen CA, izinli registry'ler), ayna yapılandırması (`ImageDigestMirrorSet`, `ImageTagMirrorSet`), node diski temizliği (M10, M12).

### N10 — Mimari

Cluster node'larının mimarisi için yayımlanmış bir image etiketi seçin (`skopeo inspect --raw` ile manifest listesini görün) veya image'ı çok mimarili olarak yeniden build edin.

## 10. Geri alma

- `oc set image` ve diğer şablon değişiklikleri: `oc rollout undo deployment/AD`.
- Pull secret: `oc secrets unlink default AD` ve `oc delete secret AD`. Bağlantıyı kaldırmak çalışan Pod'ları etkilemez; yeni Pod'lar çekemez hale gelir.
- Rol ataması (N9): `oc policy remove-role-from-user system:image-puller system:serviceaccount:HEDEF_PROJE:default -n KAYNAK_PROJE`.

## 11. Kurtarma doğrulaması

```bash
oc rollout status deployment/AD --timeout=300s
oc get pods -l SEÇİCİ
oc describe pod YENİ_POD | sed -n '/^Events:/,$p'
```

Kurtarma, şu koşulların hepsi sağlandığında tamam sayılır:

- Yeni Pod'ların event'lerinde `Successfully pulled image` (veya `already present on machine`) ve `Started` var;
- Bütün Pod'lar `Running` ve `READY`;
- Container başladıktan sonra çökmüyor (çöküyorsa RB-018'e geçin: image düzelince başka bir sorun görünebilir);
- Uygulamanın sağlık uç noktası ve Route başarılı yanıt veriyor.

## 12. Önleme

- **Değişmez etiketler veya digest:** Üretimde `latest` gibi hareketli etiketler yerine sürüm etiketi veya `@sha256:` digest'i kullanın; ImageStream ile içe aktarıp tetikleyiciyle dağıtın (M07).
- **Yayın öncesi denetim:** Pipeline'da yayından önce `skopeo inspect docker://…` ile image'ın var olduğunu ve erişilebildiğini doğrulayın (M28).
- **Kimlik yönetimi:** Robot hesapları, salt okunur token'lar; token süresi dolmadan döndürme takvimi; pull secret'ları yalnızca gereken servis hesabına bağlama.
- **Hız sınırları:** Dış registry'lerdeki image'ları kurum registry'sine veya bir aynaya almak; kimlikli çekme.
- **Kapasite:** Node image deposu için disk izleme ve image çöp toplama eşikleri (M10).

## 13. İzleme önerileri

OpenShift 4.22'nin varsayılan `KubeContainerWaiting` uyarısı yalnızca platform projelerini (`openshift-.*|kube-.*|default`) kapsar, ancak bir container 1 saat boyunca bekleme durumunda kalınca tetiklenir ve `CrashLoopBackOff` nedenini dışlar (kaynak: <https://github.com/openshift/cluster-monitoring-operator/blob/release-4.22/assets/control-plane/prometheus-rule.yaml>, erişim 2026-12-08). Kullanıcı projeleri için kullanıcı iş yükü izlemesi ve proje düzeyinde `PrometheusRule` gerekir (M24).

**PromQL (kube-state-metrics):**

```text
# Image çekme nedeniyle bekleyen container'lar
max_over_time(kube_pod_container_status_waiting_reason{reason=~"ErrImagePull|ImagePullBackOff|InvalidImageName", namespace="PROJE"}[5m]) >= 1

# Projeler arası genel görünüm (cluster yöneticisi): hangi projelerde kaç container bekliyor
sum by (namespace) (kube_pod_container_status_waiting_reason{reason=~"ErrImagePull|ImagePullBackOff"})
```

**Uyarı önerisi:** İlk ifade 10 dakika doğruysa `warning`. İkinci ifade birçok projede aynı anda yükselirse cluster düzeyi bir sorundur (registry, ağ, cluster pull secret): `critical` ve platform ekibine. (İfadeler hedef kümede doğrulanmalı; uyarı kuralları M24'te.)

## 14. Eskalasyon kriterleri

- Event'te ağ (`no such host`, `timeout`), sertifika (`x509`), politika veya disk ifadeleri varsa: **cluster yöneticisine** (proje kullanıcısı çözemez).
- Aynı registry'den çeken birden çok proje etkileniyorsa: **cluster yöneticisine**; registry adı ve ilk hata zamanıyla.
- Özel registry kimliği uygulama ekibinde veya güvenlik ekibindeyse: **uygulama sahibine** (kimliği sohbet veya ticket üzerinden değil, kurumun gizli bilgi kanalıyla isteyin).
- `registry.redhat.io` veya cluster pull secret'ıyla çekilen Red Hat image'ları çekilemiyorsa: **cluster yöneticisine**; abonelik/pull secret yenilenmesi gerekebilir.
- SEV1–SEV2'de 10 dakika içinde neden grubu (ad, kimlik, ağ) belirlenemediyse.

Eskalasyon notunda: tam image adı, event'teki hata ifadesi, etkilenen nesneler ve node'lar, dışarıdan `skopeo inspect` sonucu, zaman çizelgesi. Kimlik bilgisi eklenmez.

## 15. Resmî kaynaklar

- OpenShift 4.22 — Using image pull secrets: `openshift/openshift-docs`, `enterprise-4.22`, `openshift_images/managing_images/using-image-pull-secrets.adoc` (erişim: 2026-12-08)
- OpenShift 4.22 — Investigating pod issues: `support/troubleshooting/investigating-pod-issues.adoc` (erişim: 2026-12-08)
- `oc secrets link` (`--for=pull|mount`): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/secrets/link.go> (erişim: 2026-12-08)
- Başka projedeki image'ları çekme izni (`system:image-puller`): `openshift/openshift-docs`, `enterprise-4.22`, `modules/images-allow-pods-to-reference-images-across-projects.adoc` (erişim: 2026-12-08)
- Politika engeli metinleri: <https://github.com/containers/image/blob/main/docker/docker_image_src.go> ("is blocked in"), <https://github.com/containers/image/blob/main/signature/policy_eval_simple.go> ("is rejected by policy") (erişim: 2026-12-08; depo container-libs'e taşınıyor, metinler aynı)
- Varsayılan uyarı kuralları (`KubeContainerWaiting`): <https://github.com/openshift/cluster-monitoring-operator/blob/release-4.22/assets/control-plane/prometheus-rule.yaml> (erişim: 2026-12-08)
- Kubernetes — Images (image adları, çekme politikası, `ImagePullBackOff`): <https://kubernetes.io/docs/concepts/containers/images/> (erişim: 2026-12-08)
- Kubernetes — Pull an image from a private registry: <https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/> (erişim: 2026-12-08)
- kube-state-metrics Pod metrikleri: <https://github.com/kubernetes/kube-state-metrics/blob/main/docs/metrics/workload/pod-metrics.md> (erişim: 2026-12-08)

## 16. Eğitim kullanımı

| | |
|---|---|
| **Modül** | M06 (LAB/mini proje: bilerek `ImagePullBackOff` veren iş yükü), M08 (ders notu 5.11, LAB-08-07), M36 (ileri break-and-fix) |
| **Ortam** | ENV-00 Developer Sandbox veya ENV-01 OpenShift Local; öğrencinin kendi projesi |
| **Nasıl canlandırılır** | `scripts/m08/break-and-fix.sh --apply` (LAB-08-07; var olmayan etiket ve erişilemeyen depo senaryoları, gerçek kimlik bilgisi kullanılmaz). Arıza tanımları ve cevaplar yalnızca `modules/M08-app-config-storage-troubleshooting/instructor/` altındadır. Ders içi kısa demo: herhangi bir Deployment'ta `oc set image` ile var olmayan bir etiket, sonra `oc rollout undo` |
| **Nasıl sıfırlanır** | `scripts/m08/break-and-fix.sh --delete` (yalnızca `course-lab=lab-08-07` etiketli nesneler) |
| **Sınırlar** | Node ve cluster düzeyi nedenler (N6–N8, N12) Sandbox'ta canlandırılamaz; ENV-01'de `kubeadmin` ile yalnızca eğitmen demosu olarak ve izole bir kümede. Gerçek kimlik bilgisi içeren pull secret senaryoları sınıfta kullanılmaz |
