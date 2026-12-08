# LAB-18-11 — Kurulum Sonrası Doğrulama ve Devir

Bu labda yeni kurulmuş bir cluster'ın sağlıklı olduğunu katman katman kanıtlar, bekleyen sertifika imzalama isteklerini (CSR) bilinçli olarak ele alır, kimlik bilgilerini güvenli biçimde saklar ve cluster'ı işletim ekibine (veya müşteriye) teslim etmek için bir **devir kaydı** hazırlarsınız. Lab herhangi bir kurulu cluster'da çalışır: M18'in 3 + 2 veya compact cluster'ı, LAB-18-07'nin SNO'su ya da kısmi olarak OpenShift Local.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | Kurulu herhangi bir cluster: ENV-08, `ENV-07 (tek host)` (LAB-18-08/09/10 sonrası), `ENV-04 (GCP VM)` (LAB-18-07 SNO), ENV-01 OpenShift Local (kısmi) |
| **Gerekli yetki** | cluster-admin (kurulumun ürettiği `auth/kubeconfig` veya `kubeadmin`). Bütün komutlar salt okunurdur; yalnızca Adım 5'teki CSR onayı yazma işlemidir |
| **Öğrenci başına ortam** | Kendi cluster'ı; sınıfta eğitmenin cluster'ına salt okunur erişim de yeterlidir (Adım 5 hariç) |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu labın OpenShift Local üzerindeki kısmı, pull secret yerleştirilip `crc start` tamamlandıktan sonra bugün yapılabilir. Çok node'lu kısım ENV-08 / `ENV-07 (tek host)` donanımını bekler; sahibi bu ortamı **henüz kurmadı**. Bütün çıktılar **örnek çıktıdır**.

## Amaç

Bu lab sonunda:

- Yeni kurulmuş bir cluster'ın sağlığını ClusterVersion, node, ClusterOperator, MachineConfigPool, etcd ve API katmanlarında **doğrulayabileceksiniz**.
- Cluster'ın "kararlı" olduğunu bir komutla **kanıtlayabileceksiniz**.
- Bekleyen bir CSR'ın kimden geldiğini **inceleyebilecek** ve yalnızca beklenenleri **onaylayabileceksiniz**.
- Bare metal'e özgü kurulum sonrası durumları (ör. image registry'nin `Removed` olması) **tanıyabileceksiniz**.
- `kubeconfig` ve `kubeadmin` parolasını güvenle **saklayabilecek** ve sır içermeyen bir devir kaydı **hazırlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Adım 1–3 ~10 dk · Adım 4 ~7 dk (bekleme dahil) · Adım 5 ~7 dk · Adım 6–7 ~8 dk · Adım 8 ~3 dk · Adım 9 ~7 dk
- Süreler tahminidir.

## Ön Koşullar

