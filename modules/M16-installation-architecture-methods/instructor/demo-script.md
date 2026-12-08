# M16 — Demo Senaryosu

Bu dosya M16'daki eğitmen demolarının adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. Demo A S2'de (LAB-16-02'den önce), Demo B S4'te, Demo C S8'de (LAB-16-05'ten önce) yapılır; Demo D isteğe bağlı, önceden kaydedilmiş bir izletmedir.

| | |
|---|---|
| **Süre** | A ~10 dk · B ~8 dk · C ~10 dk · D ~5 dk (kayıt) |
| **Ortam** | Eğitmenin `crc-host` VM'i (GCP, RHEL 10.3), OpenShift Local 2.65.0 / OpenShift 5.0.0 çalışıyor; 4.22.24 ve 5.0.3 kurulum programları `~/m16-demo/` altında |
| **Yetki** | Host'ta normal kullanıcı; OpenShift Local'da `kubeadmin`. Demo boyunca hiçbir komut cluster'da nesne oluşturmaz (`oc debug` geçici Pod'u kendiliğinden silinir) |
| **Durum** | DOCUMENTED (prova edilmedi; bütün çıktılar örnektir) |

---

## Demodan önce (ders başlamadan)

- [ ] VM'i başlatın, `crc start` tamamlansın (ENV-01 H.1). `crc status` → iki satırda `Running`.
- [ ] Kurulum programlarını hazırlayın (LAB-16-02 Adım 1–3 ile aynı, dizin `~/m16-demo`):

```bash
mkdir -p ~/m16-demo/{4.22.24,5.0.3}
for V in 4.22.24 5.0.3; do
  cd ~/m16-demo/"$V"
  BASE="https://mirror.openshift.com/pub/openshift-v4/clients/ocp/$V"
  curl -fL -O "$BASE/openshift-install-linux-$V.tar.gz"
  curl -fL -O "$BASE/sha256sum.txt"
  curl -fL -O "$BASE/release.txt"
  sha256sum --ignore-missing -c sha256sum.txt
  tar -xzf "openshift-install-linux-$V.tar.gz" openshift-install
done
cd ~
```

  **Açıklama:** Her sürüm için kurulum programı arşivi, özet listesi ve `release.txt` indirilir; özet doğrulanır; yalnızca `openshift-install` çıkarılır. İki satırda `OK` görmeden devam etmeyin.

