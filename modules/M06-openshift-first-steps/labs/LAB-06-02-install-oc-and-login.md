# LAB-06-02 — `oc` Kurulumu ve Giriş

Bu labda `oc` istemcisini kendi işletim sisteminize kurar, token'ı ekrana ve komut geçmişine sızdırmadan cluster'a giriş yapar, `oc version` ile istemci–sunucu uyumunu kontrol eder ve kubeconfig'teki bağlamlar arasında M04'ün yerel cluster'ını OpenShift'ten ayırırsınız.

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk (kurulum sorunsuzsa; sınıfta ödev olarak verilip derste doğrulanması önerilir) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox (Yol A: kendi bilgisayarınıza kurulum) · ENV-01 OpenShift Local (Yol B: GCP VM'deki hazır `oc`; isteğe bağlı Mac kurulumu) |
| **Gerekli yetki** | developer. Bilgisayarınızda yönetici (sudo/Administrator) yetkisi **gerekmez**: `oc` kendi ev dizininize kurulur |
| **Öğrenci başına ortam** | Kendi bilgisayarı + kendi Sandbox'ı; ve/veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- İşletim sisteminize ve işlemci mimarinize uygun `oc` paketini **seçebilecek** ve `PATH`'e **kurabileceksiniz**.
- Token ile (ENV-00) veya kullanıcı adı ve parolayla (ENV-01) **giriş yapabilecek**, token'ı geçmişe yazmadan **kullanabileceksiniz**.
- `oc version` çıktısında istemci ve sunucu sürümlerini **karşılaştırabileceksiniz**.
- `oc whoami`, `--show-server`, `--show-context` ve `oc config get-contexts` ile hangi cluster'a bağlı olduğunuzu **kanıtlayabilecek**, M04'ün yerel context'ini OpenShift'ten **ayırt edebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** ~25 dk (indirme hızına bağlı; Mac arşivi ~31 MB) · **Temizlik:** 2 dk · challenge (isteğe bağlı) 10 dk
- Süreler tahminidir. Sınıfta en çok vakit alan labdır: işletim sistemi farkları, `PATH`, macOS güvenlik onayı, kurumsal proxy.

## Ön Koşullar

- [ ] Ders notunun 5.2 (`oc` kurulumu) ve 5.3 (`oc login`, token, bağlam) bölümlerini okudunuz.
- [ ] LAB-06-01: Console'a girebiliyorsunuz.
- [ ] **ENV-00:** Kendi bilgisayarınızda bir terminal (macOS: Terminal, zsh; Linux: bash; Windows: PowerShell).
- [ ] **ENV-01:** LAB-06-07 Adım 1–3: VM çalışıyor, `crc status` iki satırda `Running`.
- [ ] Bilgisayarınızda kubeconfig varsa yedeği: kubeconfig'iniz M04'ün `kind` context'ini içeriyorsa bu labdan sonra da içermeye devam eder; yine de bir kopya alın.

```bash
ls -l ~/.kube/config 2>/dev/null && cp ~/.kube/config ~/.kube/config.before-m06
```

**Açıklama:** `ls -l` dosya varsa bilgilerini gösterir; `2>/dev/null` dosya yoksa hata mesajını gizler. `&&` yalnızca dosya varsa kopyalar. Kopya da sır içerir; paylaşmayın. (Windows'ta bu adımı atlayabilirsiniz.)

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | `oc`'u kendi bilgisayarınıza kurarsınız (Yol A). Giriş token ile yapılır. Console'daki **Command line tools** sayfasındaki dosya adları, **Display Token** sayfasının düzeni, token ömrü ve `--web` girişinin Sandbox'ta çalışıp çalışmadığı doğrulanmalı. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | VM'de `oc` OpenShift Local ile hazır gelir (`crc oc-env`); kurulum gerekmez (Yol B). Mac'ten bağlanmak isteğe bağlıdır ve SOCKS tüneli ister (ENV-01 kılavuzu G.3–G.4). Yol B1–B3 ve Adım C VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0); B4 (Mac) prova edilmedi. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Yol B'nin VM adımları kendi bilgisayarınızda aynen geçerlidir; tünel gerekmez. |

## Senaryo

Console'u tanıdınız, ama günlük işlerin çoğu terminalde yapılır: betik yazmak, çıktıyı süzmek, aynı işlemi tekrarlamak. Bu labda kendi bilgisayarınızı OpenShift'e bağlayacak ve "şu an hangi cluster'dayım?" sorusuna her zaman kanıtla yanıt vermeyi öğreneceksiniz. M04'te kubeconfig'inize `kind-m04` context'i yazılmıştı; bu labdan sonra aynı dosyada OpenShift bağlamları da olacak.

```mermaid
flowchart LR
    subgraph PC["Bilgisayarınız / GCP VM"]
        OC["oc"] --> KC["~/.kube/config"]
        K["kubectl (M04)"] --> KC
    end
    KC -->|"context: kind-m04"| KIND["kind cluster (M04)"]
    KC -->|"context: .../api-...:6443/kullanıcı"| SBX["Developer Sandbox API"]
    KC -->|"context: crc-developer"| CRC["OpenShift Local API<br/>api.crc.testing:6443"]
```

Oluşturulacaklar: `~/bin/oc` (veya Windows'ta `%USERPROFILE%\bin\oc.exe`); kubeconfig'te yeni cluster/kullanıcı/context kayıtları (token içerir). OpenShift'te hiçbir nesne oluşturulmaz.

---

## Yol A — ENV-00: `oc`'u kendi bilgisayarınıza kurun ve Sandbox'a girin

### Adım A1 — Mimarinizi ve Sandbox sürümünü öğrenin

macOS ve Linux'ta:

```bash
uname -s
uname -m
```

**Açıklama:** `uname -s` işletim sistemini (`Darwin` = macOS, `Linux`), `uname -m` işlemci mimarisini yazar: `arm64` (Apple silicon M1–M4), `x86_64` (Intel/AMD), `aarch64` (ARM Linux).

Windows'ta (PowerShell):

```powershell
$env:PROCESSOR_ARCHITECTURE
```

**Açıklama:** `AMD64` 64 bit Intel/AMD işlemci demektir.

Console'da **?** → **About** ile Sandbox'ın OpenShift sürümünü not edin (LAB-06-01 Adım 1). Bu sürümü `OC_VERSION` olarak kullanacaksınız.

**Doğrulama:** Mimariyi ve sürümü not ettiniz.

### Adım A2 — Arşivi indirin

**Önerilen yol: Console'dan.** Console'da **?** → **Command line tools** → `oc` bölümünde işletim sisteminize ve mimarinize uygun bağlantıya tıklayın (örneğin "Download oc for Mac for ARM 64"). Dosya tarayıcınızın indirme klasörüne (`~/Downloads`) iner.

**Açıklama:** Console'daki bağlantılar, bağlı olduğunuz cluster'ın sürümüne uygun `oc`'u verir; sürüm uyumunu düşünmenize gerek kalmaz. İnen dosyanın adı `oc.zip`, `oc.tar` veya `openshift-client-...tar.gz` olabilir (doğrulanmalı); bir sonraki adım üç biçimi de kapsar.

**Alternatif yol (macOS ve Linux): resmî istemci aynasından, belirli bir sürüm.** `OC_VERSION` değerini Adım A1'de not ettiğiniz **tam** sürümle değiştirin (ör. `5.0.3`). Aynada o sürümün klasörü yoksa en yakın z-sürümünü seçin.

```bash
OC_VERSION=5.0.3
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)  OC_PKG=openshift-client-mac-arm64.tar.gz ;;
  Darwin-x86_64) OC_PKG=openshift-client-mac.tar.gz ;;
  Linux-x86_64)  OC_PKG=openshift-client-linux.tar.gz ;;
  *) echo "Unsupported platform: $(uname -s)-$(uname -m)"; OC_PKG="" ;;
esac
echo "$OC_PKG"
if [ -n "$OC_PKG" ]; then
  curl -fL -o ~/Downloads/"$OC_PKG" "https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${OC_VERSION}/${OC_PKG}"
  ls -lh ~/Downloads/"$OC_PKG"
fi
```

**Açıklama:**

- `case ... esac`: İşletim sistemi ve mimariye göre doğru dosya adını `OC_PKG` değişkenine yazar. Mac adları ENV-01 kılavuzu G.3'te doğrulanmıştır; Linux adı aynanın klasör listesinden kontrol edilmelidir (doğrulanmalı).
- `curl -fL -o DOSYA URL`: `-f` sunucu hata verirse (ör. 404) sessizce boş dosya yazmak yerine hata ile çıkar; `-L` yönlendirmeleri izler; `-o` hedef dosya.
- `ls -lh`: Dosyanın indiğini ve boyutunu gösterir (yaklaşık 30 MB beklenir).
- Klasör listesini tarayıcıda görmek için: `https://mirror.openshift.com/pub/openshift-v4/clients/ocp/` → sürüm klasörü.

**Windows:** Console'daki **Command line tools** bağlantısını kullanın (veya aynada `openshift-client-windows.zip`).

**Doğrulama:** İndirme klasöründe arşiv var.

### Adım A3 — `oc`'u `~/bin` dizinine kurun

**macOS ve Linux:**

```bash
mkdir -p ~/bin
cd ~/Downloads
ls -1 | grep -E '^(oc\.(zip|tar(\.gz)?)|openshift-client-.*\.(tar\.gz|zip))$'
```

**Açıklama:** `mkdir -p ~/bin` ev dizininizde `bin` klasörünü oluşturur (varsa hata vermez). `ls -1 | grep ...` indirme klasöründeki `oc` arşivlerini listeler; birden fazla görürseniz en son indirdiğinizi kullanın.

Arşivin türüne göre **yalnızca birini** çalıştırın (`DOSYA`'yı listedeki adla değiştirin):

```bash
tar -xf DOSYA -C ~/bin oc
```

```bash
unzip -o DOSYA oc -d ~/bin
```

**Açıklama:** `.tar` ve `.tar.gz` dosyaları için `tar -xf`, `.zip` dosyaları için `unzip` kullanılır. İkisi de arşivden **yalnızca** `oc` dosyasını çıkarır ve `~/bin` içine koyar. Arşivdeki `kubectl`'i bilerek çıkarmıyoruz: M04'te kurduğunuz `kubectl`'i değiştirmek istemiyoruz. (`tar` bazı sürümlerde dosyayı `./oc` adıyla tutar; "Not found in archive" hatası alırsanız komuttaki `oc` yerine `./oc` yazın.)

`PATH`'e ekleyin ve deneyin:

```bash
chmod +x ~/bin/oc
echo "$SHELL"
grep -q 'HOME/bin' ~/.zshrc 2>/dev/null || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
grep -q 'HOME/bin' ~/.bashrc 2>/dev/null || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/bin:$PATH"
command -v oc
oc version --client
```

**Açıklama:**

- `chmod +x`: Dosyayı çalıştırılabilir yapar.
- `echo "$SHELL"`: Kabuğunuzu gösterir (`/bin/zsh` macOS varsayılanı, `/bin/bash` Linux'ta yaygın).
- `grep -q ... || echo ... >> DOSYA`: `PATH` satırı yoksa kabuğun başlangıç dosyasına ekler; varsa ikinci kez eklemez. İki dosyaya da eklemek zararsızdır; kullanmadığınız kabuğun dosyası yalnızca oluşturulur.
- `export PATH=...`: Ayarı bu terminalde hemen geçerli kılar (yeni terminaller dosyadan okur).
- `command -v oc`: Kabuğun hangi `oc`'u bulduğunu yazar; `~/bin/oc` görmelisiniz.
- `oc version --client`: Yalnızca istemci sürümünü yazar.

**macOS'ta "cannot be opened because the developer cannot be verified":** Dosyayı tarayıcıyla indirdiyseniz macOS onu karantinaya almış olabilir. Dosyayı **yalnızca resmî adresten** (Console veya `mirror.openshift.com`) indirdiyseniz:

```bash
xattr -l ~/bin/oc
xattr -d com.apple.quarantine ~/bin/oc
```

**Açıklama:** `xattr -l` dosyanın ek özniteliklerini listeler; `com.apple.quarantine` görüyorsanız macOS dosyayı internetten gelmiş olarak işaretlemiştir. `xattr -d` bu işareti kaldırır. Kaynağından emin olmadığınız bir dosya için bunu yapmayın.

**Windows (PowerShell):**

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\bin" | Out-Null
Get-ChildItem "$HOME\Downloads" -Filter "*.zip" | Where-Object { $_.Name -match '^(oc|openshift-client)' }
```

**Açıklama:** İlk satır `C:\Users\<siz>\bin` klasörünü oluşturur. İkinci satır indirme klasöründeki `oc` arşivlerini listeler.

`DOSYA.zip` yerine listedeki adı yazın:

```powershell
Expand-Archive -Path "$HOME\Downloads\DOSYA.zip" -DestinationPath "$HOME\Downloads\oc-extract" -Force
Copy-Item "$HOME\Downloads\oc-extract\oc.exe" "$HOME\bin\oc.exe" -Force
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$HOME\bin*") { [Environment]::SetEnvironmentVariable("Path", "$userPath;$HOME\bin", "User") }
```

**Açıklama:**

- `Expand-Archive`: ZIP'i geçici bir klasöre açar. `Copy-Item`: yalnızca `oc.exe`'yi `bin` klasörüne kopyalar.
- Son iki satır `bin` klasörünü **kullanıcınızın** `Path` değişkenine kalıcı olarak ekler (yönetici yetkisi gerekmez); zaten varsa eklemez.

PowerShell penceresini **kapatıp yeniden açın**, sonra:

```powershell
Get-Command oc
oc version --client
```

**Örnek çıktı (`oc version --client`, bütün sistemler):**

```text
Client Version: 5.0.3
Kustomize Version: v5.6.0
```

**Doğrulama:** `oc version --client` bir sürüm yazıyor ve bu sürüm Adım A1'deki Sandbox sürümüyle aynı (veya aynı X.Y).

### Adım A4 — Sandbox'a token ile girin (geçmişe yazmadan)

> **Uyarı — Token bir sırdır:** Bu adımda ekran paylaşıyorsanız paylaşımı **durdurun**. **Display Token** sayfasını projeksiyonda açmayın. Token'ı bir dosyaya, sohbet penceresine veya not uygulamasına yapıştırmayın.

1. Console'da sağ üstte kullanıcı adınız → **Copy login command**. Yeni bir sekme açılır; gerekirse yeniden giriş yapın.
2. **Display Token**'a tıklayın. Sayfada "Your API token is" altında `sha256~` ile başlayan token'ı ve "Log in with this token" altında hazır bir `oc login` komutu görürsünüz.
3. Hazır komuttaki `--server=https://api....:6443` değerini (token'ı değil) bir kenara not edin. Bu değer sır değildir.
4. Terminalde (macOS/Linux):

```bash
read -rs OC_TOKEN
```

Komuttan sonra ekranda bir şey görünmez; token'ı (yalnızca `sha256~...` kısmını) kopyalayıp yapıştırın ve `Enter`'a basın.

```bash
oc login --token="$OC_TOKEN" --server=https://api.SANDBOX_CLUSTER_ADRESI:6443
unset OC_TOKEN
```

**Açıklama:**

- `read -rs OC_TOKEN`: Token'ı ekranda göstermeden (`-s`) ve olduğu gibi (`-r`) `OC_TOKEN` değişkenine okur.
- `oc login --token="$OC_TOKEN" --server=...`: Token ile giriş yapar. `SANDBOX_CLUSTER_ADRESI` yer tutucudur; 3. maddede not ettiğiniz `--server` değerini yazın. Kabuk geçmişine `$OC_TOKEN` metni yazılır, token'ın kendisi yazılmaz.
- `unset OC_TOKEN`: Değişkeni siler.
- `oc login`, token'ı ve sunucu bilgisini kubeconfig'e yazar ve projenizi seçer.

**Windows (PowerShell):** En güvenli yol, token'ı hiç yapıştırmamaktır: `oc login --web --server=https://api.SANDBOX_CLUSTER_ADRESI:6443` (Sandbox'ta çalıştığı **doğrulanmalı**). Bu çalışmazsa **Display Token** sayfasındaki hazır komutu yapıştırın ve girişten sonra PowerShell geçmiş dosyasından o satırı silin; dosyanın yerini `(Get-PSReadLineOption).HistorySavePath` yazar.

**Örnek çıktı:**

```text
Logged into "https://api.SANDBOX_CLUSTER_ADRESI:6443" as "<KULLANICI>" using the token provided.

You have one project on this server: "<KULLANICI>-dev"

Using project "<KULLANICI>-dev".
```

**Doğrulama:** `Logged into ...` ve `Using project "<KULLANICI>-dev"` satırları göründü. Terminal geçmişinizde (`history | tail -3`) token görünmüyor.

> **İpucu:** `oc login` komutunu **Display Token** sayfasından olduğu gibi yapıştırmak da çalışır ve resmî belgede anlatılan yoldur; tek farkı token'ın geçmişe yazılmasıdır. Bunu yaptıysanız: zsh'de `~/.zsh_history`, bash'te `~/.bash_history` dosyasından o satırı silin ve token'ın ömrünü kısaltmak için işiniz bitince `oc logout` yapın.

### Adım A5 — Nerede olduğunuzu kanıtlayın

```bash
oc whoami
oc whoami --show-server
oc whoami --show-context
oc whoami --show-console
oc project
oc version
```

**Açıklama:** Kullanıcınız, API sunucusu, kubeconfig'teki bağlam adı, Console adresi, etkin proje ve istemci–sunucu sürümleri (ders notu 5.3.2). `oc version`'daki `Server Version` satırı Console'daki **About** ile aynı olmalıdır.

**Örnek çıktı:**

```text
<KULLANICI>
https://api.SANDBOX_CLUSTER_ADRESI:6443
<KULLANICI>-dev/api-SANDBOX_CLUSTER_ADRESI:6443/<KULLANICI>
https://console-openshift-console.apps.SANDBOX_CLUSTER_ADRESI
Using project "<KULLANICI>-dev" on server "https://api.SANDBOX_CLUSTER_ADRESI:6443".
Client Version: 5.0.3
Kustomize Version: v5.6.0
Server Version: 5.0.3
Kubernetes Version: v1.36.6
```

> **Not — `Server Version` satırı:** OpenShift Local 5.0.0 provasında normal kullanıcı (`developer`) için `oc version` çıktısında `Server Version` satırı **çıkmadı**; yalnızca `Kubernetes Version` vardı (Yol B, Adım B2). Sandbox'ta da aynı olabilir (Sandbox'ta doğrulanmadı). Satır yoksa OpenShift sürümünü Console'daki **?** → **About**'tan okuyun.

**Doğrulama:** `Client Version` ile `Server Version` (yoksa Console **About**'taki sürüm) aynı X.Y; `oc whoami` Red Hat kullanıcı adınız.

### Adım A6 — M04'ün context'i ile Sandbox'ı ayırt edin

```bash
oc config get-contexts
kubectl config current-context
```

**Açıklama:** İlk komut kubeconfig'teki bütün bağlamları listeler; `*` etkin olanı gösterir. M04'ü **bu bilgisayarda** yaptıysanız listede `kind-m04` de görünür. İkinci komut, M04'ün `kubectl`'inin de aynı dosyayı okuduğunu ve şu an **Sandbox'a** baktığını gösterir. (M04'ü GCP VM'de yaptıysanız bu bilgisayarda `kind-m04` görmezsiniz; `kubectl` kurulu değilse ikinci komut hata verir, sorun değildir.)

**Örnek çıktı:**

```text
CURRENT   NAME                                                    CLUSTER                              AUTHINFO                                          NAMESPACE
          kind-m04                                                kind-m04                             kind-m04
*         <KULLANICI>-dev/api-SANDBOX_CLUSTER_ADRESI:6443/<KULLANICI>   api-SANDBOX_CLUSTER_ADRESI:6443   <KULLANICI>/api-SANDBOX_CLUSTER_ADRESI:6443   <KULLANICI>-dev
<KULLANICI>-dev/api-SANDBOX_CLUSTER_ADRESI:6443/<KULLANICI>
```

Uzun adı kısaltmak isterseniz (isteğe bağlı):

```bash
oc config rename-context "$(oc whoami --show-context)" sandbox
oc config get-contexts
```

**Açıklama:** `oc config rename-context ESKİ YENİ` yalnızca context'in adını değiştirir; cluster ve kullanıcı kayıtları aynı kalır. `$(oc whoami --show-context)` etkin context'in adını yerine koyar.

**Doğrulama:** Etkin context Sandbox; `kind-m04` (varsa) etkin değil.

---

## Yol B — ENV-01: GCP VM'deki hazır `oc` ile girin

### Adım B1 — VM'de `oc`'u hazırlayın

VM'e bağlanın (Cloud Shell'den `gcloud compute ssh ... --tunnel-through-iap` veya Mac'ten `ssh crc-gcp`), sonra:

```bash
eval $(crc oc-env)
command -v oc
oc version --client
command -v kubectl
```

**Açıklama:**

- `eval $(crc oc-env)`: OpenShift Local'ın `oc`'unu bu terminalin `PATH`'ine ekler. VM'e `oc` kurmanız gerekmez; OpenShift Local cluster sürümüyle eşleşen `oc`'u kendisi getirir.
- `command -v oc`: Kullanılan `oc`'un yolunu yazar: `/home/<KULLANICI>/.crc/bin/oc/oc`.
- `command -v kubectl`: M04'ü bu VM'de yaptıysanız `/usr/local/bin/kubectl` (v1.37.3) görünür. Bu `kubectl` OpenShift 5.0 ile bir alt sürüm farkı içindedir, 4.22 ile değildir; OpenShift'te `oc` kullanın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
/home/kullaniciadi/.crc/bin/oc/oc
Client Version: 5.0.0
Kustomize Version: v5.8.1
/usr/local/bin/kubectl
```

![LAB-06-02 Adım B1: VM'deki hazır oc](images/LAB-06-02-adim-B1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `~/.crc/bin/oc/oc`: Kullandığınız `oc`, OpenShift Local'ın getirdiği programdır; ayrıca kurmadınız.
2. **2 numaralı çerçeve** — `Client Version: 5.0.0`: Cluster sürümüyle aynı.
3. **3 numaralı çerçeve** — `/usr/local/bin/kubectl`: Prova VM'inde M04'ten kalan `kubectl` var. OpenShift işlerinde `oc` kullanın.

**Doğrulama:** `oc version --client` OpenShift Local'ın sürümünü (5.0.0 veya 4.22.14) yazıyor.

### Adım B2 — `developer` ile girin ve doğrulayın

```bash
oc login -u developer https://api.crc.testing:6443
oc whoami
oc whoami --show-server
oc version
```

**Açıklama:**

- `oc login`: `crc start` kubeconfig'e `developer` için geçerli bir token yazdığı için VM'de genellikle parola **sorulmaz**; çıktıda `using existing credentials` görürsünüz. Parola sorulursa `developer` yazın.
- Sertifika sorusu (`Use insecure connections? (y/n)`) yalnızca kubeconfig'te cluster'ın sertifika bilgisi yoksa gelir (aşağıdaki ikinci görüntü). Lab ortamı olduğu için `y` deyin (ders notu 5.3.4).
- `oc version`: İstemci sürümünün yanında cluster'ın Kubernetes sürümünü gösterir. `developer` cluster sürüm nesnesini (`ClusterVersion`) okuyamadığı için **`Server Version` satırı çıkmaz**; bu bir hata değildir. OpenShift sürümünü `developer` olarak Console'daki **?** → **About**'tan veya `kubeadmin` ile `oc get clusterversion`'dan öğrenirsiniz (LAB-06-07 Adım 5).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Logged into "https://api.crc.testing:6443" as "developer" using existing credentials.

You don't have any projects. You can try to create a new project, by running

    oc new-project <projectname>

developer
https://api.crc.testing:6443
Client Version: 5.0.0
Kustomize Version: v5.8.1
Kubernetes Version: v1.36.5
```

![LAB-06-02 Adım B2: developer girişi ve oc version](images/LAB-06-02-adim-B2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `using existing credentials`: Parola sorulmadan, `crc start`'ın yazdığı token ile girildi.
2. **2 numaralı çerçeve** — `developer`: Doğru kullanıcı.
3. **3 numaralı çerçeve** — `https://api.crc.testing:6443`: Doğru cluster.
4. **4 numaralı çerçeve** — `Client Version: 5.0.0`: İstemci sürümü.
5. **5 numaralı çerçeve** — `Kubernetes Version: v1.36.5`: Sunucunun Kubernetes sürümü (OpenShift 5.0.0'ın içindeki). `Server Version` satırı `developer` için yoktur.

**Boş bir kubeconfig ile ilk giriş nasıl görünür?** Mac'ten (B4) veya yeni bir kullanıcıyla ilk kez bağlandığınızda kubeconfig'te ne token ne de cluster sertifikası vardır. Provada boş bir kubeconfig dosyasıyla aynı komut çalıştırıldı ve ardından `oc logout`'un etkisine bakıldı:

![LAB-06-02 Adım B2: boş kubeconfig ile ilk giriş ve oc logout](images/LAB-06-02-adim-B2-ilk-giris.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Use insecure connections? (y/n)`: Cluster'ın sertifikası tanınmıyor (OpenShift Local kendi sertifika yetkilisini kullanır). Lab ortamında `y`; hemen altındaki `WARNING: Using insecure TLS client config` satırı bu seçimin üretim için uygun olmadığını hatırlatır.
2. **2 numaralı çerçeve** — `Password:` ve `Login successful.`: Bu kez parola soruldu (yazdığınız parola ekranda görünmez) ve yeni bir token alındı.
3. **3 numaralı çerçeve** — `oc logout`: Token sunucuda geçersiz kılındı ve kubeconfig'teki kullanıcı kaydından silindi.
4. **4 numaralı çerçeve** — Aynı kullanıcı kaydını (`developer/api-crc-testing:6443`) kullanan **ikinci bir bağlam** da artık giriş yapmamış sayılır (`system:anonymous`). OpenShift Local'da `crc-developer` bağlamı ile `oc login`'in eklediği bağlam aynı kullanıcı kaydını paylaşır; bu yüzden `oc logout` ikisini birden kapatır. Yeniden `oc login -u developer https://api.crc.testing:6443` ile girersiniz.

**Doğrulama:** `developer`; `https://api.crc.testing:6443`; `Client Version` 5.0.0 ve `Kubernetes Version` satırı görünüyor.

### Adım B3 — Bağlamları ayırt edin

```bash
oc config get-contexts
oc whoami --show-context
```

**Açıklama:** Listede OpenShift Local'ın `crc-admin` ve `crc-developer` bağlamlarını, girişinizin eklediği bağlamı (`/api-crc-testing:6443/developer`), daha önce `oc new-project` veya `oc project` çalıştırdıysanız `PROJE/api-crc-testing:6443/developer` biçimindeki bağlamları ve M04'ü bu VM'de yaptıysanız `kind-m04`'ü görürsünüz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; LAB-06-01 Adım 3'ten sonra):**

```text
CURRENT   NAME                                           CLUSTER                AUTHINFO                         NAMESPACE
*         /api-crc-testing:6443/developer                api-crc-testing:6443   developer/api-crc-testing:6443   
          crc-admin                                      api-crc-testing:6443   kubeadmin/api-crc-testing:6443   default
          crc-developer                                  api-crc-testing:6443   developer/api-crc-testing:6443   
          lab06-console/api-crc-testing:6443/developer   api-crc-testing:6443   developer/api-crc-testing:6443   lab06-console
/api-crc-testing:6443/developer
```

> **Not — `oc project` yeni bağlam açar:** `oc new-project` ve `oc project AD`, etkin bağlamın projesini değiştirmek yerine `PROJE/SUNUCU/KULLANICI` adlı yeni bir bağlam oluşturup ona geçer. Bu yüzden `oc config use-context crc-developer` yaptığınızda etkin proje boşalır; projeye dönmek için `oc project AD` çalıştırın.

> **Uyarı:** M04'ün `kind` cluster'ını ve OpenShift Local'ı aynı VM'de **aynı anda** çalıştırmayın (bellek). `kind-m04` bağlamı listede durabilir ama cluster'ı kapalıysa o bağlama geçtiğinizde bağlantı hatası alırsınız; bu beklenir.

Kendinizi sınayın:

```bash
oc config use-context kind-m04
oc whoami --show-server
oc config use-context crc-developer
oc whoami --show-server
oc whoami
```

**Açıklama:** `kind-m04` bağlamına geçince `--show-server` yerel bir adres (`https://127.0.0.1:PORT`) yazar; `crc-developer`'a dönünce `https://api.crc.testing:6443`. `kind-m04` yoksa ilk iki satırı atlayın (prova VM'inde `kind-m04` yoktu). Son satır `developer` olmalıdır.

![LAB-06-02 Adım B3: bağlamları ayırt etmek](images/LAB-06-02-adim-B3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Etkin bağlam (`*`) ve `crc-admin` / `crc-developer`: Üçü de aynı cluster'a (`api-crc-testing:6443`) bakar; fark kullanıcı (`AUTHINFO`) ve varsayılan projedir (`crc-admin` → `default`).
2. **2 numaralı çerçeve** — `Switched to context "crc-developer"`: Bağlam değişti.
3. **3 numaralı çerçeve** — `developer`: Doğru kullanıcıdasınız.

**Doğrulama:** İki farklı sunucu adresini gördünüz ve sonunda `crc-developer`'dasınız.

### Adım B4 — (İsteğe bağlı) Mac'ten bağlanmak

ENV-01 kılavuzunun G.3 (Mac'e iki sürüm `oc` kurma) ve G.4 (`HTTPS_PROXY=socks5h://127.0.0.1:1080` ile giriş) bölümlerini uygulayın. Bu labın Yol A'sındaki `~/bin` ve `PATH` adımlarıyla aynı yerleşimi kullanır. Kısa özet (tünel açıkken, ayrı bir terminalde):

```bash
export HTTPS_PROXY=socks5h://127.0.0.1:1080
oc login -u developer https://api.crc.testing:6443
oc whoami --show-server
```

**Açıklama:** `HTTPS_PROXY` bu terminaldeki `oc` isteklerini SOCKS tünelinden geçirir; `socks5h`'deki `h`, `api.crc.testing` adının VM tarafında çözülmesini sağlar. Resmî `oc` belgesi de `oc`'un `HTTP_PROXY`, `HTTPS_PROXY` ve `NO_PROXY` değişkenlerine uyduğunu yazar.

> **Uyarı:** Aynı terminalde Sandbox'a da bağlanacaksanız önce `unset HTTPS_PROXY` çalıştırın veya Sandbox için ayrı bir terminal kullanın; yoksa Sandbox istekleri de GCP VM'den geçmeye çalışır ve tünel kapalıysa bağlantı kurulamaz.

**Doğrulama:** Mac'te `oc whoami --show-server` → `https://api.crc.testing:6443`.

---

## Adım C — (İsteğe bağlı, iki yol için) Kabuk tamamlama

zsh (macOS):

```bash
oc completion zsh > ~/.oc_completion.zsh
grep -q 'compinit' ~/.zshrc 2>/dev/null || echo 'autoload -Uz compinit && compinit' >> ~/.zshrc
grep -q 'oc_completion.zsh' ~/.zshrc 2>/dev/null || echo 'source ~/.oc_completion.zsh' >> ~/.zshrc
source ~/.zshrc
```

bash (Linux, GCP VM; `bash-completion` paketi kurulu olmalı):

```bash
oc completion bash > ~/.oc_completion.bash
grep -q 'oc_completion.bash' ~/.bashrc 2>/dev/null || echo 'source ~/.oc_completion.bash' >> ~/.bashrc
source ~/.bashrc
```

**Açıklama:** `oc completion KABUK` tamamlama betiğini üretir; başlangıç dosyasına eklenen `source` satırı her yeni terminalde onu yükler. `grep -q ... 2>/dev/null ||` satırları `~/.zshrc` veya `~/.bashrc` henüz yoksa hata vermeden dosyayı oluşturur ve ikinci kez eklemeyi önler. Deneyin: `oc get dep` yazıp `Tab`'a basın; `deployments` tamamlanmalıdır.

> **Not (zsh):** Bazı `oc` sürümlerinin ürettiği `~/.oc_completion.zsh` dosyası `#compdef oc` başlığıyla gelir; `source` sonrası `Tab` tamamlaması çalışmazsa `~/.zshrc` içine `source ~/.oc_completion.zsh` satırının hemen altına `compdef _oc oc` satırını ekleyin ve `source ~/.zshrc` çalıştırın.

**Prova notu (bash, GCP VM):** `bash-completion` paketi RHEL 10.3 VM'de kuruluydu. Provada `~/.bashrc` değiştirilmeden betik üretildi ve yüklendiği kontrol edildi (`Tab` tuşu etkileşimli olarak denenmedi):

![LAB-06-02 Adım C: bash tamamlama betiği](images/LAB-06-02-adim-C.png)

**Görüntüde neye bakmalısınız?** (Görüntüde betik `~/.oc_completion.bash` yerine prova dizinine yazıldı.)

1. **1 numaralı çerçeve** — Betik 427 satır: `oc completion bash` çalıştı.
2. **2 numaralı çerçeve** — `complete -o default -F __start_oc oc`: Betik yüklendiğinde bash, `oc` için tamamlama fonksiyonunu tanıyor. Bu satırı görüyorsanız `Tab` tamamlaması çalışır.

**Doğrulama:** `Tab` komut ve kaynak adlarını tamamlıyor.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| `oc` kurulu | `command -v oc` (Windows: `Get-Command oc`) | `~/bin/oc` (Yol A) veya OpenShift Local yolu (Yol B) |
| Sürüm uyumu | `oc version` | `Client Version` ile `Server Version` aynı X.Y (`Server Version` normal kullanıcıda çıkmayabilir; o zaman `Kubernetes Version` ve Console **About**) |
| Kullanıcı | `oc whoami` | Sandbox kullanıcı adınız / `developer` |
| Cluster | `oc whoami --show-server` | Sandbox API adresi / `https://api.crc.testing:6443` |
| Bağlam ayrımı | `oc config get-contexts` | OpenShift bağlamı etkin (`*`); `kind-m04` (varsa) ayrı bir satır |
| Token hijyeni | `history \| grep 'sha256[~]'` (zsh: `history 1 \| grep 'sha256[~]'`) | Çıktı yok |

Son satırdaki komut (`\|` tablo içinde boru işaretidir; terminale bash'te `history | grep 'sha256[~]'`, zsh'te `history 1 | grep 'sha256[~]'` yazın) geçmişte token kalmadığını kontrol eder (`[~]` kalıbı `grep` komutunun kendisinin eşleşmesini önler). Çıktı varsa Adım A4'teki İpucu kutusunu uygulayın.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `oc: command not found` / `'oc' is not recognized` | `~/bin` `PATH`'te değil veya yeni terminal açılmadı | `echo $PATH`; `export PATH="$HOME/bin:$PATH"`; Windows'ta PowerShell'i kapatıp açın |
| `zsh: permission denied: oc` | Çalıştırma izni yok | `chmod +x ~/bin/oc` |
| macOS: "developer cannot be verified" | Karantina işareti | Resmî kaynaktan indirdiyseniz `xattr -d com.apple.quarantine ~/bin/oc` |
| `zsh: bad CPU type in executable: oc` (veya "exec format error") | Yanlış mimari paketi (ör. Apple silicon'a x86, Intel Mac'e arm64) | `uname -m` ile mimariyi kontrol edip doğru paketi indirin |
| `tar: oc: Not found in archive` | Arşivde dosya `./oc` adıyla duruyor | `tar -tf DOSYA` ile içeriğe bakın; komutta `./oc` yazın |
| `curl: (22) The requested URL returned error: 404` | Aynada o sürüm klasörü veya dosya adı yok | Tarayıcıda klasör listesine bakın; Console'daki **Command line tools** yolunu kullanın |
| `error: You must be logged in to the server (Unauthorized)` | Token'ın süresi doldu veya yanlış kopyalandı | **Copy login command** ile yeni token alın; yalnızca `sha256~...` kısmını yapıştırın |
| `x509: certificate signed by unknown authority` (Sandbox) | Kurumsal ağda TLS'i inceleyen bir proxy | BT ekibinden kurumun CA dosyasını isteyin ve `--certificate-authority=DOSYA` ile verin; ev ağından deneyin. `--insecure-skip-tls-verify` kalıcı çözüm değildir |
| `dial tcp: lookup api.crc.testing: no such host` (Mac) | Tünel kapalı veya `HTTPS_PROXY` ayarlı değil | Kılavuz G.4; `echo $HTTPS_PROXY` |
| Sandbox'a bağlanırken `proxyconnect tcp: dial tcp 127.0.0.1:1080: connect: connection refused` | Terminalde `HTTPS_PROXY` hâlâ GCP tüneline ayarlı | `unset HTTPS_PROXY` |
| `oc version`'da `Server Version` yok, bir hata var | Giriş yapılmadı | Önce `oc login` |
| `oc version`'da hata yok ama `Server Version` satırı yok | Normal kullanıcı `ClusterVersion` okuyamaz (OpenShift Local 5.0.0 provasında `developer` için böyle) | Hata değil; `Kubernetes Version` satırına ve Console **?** → **About**'a bakın |
| `oc logout` sonrası `crc-developer` bağlamında `system:anonymous` hatası | Bağlamlar aynı kullanıcı kaydını paylaşır; logout hepsini kapattı | `oc login -u developer https://api.crc.testing:6443` |
| `Client Version` sunucudan çok eski veya yeni | Yanlış sürüm indirildi | Console'daki **Command line tools**'tan yeniden indirin |
| `oc get routes`: `the server doesn't have a resource type "routes"` | Etkin context `kind-m04` | `oc config use-context ...` ile OpenShift bağlamına dönün |

## Temizlik

Bu labda OpenShift'te nesne oluşturulmaz. Bilgisayarınızda:

```bash
ls ~/Downloads | grep -E '^(oc\.(zip|tar)|openshift-client-)'
```

**Açıklama:** İndirdiğiniz arşivleri listeler. Artık gerekmiyorsa silin (`rm ~/Downloads/DOSYA`). `~/bin/oc` kalır; sonraki lablarda kullanacaksınız. Windows'ta `$HOME\Downloads\oc-extract` klasörünü silebilirsiniz.

- **Oturumu açık bırakın:** Sonraki lablar girişli olmanızı varsayar. Modülün sonunda (veya ortak bir bilgisayardaysanız hemen) `oc logout` çalıştırın.
- Ön koşullardaki yedek (`~/.kube/config.before-m06`) sır içerir; işiniz bitince silin.

**Temizliği doğrulama:** `oc whoami` hâlâ çalışıyor (sonraki lablar için); geçmişte token yok.

## Challenge

1. Sandbox ve OpenShift Local bağlamlarını kısa adlarla (`sandbox`, `crc-dev`) yeniden adlandırın ve tek komutla aralarında geçiş yapın. Her geçişten sonra `oc whoami --show-server` ile kanıtlayın.
2. `oc config view --minify` çıktısında token nasıl görünüyor? Token'ı gerçekten görmek için hangi seçenek gerekir ve neden bu seçeneği sınıfta kullanmamalısınız?
3. Sandbox girişini ana kubeconfig'inize hiç dokunmadan ayrı bir dosyaya yazdırın. Hangi ortam değişkenini kullandınız? Bu yöntem hangi durumda işe yarar?

**İpucu 1:** `oc config rename-context`, `oc config use-context`. **İpucu 2:** `--raw`. **İpucu 3:** M04'te kubeconfig'in yolunu belirleyen değişken.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Zamanlama:** Bu lab sınıfta en çok vakit yiyen labdır. Bir önceki derste ödev olarak verin ("Yol A'yı evde yapın, Adım A5 çıktısını getirin"); derste yalnızca Adım A4–A6'yı birlikte yapın. Atlanamaz bir labdır.
- **Süre dağılımı (Yol A):** A1 ~2 dk, A2 ~5 dk, A3 ~8 dk (sorun çıkarsa çok daha uzun), A4 ~5 dk, A5 ~3 dk, A6 ~4 dk. **Yol B:** B1–B3 ~10 dk, B4 isteğe bağlı ~10 dk.
- **Token güvenliği canlı gösterilmez:** Projeksiyondayken **Display Token** sayfasını açmayın. Göstermek gerekiyorsa önce sayfayı kendi ekranınızda açın, token satırını gösterilmeyecek şekilde kaydırın veya sayfayı hiç göstermeden anlatın. Bir öğrencinin token'ı yanlışlıkla ekrana gelirse: öğrenci hemen `oc logout` yapar (token sunucudan silinir) ve yeni token alır.
- **İşletim sistemi bazlı takılma noktaları:** macOS'ta karantina ve yanlış mimari (Intel ↔ Apple silicon); Windows'ta `Path`'in yeni pencerede geçerli olması, ZIP'in "engellenmiş" olması (dosya Özellikler → Engellemeyi kaldır; doğrulanmalı); Linux'ta `~/bin`'in `PATH`'te olmaması; kurumsal ağda proxy ve x509.
- **Vurgulanacak:** (1) Console'daki **Command line tools** cluster'a uygun sürümü verir. (2) Token paroladır; `oc logout` sunucudan siler. (3) `oc` ve `kubectl` aynı kubeconfig'i okur: ikisi ayrı cluster'lara bağlı değildir.
- **Sınıfa soru:** "`kubectl config current-context` neden Sandbox'ı gösteriyor? `kubectl`'e bir şey yapmadık."
- **ENV-01 öğrencisi için:** VM'de kurulum gerekmez; Yol A'yı kendi bilgisayarında Sandbox için yapmasını önerin: iki ortamı birlikte kullanmayı ve bağlam geçişini en iyi böyle öğrenir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): kısmen. Yol B (B1–B3) ve Adım C (betik üretimi ve yükleme) geçti; boş kubeconfig ile ilk giriş ve `oc logout` etkisi denendi. Yol A (ENV-00, kendi bilgisayarınıza kurulum) ve B4 (Mac) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0 (Kustomize v5.8.1) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-06-02-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Kurulum adımları `openshift-docs` (`cli-installing-cli-*.adoc`, iki dalda aynı) ile karşılaştırıldı; `oc login --web`, `--callback-port`, `oc whoami --show-*` bayrakları `openshift/oc` kaynak kodunda (`release-4.22`, `release-5.0`) doğrulandı; macOS arm64 ayna dosya adı ENV-01 kılavuzu G.3'te (2026-12-07) erişilebilir bulundu |
| Provada kapanan maddeler | VM'de `command -v oc` → `~/.crc/bin/oc/oc`; Kustomize v5.8.1, Kubernetes v1.36.5; `developer` için `Server Version` satırının çıkmaması; `oc login` sonrası bağlam adı `/api-crc-testing:6443/developer`, `oc project` sonrası `PROJE/api-crc-testing:6443/developer`; `oc logout`'un aynı kullanıcı kaydını paylaşan `crc-developer` bağlamını da kapatması |
| Açık engeller | Doğrulanmalı (ENV-00 / Mac / Windows): Console **Command line tools** sayfasındaki dosya adları ve arşiv içi yerleşim (`oc` / `./oc`); Linux ayna dosya adı; **Display Token** sayfasının düzeni; Sandbox token ömrü; `--web`'in Sandbox ve Windows'ta çalışması; Windows'ta ZIP engelleme davranışı; Sandbox'ta `oc version` çıktısında `Server Version` satırı |

## Kaynaklar

- `oc` kurulumu (Console, Customer Portal, macOS ARM 64, Windows, `PATH`): `openshift/openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`, `modules/cli-installing-cli-web-console-macos.adoc`, `modules/cli-installing-cli-macos.adoc`, `modules/cli-installing-cli-windows.adoc`, `modules/cli-installing-cli-linux.adoc` — 2026-12-08
- Giriş, **Copy login command**, proxy değişkenleri: `modules/cli-logging-in.adoc` — 2026-12-08
- Tarayıcıyla giriş ve HTTP geri çağırma uyarısı: `modules/cli-logging-in-web.adoc`; <https://github.com/openshift/oc/blob/release-5.0/pkg/cli/login/login.go> — 2026-12-08
- Çıkış: `modules/cli-logging-out.adoc` — 2026-12-08
- Kabuk tamamlama: `modules/cli-configuring-completion.adoc`, `modules/cli-configuring-completion-zsh.adoc` — 2026-12-08
- `oc` uyumluluk matrisi ve arşivdeki `kubectl`: `modules/oc-usage-oc.adoc`, `modules/oc-usage-kubectl.adoc` — 2026-12-08
- Mac'e `oc` kurulumu ve SOCKS ile giriş: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md), G.3–G.4 — 2026-12-07
- Resmî istemci aynası: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/> — 2026-12-07 (`versions.yaml`)
