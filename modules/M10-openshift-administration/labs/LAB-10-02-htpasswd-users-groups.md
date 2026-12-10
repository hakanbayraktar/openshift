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

> **Not — Prova durumu:** Bu lab henüz gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**. OpenShift Local'daki sağlayıcı adı (`developer`), Secret adı (`htpass-secret`) ve `kubeadmin`'in bu dosyada tanımlı olması `crc-org/snc` ve `crc-org/crc` kaynak kodundan doğrulandı; davranış provada gözlenecek.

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

**Örnek çıktı:**

```text
kubeadmin
/usr/bin/htpasswd
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         False      2h
drwx------. 2 <KULLANICI> <KULLANICI> 6 Dec 10 10:20 /home/<KULLANICI>/m10/backup
…
```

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

**Örnek çıktı:**

```text
developer  HTPasswd  claim  secret=htpass-secret
NAME        UID                                    FULL NAME   IDENTITIES
developer   5c1d…                                              developer:developer
kubeadmin   8a2e…                                              developer:kubeadmin
NAME                  IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:developer   developer   developer       developer   5c1d…
developer:kubeadmin   developer   kubeadmin       kubeadmin   8a2e…
cluster-admin -> kubeadmin
```

Sağlayıcı adı, Secret adı ve `kubeadmin` için `ClusterRoleBinding` `crc-org/snc` kaynağından (`oauth_cr.yaml`, `snc.sh`) doğrulandı; `oc get` çıktıları örnektir.

> **Not — OpenShift Local'a özgü:** Gerçek bir kurulumda `kubeadmin` HTPasswd dosyasında değildir; parolası `kube-system/kubeadmin` Secret'ında durur ve kimliği `kube:admin`'dir (README 5.3). OpenShift Local bu Secret'ı siler, `kubeadmin`'i HTPasswd dosyasına ekler ve ona `ClusterRoleBinding` ile `cluster-admin` verir. Bu yüzden bu Secret'ı bozarsanız **`kubeadmin` girişi de bozulur**. Kurtarma yolu "Sık Karşılaşılan Hatalar"dadır.

#### Adım 2 — Yedek alın ve çalışma kopyası çıkarın

```bash
oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to="$HOME/m10/backup" --confirm
cp ~/m10/backup/htpasswd ~/m10/work/users.htpasswd
ls -l ~/m10/backup/htpasswd ~/m10/work/users.htpasswd
cut -d: -f1 ~/m10/work/users.htpasswd
```

**Açıklama:**

- `oc extract secret/htpass-secret --keys=htpasswd --to=DİZİN`: Secret'ın `htpasswd` anahtarını `DİZİN/htpasswd` dosyasına çözerek yazar. Belgedeki eşdeğeri: `oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 --decode > dosya`.
- `cp … users.htpasswd`: Yedeğe **asla** dokunmazsınız; değişiklikleri kopyada yaparsınız. Lab sonunda veya bir şey bozulursa Secret yedekten geri yüklenir.
- `cut -d: -f1`: Her satırın ilk alanını, yani kullanıcı adlarını gösterir. Dosyanın tamamını `cat` ile ekrana dökmeyin (özetleri paylaşılan ekranda göstermeyin).

**Örnek çıktı:**

```text
/home/<KULLANICI>/m10/backup/htpasswd
-rw-------. 1 <KULLANICI> <KULLANICI> 122 Dec 10 10:22 /home/<KULLANICI>/m10/backup/htpasswd
-rw-------. 1 <KULLANICI> <KULLANICI> 122 Dec 10 10:22 /home/<KULLANICI>/m10/work/users.htpasswd
developer
kubeadmin
```

**Doğrulama:** İki dosya da `-rw-------` mi? Dosyada `developer` ve `kubeadmin` satırları var mı?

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
- `wc -l`: 7 satır beklenir (2 mevcut + 5 yeni). Dosyanın son satırında satır sonu yoksa `wc -l` bir eksik sayabilir.

**Örnek çıktı:**

```text
Adding password for user ayse
Adding password for user zeynep
Adding password for user mehmet
Adding password for user can
Adding password for user denetci
developer
kubeadmin
ayse
zeynep
mehmet
can
denetci
7 /home/<KULLANICI>/m10/work/users.htpasswd
```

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

**Örnek çıktı:**