- [ ] `kubeadmin` olarak giriş yapın (parolayı ekran paylaşımı **kapalıyken** `crc console --credentials` ile alın):

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
```

- [ ] Ekran paylaşımı için yeni, temiz bir terminal açın; yazı boyutunu büyütün. Paylaşılan terminalde `crc console --credentials`, `cat ~/.kube/config`, `oc config view --raw` **çalıştırmayın**.

---

## Demo A — Installer ve release image (S2, ~10 dk)

**Amaç:** "Kurulum programı sürüme özeldir ve tek bir release image'a sabitlidir" cümlesini kanıtla göstermek.

| # | Komut | Ekranda gösterin | Söyleyin |
|---|---|---|---|
| A1 | `cd ~/m16-demo/5.0.3 && ./openshift-install version` | `release image …@sha256:2537…` satırı | "Bu program yalnızca bu digest'teki sürümü kurar." |
| A2 | `grep -E '^(Name\|Pull From):' release.txt` | `Pull From:` satırındaki aynı digest | "Aynadaki `release.txt` aynı şeyi söylüyor. Program ve belge uyuşuyor." |
| A3 | `grep -E '^  (kubernetes\|machine-os) ' release.txt ../4.22.24/release.txt` | İki sürümde de `machine-os 10.2` | Sınıfa sorun: "4.22 node'ları hangi RHCOS ile açılır?" Yanıtları dinleyin, düzeltmeyin. |
| A4 | `../4.22.24/openshift-install coreos print-stream-json \| jq -r '.architectures.x86_64.artifacts.metal.release'` ve aynısını `./openshift-install` ile | 4.22: `9.8…`, 5.0: `10.2…` (kaynak koddan doğrulandı, 2026-12-08; VM provasında gözlenecek) | "Payload'da iki RHCOS da var; **varsayılan** 4.22'de 9.8, 5.0'da 10.2. `release.txt`'in `machine-os` satırına bakarak karar vermeyin." |
| A5 | `./openshift-install explain installconfig.platform \| head -40` | Platform listesi: `aws`, `baremetal`, `none` … | "Kursta üçünü kullanacağız: M17 `aws`, M18 `baremetal` ve `none`." |
| A6 | `./openshift-install explain installconfig.networking` | `clusterNetwork`, `machineNetwork`, `serviceNetwork` | "Bunlar birinci gün kararlarıdır; kurulumdan sonra değiştirmek ya çok zor ya imkânsız." |

**Örnek çıktı (A1–A2):**

```text
./openshift-install 5.0.3
built from commit 0123456789abcdef0123456789abcdef01234567
release image quay.io/openshift-release-dev/ocp-release@sha256:253759753452443017f2f4510959ff1125d4ff58db485d71d949b7e58402e9d4
release architecture amd64
Name:           5.0.3
Pull From: quay.io/openshift-release-dev/ocp-release@sha256:253759753452443017f2f4510959ff1125d4ff58db485d71d949b7e58402e9d4
```

`release.txt` satırları 2026-12-08 tarihinde aynadan okunan gerçek değerlerdir; `version` çıktısının biçimi örnektir.

**Geçiş cümlesi:** "Şimdi aynı şeyi siz yapacaksınız: LAB-16-02."

---

## Demo B — OpenShift Local'da adlar ve API yolu (S4, ~8 dk)

**Amaç:** Gerçek cluster'daki `api` / `*.apps` / yük dengeleyici düzeninin OpenShift Local'da nasıl "küçültüldüğünü" göstermek; `/readyz`'nin yük dengeleyici sağlık kontrolü olduğunu bağlamak. Tahtada D2 çizili olsun.

| # | Komut | Ekranda gösterin | Söyleyin |
|---|---|---|---|
| B1 | `dig +short api.crc.testing` | Boş çıktı | "DNS'e sordum: kimse bilmiyor." |
| B2 | `getent hosts api.crc.testing console-openshift-console.apps-crc.testing` | `127.0.0.1` iki satır | "Sisteme sordum: biliyor. Çünkü `/etc/hosts`'ta." |
| B3 | `grep -n 'crc.testing' /etc/hosts` | Uzun satır, her Route ayrı ad | "Gerçek cluster'da bunun yerine tek bir `*.apps` joker kaydı var. `/etc/hosts` joker bilmez." |
| B4 | `ss -tlnp \| grep -E ':(6443\|443\|80)\b'` | Host'ta `127.0.0.1:6443` ile `*:443` / `*:80` dinleyen süreç | "API sunucusu host'ta çalışmıyor; host'ta bir yönlendirici var (6443 yalnız `127.0.0.1`, 443 ve 80 bütün arayüzler `*` — bulutta güvenlik duvarı korur). Gerçek cluster'da bu kutunun adı yük dengeleyici." |
| B5 | `curl -sk https://api.crc.testing:6443/readyz; echo` | `ok` (kaynak koddan doğrulandı, 2026-12-08; VM provasında gözlenecek) | "Yük dengeleyici bir control plane node'unun sağlıklı olup olmadığına tam olarak bu yola bakarak karar verir." |
| B6 | Tahtadaki D2'ye dönün | — | "`api-int` ve 22623 burada yok gibi görünüyor. Nerede olduklarını LAB-16-04'te bulacaksınız." |

**Örnek çıktı (B1–B2, B5):**

```text

127.0.0.1       api.crc.testing
127.0.0.1       console-openshift-console.apps-crc.testing
ok
```

İlk satırın boş olması beklenendir.

---

## Demo C — Tek node'un içi (S8, ~10 dk)