- [ ] Kurulu bir cluster ve onun cluster-admin kimliği. Seçenekler:
  - LAB-18-08 / 09 / 10: `~/ocp-install/<dizin>/auth/kubeconfig` (helper'da).
  - LAB-18-07 (SNO): `~/ocp-install/sno/auth/kubeconfig`.
  - OpenShift Local: `crc start` tamamlanmış, `kubeadmin` ile giriş (LAB-16-03 Adım 6).
- [ ] Kurs reposu `~/openshift` altında (helper veya `crc-host`).
- [ ] Kurulumun bittiğinden emin olun (`agent wait-for install-complete` başarıyla döndü).

**Ön kontrol:**

```bash
REPO=~/openshift
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
oc whoami
oc whoami --show-server
oc version
mkdir -p ~/m18/lab-18-11
```

**Açıklama:**

- `export KUBECONFIG=…`: Hangi cluster'a hangi kimlikle bağlanacağınızı belirler. Dizini kendi cluster'ınıza göre değiştirin (`compact`, `sno`, `assisted`). OpenShift Local'da bu satır yerine `eval $(crc oc-env)` ve `oc login -u kubeadmin https://api.crc.testing:6443` kullanın.
- `oc whoami`: Kurulum kubeconfig'inde `system:admin`, OpenShift Local'da `kube:admin` yazar.
- `oc whoami --show-server`: Bağlandığınız API adresi. **Yanlış cluster'da çalışmamak için her labda önce buna bakın.**
- `oc version`: İstemci, sunucu ve Kubernetes sürümleri.

**Örnek çıktı:**

```text
system:admin
https://api.ocp.lab.example.com:6443
Client Version: 5.0.3
Kustomize Version: v5.x.x
Server Version: 5.0.3
Kubernetes Version: v1.36.6
```

Kustomize sürümü örnektir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-08 / `ENV-07 (tek host)` — 3 + 2 veya compact | DOCUMENTED | Ana hedef. Donanım henüz kurulmadı |
| `ENV-04 (GCP VM)` — SNO (LAB-18-07) | DOCUMENTED | `--masters 1 --workers 0`; yük dengeleyici yok (Adım 6'daki `verify-lb.sh` atlanır) |
| ENV-01 OpenShift Local | DOCUMENTED (kısmi) | Kurulum değil, önceden kurulmuş bir görüntüdür (LAB-16-05). Bazı ClusterOperator'lar kaynak tasarrufu için kapalı veya yönetim dışıdır; `cluster-validate.sh` bunları FAIL olarak gösterebilir; bu beklenen bir farktır. Adım 5'te CSR bulunmayabilir |
| ENV-00 Developer Sandbox | Uygulanmaz | cluster-admin yok |

## Senaryo

LAB-18-08'de kurduğunuz cluster'ı yarın sabah müşterinin işletim ekibi devralacak. Ekip lideri "bana ekran görüntüsü değil, kanıt ve bir devir belgesi verin" diyor: cluster gerçekten sağlıklı mı, bekleyen bir iş var mı, ilk hafta neler yapılmalı, yönetici kimliği nerede duruyor? Bu lab o belgeyi üretir.

```mermaid
flowchart TB
    CV["1 · ClusterVersion<br/>sürüm, kanal"] --> N["2 · Node'lar<br/>Ready, roller, IP"]
    N --> CO["3 · ClusterOperator'lar"]
    CO --> ST["4 · Kararlılık<br/>wait-for-stable-cluster"]
    ST --> CSR["5 · MCP + CSR"]
    CSR --> E["6 · etcd, API,<br/>yük dengeleyici"]
    E --> P["7 · Platforma özgü<br/>registry, ağ, Ingress"]
    P --> S["8 · Betikle özet<br/>cluster-validate.sh"]
    S --> H["9 · Kimlik bilgileri<br/>ve devir kaydı"]
```

## Adımlar

### Adım 1 — ClusterVersion: sürüm, kanal, durum

```bash
oc get clusterversion
oc adm upgrade
oc get clusterversion version -o jsonpath='{.spec.channel}{"\n"}{.status.desired.version}{"\n"}'
```

**Açıklama:**

- `oc get clusterversion`: Cluster Version Operator'ın (CVO) gözünden sürüm ve durum. `AVAILABLE=True`, `PROGRESSING=False` beklenir.
- `oc adm upgrade`: Seçeneksiz çalıştırıldığında **hiçbir şeyi değiştirmez**; mevcut sürümü, güncelleme kanalını ve varsa kullanılabilir güncellemeleri listeler. Güncelleme M19'un konusudur; burada yalnızca okuyun.
- `jsonpath='{.spec.channel}…'`: Kanal (ör. `stable-5.0`) ve hedef sürüm; devir kaydına yazılacak.

**Örnek çıktı:**

```text
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.3     True        False         22m     Cluster version is 5.0.3
Cluster version is 5.0.3

Upstream is unset, so the cluster will use an appropriate default.
Channel: stable-5.0 (available channels: ...)
No updates available. You may still upgrade to a specific release image with --to-image or wait for new updates to be available.
stable-5.0
5.0.3
```

`oc adm upgrade` çıktısının metni örnektir; bağlantısız bir cluster'da güncelleme bilgisi alınamadığına dair bir uyarı görebilirsiniz.

**Doğrulama:** `PROGRESSING=False`. `True` ise kurulum veya ilk ayarlar hâlâ sürüyordur; Adım 4'teki kararlılık komutunu bekleyin.

### Adım 2 — Node'lar: sayı, rol, adres, işletim sistemi

```bash
oc get nodes -o wide
oc get nodes -l node-role.kubernetes.io/control-plane -o name
oc get nodes -l 'node-role.kubernetes.io/worker,!node-role.kubernetes.io/control-plane' -o name
```

**Açıklama:**

- `-o wide`: `INTERNAL-IP`, `OS-IMAGE`, `KERNEL-VERSION`, `CONTAINER-RUNTIME` sütunlarını ekler. IP'leri planınızla (LAB-18-01) karşılaştırın.
- `-l node-role.kubernetes.io/control-plane`: Yalnızca control plane node'ları.
- `-l 'node-role.kubernetes.io/worker,!node-role.kubernetes.io/control-plane'`: Worker rolü olup control plane rolü **olmayan** node'lar. Compact ve SNO'da control plane node'ları worker rolünü de taşır; bu seçici onları saymaz.

**Doğrulama:** 3 + 2'de üç ve iki ad; compact'ta üç ve sıfır; SNO'da bir ve sıfır. Bütün node'lar `Ready`. `OS-IMAGE` 5.0'da RHCOS 10.2, 4.22'de RHCOS 9.8 tabanlıdır.

### Adım 3 — ClusterOperator'lar: kim sağlıksız?

```bash
oc get clusteroperators
oc get clusteroperators --no-headers | awk '$3!="True" || $4!="False" || $5!="False"'
```

**Açıklama:**

- `oc get clusteroperators` (`oc get co`): Her platform bileşeninin `AVAILABLE`, `PROGRESSING`, `DEGRADED` durumu.
- `awk '$3!="True" || $4!="False" || $5!="False"'`: Başlıksız çıktıda 3. sütun `AVAILABLE`, 4. `PROGRESSING`, 5. `DEGRADED`'dır. Komut yalnızca **sağlıklı olmayan** satırları yazar; boş çıktı iyidir.

Sorunlu bir Operator görürseniz ayrıntıya inin:

```bash
oc describe clusteroperator <AD>
```

**Açıklama:** `Conditions` bölümündeki `Message` ve `Reason` alanları sorunun nedenini söyler. `<AD>` yerine Operator adını yazın (ör. `authentication`).

**Doğrulama:** İkinci komut boş çıktı verir. OpenShift Local'da boş olmayabilir; görünen satırları LAB-16-05'teki "OpenShift Local neyi yapamaz" listesiyle karşılaştırın.

### Adım 4 — Kararlılığı kanıtlayın

Kurulumdan hemen sonra Operator'lar bir süre durum değiştirebilir. "Şu an yeşil" yerine "bir süredir yeşil" kanıtı isteyin:

```bash
time oc adm wait-for-stable-cluster --minimum-stable-period 5m --timeout 30m
```

**Açıklama:**

- `oc adm wait-for-stable-cluster`: Bütün ClusterOperator'lar `--minimum-stable-period` boyunca kesintisiz sağlıklı kalana kadar bekler; olursa başarıyla, `--timeout` dolarsa hatayla döner. Varsayılanlar: kararlılık süresi 5 dakika, zaman aşımı 1 saat. Zaman aşımı kararlılık süresinden büyük olmalıdır.
- `time`: Komutun ne kadar sürdüğünü yazar; bunu devir kaydına koyabilirsiniz.

**Örnek çıktı (doğrulanmadı):**

```text
All clusteroperators are stable

real    5m12.481s
user    0m0.402s
sys     0m0.118s
```

İleti metni **doğrulanmalı**; komutun başarı kodu (`echo $?` → `0`) asıl kanıttır.

**Doğrulama:** `echo $?` çıktısı `0`.

### Adım 5 — MachineConfigPool'lar ve bekleyen CSR'lar

```bash
oc get machineconfigpools
oc get csr
```

**Açıklama:**

- `oc get machineconfigpools` (`oc get mcp`): Node yapılandırma havuzları. Her havuz `UPDATED=True`, `DEGRADED=False` olmalıdır; `MACHINECOUNT` ile `READYMACHINECOUNT` eşit olmalıdır.
- `oc get csr`: Sertifika imzalama istekleri. Kurulumdan sonra `Pending` istek **kalmamalıdır**; listede yalnızca `Approved,Issued` satırlar beklenir.

**Pending bir CSR görürseniz:** Onaylamadan önce kimden geldiğine bakın.

```bash
oc get csr --no-headers | awk '$NF=="Pending"'
oc get csr <CSR_ADI> -o jsonpath='{.spec.username}{"\n"}{.spec.signerName}{"\n"}'
```

**Açıklama:**

- İlk komut yalnızca son sütunu (`CONDITION`) `Pending` olan satırları gösterir.
- İkinci komut isteği gönderen kimliği ve imzalayıcıyı yazar. İki tür beklenir:
  - **İstemci (client) CSR:** `system:serviceaccount:openshift-machine-config-operator:node-bootstrapper` tarafından, imzalayıcı `kubernetes.io/kube-apiserver-client-kubelet`. Yeni bir node cluster'a ilk kez katılırken gönderir.
  - **Sunucu (serving) CSR:** `system:node:<node-adı>` tarafından, imzalayıcı `kubernetes.io/kubelet-serving`. İstemci CSR'ı onaylandıktan sonra aynı node gönderir.

**Onay kuralları (resmî belge):**

- Önce istemci, sonra sunucu CSR'ları onaylanır.
- Makineyi ekledikten sonraki **bir saat içinde** onaylayın; yoksa sertifikalar döner ve node başına ikiden fazla CSR birikir; hepsini onaylamanız gerekir.
- Sunucu CSR'ı onaylanmazsa `oc exec`, `oc rsh`, `oc logs` o node'daki Pod'lar için çalışmaz (API sunucusu kubelet'e bağlanırken bu sertifikayı ister).
- Machine API olmayan platformlarda (bare metal, `platform: none`) sunucu CSR'larını onaylayacak bir yöntem sizin sorumluluğunuzdadır; ilk sunucu sertifikasından sonraki yenilemeleri `machine-approver` aynı parametrelerle gelirse kendisi onaylar.

Yalnızca **beklediğiniz** bir node'dan gelen isteği onaylayın:

```bash
oc adm certificate approve <CSR_ADI>
```

**Açıklama:** Tek bir CSR'ı onaylar. Bir isteğin kimden geldiğini bilmeden onaylamak, kimliği doğrulanmamış bir makinenin cluster'a node olarak katılmasına izin vermek demektir.

> **Uyarı — Toplu onay:** Resmî belgede bütün bekleyen CSR'ları tek seferde onaylayan bir komut da vardır (`oc get csr -o go-template=… | xargs oc adm certificate approve`). Bu komut, beklemediğiniz istekleri de onaylar. Yalnızca kendi eklediğiniz makineleri beklediğiniz, izole bir lab ağında ve listeyi gözle kontrol ettikten sonra kullanın; LAB-18-12'de ayrıntılı gösterilir.

**Doğrulama:** `oc get csr --no-headers | awk '$NF=="Pending"'` boş çıktı verir. Bir CSR onayladıysanız hangisini ve neden onayladığınızı `~/m18/lab-18-11/csr.md`'ye yazın.

### Adım 6 — etcd, API ve yük dengeleyici

```bash
oc get pods -n openshift-etcd -l app=etcd -o wide
oc get --raw /readyz
"$REPO/scripts/m18/verify-lb.sh" --readyz
```

**Açıklama:**

- `oc get pods -n openshift-etcd -l app=etcd -o wide`: Her control plane node'unda bir etcd Pod'u, hepsi `Running`. 3 + 2 ve compact'ta üç, SNO'da bir. etcd üye sayısı ve quorum M16'da (LAB-16-05) işlenmişti.
- `oc get --raw /readyz`: API sunucusunun hazır olup olmadığı; `ok` beklenir. Bu, yük dengeleyicinin 6443 sağlık kontrolünün sorduğu uç noktadır.
- `verify-lb.sh --readyz`: API'nin **yük dengeleyici üzerinden** `200` döndürdüğünü ve Console Route'unun Ingress yolundan yanıt verdiğini sınar. SNO'da ve OpenShift Local'da yük dengeleyici olmadığı için bu satırı atlayın; V1'de (VIP) betik helper HAProxy'yi değil VIP'i sınamaz, bunun yerine `curl -k https://api.ocp.lab.example.com:6443/readyz` kullanın.

**Örnek çıktı (son komutun ilgili bölümü):**

```text
== Cluster behind the load balancer ==
PASS  https://api.ocp.lab.example.com:6443/readyz -> 200
PASS  https://console-openshift-console.apps.ocp.lab.example.com/ -> 200 (ingress path works)
```

İleti biçimi betiğin kaynak kodundan alınmıştır.

### Adım 7 — Platforma özgü kontroller

```bash
oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}{"\n"}'
oc get network.config cluster -o jsonpath='{.spec.clusterNetwork[*].cidr}{"\n"}{.spec.serviceNetwork[*]}{"\n"}'
oc get ingresses.config cluster -o jsonpath='{.spec.domain}{"\n"}'
oc get configs.imageregistry.operator.openshift.io cluster -o jsonpath='{.spec.managementState}{"\n"}'
```

**Açıklama:**

- `infrastructure cluster` → `platformStatus.type`: Cluster'ın kendini hangi platformda bildiği. V2 (`platform: none`) ve SNO'da `None`, V1'de (`platform: baremetal`) `BareMetal` beklenir.
- `network.config cluster`: Kurulumda seçtiğiniz Pod ve Service ağları (`10.128.0.0/14`, `172.30.0.0/16`). Devir kaydına girer; sonradan değiştirmek çok zordur.
- `ingresses.config cluster` → `spec.domain`: Uygulama Route'larının temel alanı (`apps.ocp.lab.example.com`).
- `configs.imageregistry…` → `managementState`: Paylaşılabilir nesne depolaması sunmayan platformlarda (bare metal dahil) Image Registry Operator kurulumda kendini `Removed` olarak başlatır; böylece kurulum depolama olmadan tamamlanabilir. Bu bir hata **değildir**, ama bir **devir maddesidir**: iç registry'yi kullanmak için daha sonra `Managed`'e alınması ve depolama yapılandırılması gerekir (depolama modülünde). Kurulum günü değiştirmeyin.

**Örnek çıktı:**

```text
None
10.128.0.0/14
172.30.0.0/16
apps.ocp.lab.example.com
Removed
```

`Removed` değeri resmî belgeye göre beklenen değerdir; kendi cluster'ınızda gözlemleyin. OpenShift Local'da bu değer farklı olabilir.

### Adım 8 — Betikle özet ve kanıt

```bash
"$REPO/scripts/m18/cluster-validate.sh" --masters 3 --workers 2 | tee ~/m18/lab-18-11/cluster-validate.txt
```

**Açıklama:**

- `cluster-validate.sh`: Adım 1–6'daki kontrolleri (oturum, `/readyz`, ClusterVersion, node sayıları, ClusterOperator'lar, MCP'ler, bekleyen CSR'lar) tek seferde, salt okunur yapar ve sorunlu her satır için çalıştırılacak komutu önerir. Hiçbir şeyi değiştirmez; CSR onaylamaz.
- `--masters` / `--workers`: Topolojinize göre: 3 + 2 → `3 2`; compact → `3 0`; SNO ve OpenShift Local → `1 0`.
- `tee`: Çıktıyı hem ekrana hem dosyaya yazar. Bu dosya kanıttır: `evidence/` altına koymadan önce API adresini ve alan adını kurumunuzun kuralına göre maskeleyin. Çıktıda sır yoktur.

