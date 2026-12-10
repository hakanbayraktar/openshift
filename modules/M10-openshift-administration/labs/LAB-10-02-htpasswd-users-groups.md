# LAB-10-02 — HTPasswd Kimlik Sağlayıcısı, Kullanıcılar ve Gruplar

Bu labda OpenShift Local'ın mevcut HTPasswd kimlik sağlayıcısına (identity provider) **mevcut girişleri bozmadan** beş lab kullanıcısı eklersiniz, `authentication` Operator'ının değişikliği yaymasını izlersiniz, kullanıcıların ilk girişte nasıl `User` ve `Identity` nesnesine dönüştüğünü görürsünüz ve dört grup oluşturursunuz. Ayrıca bir kullanıcıyı silmenin neden üç adım olduğunu (dosya, `User`, `Identity`) bir geçici kullanıcıyla deneyimlersiniz. M10'un sonraki bütün lablarındaki kişiler ve gruplar bu labda doğar.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~35 dk (`authentication` Operator yayılım beklemesi hariç; ölçülmedi) |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): `openshift-config` namespace'indeki Secret, `OAuth` kaynağı, `User`/`Identity`/`Group` nesneleri cluster kapsamlıdır |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. Cluster genelini değiştirir; paylaşımlı cluster'da öğrenciler bu labı **yapmaz** (aşağıdaki "Paylaşımlı sınıf varyantı") |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, 2026-12-10) prova edildi. "Gerçek çıktı" blokları ve terminal görüntüleri bu provadan alındı. Provada iki önemli düzeltme çıktı: OpenShift Local'ın HTPasswd dosyası **son satır sonu olmadan** gelir ve bu, kullanıcı eklerken `developer` satırını bozabilir (Adım 2'deki yeni komut); `User` silindikten sonra eski token hemen değil, yaklaşık iki dakika içinde reddedildi (Adım 9). Provada `kubeadmin` parolası hiç kullanılmadı: yönetici adımları OpenShift Local'ın `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla, lab kullanıcılarının parolası `openssl rand` ile üretilip yalnızca kabuk değişkeninde tutularak çalıştırıldı.

> **Uyarı — Parolalar ve parola dosyası:** Lab kullanıcılarının parolasını **siz** belirlersiniz; parola hiçbir dosyaya, nota, ekran görüntüsüne yazılmaz ve komut satırına argüman olarak verilmez. HTPasswd dosyası parola özetleri (bcrypt hash) taşır; parola gibi korunur: yalnızca `~/m10/backup` ve `~/m10/work` altında, mod 600 ile durur, **asla** repoya, `evidence/` altına veya sohbete girmez. `kubeadmin` parolası hiçbir adımda ekrana yazdırılmaz.

## Amaç

Bu lab sonunda:

- Mevcut bir HTPasswd sağlayıcısına kullanıcı ekleme döngüsünü (çıkar → `htpasswd` ile ekle → Secret'ı güncelle → Operator yayılımını izle) mevcut girişleri bozmadan **uygulayabileceksiniz** (H2).
- `User`, `Identity` ve `Group` nesnelerinin ilişkisini ve ilk girişte nasıl oluştuklarını **açıklayabileceksiniz** (H2).
- `oc adm groups` ile grup **oluşturup** üye **yönetebileceksiniz** (H2).
- Silinen bir kullanıcının artıklarını (`User`, `Identity`, token) **temizleyebileceksiniz** (H2).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol + yedek ~7 dk · Kullanıcı ekleme ve yayılım ~10 dk (+ bekleme) · Gerçek giriş ~6 dk · Gruplar ~5 dk · Kullanıcı silme döngüsü ~7 dk
- **Bekleme:** `authentication` Operator'ının OAuth Pod'larını yenilemesi (Adım 5) ölçülmedi. Bu sırada README 5.3–5.4 anlatılabilir.

## Ön Koşullar

- [ ] Ders notunun 5.3 (kimlik modeli) ve 5.4 (HTPasswd) bölümleri okundu.
- [ ] LAB-10-01 tamamlandı.
- [ ] `crc-host` üzerinde `htpasswd` aracı var (`httpd-tools` paketi). Yoksa kurulum ders öncesi hazırlıktır (eğitmen notu).

**Ön kontrol:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
command -v htpasswd || echo "htpasswd missing: install the httpd-tools package on crc-host first"
oc get co authentication
umask 077
mkdir -p ~/m10/backup ~/m10/work ~/m10/kc
ls -ld ~/m10/backup ~/m10/work ~/m10/kc
```

**Açıklama:**

- `oc whoami` → `kubeadmin` olmalı.
- `command -v htpasswd`: Aracın yolunu yazar; yoksa uyarı satırı çıkar. RHEL'de araç `httpd-tools` paketindedir (belge: `identity-provider-htpasswd-update-users.adoc`).
- `oc get co authentication`: Başlamadan önce Operator `True False False` olmalı. Değilse bekleyin; yarım bir yayılımın üstüne değişiklik yapmayın.
- `umask 077`: Bu kabukta oluşturulan dosya ve dizinler yalnızca size açık olur (600/700). Parola özetleri ve kubeconfig dosyaları bu dizinlere yazılacak.
- `~/m10/kc`: Lab kullanıcılarının gerçek girişleri için ayrı kubeconfig dosyaları. `kubeadmin` oturumunuz bozulmasın diye her kullanıcı kendi dosyasına giriş yapar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
kubeadmin
/usr/bin/htpasswd
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         False      171m
drwx------. 2 kullaniciadi kullaniciadi 6 Dec 10 14:59 /home/kullaniciadi/m10/backup
drwx------. 2 kullaniciadi kullaniciadi 6 Dec 10 14:59 /home/kullaniciadi/m10/kc
drwx------. 2 kullaniciadi kullaniciadi 6 Dec 10 14:59 /home/kullaniciadi/m10/work
```

`crc-host`'ta `htpasswd` kuruludur (`httpd-tools` paketi). Provada `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyası kullanıldı; `oc whoami` yine `kubeadmin` yazdı.

![LAB-10-02 Ön kontrol: kubeadmin, htpasswd aracı, authentication Operator'ı, dizin izinleri](images/LAB-10-02-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kubeadmin`: Cluster genelini değiştireceğiniz için cluster-admin kimliğindesiniz.
2. **2 numaralı çerçeve** — `/usr/bin/htpasswd`: Araç kurulu; uyarı satırı çıkmadı.
3. **3 numaralı çerçeve** — `True False False`: Operator sakin; değişikliğe başlayabilirsiniz.
4. **4 numaralı çerçeve** — `drwx------`: Üç dizin yalnızca size açık (`umask 077`).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | Kimlik sağlayıcı, `User`, `Group` cluster-admin ister |

## Senaryo

Ekip A'ya beş kişi katılıyor: iki geliştirici (Ayşe, Zeynep), bir operatör (Mehmet), bir ekip lideri (Can) ve bir denetçi. Kurumun kimlik sağlayıcısı henüz bağlanmadığı için (M31) kullanıcıları geçici olarak HTPasswd ile açacaksınız. Kurallar: (1) mevcut `developer` ve `kubeadmin` girişleri bozulmayacak; (2) yetki kişiye değil gruba verilecek, bu yüzden dört grup da bugün açılacak; (3) değişiklik geri alınabilir olacak, bu yüzden önce yedek alınacak.

```mermaid
flowchart LR
    F["htpasswd dosyası<br/>(yerel, mod 600)"] -->|oc set data| S["Secret htpass-secret<br/>ns: openshift-config"]
    S --> O["OAuth/cluster<br/>identityProviders: developer"]
    O --> A["authentication Operator"]
    A --> P["oauth-openshift Pod'ları<br/>(yeniden yayılır)"]
    P -->|ilk oc login| U["User + Identity<br/>developer:ayse"]
    G["Group team-a-dev"] -.üyelik.-> U
```

| Kullanıcı | Persona | Grup |
|---|---|---|
| `ayse` | Geliştirici | `team-a-dev` |
| `zeynep` | Geliştirici | `team-a-dev` |
| `mehmet` | Operatör | `team-a-ops` |
| `can` | Ekip lideri (dev projesinin yöneticisi) | `team-a-leads` |
| `denetci` | Denetçi | `auditors` |

## Adımlar

#### Adım 1 — Mevcut düzeni okuyun

```bash
oc get oauth cluster -o jsonpath='{range .spec.identityProviders[*]}{.name}{"  "}{.type}{"  "}{.mappingMethod}{"  secret="}{.htpasswd.fileData.name}{"\n"}{end}'
oc get users
oc get identities
oc get clusterrolebinding kubeadmin -o jsonpath='{.roleRef.name}{" -> "}{.subjects[*].name}{"\n"}'
```

**Açıklama:**

- `oauth cluster`: Cluster'ın tek `OAuth` yapılandırma nesnesi (`config.openshift.io/v1`). `spec.identityProviders` listesindeki her eleman bir kimlik sağlayıcıdır:
  - `name`: Sağlayıcı adı. Kimlik (`Identity`) adının ön ekidir: `developer` sağlayıcısındaki `ayse` → `developer:ayse`.
  - `type: HTPasswd` ve `htpasswd.fileData.name`: Parola dosyasını taşıyan Secret'ın adı. Secret `openshift-config` namespace'indedir ve dosya `htpasswd` anahtarında durur.
  - `mappingMethod: claim`: Kimlik ilk girişte aynı adlı bir `User`'a bağlanır; o ad başka bir sağlayıcıdan zaten alınmışsa giriş reddedilir.
- `oc get users` / `identities`: Daha önce giriş yapmış kullanıcılar. Hiç giriş yapmamış biri burada **görünmez**.
- `clusterrolebinding kubeadmin`: OpenShift Local'da `kubeadmin`'e `cluster-admin`'i veren `ClusterRoleBinding`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
developer  HTPasswd  claim  secret=htpass-secret
NAME        UID                                    FULL NAME   IDENTITIES
developer   4f7eda55-9a79-4553-8bd8-fedd546d3020               developer:developer
kubeadmin   4d4c66c5-055a-4542-9943-3c5e188a9747               developer:kubeadmin
NAME                  IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:developer   developer   developer       developer   4f7eda55-9a79-4553-8bd8-fedd546d3020
developer:kubeadmin   developer   kubeadmin       kubeadmin   4d4c66c5-055a-4542-9943-3c5e188a9747
cluster-admin -> kubeadmin
```

UID'ler her kurulumda farklıdır. Sağlayıcı adı, Secret adı ve `kubeadmin` `ClusterRoleBinding`'i kaynakla (`crc-org/snc` `oauth_cr.yaml`, `snc.sh`) ve provada aynı çıktı.

![LAB-10-02 Adım 1: OpenShift Local'ın kimlik düzeni](images/LAB-10-02-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `developer  HTPasswd  claim  secret=htpass-secret`: Tek kimlik sağlayıcı; adı `developer`, türü HTPasswd, eşleme `claim`, dosya `htpass-secret` Secret'ında.
2. **2 numaralı çerçeve** — `kubeadmin` bir `User` nesnesi: Gerçek kurulumdaki `kube:admin`'den farklı olarak OpenShift Local'da sıradan bir HTPasswd kullanıcısı.
3. **3 numaralı çerçeve** — `developer:kubeadmin`: Kimlik adı `<sağlayıcı>:<kullanıcı>` biçiminde.
4. **4 numaralı çerçeve** — `cluster-admin -> kubeadmin`: `kubeadmin`'in gücü bir `ClusterRoleBinding`'den geliyor.

> **Not — OpenShift Local'a özgü:** Gerçek bir kurulumda `kubeadmin` HTPasswd dosyasında değildir; parolası `kube-system/kubeadmin` Secret'ında durur ve kimliği `kube:admin`'dir (README 5.3). OpenShift Local bu Secret'ı siler, `kubeadmin`'i HTPasswd dosyasına ekler ve ona `ClusterRoleBinding` ile `cluster-admin` verir. Bu yüzden bu Secret'ı bozarsanız **`kubeadmin` girişi de bozulur**. Kurtarma yolu "Sık Karşılaşılan Hatalar"dadır.

#### Adım 2 — Yedek alın ve çalışma kopyası çıkarın

```bash
oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to="$HOME/m10/backup" --confirm
cp ~/m10/backup/htpasswd ~/m10/work/users.htpasswd
ls -l ~/m10/backup/htpasswd ~/m10/work/users.htpasswd
cut -d: -f1 ~/m10/work/users.htpasswd
wc -l ~/m10/work/users.htpasswd
[ -n "$(tail -c1 ~/m10/work/users.htpasswd)" ] && echo >> ~/m10/work/users.htpasswd
wc -l ~/m10/work/users.htpasswd
```

**Açıklama:**

- `oc extract secret/htpass-secret --keys=htpasswd --to=DİZİN`: Secret'ın `htpasswd` anahtarını `DİZİN/htpasswd` dosyasına çözerek yazar. Belgedeki eşdeğeri: `oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 --decode > dosya`.
- `cp … users.htpasswd`: Yedeğe **asla** dokunmazsınız; değişiklikleri kopyada yaparsınız. Lab sonunda veya bir şey bozulursa Secret yedekten geri yüklenir.
- `cut -d: -f1`: Her satırın ilk alanını, yani kullanıcı adlarını gösterir. Dosyanın tamamını `cat` ile ekrana dökmeyin (özetleri paylaşılan ekranda göstermeyin).
- `wc -l` (iki kez) ve aradaki satır: **Son satır sonunu tamamlar.** OpenShift Local'ın Secret'ındaki dosya son satırın sonunda satır sonu karakteri olmadan gelir; bu yüzden iki kullanıcı olduğu halde `wc -l` `1` der. `[ -n "$(tail -c1 DOSYA)" ]` dosyanın son baytını okur (değer ekrana yazılmaz); son bayt satır sonu değilse koşul doğrudur ve `echo >> DOSYA` sona bir satır sonu ekler. İkinci `wc -l` `2` demelidir. Dosya zaten satır sonuyla bitiyorsa satır hiçbir şey yapmaz; komutu her durumda çalıştırabilirsiniz.

> **Uyarı — Bu adımı atlamayın:** `htpasswd` yeni kullanıcıyı dosyanın sonuna ekler. Son satırın sonunda satır sonu yoksa yeni kayıt **son satırın devamına** yazılır: provada son satır `developer` satırıydı ve deneme dosyasında `…developer-özeti` + `ayse:…` tek satırda birleşti. Böyle bir dosyayı Secret'a yüklerseniz `developer` girişi bozulur ve eklediğiniz ilk kullanıcı hiç oluşmaz. Satır sırası (`kubeadmin` mi `developer` mı sonda) kurulumdan kuruluma değişebilir; bozulan satır `kubeadmin` olursa yönetici girişini de kaybedersiniz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
/home/kullaniciadi/m10/backup/htpasswd
-rw-------. 1 kullaniciadi kullaniciadi 141 Dec 10 15:03 /home/kullaniciadi/m10/backup/htpasswd
-rw-------. 1 kullaniciadi kullaniciadi 141 Dec 10 15:03 /home/kullaniciadi/m10/work/users.htpasswd
kubeadmin
developer
1 /home/kullaniciadi/m10/work/users.htpasswd
2 /home/kullaniciadi/m10/work/users.htpasswd
```

![LAB-10-02 Adım 2: yedek, çalışma kopyası ve eksik satır sonunun tamamlanması](images/LAB-10-02-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `-rw-------` ve aynı boyut (141 bayt): Yedek ile çalışma kopyası aynı ve yalnızca size açık.
2. **2 numaralı çerçeve** — `1 /home/…/users.htpasswd`: İki kullanıcı (`kubeadmin`, `developer`) var ama `wc -l` 1 diyor: son satırın sonu eksik.
3. **3 numaralı çerçeve** — Satır sonunu tamamlayan komut.
4. **4 numaralı çerçeve** — `2 /home/…/users.htpasswd`: Dosya artık güvenle eklenebilir durumda.

**Doğrulama:** İki dosya da `-rw-------` mi? Dosyada `developer` ve `kubeadmin` satırları var mı? İkinci `wc -l` satır sayısını kullanıcı sayısına eşit gösteriyor mu? Yedeğe (`~/m10/backup/htpasswd`) dokunmadınız; geri yüklemede bayt bayt orijinali kullanılacak.

#### Adım 3 — Lab parolasını belirleyin (ekranda görünmeden)

```bash
read -rs -p "Lab password for the M10 users: " M10_PW; echo
[ "${#M10_PW}" -ge 12 ] && echo "length ok" || echo "use at least 12 characters"
```

**Açıklama:**

- `read -rs -p "…" M10_PW`: Parolayı klavyeden okur; `-s` yazdığınızı ekranda göstermez, `-r` ters bölüyü özel karakter saymaz. Değer yalnızca bu kabuk oturumunun belleğindeki `M10_PW` değişkeninde durur; kabuk geçmişine ve dosyaya girmez.
- İkinci satır uzunluğu denetler, parolanın kendisini yazmaz.
- Beş lab kullanıcısı aynı parolayı kullanır (yalnızca lab kolaylığı; üretimde asla). Parolayı unutmayın: Adım 6'da giriş yaparken sorulduğunda yazacaksınız.

> **İpucu — Rastgele parola:** Parolayı kendiniz seçmek yerine `M10_PW=$(openssl rand -base64 18)` ile üretebilirsiniz; ama o zaman gerçek girişte yazmak için onu görmeniz gerekir. Görmeniz gerekiyorsa yalnızca kendi terminalinizde, ekran paylaşımı kapalıyken bakın.

Provada bu ipucundaki yol kullanıldı (parola hiç görüntülenmedi):

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
$ M10_PW=$(openssl rand -base64 18)
$ [ "${#M10_PW}" -ge 12 ] && echo "length ok" || echo "use at least 12 characters"
length ok
```

#### Adım 4 — Kullanıcıları kopyaya ekleyin

```bash
for u in ayse zeynep mehmet can denetci; do
  printf '%s\n' "$M10_PW" | htpasswd -B -i ~/m10/work/users.htpasswd "$u"
done
cut -d: -f1 ~/m10/work/users.htpasswd
wc -l ~/m10/work/users.htpasswd
```

**Açıklama:**

- `htpasswd -B -i DOSYA KULLANICI`: Kullanıcıyı **var olan** dosyaya ekler (varsa parolasını değiştirir).
  - `-B`: bcrypt özeti üretir. OpenShift'in HTPasswd sağlayıcısı bcrypt'i destekler; belge de `-bB` kullanır.
  - `-i`: Parolayı standart girdiden okur. `printf '%s\n' "$M10_PW" |` parolayı borudan verir; böylece parola komut satırında argüman olarak görünmez (`ps` çıktısına ve kabuk geçmişine girmez). Belgedeki `htpasswd -bB dosya kullanıcı parola` biçimi parolayı argüman olarak verir; bu labda bilinçli olarak kullanmazsınız.
- **`-c` kullanmayın.** `-c` dosyayı **sıfırdan oluşturur**: mevcut `developer` ve `kubeadmin` satırları silinir. Secret'a öyle bir dosya yüklerseniz `kubeadmin` dahil herkes girişini kaybeder.
- `wc -l`: 7 satır beklenir (2 mevcut + 5 yeni). Adım 2'deki satır sonu tamamlamasını yaptıysanız sayı kullanıcı sayısına eşittir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Adding password for user ayse
Adding password for user zeynep
Adding password for user mehmet
Adding password for user can
Adding password for user denetci
kubeadmin
developer
ayse
zeynep
mehmet
can
denetci
7 /home/kullaniciadi/m10/work/users.htpasswd
```

![LAB-10-02 Adım 3–4: parola uzunluk denetimi ve beş kullanıcının eklenmesi](images/LAB-10-02-adim-3-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `length ok`: Parola değişkende; değeri hiçbir satırda görünmüyor.
2. **2 numaralı çerçeve** — Beş `Adding password for user …` satırı: `htpasswd -i` parolayı borudan okudu; komut satırında parola yok.
3. **3 numaralı çerçeve** — `7 …users.htpasswd`: 2 mevcut + 5 yeni satır. `kubeadmin` ve `developer` satırları başta ve değişmeden duruyor.

> **Not — Provada ek güvenlik denetimi:** Secret'ı güncellemeden önce, dosyada 7 düzgün biçimli satır olduğu ve yedekteki iki satırın bayt bayt aynı kaldığı ayrıca denetlendi (özetler yazdırılmadan). Kendi ortamınızda `cut -d: -f1` ve `wc -l` sonuçlarının yukarıdakiyle aynı olması yeterli işarettir.

#### Adım 5 — Secret'ı güncelleyin ve yayılımı izleyin

```bash
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"
oc get pods -n openshift-authentication -l app=oauth-openshift -w
```

İkinci komut canlı izler. Yeni `oauth-openshift-…` Pod'u `Running` ve eskisi silinmiş olduğunda `Ctrl+C` ile çıkın. Ardından:

```bash
oc get co authentication
oc get co authentication -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"  "}{.message}{"\n"}{end}'
```

**Açıklama:**

- `oc set data secret/AD --from-file=ANAHTAR=DOSYA`: Secret'ın yalnızca `htpasswd` anahtarını dosyanın içeriğiyle değiştirir; Secret'ın kendisini silip yeniden oluşturmaz. Anahtar adı **mutlaka** `htpasswd` olmalıdır (belge: "The `--from-file` key must be named `htpasswd`"). Belgedeki eşdeğeri: `oc create secret generic htpass-secret --from-file=htpasswd=dosya --dry-run=client -o yaml -n openshift-config | oc replace -f -`.
- `-l app=oauth-openshift -w`: OAuth sunucusu Pod'larını izler. `authentication` Operator'ı Secret'ın değiştiğini görür, içeriği kendi namespace'ine kopyalar ve OAuth sunucusunu yeniden yayar (M09: Operator ↔ operand). Pod etiketi `app=oauth-openshift` kaynaktan doğrulanmıştır (cluster-authentication-operator bindata `oauth-openshift/deployment.yaml`); etiketle bir şey görünmezse `oc get pods -n openshift-authentication -w` kullanın.
- `oc get co authentication`: Yayılım sürerken `PROGRESSING=True` normaldir; bitince `True False False`'a döner. Bitmeden giriş denemek ve "çalışmadı" demek en sık hatadır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `-w` provada `timeout 120` ile sınırlandı, tekrar eden izleme satırları teke indirildi):**

```text
secret/htpass-secret data updated
NAME                               READY   STATUS              RESTARTS   AGE
oauth-openshift-5c8d86698c-jwqw7   1/1     Running             0          175m
oauth-openshift-f4748b445-6nq6c    0/1     Pending             0          0s
oauth-openshift-5c8d86698c-jwqw7   1/1     Terminating         0          177m
oauth-openshift-5c8d86698c-jwqw7   0/1     Completed           0          177m
oauth-openshift-f4748b445-6nq6c    0/1     Pending             0          25s
oauth-openshift-f4748b445-6nq6c    0/1     ContainerCreating   0          25s
oauth-openshift-f4748b445-6nq6c    0/1     Running             0          26s
oauth-openshift-f4748b445-6nq6c    1/1     Running             0          27s
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         False      19s
Degraded=False  All is well
Progressing=False  AuthenticatorCertKeyProgressing: All is well
Available=True  All is well
Upgradeable=True  All is well
EvaluationConditionsDetected=Unknown
```

Provadaki ölçümler: yeni `oauth-openshift` Pod'u `oc set data`'dan yaklaşık 27 saniye sonra hazır oldu; Operator iki dakika içinde (ölçümde 130 saniyenin altında) `True False False`'a döndü. Adım 9'daki iki yayılımda eski Pod'un kalkması 62 ve 181 saniye sürdü; yani **bir ile üç dakika** arasında bekleyin.

İki gözlem önemlidir:

- **Tek kopyalı OAuth sunucusu:** OpenShift Local'da `oauth-openshift` tek Pod'dur. Yeni Pod, eski Pod tamamen kapanana kadar `Pending` kaldı (yaklaşık 25 saniye). Bu sürede **hiç kimse** yeni `oc login` yapamaz; var olan token'lar çalışmaya devam eder. Çok node'lu cluster'larda Pod'lar sırayla yenilendiği için bu boşluk olmaz.
- **`oc get co` hemen bakıldığında yanıltır:** Adım 9'da `oc set data`'dan hemen sonra `oc get co authentication` hâlâ `True False False` gösterdi; Operator değişikliği birkaç saniye sonra fark eder. "Operator sakin, giriş deneyeyim" demeyin: önce yeni `oauth-openshift` Pod'unun `Running` olduğunu ve eskisinin gittiğini görün, **sonra** Operator'ın `True False False`'a döndüğünü doğrulayın. Provada bunu atlayınca ilk giriş denemesi `Login failed (401 Unauthorized)` verdi.

Dosyayı hiç değiştirmeden `oc set data` çalıştırırsanız `info: htpass-secret was not changed` yazar ve yayılım olmaz.

![LAB-10-02 Adım 5: Secret güncellemesi ve OAuth Pod'unun yenilenmesi](images/LAB-10-02-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `secret/htpass-secret data updated`: Yalnızca `htpasswd` anahtarı değişti; Secret silinip yeniden oluşturulmadı.
2. **2 numaralı çerçeve** — Eski Pod `Terminating`: Operator yeni içeriği görünce OAuth sunucusunu yeniden yaydı.
3. **3 numaralı çerçeve** — Yeni Pod `1/1 Running`, yaş 27 saniye: Yeni kullanıcı listesi artık bu Pod'da.
4. **4 numaralı çerçeve** — `True False False`: Yayılım bitti; giriş denemeye hazırsınız.

> **Not — `crc start` lab kullanıcılarınızı silmez:** OpenShift Local her `crc start`'ta `htpass-secret`'ı okur, `kubeadmin` ve `developer` parolalarını kendi kayıtlarıyla karşılaştırır; uyuşmuyorsa bu iki satırı yeniden yazar, **diğer satırları korur** (`crc-org/crc` `v2.65.0`, `pkg/crc/cluster/kubeadmin_password.go`). Lab kullanıcıları instance yeniden başlatıldığında kaybolmaz.

#### Adım 6 — Gerçek giriş: `User` ve `Identity` doğuyor

Önce giriş öncesi durumu görün, sonra iki kullanıcıyla **ayrı kubeconfig dosyalarına** giriş yapın.

```bash
oc get users -o name | grep -E 'ayse|denetci' || echo "no lab users yet"
oc config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > ~/m10/kc/ca.crt
oc login -u ayse --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/ayse"
oc --kubeconfig="$HOME/m10/kc/ayse" whoami
oc login -u denetci --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/denetci"
oc --kubeconfig="$HOME/m10/kc/denetci" whoami
oc get users
oc get identities
oc get user ayse -o jsonpath='{.identities}{"\n"}'
```

**Açıklama:**

- İlk satır: Kullanıcılar dosyada var ama henüz **`User` nesnesi yok**; çünkü `User` ilk başarılı girişte oluşur.
- `oc config view --minify --raw -o jsonpath='{…certificate-authority-data}' | base64 -d`: Şu anki bağlantınızın güvendiği cluster CA sertifikasını dosyaya yazar. CA sertifikası **gizli değildir**; ama `--raw` başka bir alan istendiğinde token da gösterebileceği için bu komutu yalnızca yazıldığı gibi kullanın. OpenShift Local'ın kubeconfig'i CA verisini gömülü taşır; provada dosya 8246 baytlık bir CA paketi oldu ve `oc login` sertifika sorusu sormadı. Çıktı boşsa kubeconfig'iniz CA verisi taşımıyordur; "Sık Karşılaşılan Hatalar"a bakın.
- `oc login -u ayse … --kubeconfig=DOSYA`: Parola sorulur; Adım 3'te belirlediğiniz parolayı yazın. Token ve context yalnızca `~/m10/kc/ayse` dosyasına yazılır; `kubeadmin` oturumunuz (`~/.kube/config`) değişmez.
- `oc --kubeconfig=… whoami`: O dosyadaki kimlikle kim olduğunuzu sorar.
- Girişten sonra `oc get users` ve `identities` yeni satırları gösterir. `User`'ın `identities` alanı `developer:ayse` kimliğine işaret eder; `Identity` de geri `User`'a.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; parola provada `printf '%s\n' "$M10_PW" |` ile standart girdiden verildi):**

```text
no lab users yet
-rw-------. 1 kullaniciadi kullaniciadi 8246 Dec 10 15:06 /home/kullaniciadi/m10/kc/ca.crt
Console URL: https://api.crc.testing:6443/console
Authentication required for https://api.crc.testing:6443 (openshift)
Username: ayse
Password: Login successful.

You don't have any projects. You can try to create a new project, by running

    oc new-project <projectname>

ayse
…
denetci
NAME        UID                                    FULL NAME   IDENTITIES
ayse        84bdfef5-5da4-4187-8e49-d3828f0c6106               developer:ayse
denetci     18e92676-61b2-458b-8ad7-e4d39644ffd5               developer:denetci
developer   4f7eda55-9a79-4553-8bd8-fedd546d3020               developer:developer
kubeadmin   4d4c66c5-055a-4542-9943-3c5e188a9747               developer:kubeadmin
NAME                  IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:ayse        developer   ayse            ayse        84bdfef5-5da4-4187-8e49-d3828f0c6106
developer:denetci     developer   denetci         denetci     18e92676-61b2-458b-8ad7-e4d39644ffd5
developer:developer   developer   developer       developer   4f7eda55-9a79-4553-8bd8-fedd546d3020
developer:kubeadmin   developer   kubeadmin       kubeadmin   4d4c66c5-055a-4542-9943-3c5e188a9747
["developer:ayse"]
```

Siz parolayı `Password:` sorusuna klavyeden yazarsınız; provada betikle çalışıldığı için parola borudan verildi ve görüntülerdeki komut satırı bu yüzden `printf … |` ile başlar. Görüntüde ve çıktıda parolanın kendisi yoktur. Çıktıdaki `-rw-------. … ca.crt` satırı provada eklenen bir `ls -l ~/m10/kc/ca.crt` denetiminden gelir (CA dosyasının dolu olduğunu gösterir); lab komutlarında yoktur.

![LAB-10-02 Adım 6a: ayse ve denetci ayrı kubeconfig dosyalarına giriş yapıyor](images/LAB-10-02-adim-6a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `no lab users yet`: Kullanıcılar dosyada var ama henüz `User` nesneleri yok.
2. **2 ve 4 numaralı çerçeveler** — `Login successful.`: Yeni Pod'daki OAuth sunucusu iki kullanıcıyı da tanıdı.
3. **3 numaralı çerçeve** — `ayse`: `--kubeconfig` ile seçilen dosyadaki kimlik. `kubeadmin` oturumunuz değişmedi.

![LAB-10-02 Adım 6b: User ve Identity nesneleri](images/LAB-10-02-adim-6b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `ayse` ve `denetci` artık `User`: İlk başarılı girişte oluştular.
2. **2 numaralı çerçeve** — `developer:ayse`, `developer:denetci`: Her `Identity`, `USER UID` sütunuyla `User`'ın UID'sine bağlı.
3. **3 numaralı çerçeve** — `["developer:ayse"]`: Bağın öbür yönü; `User` kendi kimliklerini listeliyor.

**Doğrulama:** Giriş yapmadığınız `mehmet`, `zeynep`, `can` için `User` nesnesi var mı? Neden?

> **Not — Token ömrü:** OpenShift Local'ın `OAuth` yapılandırması erişim token'larının ömrünü 365 gün yapar (`accessTokenMaxAgeSeconds: 31536000`, `crc-org/snc` `oauth_cr.yaml`). Bu yüzden `~/m10/kc/` altındaki dosyalar bir yıl geçerli token taşır. Temizlikte önce `oc logout` ile token'ı geçersiz kılıp sonra dosyaları silersiniz.

#### Adım 7 — Gruplar

```bash
oc adm groups new team-a-dev ayse zeynep
oc adm groups new team-a-ops mehmet
oc adm groups new team-a-leads can
oc adm groups new auditors denetci
oc label group team-a-dev team-a-ops team-a-leads auditors course=m10
oc get groups -l course=m10
oc --kubeconfig="$HOME/m10/kc/ayse" auth can-i list pods -n default
```

**Açıklama:**

- `oc adm groups new GRUP [KULLANICI …]`: `user.openshift.io/v1` `Group` nesnesi oluşturur ve üyeleri ekler. Üye eklemek için kullanıcının giriş yapmış olması gerekmez; grup yalnızca **ad listesi** tutar.
- Üye eklemek/çıkarmak: `oc adm groups add-users GRUP KULLANICI`, `oc adm groups remove-users GRUP KULLANICI`.
- `oc label group … course=m10`: Temizlikte bu etiketle silmek için.
- Son satır: Henüz hiçbir gruba rol bağlanmadı; `ayse` kendi kimliğiyle `default` projesinde Pod listeleyemez (`no`). Gruplar yetki **vermez**; yetkiyi rol bağlaması (RoleBinding) verir (LAB-10-03).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
group.user.openshift.io/team-a-dev created
group.user.openshift.io/team-a-ops created
group.user.openshift.io/team-a-leads created
group.user.openshift.io/auditors created
group.user.openshift.io/team-a-dev labeled
group.user.openshift.io/team-a-ops labeled
group.user.openshift.io/team-a-leads labeled
group.user.openshift.io/auditors labeled
NAME           USERS
auditors       denetci
team-a-dev     ayse, zeynep
team-a-leads   can
team-a-ops     mehmet
no
```

![LAB-10-02 Adım 7: dört grup ve yetkisiz ayse](images/LAB-10-02-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `team-a-dev  ayse, zeynep`: `zeynep` hiç giriş yapmadığı halde gruba eklendi; grup yalnızca ad listesi.
2. **2 numaralı çerçeve** — `no`: `ayse` gerçek token'ıyla soruyor; gruba henüz rol bağlanmadığı için yetkisi yok.

> **Not — Üretimde bu nasıl olur?** HTPasswd küçük ortamlar ve laboratuvarlar içindir. Üretimde kullanıcılar kurumsal kimlik sağlayıcıdan (LDAP, OIDC) gelir ve gruplar oradan eşitlenir (LDAP grup senkronu, OIDC `groups` claim'i; M31). Kişileri ve grupları cluster içinde elle yönetmezsiniz; RBAC rol bağlamaları ise aynı kalır.

#### Adım 8 — Mevcut girişler bozulmadı mı?

```bash
oc login -u developer --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/developer-check"
oc --kubeconfig="$HOME/m10/kc/developer-check" whoami
oc --kubeconfig="$HOME/m10/kc/developer-check" logout
rm -f ~/m10/kc/developer-check
oc whoami
```

**Açıklama:** `developer` parolası değişmedi; giriş çalışmalı. `logout` token'ı sunucuda geçersiz kılar. Son satır `kubeadmin` oturumunuzun hâlâ geçerli olduğunu gösterir (`kubeadmin`).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; parola provada standart girdiden verildi):**

```text
Console URL: https://api.crc.testing:6443/console
Authentication required for https://api.crc.testing:6443 (openshift)
Username: developer
Password: Login successful.

You have one project on this server: "lab08-notes"

Using project "lab08-notes".
developer
Logged "developer" out on "https://api.crc.testing:6443"
kubeadmin
```

`lab08-notes`, provada `developer`'ın üyesi olduğu başka bir labın projesiydi; sizin çıktınızda kendi projeleriniz veya "You don't have any projects" yazar.

![LAB-10-02 Adım 8: developer girişi bozulmadı, kubeadmin oturumu sağlam](images/LAB-10-02-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Login successful.`: `developer` satırı dosyada sağlam (Adım 2'deki satır sonu düzeltmesinin kanıtı).
2. **2 numaralı çerçeve** — `Logged "developer" out`: Yalnızca bu denetim için açılan token sunucuda geçersiz kılındı.
3. **3 numaralı çerçeve** — `kubeadmin`: Yönetici oturumunuza dokunulmadı.

#### Adım 9 — Bir kullanıcıyı silmenin üç adımı (geçici kullanıcı)

```bash
printf '%s\n' "$M10_PW" | htpasswd -B -i ~/m10/work/users.htpasswd gecici
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"
```

`authentication` yayılımını Adım 5'teki gibi bekleyin: önce yeni `oauth-openshift` Pod'u `Running` ve eskisi gitmiş olmalı, sonra `oc get co authentication` `True False False`. Hemen ardından bakılan `oc get co` yanıltır (Adım 5'teki ikinci gözlem). Sonra:

```bash
oc login -u gecici --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/gecici"
htpasswd -D ~/m10/work/users.htpasswd gecici
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"
oc get user gecici
oc get identity developer:gecici
oc --kubeconfig="$HOME/m10/kc/gecici" whoami
```

**Açıklama:**

- `htpasswd -D DOSYA KULLANICI`: Kullanıcının satırını siler.
- Dosyadan silmek **yeni girişi** engeller; ama `User` ve `Identity` nesneleri kalır ve kullanıcının elindeki token süresi dolana kadar çalışmaya devam eder. Belge bunu açıkça uyarır: "Be sure to remove the user, otherwise the user can continue using their token as long as it has not expired."
- Son satır, dosyadan silinmiş kullanıcının eski token'ıyla hâlâ `gecici` olarak yanıt alabildiğini gösterir (OpenShift Local'da token ömrü 365 gün).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ilk satırdan sonra yayılım beklendi):**

```text
Adding password for user gecici
secret/htpass-secret data updated
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         False      45s
Console URL: https://api.crc.testing:6443/console
Authentication required for https://api.crc.testing:6443 (openshift)
Username: gecici
Password: Login successful.
…
Deleting password for user gecici
secret/htpass-secret data updated
NAME     UID                                    FULL NAME   IDENTITIES
gecici   0a8ca79e-1efc-4fe3-91be-489de4581742               developer:gecici
NAME               IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:gecici   developer   gecici          gecici      0a8ca79e-1efc-4fe3-91be-489de4581742
gecici
```

![LAB-10-02 Adım 9a: dosyadan silinen kullanıcı token'ıyla hâlâ içeride](images/LAB-10-02-adim-9a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `oc set data`'dan hemen sonra `True False False` (`SINCE 45s`): Operator değişikliği henüz fark etmemiş. Bu satıra güvenip giriş denemeyin; Pod'un yenilenmesini bekleyin.
2. **2 numaralı çerçeve** — `Login successful.`: Yayılımdan sonra `gecici` girdi ve token aldı.
3. **3 numaralı çerçeve** — `gecici` `User` nesnesi dosyadan silindikten sonra da duruyor.
4. **4 numaralı çerçeve** — `gecici`: Dosyada artık olmayan kullanıcı, elindeki token'la API'ye hâlâ erişiyor.

Şimdi artıkları temizleyin:

```bash
oc delete user gecici
oc delete identity developer:gecici
oc --kubeconfig="$HOME/m10/kc/gecici" whoami
oc get oauthaccesstokens --field-selector userName=gecici -o custom-columns=USER:.userName,CLIENT:.clientName,EXPIRES:.expiresIn
oc delete oauthaccesstokens --field-selector userName=gecici
oc get oauthaccesstokens --field-selector userName=gecici
```

**Açıklama:**

- `oc delete user` / `oc delete identity`: `User` silinince token doğrulayıcı token'ın bağlı olduğu `User` nesnesini (adı ve UID'si) bulamaz ve isteği reddeder (oauth-apiserver token doğrulayıcısı). `Identity` silinmezse aynı adla yeniden açılan bir kullanıcı eski kimlik kaydına takılabilir (`mappingMethod: claim`).
- **Ret hemen gelmez.** Provada `User` ve `Identity` silindikten hemen sonra `whoami` hâlâ `gecici` döndü. Aynı deneme başka bir lab kullanıcısıyla 10 saniyede bir tekrarlandığında token 121. saniyede `Unauthorized` aldı: API sunucusu başarılı token doğrulamalarını kısa bir süre önbellekte tutar. Bir hesabı acilen kapatırken bu iki dakikayı hesaba katın.
- `oc get/delete oauthaccesstokens --field-selector userName=AD`: `User` silindiğinde token **nesnesi** silinmez (provada `User` silindikten sonra da listede kaldı). Bu komutlar o kullanıcının OAuth erişim token kayıtlarını bulur ve siler. Nesne adları (`sha256~…`) token'ın kendisi değil, özetidir; yine de paylaşmayın. `EXPIRES 31536000` = 365 gün.
- Bu labda token'ı Adım 6'daki `logout` ile kendi elinizle de geçersiz kılabilirdiniz; yönetici olarak başkasının token'ını kapatmanın yolu yukarıdaki silme komutudur.

İki dakika sonra token'ın reddedildiğini görün ve dosyayı silin:

```bash
oc --kubeconfig="$HOME/m10/kc/gecici" whoami
rm -f ~/m10/kc/gecici
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
user.user.openshift.io "gecici" deleted
identity.user.openshift.io "developer:gecici" deleted
gecici
USER     CLIENT                         EXPIRES
gecici   openshift-challenging-client   31536000
oauthaccesstoken.oauth.openshift.io "sha256~…" deleted
No resources found
```

Provada `gecici`'nin kubeconfig dosyası ilk `whoami`'den hemen sonra silindiği için "iki dakika sonra" denemesi `gecici` ile değil, aynı yolla açılıp `User`'ı silinen başka bir lab kullanıcısıyla yapıldı: `+0s … +111s: mehmet`, `+121s: error: You must be logged in to the server (Unauthorized)`.

![LAB-10-02 Adım 9b: User ve Identity silindi, token nesnesi ayrıca silindi](images/LAB-10-02-adim-9b.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — `user … deleted`, `identity … deleted`: Kullanıcının iki kaydı kaldırıldı.
2. **3 numaralı çerçeve** — `gecici`: Silmeden hemen sonra token önbellek yüzünden hâlâ kabul edildi.
3. **4 numaralı çerçeve** — `gecici  openshift-challenging-client  31536000`: Token kaydı `User` silindikten sonra da duruyordu (`oc login`'in kullandığı istemci, 365 gün ömür).
4. **5 numaralı çerçeve** — `No resources found`: Token kaydı silindi.

## Sonuç Doğrulaması

```bash
cut -d: -f1 ~/m10/work/users.htpasswd | sort | tr '\n' ' '; echo
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cut -d: -f1 | sort | tr '\n' ' '; echo
oc get groups -l course=m10
oc get co authentication
oc get users -o name | grep gecici || echo "gecici removed"
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
ayse can denetci developer kubeadmin mehmet zeynep
ayse can denetci developer kubeadmin mehmet zeynep
NAME           USERS
auditors       denetci
team-a-dev     ayse, zeynep
team-a-leads   can
team-a-ops     mehmet
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         False      3s
gecici removed
```

![LAB-10-02 Sonuç doğrulaması: çalışma kopyası ile Secret aynı, gecici yok](images/LAB-10-02-sonuc.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki aynı kullanıcı listesi: Çalışma kopyası ile Secret'taki dosya aynı yedi kullanıcıyı taşıyor.
2. **2 numaralı çerçeve** — `True False False` (`SINCE 3s`): `gecici`'yi silen son yayılım yeni bitti.
3. **3 numaralı çerçeve** — `gecici removed`: Geçici kullanıcının `User` nesnesi yok.

- [ ] Secret'taki kullanıcı listesi: `ayse can denetci developer kubeadmin mehmet zeynep` (çalışma kopyasıyla aynı).
- [ ] Dört grup ve üyeleri tablodaki gibi.
- [ ] `authentication` `True False False`.
- [ ] `ayse` ve `denetci` gerçek `oc login` ile girdi; `developer` girişi çalışıyor; `kubeadmin` oturumu sağlam.
- [ ] `gecici` için `User` ve `Identity` yok.
- [ ] Hiçbir dosyada veya notta parola, token yok; `~/m10/backup` ve `~/m10/work` mod 700/600.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Giriş `Login failed (401 Unauthorized)` | Yayılım bitmedi veya parola yanlış yazıldı. `oc set data`'dan hemen sonra Operator hâlâ `True False False` gösterebilir (değişikliği henüz fark etmedi) | Yeni `oauth-openshift` Pod'unun `Running` olmasını ve eskisinin gitmesini izleyin, sonra `oc get co authentication` → `True False False`; parolayı yeniden deneyin |
| Kullanıcıları ekledikten sonra `developer` (veya `kubeadmin`) giremiyor, eklenen ilk kullanıcı da yok | Dosyanın son satırında satır sonu yoktu; `htpasswd` ilk yeni kaydı son satırın devamına yazdı | Yedeği geri yükleyin (aşağıdaki kurtarma satırı), Adım 2'nin satır sonu komutunu çalıştırıp Adım 4'ü tekrarlayın. `wc -l` kullanıcı sayısına eşit olmalı |
| `info: htpass-secret was not changed` | Yüklenen dosya Secret'takiyle aynı | Dosyayı gerçekten değiştirdiğinizi `cut -d: -f1` ile denetleyin |
| Silinen kullanıcının token'ı hâlâ çalışıyor | API sunucusunun token önbelleği (provada ~2 dakika) veya `User` silinmedi | `oc delete user`, `oc delete identity`, `oc delete oauthaccesstokens --field-selector userName=<ad>`; iki dakika sonra tekrar deneyin |
| Herkesin, `kubeadmin` dahil, girişi bozuldu | Dosya `htpasswd -c` ile sıfırlandı veya Secret yanlış anahtarla (`users.htpasswd` gibi) güncellendi | **Kurtarma:** `system:admin` kubeconfig'iyle yedeği geri yükleyin: `oc --kubeconfig ~/.crc/machines/crc/kubeconfig set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/backup/htpasswd"` ve yayılımı bekleyin |
| `oc get co authentication` `Degraded=True`, mesajda `htpasswd` | Secret'ta `htpasswd` anahtarı yok veya dosya bozuk | `oc describe secret htpass-secret -n openshift-config` ile yalnızca anahtar adına ve boyutuna bakın (içerik yazdırılmaz; anahtar `htpasswd` olmalı); yedekten geri yükleyin |
| `htpasswd: command not found` | `httpd-tools` kurulu değil | Ders öncesi hazırlık; eğitmene bildirin |
| `ca.crt` boş, `oc login` sertifika sorusu soruyor | kubeconfig CA verisi taşımıyor | `--certificate-authority` yerine yalnızca bu lab için soruya `y` yanıtı verebilirsiniz (güvensiz bağlantı); durumu `field-notes.md`'ye yazın |
| Aynı adla yeniden açılan kullanıcı giremiyor (`mapping … already` benzeri hata) | Eski `Identity` kaydı kaldı | `oc delete identity developer:<ad>` ve gerekirse `oc delete user <ad>` |
| `crc start` sonrası `kubeadmin` parolası değişti | `crc start`, kendi kaydındaki `kubeadmin` ve `developer` parolalarını Secret'a geri yazar; sizin eklediğiniz diğer satırlar korunur | Normaldir; eklediğiniz kullanıcılar etkilenmez. Güncel parolayı ekran paylaşımı kapalıyken `crc console --credentials` ile okuyun |

> **İpucu — `system:admin` kubeconfig'i acil erişimdir:** `~/.crc/machines/crc/kubeconfig` OAuth'a bağlı değildir; sertifikayla `system:admin` olarak bağlanır (M09 bölüm 9). HTPasswd tamamen bozulsa da çalışır. Bu dosya cluster'ın anahtarıdır: kopyalamayın, paylaşmayın, repoya koymayın.

## Temizlik

Bu labın kullanıcıları ve grupları **LAB-10-03 … LAB-10-08'de kullanılır**. Blok A'yı sürdürecekseniz şimdi temizlemeyin; yalnızca `M10_PW` değişkenini silin. Temizliği Blok A'nın sonunda (LAB-10-08 sonrası) veya bu labı tek başına çalıştıysanız şimdi uygulayın.

**Her oturum sonunda:**

```bash
unset M10_PW
```

**Blok sonunda (tam geri alma):**

```bash
for u in ayse denetci; do oc --kubeconfig="$HOME/m10/kc/$u" logout 2>/dev/null; done
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/backup/htpasswd"
oc delete group -l course=m10
for u in ayse zeynep mehmet can denetci; do oc delete user "$u" --ignore-not-found; oc delete identity "developer:$u" --ignore-not-found; done
for u in ayse zeynep mehmet can denetci; do oc delete oauthaccesstokens --field-selector userName="$u"; done
rm -rf ~/m10/kc ~/m10/work
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Logged "ayse" out on "https://api.crc.testing:6443"
Logged "denetci" out on "https://api.crc.testing:6443"
secret/htpass-secret data updated
group.user.openshift.io "auditors" deleted
group.user.openshift.io "team-a-dev" deleted
group.user.openshift.io "team-a-leads" deleted
group.user.openshift.io "team-a-ops" deleted
user.user.openshift.io "ayse" deleted
identity.user.openshift.io "developer:ayse" deleted
user.user.openshift.io "denetci" deleted
identity.user.openshift.io "developer:denetci" deleted
No resources found
No resources found
No resources found
No resources found
No resources found
```

Provada yalnızca `ayse` ve `denetci` giriş yapmıştı; diğerlerinin `User`/`Identity` nesnesi olmadığı için `--ignore-not-found` sessiz geçti. Beş `No resources found`: `logout` iki token'ı zaten sildi, başka token kaydı kalmamıştı (`gecici`'nin kaydı Adım 9'da silinmişti).

![LAB-10-02 Temizlik: oturumlar kapandı, Secret geri yüklendi, gruplar ve kullanıcılar silindi](images/LAB-10-02-temizlik-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Logged "…" out`: İki lab kullanıcısının token'ı sunucuda geçersiz kılındı.
2. **2 numaralı çerçeve** — `data updated`: Secret yedekteki dosyayla değiştirildi; OAuth yayılımı başlar.
3. **3 numaralı çerçeve** — Dört `course=m10` grubu silindi.
4. **4 numaralı çerçeve** — `No resources found`: Kalan token kaydı yok.

Yayılımı Adım 5'teki gibi bekleyin (önce yeni `oauth-openshift` Pod'u, sonra `oc get co authentication` → `True False False`), sonra doğrulayın:

```bash
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cmp - ~/m10/backup/htpasswd && echo "Secret matches the backup"
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cut -d: -f1
oc get users
oc get groups -l course=m10
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Secret matches the backup
kubeadmin
developer
NAME        UID                                    FULL NAME   IDENTITIES
developer   4f7eda55-9a79-4553-8bd8-fedd546d3020               developer:developer
kubeadmin   4d4c66c5-055a-4542-9943-3c5e188a9747               developer:kubeadmin
No resources found
```

Provada eski `oauth-openshift` Pod'u `oc set data`'dan 80 saniye sonra gitti, Operator 97. saniyede `True False False`'a döndü. Geri yüklemeden sonra `developer` ayrı bir kubeconfig dosyasıyla yeniden giriş yapabildi.

![LAB-10-02 Temizlik doğrulaması: Secret yedekle aynı, yalnızca iki kullanıcı kaldı](images/LAB-10-02-temizlik-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Secret matches the backup`: `cmp` iki dosyayı bayt bayt aynı buldu; içerik ekrana hiç gelmedi.
2. **2 numaralı çerçeve** — `kubeadmin`, `developer`: Secret'ta yalnızca OpenShift Local'ın kendi iki kullanıcısı var.
3. **3 numaralı çerçeve** — `oc get users` yalnızca `developer` ve `kubeadmin`.
4. **4 numaralı çerçeve** — `No resources found`: Etiketli grup kalmadı.

**Açıklama:**

- `logout`: Lab kullanıcılarının token'larını sunucuda geçersiz kılar (dosyayı silmek token'ı geçersiz kılmaz).
- `oc set data … backup/htpasswd`: Secret lab öncesi haline döner (yalnızca `developer` ve `kubeadmin`).
- `--ignore-not-found`: Hiç giriş yapmamış kullanıcıların `User`/`Identity` nesnesi yoktur; hata vermesin diye.
- `oc delete oauthaccesstokens --field-selector userName=…`: `logout` yapılmamış veya `User`'ı silinmiş kullanıcıların kalan token kayıtlarını siler (kaydı yoksa `No resources found`).
- `cmp - ~/m10/backup/htpasswd`: Secret'taki dosyayı yedekle **bayt bayt** karşılaştırır; aynıysa hiçbir şey yazmaz ve `&&` sonrası `Secret matches the backup` iletisi çıkar. İçeriği ekrana dökmeden geri yüklemenin tam olduğunu kanıtlar (son satır sonunun eksikliği dahil).
- Beklenen: Secret'ta yalnızca `developer` ve `kubeadmin`; `oc get users` yalnızca `developer` ve `kubeadmin`; etiketli grup yok.
- `~/m10/backup/htpasswd` dosyası parola özetleri taşır; blok bitip doğrulama tamamlanınca `rm -f ~/m10/backup/htpasswd` ile silin.

## Paylaşımlı sınıf varyantı

Paylaşımlı bir cluster'da öğrencilere cluster-admin verilmez ve kimlik sağlayıcı herkes için ortaktır; bu labın cluster genelini değiştiren adımları (2, 4, 5, 7, 9) **eğitmen demosu** olur. Eğitmen kullanıcıları ve grupları ders öncesi açar (öğrenci başına `ayse-<no>` gibi önekli adlarla veya tek takım halinde) ve parolaları öğrencilere güvenli kanaldan iletir.

- **Eğitmen yapar (ekranından gösterir):** Adım 1–2 (okuma ve yedek), 4–5 (ekleme ve yayılım), 7 (gruplar), 9 (silme döngüsü — geçici kullanıcıyla).
- **Öğrenci yapar:** Adım 6'nın giriş kısmını kendi atanmış kullanıcısıyla (`oc login -u <kendi kullanıcısı>`, ayrı kubeconfig); `oc whoami` ve `oc auth can-i list pods -n <kendi projesi>` ile grubunun henüz yetki taşımadığını görür.
- **Öğrencinin yapamadıkları:** `oc get users`, `identities`, `groups` (cluster-admin ister); bunların çıktısını eğitmenin ekranından okur.
- **Sıfırlama:** Sınıf sonunda eğitmen "Blok sonunda (tam geri alma)" adımlarını uygular.

## Challenge

1. **Grup üyeliğini değiştirin:** `zeynep`'i `team-a-dev`'den çıkarıp `team-a-ops`'a ekleyin, sonra geri alın. Hangi komutları kullandınız? `zeynep`'in giriş yapmış olması gerekti mi?
2. **Parola değişikliği:** `denetci`'nin parolasını değiştirin (aynı döngü). Eski token'ı hâlâ çalışıyor mu? Neden?
3. **Kimliği kim taşıyor?** `oc get identity developer:ayse -o yaml` çıktısında `user` alanı neyi gösteriyor? `oc get user ayse -o yaml` ile karşılaştırıp ilişkiyi bir cümleyle yazın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Yedek + ekleme ~17 dk, yayılım beklemesi (ölçülmedi), giriş ~6 dk, gruplar ~5 dk, silme döngüsü ~7 dk. Bekleme sırasında README 5.3 (User ↔ Identity ↔ Group şeması) anlatılır; plan bunu "bekleme bölümü" olarak işaretler.
- **Atlanamaz:** Sonraki bütün lablar bu kullanıcı ve gruplara bağlıdır. Adım 9 zaman daralırsa demo olur.
- **Vurgulanacak noktalar:** (1) `htpasswd -c` asla. (2) Önce yedek. (3) Dosyadan silmek yetmez: `User`, `Identity`, token. (4) `User` ilk girişte doğar; grup yalnızca ad listesidir, yetki vermez. (5) OpenShift Local'da `kubeadmin` bu dosyadadır.
- **Takılma noktaları:** Yayılım bitmeden giriş denemek; parolayı `read -s` ile yazarken yanlış yazıp fark etmemek (çözüm: Adım 3'ü tekrarlayıp Adım 4'ü yeniden çalıştırmak — `htpasswd` var olan satırı günceller); `ca.crt` boş gelmesi.
- **Güvenlik:** Paylaşılan ekranda `cat users.htpasswd`, `crc console --credentials`, `oc whoami -t` çalıştırılmaz. Kurtarma komutunu (`system:admin` kubeconfig) tahtaya yazın; panik anında işe yarar.
- **Sınıf ortamı:** Paylaşımlı cluster'da yukarıdaki "Paylaşımlı sınıf varyantı" uygulanır (sahip kararı, K-M10A-5).
- **Provadan:** (1) OpenShift Local'ın HTPasswd dosyası son satır sonu olmadan geldi; satır sonu tamamlanmadan `htpasswd` ile ekleme yapılınca yeni kayıt `developer` satırına yapıştı (deneme dosyasında görüldü, Secret'a yüklenmedi). Adım 2'deki satırı tahtaya yazın. (2) Yayılım her seferinde 1–3 dakika sürdü; tek kopyalı OAuth sunucusu yüzünden ~25 saniye kimse giriş yapamadı. (3) `oc set data`'dan hemen sonra `oc get co` yanıltıcıdır. (4) `User` silindikten sonra eski token ~2 dakika daha çalıştı; token kaydı (`oauthaccesstoken`) ayrıca silinir.
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 2.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (ENV-01; ön kontrol, Adım 1–9, Sonuç Doğrulaması, Challenge 1 ve 3, Blok sonu tam geri alma). Adım 2'ye satır sonu düzeltmesi eklendi; Adım 9'da token reddinin gecikmesi ve token kaydının silinmesi eklendi. Challenge 2 (parola değişikliği, ek bir OAuth yayılımı gerektirir) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0, `httpd-tools` 2.4.63; yönetici adımları `crc-admin` context'inin ayrı kubeconfig kopyasıyla. 4.22.14 prova edilmedi |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-10-02-*.png`; özet: [`../evidence/README.md`](../evidence/README.md). HTPasswd dosyası, parola ve token'lar hiçbir yere kopyalanmadı |
| Statik kontrol | Komutlar belge (`identity-provider-htpasswd-*.adoc`) ve `oc` kaynak kodu (`set data`, `extract`, `adm groups new`) ile karşılaştırıldı |
| Provada kapanan maddeler | Blok sonu tam geri alma (`cmp` → `Secret matches the backup`; yayılım 80/97 sn; sonrasında `developer` girişi çalıştı); yayılım süresi (yeni Pod ~27 sn; Operator 1–3 dk içinde `True False False`); `ca.crt` çıkarma yöntemi çalıştı (8246 baytlık CA paketi, sertifika sorusu yok); sağlayıcı/Secret adları; `User`/`Identity`'nin ilk girişte doğması; `oc adm groups` çıktıları; `oauthaccesstokens` için `userName` alan seçicisi ve `clientName`/`expiresIn` sütunları |
| Provada farklı çıkan | HTPasswd dosyası son satır sonu olmadan geliyor (`wc -l` = 1); `htpasswd` eklemesi son satırı bozuyor → Adım 2'ye düzeltme eklendi. `User` silindikten sonra token hemen değil ~121 sn sonra reddedildi; token kaydı `User` silinince kalıyor → Adım 9'a `oc delete oauthaccesstokens` eklendi. `oc set data` sonrası `oc get co` bir süre eski durumu gösteriyor. Tek kopyalı OAuth Pod'u yüzünden ~25 sn giriş yapılamıyor |
| Gözlenmeli | 4.22.14'te aynı davranış; Challenge 2 (parola değişikliğinden sonra eski token). Kaynaktan kapatıldı (2026-12-10, prova kanıtı değil): sağlayıcı adı `developer`, Secret `htpass-secret`, `accessTokenMaxAgeSeconds: 31536000` (365 gün), `kubeadmin`'in HTPasswd kullanıcısı olması, `crc start`'ın yalnızca kendi `kubeadmin`/`developer` satırlarını yazıp ek satırları koruması, `oauth-openshift` Pod etiketi `app=oauth-openshift`, `User` silinince token'ın geçersizleşmesi |

## Kaynaklar

- HTPasswd kullanıcı güncelleme: `openshift-docs` `enterprise-4.22` → `modules/identity-provider-htpasswd-update-users.adoc` (5.0 aynı) — 2026-12-10
- HTPasswd Secret ve CR: `modules/identity-provider-htpasswd-secret.adoc`, `modules/identity-provider-htpasswd-cr.adoc`, `modules/identity-provider-add.adoc` — 2026-12-10
- Kullanıcı türleri ve sanal gruplar: `modules/rbac-users.adoc`, `modules/rbac-groups.adoc` — 2026-12-10
- `kubeadmin`: `modules/authentication-kubeadmin.adoc` — 2026-12-10
- OpenShift Local OAuth düzeni: <https://github.com/crc-org/snc/blob/release-5.0/oauth_cr.yaml>, <https://github.com/crc-org/snc/blob/release-5.0/snc.sh> (`release-4.22` aynı) — 2026-12-10
- `crc start`'ın HTPasswd güncellemesi: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/cluster/kubeadmin_password.go> — 2026-12-10
- `oc adm groups new`: `openshift/oc` `release-4.22` → `pkg/cli/admin/groups/new/new.go` — 2026-12-10
- OAuth sunucusu Pod etiketi: `openshift/cluster-authentication-operator` `release-4.22` → `bindata/oauth-openshift/deployment.yaml` — 2026-12-10
- Token doğrulayıcının `User` nesnesini her istekte araması: `openshift/oauth-apiserver` `release-4.22` → `pkg/tokenvalidation/tokenauthenticator.go`, `uidvalidator.go` — 2026-12-10. Reddin ~2 dakika gecikmesi provada gözlendi; önbelleğin hangi bileşende ve hangi ayarla tutulduğu kaynaktan doğrulanmadı