```text
secret/htpass-secret data updated
NAME                               READY   STATUS              RESTARTS   AGE
oauth-openshift-6b9c7d8f5-abcde    1/1     Running             0          2h
oauth-openshift-7f4d9c6b8-fghij    0/1     ContainerCreating   0          3s
oauth-openshift-7f4d9c6b8-fghij    1/1     Running             0          18s
oauth-openshift-6b9c7d8f5-abcde    1/1     Terminating         0          2h
^C
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication   5.0.0     True        False         False      40s
Available=True  …
Progressing=False  AuthenticatorCertKeyProgressing: All is well
Degraded=False  …
```

Pod adları, süre ve koşul iletileri örnektir; yayılım süresi **doğrulanmalı** (`field-notes.md`).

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
- `oc config view --minify --raw -o jsonpath='{…certificate-authority-data}' | base64 -d`: Şu anki bağlantınızın güvendiği cluster CA sertifikasını dosyaya yazar. CA sertifikası **gizli değildir**; ama `--raw` başka bir alan istendiğinde token da gösterebileceği için bu komutu yalnızca yazıldığı gibi kullanın. Çıktı boşsa kubeconfig'iniz CA verisi taşımıyordur; "Sık Karşılaşılan Hatalar"a bakın (**doğrulanmalı**).
- `oc login -u ayse … --kubeconfig=DOSYA`: Parola sorulur; Adım 3'te belirlediğiniz parolayı yazın. Token ve context yalnızca `~/m10/kc/ayse` dosyasına yazılır; `kubeadmin` oturumunuz (`~/.kube/config`) değişmez.
- `oc --kubeconfig=… whoami`: O dosyadaki kimlikle kim olduğunuzu sorar.
- Girişten sonra `oc get users` ve `identities` yeni satırları gösterir. `User`'ın `identities` alanı `developer:ayse` kimliğine işaret eder; `Identity` de geri `User`'a.

**Örnek çıktı:**

```text
no lab users yet
Login successful.

You don't have any projects. You can try to create a new project, by running

    oc new-project <projectname>

ayse
Login successful.
…
denetci
NAME        UID      FULL NAME   IDENTITIES
ayse        3e7f…                developer:ayse
denetci     9b1a…                developer:denetci
developer   5c1d…                developer:developer
kubeadmin   8a2e…                developer:kubeadmin
NAME                  IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:ayse        developer   ayse            ayse        3e7f…
…
["developer:ayse"]
```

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

**Örnek çıktı:**

```text
group.user.openshift.io/team-a-dev created
group.user.openshift.io/team-a-ops created
group.user.openshift.io/team-a-leads created
group.user.openshift.io/auditors created
group.user.openshift.io/team-a-dev labeled
…
NAME           USERS
auditors       denetci
team-a-dev     ayse, zeynep
team-a-leads   can
team-a-ops     mehmet
no
```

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

#### Adım 9 — Bir kullanıcıyı silmenin üç adımı (geçici kullanıcı)

```bash
printf '%s\n' "$M10_PW" | htpasswd -B -i ~/m10/work/users.htpasswd gecici
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"
```

`authentication` yayılımını Adım 5'teki gibi bekleyin; sonra:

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

Şimdi artıkları temizleyin:

```bash
oc delete user gecici
oc delete identity developer:gecici
oc --kubeconfig="$HOME/m10/kc/gecici" whoami
rm -f ~/m10/kc/gecici
```

**Açıklama:** `User` silinince ona ait OAuth token'ları da geçersiz olur; son `whoami` artık `Unauthorized` döner. `Identity` silinmezse aynı adla yeniden açılan bir kullanıcı eski kimlik kaydına takılabilir (`mappingMethod: claim`).

**Örnek çıktı:**

```text
Adding password for user gecici
secret/htpass-secret data updated
Login successful.
…
Deleting password for user gecici
secret/htpass-secret data updated
NAME     UID      FULL NAME   IDENTITIES
gecici   7d2c…                developer:gecici
NAME               IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:gecici   developer   gecici          gecici      7d2c…
gecici
user.user.openshift.io "gecici" deleted
identity.user.openshift.io "developer:gecici" deleted
error: You must be logged in to the server (Unauthorized)
```