**Örnek çıktı (son satırlar):**

```text
== Certificate signing requests ==
PASS  no pending CSRs

cluster-validate: 14 passed, 0 warnings, 0 failed
```

Sayılar örnektir.

**OpenShift Local'da:** `--masters 1 --workers 0` ile çalıştırın. Kapalı bileşenler yüzünden `clusteroperator …: not-Available` gibi FAIL satırları görebilirsiniz; her birini LAB-16-05 kanıt tablosuyla açıklayın.

### Adım 9 — Kimlik bilgilerini saklayın ve devir kaydını yazın

**Kimlik bilgileri:**

```bash
ls -l ~/ocp-install/ocp/auth/ ~/ocp-install/ocp/.openshift_install.log
chmod 600 ~/ocp-install/ocp/auth/* ~/ocp-install/ocp/.openshift_install.log
```

**Açıklama:** `auth/kubeconfig` sertifika tabanlı, süresiz gibi davranan bir yönetici kimliğidir (kaybolursa iptal etmek zordur); `auth/kubeadmin-password` geçici yönetici kullanıcısının parolasıdır. `.openshift_install.log` da sırdır: `wait-for install-complete` / `agent wait-for install-complete` `kubeadmin` parolasını bu dosyaya açık metin olarak yazar. Assisted Installer'da (LAB-18-10) yerel log dosyası yoktur; parola ve `kubeconfig` konsoldan indirilir. Üçü de:

- bir parola yöneticisine veya şifreli bir kasaya alınır;
- helper'da mod `600` ile, repo dışında kalır;
- e-postayla, sohbet kanalıyla, ekran görüntüsüyle paylaşılmaz;
- devir kaydına **yazılmaz**; kayıtta yalnızca "nerede saklandığı" yazar;
- destek kaydına olduğu gibi eklenmez: `auth/` hiç gönderilmez, log dosyasının yalnızca parolası maskelenmiş kopyası gönderilir (ders notu 5.12).

Kalıcı bir kimlik sağlayıcının (identity provider) yapılandırılması ve ardından `kubeadmin`'in kaldırılması kurulum günü yapılmaz; devir kaydında "ilk hafta" maddesi olarak planlanır (M10, M31). Kaldırma, en az bir kimlik sağlayıcı kullanıcısına `cluster-admin` verildiği ve o kullanıcıyla giriş denendiği **sonra** `oc delete secret kubeadmin -n kube-system` ile yapılır; sıra ters olursa cluster'a yalnızca `auth/kubeconfig` ile erişebilirsiniz. Parola log dosyasında da durduğu için bu adım, log dosyasının yanlışlıkla paylaşılması riskini de kapatır. Bu labda bu komutu **çalıştırmayın**.

> **Uyarı — İlk 24 saat:** Kurulumdan sonraki ilk gün içinde cluster sertifikalarının ilk yenileme döngüsü gerçekleşir; bu sürede cluster'ı kapatmayın. Kuralın hedef sürümdeki tam ifadesi **doğrulanmalı**.