**Amaç:** Üç rolün tek node'da olduğunu, control plane'in statik Pod'larla çalıştığını, etcd'nin tek üyeli olduğunu ve OpenShift Local'ın bazı bileşenleri yönetim dışı bıraktığını göstermek.

| # | Komut | Ekranda gösterin | Söyleyin |
|---|---|---|---|
| C1 | `NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}'); oc get nodes` | `ROLES: control-plane,master,worker` | "Üç rol, bir makine." |
| C2 | `oc debug node/"$NODE" -- chroot /host ls /etc/kubernetes/manifests` | `etcd-pod.yaml`, `kube-apiserver-pod.yaml` … | "Bu dosyaları kubelet okur ve Pod'ları API'ye sormadan başlatır. Bootstrap'ın kalıcı control plane'e devrettiği şey bunlardır." |
| C3 | `oc get pods -n openshift-kube-apiserver \| grep kube-apiserver-` | `kube-apiserver-crc` | Sınıfa sorun: "Bu Pod'u silersek ne olur?" **Komutu çalıştırmayın.** Yanıt: kubelet yeniden oluşturur; tek node'da kısa bir kesinti. |
| C4 | `ETCD_POD=$(oc get pods -n openshift-etcd -l k8s-app=etcd -o jsonpath='{.items[0].metadata.name}'); oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl member list -w table` | Tek satır | "Bir üye: çoğunluk 1, tolere edilen kayıp 0. HA yok." Quorum tablosunu gösterin. |
| C5 | `oc get clusterversion version -o jsonpath='{range .spec.overrides[*]}{.kind}{" "}{.namespace}{"/"}{.name}{"\n"}{end}'` | 8 girdilik override listesi (kaynak koddan doğrulandı, 2026-12-08; VM provasında gözlenecek) | "OpenShift Local bazı bileşenleri CVO'nun yönetiminden çıkarır. Üretimde bunu yapmazsınız." |
| C6 | `oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}{"\n"}'` | `None` (kaynak koddan doğrulandı, 2026-12-08; VM provasında gözlenecek) | "Platform `none`: installer altyapıyla konuşmuyor; Machine API ile node eklenemez." |

Etiket veya container adı farklıysa (`k8s-app=etcd`, `etcdctl`) LAB-16-05 hata tablosundaki komutlarla adı bulun ve `field-notes.md`'ye not edin.

**Geçiş cümlesi:** "Şimdi bu bulguların her birini bir kanıt tablosuna çevireceksiniz: LAB-16-05."

---

## Demo D — (isteğe bağlı) 4.22 ↔ 5.0 geçişi, kayıtlı (S7, ~5 dk)

Canlı yapılmaz (~30 dk/yön). Ders öncesinde eğitmen kendi ortamında LAB-16-03 Adım 7'yi `script` veya ekran kaydıyla kaydeder; kayıttan `kubeadmin` parolası, proje kimliği, IP ve kullanıcı adı temizlenir. İzletirken durdurup gösterilecek noktalar:

1. `crc delete -f` → "instance gitti, önbellek kaldı" (`ls -lh ~/.crc/cache`).
2. `ln -sfn … crc-2.64.0` → `crc version` → "etkin program değişti".
3. `crc setup` → bundle indiriliyor mu, önbellekten mi geliyor?
4. `crc start` süresi (`time`).
5. `oc get clusterversion` → `4.22.14`; `oc get nodes -o wide` → `OS-IMAGE` sütunu.

Söyleyin: "Bu bir yükseltme değil, silip yeniden oluşturmaktır. Gerçek cluster'da `oc adm upgrade` ile yükseltme M19'un konusudur."

---

## Demodan sonra temizlik

```bash
oc get namespaces | grep -i debug || echo "no debug namespaces left"
rm -f ~/m16-demo/*/openshift-install-linux-*.tar.gz
```

**Açıklama:** `oc debug`'ın geçici namespace'lerinin kalmadığını doğrular; demo arşivlerini siler (programlar M17/M18 demoları için kalır). Gün sonunda `crc stop` ve VM durdurma (notes.md bölüm 7).
