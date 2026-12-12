# A01 — HTPasswd ile Kullanıcı ve Grup

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), `htpasswd` (`httpd-tools` paketi) | API (6443), OAuth (443) |

## Amaç

- Mevcut HTPasswd kimlik sağlayıcısına (identity provider) var olan girişleri bozmadan kullanıcı eklemek.
- `User`, `Identity` ve `Group` nesnelerinin ne zaman oluştuğunu görmek ve gruba rol bağlamak.
- Bir kullanıcıyı eksiksiz silmek ve kümeyi ilk haline döndürmek.

## Ön Koşullar

- Beginner ve Intermediate lablar tamamlanmış olmalı.
- Kimlik sağlayıcı küme genelidir ve `kubeadmin` ister: lab yalnızca OpenShift Local'da yapılır, Developer Sandbox'ta yapılamaz.

## Mimari ve Çalışma Modeli

Kullanıcı adları ve parola özetleri (bcrypt hash) `openshift-config` projesindeki `htpass-secret` Secret'ında tek bir dosya olarak durur. Secret değişince `authentication` Operator'ı OAuth sunucusunu yeniden başlatır. Kullanıcı ilk kez giriş yaptığında `User` ve `Identity` nesneleri oluşur. Grup yalnızca bir ad listesidir; yetkiyi gruba bağlanan rol verir.

```mermaid
flowchart LR
    F["htpasswd dosyası"] -->|oc set data| S["Secret htpass-secret"]
    S --> O["authentication Operator"] --> P["oauth-openshift Pod'u"]
    P -->|ilk oc login| U["User + Identity"]
    G["Group a01-devs"] -.üye.-> U
    G --> RB["RoleBinding view<br/>proje a01-team"]
```

## Adım Adım Uygulama Rehberi

### 1. Mevcut Düzen