**Devir kaydı:** Sır içermeyen bilgileri otomatik toplayın:

```bash
{
  echo "# Devir kaydı — $(date +%F)"
  echo
  echo "| Alan | Değer |"
  echo "|---|---|"
  echo "| API adresi | $(oc whoami --show-server) |"
  echo "| Sürüm / kanal | $(oc get clusterversion version -o jsonpath='{.status.desired.version} / {.spec.channel}') |"
  echo "| Platform | $(oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}') |"
  echo "| Ingress alanı | $(oc get ingresses.config cluster -o jsonpath='{.spec.domain}') |"
  echo "| Pod / Service ağı | $(oc get network.config cluster -o jsonpath='{.spec.clusterNetwork[*].cidr} / {.spec.serviceNetwork[*]}') |"
  echo "| Control plane node sayısı | $(oc get nodes -l node-role.kubernetes.io/control-plane -o name | wc -l | tr -d ' ') |"
  echo "| Yalnızca worker node sayısı | $(oc get nodes -l 'node-role.kubernetes.io/worker,!node-role.kubernetes.io/control-plane' -o name | wc -l | tr -d ' ') |"
  echo "| Image registry | $(oc get configs.imageregistry.operator.openshift.io cluster -o jsonpath='{.spec.managementState}') |"
} > ~/m18/lab-18-11/devir-kaydi.md
cat ~/m18/lab-18-11/devir-kaydi.md
```