İleti metinleri örnektir. `User` silinince o kullanıcıya ait OAuth token'ının artık kabul edilmemesi kaynaktan doğrulanmıştır: token doğrulayıcı her istekte token'ın bağlı olduğu `User` nesnesini (adı ve UID'si) arar, bulamazsa isteği reddeder (oauth-apiserver token doğrulayıcısı). Bu prova kanıtı değildir; kendi çıktınızı `instructor/field-notes.md`'ye yazın.

## Sonuç Doğrulaması

```bash
cut -d: -f1 ~/m10/work/users.htpasswd | sort | tr '\n' ' '; echo
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cut -d: -f1 | sort | tr '\n' ' '; echo
oc get groups -l course=m10
oc get co authentication
oc get users -o name | grep gecici || echo "gecici removed"
```

- [ ] Secret'taki kullanıcı listesi: `ayse can denetci developer kubeadmin mehmet zeynep` (çalışma kopyasıyla aynı).
- [ ] Dört grup ve üyeleri tablodaki gibi.
- [ ] `authentication` `True False False`.
- [ ] `ayse` ve `denetci` gerçek `oc login` ile girdi; `developer` girişi çalışıyor; `kubeadmin` oturumu sağlam.
- [ ] `gecici` için `User` ve `Identity` yok.
- [ ] Hiçbir dosyada veya notta parola, token yok; `~/m10/backup` ve `~/m10/work` mod 700/600.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Giriş `Login failed (401 Unauthorized)` | Yayılım bitmedi veya parola yanlış yazıldı | `oc get co authentication` → `PROGRESSING=False` olana kadar bekleyin; parolayı yeniden deneyin |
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
rm -rf ~/m10/kc ~/m10/work
```

Yayılımı bekleyin (`oc get co authentication` → `True False False`), sonra doğrulayın:

```bash
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cut -d: -f1
oc get users
oc get groups -l course=m10
```

**Açıklama:**

- `logout`: Lab kullanıcılarının token'larını sunucuda geçersiz kılar (dosyayı silmek token'ı geçersiz kılmaz).
- `oc set data … backup/htpasswd`: Secret lab öncesi haline döner (yalnızca `developer` ve `kubeadmin`).
- `--ignore-not-found`: Hiç giriş yapmamış kullanıcıların `User`/`Identity` nesnesi yoktur; hata vermesin diye.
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
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 2.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14) |
| Kanıt | — (`evidence/LAB-10-02/` henüz yok) |
| Statik kontrol | Komutlar belge (`identity-provider-htpasswd-*.adoc`) ve `oc` kaynak kodu (`set data`, `extract`, `adm groups new`) ile karşılaştırıldı |
| Gözlenmeli | `authentication` yayılım süresi; `ca.crt` çıkarma yönteminin çalışması; iki sürümde aynı davranış. Kaynaktan kapatıldı (2026-12-10, prova kanıtı değil): sağlayıcı adı `developer`, Secret `htpass-secret`, `accessTokenMaxAgeSeconds: 31536000` (365 gün), `kubeadmin`'in HTPasswd kullanıcısı olması, `crc start`'ın yalnızca kendi `kubeadmin`/`developer` satırlarını yazıp ek satırları koruması, `oauth-openshift` Pod etiketi `app=oauth-openshift`, `User` silinince token'ın geçersizleşmesi |

## Kaynaklar

- HTPasswd kullanıcı güncelleme: `openshift-docs` `enterprise-4.22` → `modules/identity-provider-htpasswd-update-users.adoc` (5.0 aynı) — 2026-12-10
- HTPasswd Secret ve CR: `modules/identity-provider-htpasswd-secret.adoc`, `modules/identity-provider-htpasswd-cr.adoc`, `modules/identity-provider-add.adoc` — 2026-12-10
- Kullanıcı türleri ve sanal gruplar: `modules/rbac-users.adoc`, `modules/rbac-groups.adoc` — 2026-12-10
- `kubeadmin`: `modules/authentication-kubeadmin.adoc` — 2026-12-10
- OpenShift Local OAuth düzeni: <https://github.com/crc-org/snc/blob/release-5.0/oauth_cr.yaml>, <https://github.com/crc-org/snc/blob/release-5.0/snc.sh> (`release-4.22` aynı) — 2026-12-10
- `crc start`'ın HTPasswd güncellemesi: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/cluster/kubeadmin_password.go> — 2026-12-10
- `oc adm groups new`: `openshift/oc` `release-4.22` → `pkg/cli/admin/groups/new/new.go` — 2026-12-10
- OAuth sunucusu Pod etiketi: `openshift/cluster-authentication-operator` `release-4.22` → `bindata/oauth-openshift/deployment.yaml` — 2026-12-10
- Token doğrulayıcının `User` nesnesini her istekte araması: `openshift/oauth-apiserver` `release-4.22` → `pkg/tokenvalidation/tokenauthenticator.go`, `uidvalidator.go` — 2026-12-10