```bash
cd ~/openshift/advanced/lab-a01-htpasswd-users-groups
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

Parolayı `crc console --credentials` gösterir.

```bash
oc get oauth cluster -o jsonpath='{.spec.identityProviders[0].name} {.spec.identityProviders[0].type} {.spec.identityProviders[0].htpasswd.fileData.name}{"\n"}'
```

`developer HTPasswd htpass-secret`: Tek kimlik sağlayıcı var; adı `developer`, dosya `htpass-secret` Secret'ında. OpenShift Local'da `developer` ile birlikte `kubeadmin` de bu dosyadadır: dosyayı bozarsanız yönetici girişi de bozulur.

### 2. Yedek ve Çalışma Kopyası

```bash
mkdir -m 700 ~/a01
```

```bash
oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to=$HOME/a01
```

Dosya `~/a01/htpasswd` olarak çıkar. Bu sizin yedeğinizdir; ona dokunmayın ve parola özetlerini `cat` ile ekrana dökmeyin.

```bash
cp ~/a01/htpasswd ~/a01/users.htpasswd
```

```bash
wc -l ~/a01/users.htpasswd
```

İki kullanıcı olduğu halde `1` yazar: son satırın sonunda satır sonu yok. Böyle bırakırsanız `htpasswd` yeni kullanıcıyı `developer` satırının devamına yapıştırır ve `developer` girişi bozulur. Satır sonunu ekleyin:

```bash
echo >> ~/a01/users.htpasswd
```

`wc -l` artık `2` der.

### 3. Kullanıcı Ekleme

Lab kullanıcılarının parolasını belirleyin; yazdığınız ekranda görünmez:

```bash
read -rs -p "Password for lab users: " LAB_PW; echo
```

```bash
for u in ayse zeynep; do printf '%s\n' "$LAB_PW" | htpasswd -B -i ~/a01/users.htpasswd "$u"; done
```

`Adding password for user ayse` ve `zeynep`. `-B` bcrypt özeti üretir, `-i` parolayı standart girdiden okur (komut satırında görünmez). `-c` kullanmayın: dosyayı sıfırdan yazar, `kubeadmin` ve `developer` silinir.

```bash
cut -d: -f1 ~/a01/users.htpasswd
```

Yalnızca kullanıcı adları: `kubeadmin`, `developer`, `ayse`, `zeynep`.

### 4. Secret'ı Güncelleme

```bash
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd=$HOME/a01/users.htpasswd
```

`secret/htpass-secret data updated`. Anahtar adı mutlaka `htpasswd` olmalıdır.

```bash
oc get pods -n openshift-authentication -w
```

Beklenen (kısaltılmış):

```text
oauth-openshift-74db4c8585-lc8qb   1/1   Running       ...
oauth-openshift-74db4c8585-lc8qb   1/1   Terminating   ...
oauth-openshift-85d6db9fb-s6jgh    0/1   Pending       ...
oauth-openshift-85d6db9fb-s6jgh    1/1   Running       ...
```

Önce yarım dakika, bazen birkaç dakika hiçbir şey olmaz; Operator değişikliği sonra fark eder. Ardından eski Pod kapanır, yeni Pod onu bekler. OAuth sunucusu tek Pod olduğu için yaklaşık 25 saniye kimse giriş yapamaz; açık oturumlar çalışır. Yeni Pod `1/1 Running` olup eskisi listeden çıkınca `Ctrl+C`. Toplam 1–5 dakika. Bu sırada `oc get co authentication` `False True False`, bitince `True False False` gösterir.

### 5. Grup ve Proje

```bash
oc adm groups new a01-devs ayse zeynep
```

`oc get groups` → `a01-devs   ayse, zeynep`. Kullanıcılar henüz hiç giriş yapmadı ama gruba eklendi: grup yalnızca ad listesidir.

```bash
oc new-project a01-team
```

```bash
oc adm policy add-role-to-group view a01-devs -n a01-team
```

`clusterrole.rbac.authorization.k8s.io/view added: "a01-devs"`: Gruptaki herkes `a01-team`'i okuyabilir.

### 6. Yeni Kullanıcıyla Giriş

Yönetici oturumunuz bozulmasın diye her kullanıcı kendi kubeconfig dosyasına giriş yapar. Önce küme sertifikasını (CA) bir dosyaya alın:

```bash
oc config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > ~/a01/ca.crt
```

```bash
oc login -u ayse --server=https://api.crc.testing:6443 --certificate-authority=$HOME/a01/ca.crt --kubeconfig=$HOME/a01/ayse.kc
```

Parola sorulunca 3. adımdaki parolayı yazın. `Login successful.` ve `You have one project on this server: "a01-team"`: proje grup üyeliğiyle görünüyor. Token yalnızca `ayse.kc` dosyasına yazıldı; `oc --kubeconfig ~/a01/ayse.kc whoami` `ayse`, sizin `oc whoami`'niz hâlâ `kubeadmin` der.

```bash
oc login -u zeynep --server=https://api.crc.testing:6443 --certificate-authority=$HOME/a01/ca.crt --kubeconfig=$HOME/a01/zeynep.kc
```

```bash
oc get identities
```

Beklenen:

```text
NAME                  IDP NAME    IDP USER NAME   USER NAME   USER UID
developer:ayse        developer   ayse            ayse        137fb9de-...
developer:developer   developer   developer       developer   4f7eda55-...
developer:kubeadmin   developer   kubeadmin       kubeadmin   4d4c66c5-...
developer:zeynep      developer   zeynep          zeynep      a3db29f5-...
```

`User` ve `Identity` ilk başarılı girişte oluştu. Kimlik adı `<sağlayıcı>:<kullanıcı>` biçimindedir.

```bash
oc --kubeconfig ~/a01/zeynep.kc delete project a01-team
```

`Forbidden ... User "zeynep" cannot delete resource "projects"`: `view` okur, silemez.

### 7. Kullanıcı Silme

```bash
htpasswd -D ~/a01/users.htpasswd zeynep
```

```bash
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd=$HOME/a01/users.htpasswd
```

```bash
oc get pods -n openshift-authentication -w
```

4. adımdaki gibi yeni Pod `1/1 Running` olunca `Ctrl+C`.

```bash
oc --kubeconfig ~/a01/zeynep.kc whoami
```

Hâlâ `zeynep`: dosyadan silmek yalnızca yeni girişi engeller, eldeki token çalışır. Kayıtları da silin:

```bash
oc delete user zeynep
```

```bash
oc delete identity developer:zeynep
```

```bash
oc get oauthaccesstokens --field-selector userName=zeynep -o custom-columns=USER:.userName,CLIENT:.clientName,EXPIRES:.expiresIn
```

Beklenen:

```text
USER     CLIENT                         EXPIRES
zeynep   openshift-challenging-client   31536000
```

Token kaydı `User` silindikten sonra da duruyor; OpenShift Local'da ömrü 365 gün.

```bash
oc delete oauthaccesstokens --field-selector userName=zeynep
```

```bash
oc adm groups remove-users a01-devs zeynep
```

`User` silinse de grup listesindeki ad kalır; onu da çıkarın.

```bash
oc --kubeconfig ~/a01/zeynep.kc whoami
```

API sunucusu doğrulanmış token'ları kısa süre önbellekte tutar: bir dakika kadar `zeynep` dönebilir, sonra `error: You must be logged in to the server (Unauthorized)`.

### 8. Aynısı Web Console'da

Console'a `kubeadmin` ile girip **Administration → Cluster Settings → Configuration → OAuth**'u açın:

![OAuth ayarı](images/01-console-oauth.png)

1. **Identity providers** tablosu 1. adımdaki `oc get oauth cluster` çıktısıdır: ad `developer`, tür `HTPasswd`. **Mapping method** `claim`: İlk girişte kimliğin adıyla bir `User` oluşturulur; o ad başka bir kimliğe bağlıysa giriş reddedilir.
2. **Access token max age** `52w 1d`, yani 365 gün: 7. adımda token kaydında gördüğünüz `31536000` saniye.

**User Management → Users**:

![Users listesi](images/02-console-users.png)

1. **Identities** sütunu `oc get identities` çıktısının karşılığıdır: her `User` bir kimliğe bağlıdır.
2. Sayfanın açıklaması: `User` nesnesi ilk girişte otomatik oluşur.

> **Not:** Görseller lab bittikten sonra `a01-devs` grubu ve `a01-team` projesi yeniden oluşturularak alındı; o kümede `ayse` hiç giriş yapmadığı için Users listesinde yok. Siz 6. adımda giriş yaptığınız için listenizde `ayse` de görünür.

**User Management → Groups → a01-devs**:

![a01-devs grubu](images/03-console-group.png)

1. **Users** bölümünde yalnızca `ayse` var: 7. adımda `zeynep`'i gruptan çıkardınız. Görseldeki kümede `ayse` adlı bir `User` yoktu ama grupta görünüyor; 5. adımdaki gibi grup yalnızca ad listesidir.

**RoleBindings** sekmesi grubun bağlamasını listeler: `a01-team`'deki `view` rolü, **Subject kind** `Group`.

### 9. Kendiniz Deneyin

1. `a01-leads` adında yeni bir grup açın, yalnızca `ayse`'yi ekleyin ve bu gruba `a01-team`'de `edit` verin. `ayse.kc` ile projede bir ConfigMap oluşturabildiğinizi gösterin. Sonra `ayse`'yi `a01-leads`'ten çıkarın ve aynı denemeyi yeniden giriş yapmadan tekrarlayın: Grup değişikliğinin etkili olması için yeniden giriş gerekiyor mu? Yetkinin kimden geldiğini `oc adm policy who-can create configmaps -n a01-team` ile okuyun. Bitirince `a01-leads` grubunu silin.
2. Bir arkadaşınız yeni kullanıcı eklerken `htpasswd -B -c` kullanmış. Bunu yalnızca atılacak bir kopyada canlandırın: `~/a01/users.htpasswd`'yi `~/a01/broken.htpasswd` adıyla kopyalayın, komutu bu kopyaya uygulayın ve iki dosyanın kullanıcı listesini `cut -d: -f1` ile karşılaştırın. Bu dosya Secret'a yüklenseydi kimler giriş yapamazdı? Açık `kubeadmin` oturumunuz neden yine de bir süre çalışırdı ve kümeyi hangi dosyayla, hangi komutla kurtarırdınız? `broken.htpasswd`'yi Secret'a asla yüklemeyin; işiniz bitince silin.
3. `ayse` parolasını unuttu. Yalnızca çalışma kopyası `~/a01/users.htpasswd` üzerinde, `-c` kullanmadan ve yedek `~/a01/htpasswd`'ye dokunmadan ona yeni bir parola verin. Yüklemeden önce `cut -d: -f1` ile `kubeadmin` ve `developer` satırlarının yerinde olduğunu kontrol edin, Secret'ı güncelleyin ve 4. adımdaki gibi OAuth Pod'unun yenilenmesini bekleyin. Eski parolanın reddedildiğini, yenisinin kabul edildiğini ayrı bir deneme dosyasıyla (`--kubeconfig=$HOME/a01/ayse-test.kc`) gösterin. Eski parolayla alınmış `ayse.kc` token'ı hâlâ çalışıyor mu, neden? Bitirince `ayse-test.kc`'den `oc logout` ile çıkın ve Temizlik'in ilk adımı onu kullandığı için `ayse.kc`'ye yeni parolayla yeniden giriş yapın. Temizlik, Secret'ı yine yedekten geri yükler.

## Temizlik

```bash
oc --kubeconfig ~/a01/ayse.kc logout
```

```bash
oc delete project a01-team
```

Secret'ı yedekten geri yükleyin:

```bash
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd=$HOME/a01/htpasswd
```

```bash
oc get pods -n openshift-authentication -w
```

Yeni Pod `1/1 Running` olunca `Ctrl+C`; `oc get co authentication` `True False False` olmalı.

```bash
oc delete group a01-devs
```

```bash
oc delete user ayse
```

```bash
oc delete identity developer:ayse
```

`ayse`'nin token kaydını Temizliğin ilk adımındaki `logout` sildi.

```bash
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cmp - ~/a01/htpasswd && echo "Secret matches the backup"
```

`Secret matches the backup`: Secret yedekle bayt bayt aynı.

```bash
oc login -u developer --server=https://api.crc.testing:6443 --certificate-authority=$HOME/a01/ca.crt --kubeconfig=$HOME/a01/developer.kc
```

`developer` hâlâ giriş yapabiliyor (`Login successful.`).

```bash
oc --kubeconfig ~/a01/developer.kc logout
```

```bash
rm -rf ~/a01
```

```bash
unset LAB_PW
```

`oc get users` yalnızca `developer` ve `kubeadmin` gösterir.