**Açıklama:** `{ … } > dosya` bloğundaki bütün `echo` çıktılarını tek bir dosyaya yazar. Her `$(…)` bir `oc` sorgusunun sonucunu tabloya yerleştirir. Hiçbir sorgu sır döndürmez. Cluster kimliği (`clusterID`) bilerek eklenmedi: abonelik ve destek kayıtlarıyla ilişkilidir; gerekiyorsa kurum içi kayda ayrı yazın.

Sonra kalan bölümleri kursun devir kaydı şablonundan ekleyin: [`labs/files/lab-18-11/handover-record.md`](files/lab-18-11/handover-record.md). Şablonun üst tablosu yukarıdaki blokla zaten üretildi; aşağıdaki komut "Node envanteri" bölümünden sonrasını dosyanın sonuna ekler:

```bash
H="$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-11/handover-record.md"
sed -n '/^## Node envanteri/,$p' "$H" >> ~/m18/lab-18-11/devir-kaydi.md
grep -n '^## ' ~/m18/lab-18-11/devir-kaydi.md
```

**Açıklama:**

- `sed -n '/^## Node envanteri/,$p'`: Şablonda `## Node envanteri` satırından dosyanın sonuna (`$`) kadar olan satırları yazar; başlık ve uyarı paragrafı alınmaz, çünkü onların karşılığını üstteki blok üretti.
- `>>`: Dosyanın üzerine yazmaz, sonuna ekler.
- `grep -n '^## '`: Bölüm başlıklarını listeler: Node envanteri, Kanıtlar, Kimlik bilgileri (yalnızca konum), Bilinen durumlar, İlk hafta yapılacaklar, Altyapı bağımlılıkları, Teslim.

Ardından dosyayı bir düzenleyiciyle açıp `<…>` yer tutucularını doldurun. Node envanteri için LAB-18-01'in çalışma sayfasını (`labs/files/common/inventory-worksheet.md`) kullanın. "Kimlik bilgileri" bölümüne yalnızca **konum** ve **sorumlu rol** yazılır; `.openshift_install.log` için de konumu veya silindiği tarihi yazın. "İlk hafta yapılacaklar" listesinde `kubeadmin`'in kaldırılması kimlik sağlayıcıdan **sonra** gelir (yukarıdaki açıklama).

**Doğrulama:** `devir-kaydi.md` bir ekip arkadaşınızın yalnızca bu dosyayla "cluster'a nereden bağlanırım, ne durumda, ilk hafta ne yapılacak" sorularını yanıtlayabileceği hâlde; içinde parola, token, pull secret veya kubeconfig içeriği yok:

```bash
grep -niE 'password|token|pullSecret|BEGIN CERTIFICATE|client-key-data' ~/m18/lab-18-11/devir-kaydi.md
```

Beklenen: hiçbir satır (veya yalnızca sizin yazdığınız "kubeadmin parolası: <kasa adı>" gibi konum satırları).

## Sonuç Doğrulaması

- [ ] `oc get clusterversion` → `AVAILABLE=True`, `PROGRESSING=False`.
- [ ] Node sayıları topolojiyle uyumlu, hepsi `Ready`.
- [ ] Sağlıksız ClusterOperator yok (OpenShift Local'da açıklanmış istisnalar).
- [ ] `oc adm wait-for-stable-cluster` başarıyla döndü.
- [ ] Bekleyen CSR yok; onaylanan varsa gerekçesi `csr.md`'de.
- [ ] `cluster-validate.txt` ve `devir-kaydi.md` hazır ve sır içermiyor.
- [ ] `auth/*` ve `.openshift_install.log` mod `600`; `auth/` kopyası parola yöneticisinde, kurulum dizininin yedeği kasada.

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `oc` yanlış cluster'ı gösteriyor | Eski `KUBECONFIG` veya `~/.kube/config` bağlamı | `oc whoami --show-server`; `echo $KUBECONFIG` |
| `cluster-validate.sh`: `worker-only nodes: 0, expected 2` | Worker'lar katılmadı; CSR bekliyor | Adım 5; `oc get csr` |
| `wait-for-stable-cluster` zaman aşımı | Bir Operator gidip geliyor (ör. `authentication`, `ingress`) | `oc get co -w`; `oc describe co <ad>`; çoğu zaman `*.apps` DNS'i veya Ingress yük dengeleyici |
| `oc logs` / `oc rsh` bir node'daki Pod için hata veriyor | O node'un sunucu CSR'ı onaylanmamış | Adım 5: `system:node:<ad>` isteğini inceleyip onaylayın |
| Image registry `Removed` | Bare metal'de beklenen | Hata değil; devir kaydında "bilinen durum" |
| MCP `UPDATING=True` uzun süre | Kurulum sonrası ilk yapılandırma uygulanıyor | Bekleyin; `oc describe mcp <ad>` |
| `verify-lb.sh --readyz` V1'de başarısız | Betik V2 (helper HAProxy) içindir | VIP'i doğrudan `curl -k https://api…:6443/readyz` ile sınayın |

## Temizlik

Bu lab cluster'da yalnızca (varsa) CSR onayı yapar; geri alınacak bir şey yoktur. Not dosyalarınız kalır.

```bash
ls -l ~/m18/lab-18-11/
```

`cluster-validate.txt` dosyasını `evidence/LAB-18-11/` altına koyacaksanız API adresini ve alan adını kurum kuralınıza göre maskeleyin; `evidence/` altında sır, IP planı dışındaki kişisel bilgi veya parola olmaz.

## Challenge

1. **Devir provası:** Devir kaydınızı bir ekip arkadaşınıza verin. O yalnızca kayda bakarak (size soru sormadan) cluster'a bağlanmayı, sağlığını doğrulamayı ve "ilk hafta" listesinin ilk maddesini planlamayı denesin. Takıldığı her yeri kayda ekleyin.
2. **Otomatik CSR onayı tasarımı:** Bare metal'de sunucu CSR'larını onaylamak için resmî belgenin istediği üç denetimi (isteği kim gönderdi, hangi grupta, node kimliği doğru mu) yapan bir yöntemi **sözde kodla** tasarlayın. Hangi bilgiyi nereden doğrularsınız? Bu yöntem neden "hepsini onayla"dan güvenlidir?
3. **OpenShift Local farkı:** `cluster-validate.sh --masters 1 --workers 0` çıktısındaki her FAIL'i, OpenShift Local'ın bir kurulum değil önceden kurulmuş bir görüntü olmasıyla ilişkilendirin (LAB-16-05).

**İpucu:** 2 için CSR nesnesinin `spec.username`, `spec.groups` alanlarına ve isteğin içindeki adlara (`oc get csr <ad> -o jsonpath='{.spec.request}' | base64 -d | openssl req -noout -text`) bakın. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ne zaman:** Çok node'lu kurulum (LAB-18-08) bittikten hemen sonra, S11 ile birlikte. Donanım yoksa öğrenciler OpenShift Local veya SNO üzerinde yapar; eğitmen çok node'lu cluster'da gösterir.
- **Süre:** ~45 dk; `wait-for-stable-cluster` en az 5 dk bekler, bu sürede Adım 7'yi anlatın.
- **Vurgulanacak noktalar:** (1) "Yeşil" değil "kararlı yeşil". (2) CSR'ı kimden geldiğine bakmadan onaylamak güvenlik açığıdır; bir saat kuralı. (3) Image registry `Removed` bare metal'de beklenir. (4) Kimlik bilgileri devir kaydına yazılmaz; yalnızca konumu yazılır. `.openshift_install.log` da parolayı içerir; destek kaydına maskelenmiş kopyası gider. (5) İlk 24 saat kapatılmaz.
- **Takılma noktaları:** Yanlış `KUBECONFIG`; `--workers` değerini topolojiye göre değiştirmemek; OpenShift Local'daki FAIL'leri "kurulum bozuk" sanmak; devir kaydına `kubeadmin` parolasını yazmak.
- **Sınıfa soru:** "Bir CSR `system:node:worker7` adına geliyor ama sizin worker7'niz yok. Ne yaparsınız?" (Onaylamayın; ağda kim var, araştırın.)
- Zaman planı: `instructor/notes.md` S11; demo: `demo-script.md` Demo E.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); devir kaydı şablonu `labs/files/lab-18-11/handover-record.md` dosyasına taşındı |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: ENV-08 / `ENV-07 (tek host)` cluster'ı, LAB-18-07 SNO, OpenShift Local 2.65.0 / 5.0.0) |
| Kanıt | — (`evidence/LAB-18-11/` henüz yok) |
| Statik kontrol | CSR onay kuralları ve istek türleri (`installation-approve-csrs.adoc`, `csr-management.adoc`), image registry `Removed` (`registry-removed.adoc`) openshift-docs `enterprise-5.0` ve `enterprise-4.22` dallarında doğrulandı (aynı). `oc adm wait-for-stable-cluster` seçenekleri ve varsayılanları `openshift/oc` `release-4.22` ve `release-5.0` kaynak kodunda doğrulandı. `cluster-validate.sh` ve `verify-lb.sh` iletileri betik kaynak kodundan |
| Açık engeller (doğrulanmalı) | `wait-for-stable-cluster` başarı iletisi; `oc adm upgrade` çıktı biçimi; OpenShift Local'da image registry durumu ve FAIL listesi; ilk 24 saat kuralının 5.0'daki ifadesi; imzalayıcı adlarının (`signerName`) gerçek cluster'da gözlenmesi |

## Kaynaklar

- CSR onayı: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-approve-csrs.adoc> — 2026-12-08
- CSR yönetimi (bare metal / UPI sorumluluğu): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/csr-management.adoc> — 2026-12-08
- Image registry'nin kurulumda `Removed` olması: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/registry-removed.adoc> — 2026-12-08
- `oc adm wait-for-stable-cluster`: <https://github.com/openshift/oc/blob/release-5.0/pkg/cli/admin/waitforstable/command.go> — 2026-12-08
- Kursun betikleri: `scripts/m18/cluster-validate.sh`, `scripts/m18/verify-lb.sh`
