# M16 — Eğitmen Notları

Bu dosya, M16'yı (Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum) sınıfta anlatacak eğitmen için bölüm bölüm zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını ve nasıl ele alınacağını, ders öncesi ortam hazırlığını, ders sonrası sıfırlamayı ve plan–README–slayt–lab eşlemesini içerir. Öğrencilere dağıtılmaz.

> **Not — Durum:** Modül `DOCUMENTED`; hiçbir lab henüz çalıştırılmadı. Blok B lablarının (LAB-16-03..06) büyük kısmı pull secret yerleştirildikten sonra prova edilecek. Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir. Bütün bilgiler 2026-12-08 tarihinde doğrulandı; her sınıftan önceki hafta bölüm 6.1'deki yeniden doğrulama listesini uygulayın.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-08` (ilk yazım) · sonraki: ____

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo özeti
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları ve ele alınışı
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ortamı olmayan öğrenci ve sınıf gerçekliği
9. Ek: Plan – README – slayt – lab eşlemesi

---

## 1. Bölüm bazında zaman planı

Modül planı teori 4 saat + lab 5,5 saat öngörür. README'deki lab süreleri toplamı 320 dakikadır (60 + 40 + 75 + 50 + 45 + 50). Önerilen model **iki gün**: 1. gün Blok A (teori ağırlıklı, cluster gerekmez), 2. gün Blok B (OpenShift Local). Her öğrenci kendi Red Hat hesabı, kendi pull secret'ı ve kendi `crc-host` VM'iyle (veya kendi bilgisayarındaki OpenShift Local'la) çalışır; paylaşımlı cluster yoktur.

### 1. gün — Blok A: Kurulum mimarisi ve yöntemleri (~4 sa 10 dk, iki mola dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: "Cluster nereden geldi?" sorusu; modülün iki bloğu; kapsam sınırı (çok node kurulum M17/M18'de) | S1 başı | Sınıfa sorun: "Bir OpenShift kurulumu için ilk toplantıda hangi soruları sorardınız?" Yanıtları tahtaya yazın; gün sonunda bu listeye dönün. |
| 0:10 | 25 dk | 5.1 anatomi (yapı taşları, `install-config.yaml` alanları) + 5.2 kurulum sırası (on adım, 24/12 saat kuralı) | S1 | **Atlanamaz:** D1 diyagramı ve 24 saat kuralı. `install-config.yaml` örneğini alan alan okuyun; `baseDomain` + `metadata.name` → üç ad türetimini tahtada gösterin. |
| 0:35 | 15 dk | 5.3 altyapıyı kim sağlar (IPI / UPI tanımları, bare metal istisnası) + 5.4 yöntem ailesi | S2 | T1 matrisini yansıtın; "sunucuyu kim oluşturuyor, RHCOS'u kim yazıyor?" kuralını sınıfa söyletin. |
| 0:50 | 10 dk | **Demo A** — `openshift-install version` ↔ `release.txt`, `explain installconfig.platform` | S2 | `demo-script.md` Demo A. Programlar önceden indirilmiş olmalı. |
| 1:00 | 10 dk | Mola | | Öğrencilerin `crc-host` VM'lerini başlatmasını isteyin (LAB-16-02 için). |
| 1:10 | 40 dk | `LAB-16-02` | S2 | İndirme hızına bağlı. **Atlanamaz:** Adım 4 (digest eşleşmesi) ve Adım 6 (varsayılan RHCOS). Challenge'ı ödeve bırakın. |
| 1:50 | 20 dk | 5.5 topolojiler ve kaynaklar; 5.7 sürüm, destek, bağlantısız kurulum | S3 | Quorum tablosunu (LAB-16-05 Adım 3) burada erkenden gösterebilirsiniz. `release.txt` tuzağını LAB-16-02 sonuçlarıyla bağlayın. |
| 2:10 | 20 dk | 5.6 uç noktalar, DNS, yük dengeleyici + **Demo B** (OpenShift Local adları: `dig` ↔ `getent`, `/readyz`) | S4 | D2'yi tahtaya çizin. Demo B için eğitmenin OpenShift Local'ı çalışıyor olmalı. 22623'ün "yalnız iç" olmasını vurgulayın. |
| 2:30 | 10 dk | Mola | | |
| 2:40 | 15 dk | Karar çalışması girişi: karar matrisi, ADR; kursun kendi ortam kararı vaka olarak (5.4 notu) | S5 | ADR'nin dört başlığını tahtaya yazın. "Önce kısıt, sonra araç." |
| 2:55 | 60 dk | `LAB-16-01` (2–3 kişilik gruplar) | S5 | Her grup Senaryo 2'yi tam yapar. Son 10 dk'da iki grubun Senaryo 2 kararını 2'şer dk sunmasını isteyin. |
| 3:55 | 15 dk | Gerçek hayat senaryosu (README 12) tartışması; mini proje tanıtımı; ertesi gün için hazırlık talimatı | S5 sonu | Ertesi gün için: "VM'i ders başlamadan 40 dk önce başlatın, `crc start` çalıştırın" (bölüm 6.2). |

Dağılım: teori + demo 105 dk, lab 100 dk, mola 20 dk, açılış/kapanış 25 dk (toplam 250 dk).

### 2. gün — Blok B: OpenShift Local derinlemesine (~5 sa 15 dk, iki mola dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış; herkesin `crc status` çıktısını kontrol edin | S6 başı | `crc start`'ı önceden başlatamayanlar LAB-16-03 Adım 5'ten başlatır; bekleme S7'ye denk gelir. |
| 0:10 | 20 dk | 5.8 OpenShift Local nedir / ne değildir; D3, T3 | S6 | **Atlanamaz:** "OpenShift Local bir kurulum değil, önceden kurulmuş bir görüntüdür." Yanılgı tablosunu sınıfla okuyun. |
| 0:30 | 75 dk | `LAB-16-03` — Adım 1–4 (~30 dk), Adım 5 `crc start` beklemesi sırasında **S7** anlatımı (5.9–5.12, ~20 dk), Adım 6 (~10 dk) | S7 (B) | Adım 7'yi (sürüm geçişi) herkese yaptırmayın: eğitmen demosu / kayıtlı kanıt veya ödev. |
| 1:45 | 10 dk | Mola | | |
| 1:55 | 50 dk | `LAB-16-04` | S8 başı | Adım 4'ü (`dig` / `getent` / `ss` / `/readyz`) birlikte yorumlayın. |
| 2:45 | 15 dk | 5.13 tek node'un içi + **Demo C** (statik Pod, etcd üyesi, override listesi) | S8 | "`oc delete pod kube-apiserver-crc` yazsaydık ne olurdu?" — **çalıştırmadan** tartışın. |
| 3:00 | 45 dk | `LAB-16-05` (ikili) | S8 | Bir ikili 5.0, diğeri 4.22'deyse Challenge 3 kendiliğinden tartışılır. |
| 3:45 | 10 dk | Mola | | Ek A kartlarını dağıtın (LAB-16-06). |
| 3:55 | 15 dk | 5.14 sorun giderme yaklaşımı: katman sırası | S9 | Sırayı tahtaya yazın; M18'de aynı sırayı kullanacaklarını söyleyin. |
| 4:10 | 50 dk | `LAB-16-06` (ikili, kartlarla) | S9 | Senaryo 3'ü en sona koymayın (geri alma uzun sürebilir). Temiz kaldırma adımı isteğe bağlı; sınıfta **önermeyin** (M06+ instance'ı lazım). |
| 5:00 | 15 dk | Kapanış: quiz, mini proje teslim tarihi, `field-notes.md` hatırlatması; **herkes `crc stop` + VM durdurma** | S9 sonu | Bölüm 7'deki öğrenci kontrol listesini herkese çalıştırtın; `TERMINATED` görmeden kimse ayrılmasın. |

Dağılım: teori + demo 50 dk (ayrıca LAB-16-03 beklemesinde ~20 dk S7 anlatımı; fiilen ~70 dk), lab 220 dk, mola 20 dk, açılış/kapanış 25 dk (toplam 315 dk).

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

| Oturum | İçerik | Tahmini süre | Pull secret |
|---|---|---|---|
| 1 | README 1–5.4, `installation-overview.md` + LAB-16-02 | ~2 sa | Gerekmez |
| 2 | README 5.5–5.7, `architecture.md` 5–8 + LAB-16-01 | ~2 sa | Gerekmez |
| 3 | README 5.8–5.12 + LAB-16-03 (Adım 1–4 bugün; 5–6 pull secret sonrası) + LAB-16-04 Adım 1–2 | ~2 sa | Kısmen |
| 4 | LAB-16-04 Adım 3–5 + README 5.13 + LAB-16-05 | ~1 sa 45 dk | Gerekir |
| 5 | README 5.14, 6–14 + LAB-16-06 + mini proje | ~2 sa | Kısmen |

### Zaman daralırsa

- **Atlanamaz:** D1 ve 24 saat kuralı (5.2); "kim sağlar" kuralı (5.3); D2 ve 22623 (5.6); "OpenShift Local bir kurulum değildir" (5.8); LAB-16-02 Adım 4 ve 6; LAB-16-01 Senaryo 2; LAB-16-03 Adım 3 ve 6; LAB-16-05 Adım 3 (etcd) ve Adım 7 (kanıt tablosu).
- **Kısaltılabilir:** 5.4'teki desteklenen yöntem × platform tablosu (README'ye bırakın); 5.9'daki `crc config` anahtar tablosu; LAB-16-04 Adım 3'ün isteğe bağlı `qemu-img` kısmı; LAB-16-05 Adım 6.
- **Ödeve kaydırılabilir:** LAB-16-03 Adım 7 (sürüm geçişi); bütün challenge'lar; LAB-16-06'nın Senaryo 5–6'sı; mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| LAB-16-02 indirmeleri (~1 GB) | Bağlantıya göre 2–15 dk (ölçülmedi) | `release.txt`'in yapısı; digest neden değişmez (M03) |
| LAB-16-03 Adım 5 `crc start` | ~25 dk (tahmin; ölçülmedi) | S7: bundle, preset, `crc config`, ağ ve DNS, yaşam döngüsü (5.9–5.12) |
| LAB-16-03 Adım 7 sürüm geçişi (`crc setup` + `crc start`) | ~30 dk/yön (tahmin) | Eğitmen demosu olarak yapılacaksa ders öncesinde kaydedin |
| LAB-16-05 ilk `oc debug node` | Image çekme, ölçülmedi | Statik Pod ↔ mirror Pod kavramı |
| LAB-16-06 Kart 3 geri alma (`crc stop` + `crc start`) | ~25 dk (tahmin) | Senaryo 5–6 (kâğıt) |

## 2. Demo özeti

Ayrıntılı adımlar ve söylenecekler `demo-script.md` dosyasındadır.

| Demo | Bölüm | Süre | Ortam | Ne gösterir |
|---|---|---|---|---|
| A — Installer ve release image | S2 | ~10 dk | Eğitmenin `crc-host`'u; 4.22.24 ve 5.0.3 programları önceden indirilmiş | Program ↔ release image digest eşleşmesi; `release.txt` `machine-os` tuzağı; `explain installconfig.platform` |
| B — OpenShift Local'da adlar ve API yolu | S4 | ~8 dk | Eğitmenin OpenShift Local'ı (çalışıyor) | `dig` boş ↔ `getent` `127.0.0.1`; `/etc/hosts` satırları; `ss` ile host'taki dinleyici; `curl /readyz` → yük dengeleyici sağlık kontrolü |
| C — Tek node'un içi | S8 | ~10 dk | Aynı | Rol etiketleri; `/etc/kubernetes/manifests`; mirror Pod; etcd `member list`; `ClusterVersion` override'ları; `platform=None` |
| D — (isteğe bağlı, kayıtlı) 4.22 ↔ 5.0 geçişi | S7 | ~5 dk izletme | Önceden kaydedilmiş, sırları temizlenmiş terminal kaydı | `crc delete` → `ln -sfn` → `crc setup` → `crc start` → `oc get clusterversion` |

## 3. Vurgulanacak noktalar

1. **Kurulum, dosyaların dönüşümüdür:** `install-config.yaml` → manifest → Ignition → makineler. `install-config.yaml` tüketilir; yedek alın.
2. **Bootstrap geçici bir iskeledir;** yeri yönteme göre değişir (ayrı makine / rendezvous host / bootstrap-in-place).
3. **24 saat kuralı:** Ignition dosyaları 12 saat içinde kullanılır; yeni kurulmuş cluster ilk gün kapatılmaz.
4. **"Sunucuyu kim oluşturuyor, RHCOS'u kim yazıyor?"** — IPI / UPI / Agent / Assisted ayrımının tek cümlesi. Bare metal IPI'de bile altyapı hazırlığı sizindir.
5. **Belgenin öneri sırası:** Assisted (bağlantılı) → Agent-based (bağlantısız) → IPI/UPI. Kurs ise "önce elle" ilkesiyle UPI mantığını öğretir.
6. **Üç ad, iki yük dengeleyici:** `api` / `api-int` / `*.apps`; 6443, 22623 (yalnız iç), 443, 80; `/readyz`; PTR kayıtları.
7. **Kurulum mimarisi 4.22 ve 5.0'da aynıdır;** fark node işletim sistemindedir (RHCOS 9.8 ↔ 10.2). `release.txt`'deki `machine-os` satırı yanıltıcıdır.
8. **OpenShift Local bir kurulum değil, önceden kurulmuş bir görüntüdür;** yükseltilemez, tek node'dur, iç içe sanallaştırmada desteklenmez.
9. **Sırlar:** pull secret, `install-config.yaml`, `*.ign`, `auth/`, `~/.crc/machines/crc/` içindeki dört dosya (`kubeconfig`, `kubeadmin-password`, `developer-password`, `id_ed25519`), bundle'daki `id_ecdsa_crc`, `~/.kube/config`, `crc console --credentials` çıktısı.
10. **Sorun giderme katman sırasıyla:** host → servisler → libvirt → ad → cluster. Yıkıcı komut son çaredir.

## 4. Sınıfa sorulacak sorular

| Ne zaman | Soru | Beklenen yanıtın özü |
|---|---|---|
| S1 | "Hiçbir şey yokken ilk API sunucusu nerede çalışır?" | Bootstrap'taki geçici control plane; tek üyeli etcd |
| S1 | "Ignition'ı dün ürettik, bugün kuruyoruz. Sorun var mı?" | Sertifikalar 24 saatte dolar; belge 12 saat içinde kullanmayı önerir; yeniden üretin |
| S2 | "Bare metal'de IPI seçtik. Artık DNS ve yük dengeleyiciyle uğraşmayacak mıyız?" | Hayır; bare metal IPI'de altyapı hazırlığı yine sizdedir (VIP ile harici LB gerekmeyebilir ama DNS gerekir) |
| S2 | "Assisted Installer bu kadar kolaysa neden herkes onu kullanmıyor?" | SaaS sürümü internete bağlanır, bağlantısız ortamda kullanılamaz; kurum içi Assisted Service bağlantısız çalışabilir ama önce bir yönetim cluster'ı (multicluster engine) ister; bazı kurumlar dosya tabanlı tekrarlanabilirlik ister |
| S3 | "Neden 2 control plane yok da 3 var?" | Quorum: 2 üye 1 kaybı tolere etmez; iki node'lu topolojiler arbiter veya fencing ister |
| S4 | "API çalışıyor, Console açılmıyor. İlk nereye bakarsınız?" | `*.apps` DNS ve Ingress yük dengeleyici; Console ve OAuth birer `Route`'tur |
| S4 | "22623'ü neden internete açmıyoruz?" | Ignition içeriği (sertifikalar, yapılandırma) sunulur; yalnız iç |
| S6 | "`crc start` 25 dakika sürüyor, gerçek kurulum saatler. Neden?" | `crc start` kurulum yapmaz; önceden kurulmuş görüntüden açılır |
| S7 | "`dig api.crc.testing` boş dönüyor; DNS bozuk mu?" | Hayır; ad `/etc/hosts`'ta, DNS'te kayıt yok. `getent` ile bakın |
| S8 | "`kube-apiserver-crc` Pod'unu silersek ne olur?" | Kubelet statik manifest'ten yeniden oluşturur; tek node'da kısa kesinti |
| S9 | "`x509 … is before …` mı, `… is after …` mı? Fark nedir?" | "before": saat geride (NTP); "after": sertifika dolmuş |

## 5. Sık yapılan öğrenci hataları ve ele alınışı

| Hata | Nerede | Nasıl ele alınır |
|---|---|---|
| OpenShift Local'ı "küçük bir SNO" sanmak | 5.8, LAB-16-05 | T3 tablosu; LAB-16-04 Adım 2'deki `openshiftInstallerVersion` kanıtı |
| Bare metal IPI'yi "her şeyi installer yapar" sanmak | 5.3, LAB-16-01 | README 5.3 istisna paragrafını birlikte okuyun |
| Bağlantısız senaryoda Assisted SaaS seçmek | LAB-16-01 Senaryo 2 | Eleme ölçütü kavramı; "SaaS internete bağlanır". Öğrenci kurum içi Assisted Service'i önerirse doğru bir ayrımdır; "yönetim cluster'ı nerede?" diye sorun |
| `release.txt`'teki `machine-os` satırından "4.22 RHCOS 10 ile gelir" sonucu | LAB-16-02 Adım 5 | Adım 6'daki `print-stream-json` kanıtı; `pkg/rhcos/stream.go` kuralı |
| `./` olmadan `oc` / `openshift-install` çalıştırıp yanlış programı kullanmak | LAB-16-02 | Hata tablosu; her zaman sürüm klasöründen çalıştırma kuralı |
| Pull secret'ı `cat` ile ekrana basmak, ekran görüntüsüne almak | LAB-16-03 | Önceden uyarın; olursa pull secret'ın sızmış sayılacağını ve yenileme sürecini (M05 5.6.7) anlatın |
| `crc console --credentials` çıktısını ekran paylaşımında göstermek | LAB-16-03, 16-04 | Eğitmen demolarında asla çalıştırmayın; öğrencilere ekran paylaşırken kapatmalarını söyleyin |
| `libvirt` grubu için yeniden bağlanmayı unutmak | LAB-16-03 Adım 1, 4 | `id -nG`; çıkıp yeniden bağlanma |
| SSH kopunca `crc start`'ın yarıda kalması | LAB-16-03 Adım 5 | `tmux` önerisi; yeniden bağlanıp `crc status` |
| `virsh` komutunu `-c qemu:///system` olmadan çalıştırıp boş liste görmek | LAB-16-04 Adım 3 | Hata tablosu |
| `dig` boş döndü diye DNS'i suçlamak | LAB-16-04, 16-06 | `getent` ↔ `dig` farkı (5.10) |
| `oc debug node` içinde node'da dosya değiştirmek | LAB-16-05 | "Salt okunur" uyarısı; MachineConfig'e yönlendirme (M19) |
| Teşhise `crc delete` ile başlamak | LAB-16-06 | Katman sırası; "yıkıcı komut son çaredir" |
| Senaryo 4'te `crc setup` çalıştırmak | LAB-16-06 | Uyarıyı sesli okuyun; olursa doğru sürümle `crc setup`'ı yeniden çalıştırma |
| `/etc/hosts` yedeğini geri yüklemeyi unutmak | LAB-16-06 Kart 2 | Temizlik adımındaki kontrol |
| ADR'ye fiyat yazmak veya ADR'yi kurulum kılavuzuna çevirmek | LAB-16-01 | Rubrik geçit ölçütü; "ADR ne ve neden; nasıl M18'de" |

## 6. Ders öncesi ortam hazırlığı

### 6.1 Her sınıftan önceki hafta — yeniden doğrulama

| # | Kontrol | Kaynak | Sonuç / tarih |
|---|---|---|---|
| 1 | `stable-4.22` ve `stable-5.0` son z-sürümleri hâlâ 4.22.24 ve 5.0.3 mü? Değiştiyse LAB-16-02 sürüm numaraları ve README 5.7 tablosu | `mirror.openshift.com/pub/openshift-v4/clients/ocp/` | |
| 2 | Yeni bir OpenShift Local sürümü çıktı mı? `versions.yaml` ile karşılaştırın | `github.com/crc-org/crc/releases` | |
| 3 | OpenShift Local bundle sertifikalarının dolmasına ne kadar var (2.64.0 ~2027-09, 2.65.0 ~2027-11) | README 5.12 | |
| 4 | Assisted Installer SaaS'ın 5.0 desteği (doğrulanmalı maddesi) | Hybrid Cloud Console | |
| 5 | Tekil `apiVIP` vb. kullanımdan kaldırma durumu değişti mi? | Sürüm notları | |
| 6 | `field-notes.md` "doğrulanmalı" listesinde kapanan maddeler materyale işlendi mi? | `field-notes.md` | |

### 6.2 Eğitmen ortamı (ders günü)

- [ ] Eğitmenin `crc-host` VM'i: iki `crc` sürümü kurulu, pull secret yerinde (mod 600), 5.0 instance'ı oluşturulmuş.
- [ ] 1. gün: `crc-host` üzerinde `~/m16-demo/4.22.24/` ve `~/m16-demo/5.0.3/` altında programlar indirilmiş ve doğrulanmış (Demo A). OpenShift Local çalışıyor (Demo B).
- [ ] 2. gün: Ders başlamadan **en az 40 dk önce** VM başlatılmış ve `crc start` tamamlanmış (`crc status` iki satırda `Running`).
- [ ] Demo D (sürüm geçişi) kaydı hazır; kayıtta `kubeadmin` parolası, IP, proje kimliği maskelenmiş.
- [ ] LAB-16-06 Ek A kartları yazdırılıp kesilmiş (her ikiliye Kart 2, 3, 4).
- [ ] Ekran paylaşımı için ayrı bir terminal profili: büyük yazı, komut geçmişinde parola/token yok.

### 6.3 Öğrenci ortamı (ders öncesi duyuru)

- [ ] Her öğrenci ENV-01 Faz A–E'yi tamamlamış: kendi GCP projesi, kendi `crc-host` VM'i, iki `crc` sürümü kurulu, `crc setup` başarılı.
- [ ] Her öğrenci kendi pull secret'ını VM'e koymuş (ENV-01 F.1–F.2) — içeriği paylaşmadan.
- [ ] Bütçe uyarısı kurulmuş; GCP VM'inin durdurma disiplini biliniyor (ENV-01 H.2).
- [ ] 2. gün için: "Ders başlamadan 40 dk önce VM'i başlatın ve `crc start` çalıştırın."
- [ ] `jq` ve `bind-utils` kurulu (`command -v jq dig`).

## 7. Ders sonrası sıfırlama

### Öğrenci kontrol listesi (2. gün sonunda herkes çalıştırır)

```bash
REPO=~/openshift
bash "$REPO/scripts/m16/restore-crc.sh"
ls /etc/hosts.m16-backup 2>/dev/null && echo "WARNING: restore /etc/hosts (LAB-16-06 Kart 2)" || echo "hosts OK"
ls -l ~/.local/bin/crc
crc version
crc status
crc stop
```

Ardından Cloud Shell'de veya Mac'te:

```bash
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

Beklenen: `restore-crc.sh` kayıtlı arıza olmadığını raporluyor; `hosts OK`; `crc` bağı öğrencinin kullanmak istediği sürümü gösteriyor; `crc stop` sonrası VM durduruldu ve durum `TERMINATED`.

### Eğitmen

- [ ] Demo dizinleri (`~/m16-demo/`) M17/M18 demoları için saklanabilir; arşiv dosyaları silinir.
- [ ] Demo C'de `oc debug` geçici namespace'lerinin kalmadığını kontrol edin (`oc get ns | grep -i debug`).
- [ ] Eğitmen `crc-host`'u: `crc stop`, VM durduruldu, `TERMINATED`.
- [ ] Sınıfta gözlenen gerçek hata metinlerini ve süreleri `field-notes.md`'ye işleyin (sırsız).
- [ ] Öğrenci teslimlerinde (ADR, kanıt tabloları, teşhis notları) sır veya IP adresi olmadığını kontrol edin.

## 8. Ortamı olmayan öğrenci ve sınıf gerçekliği

- **Blok A** tamamen kâğıt ve tarayıcıyla yapılabilir; LAB-16-02 herhangi bir Linux makinesinde (ör. WSL2) çalışır.
- **Blok B** öğrenci başına bir OpenShift Local ister. GCP VM'i olmayan ve bilgisayarı yetmeyen öğrenci: LAB-16-03..05'i eğitmenin kayıtlı kanıtı (`evidence/`) üzerinden analiz eder; kanıt tablosunu (LAB-16-05 Adım 7) kayıtlı çıktılardan doldurur. Kayıtlı kanıt henüz yoktur (sahibin ilk provası bekleniyor); o zamana dek ilgili slaytlar "kayıt bekliyor" notu taşır, uydurma çıktı gösterilmez.
- **Developer Sandbox (ENV-00)** bu modülde kullanılamaz: kurulum ve cluster-admin yoktur.
- **Maliyet:** 2. gün öğrenci VM'leri ~6 saat açık kalır. Ders sonunda `TERMINATED` kontrolü zorunludur.

## 9. Ek: Plan – README – slayt – lab eşlemesi

| Plan (install-track §3, §7) | README | Mimari | Slayt | Lab | Hedef |
|---|---|---|---|---|---|
| Kurulumun anatomisi, yapı taşları ve sıra | 5.1, 5.2 | D1, D1-a, D1-b | S1 | LAB-16-02 | H2 |
| Altyapıyı kim sağlar; yöntem ailesi | 5.3, 5.4 | T1, D1-c | S2 | LAB-16-02 | H1 |
| Topolojiler; disconnected | 5.5, 5.7 | T2, D1-d | S3 | — | H1 |
| Uç noktalar, DNS, yük dengeleyici | 5.6 | D2, §7 | S4 | LAB-16-04 Adım 4 | H3 |
| Karar çalışması (ADR-0001 vaka) | 5.4, 12, 13 | D0 | S5 | LAB-16-01 | H6 |
| OpenShift Local nedir / ne değildir | 5.8 | D3, T3 | S6 | LAB-16-03 | H4, H5 |
| Bundle, preset, ağ, DNS | 5.9–5.12 | D4 | S7 (B: `crc start`) | LAB-16-03, LAB-16-04 | H4, H5 |
| Tek node'un içi ve sınırlar | 5.13 | T3 | S8 | LAB-16-04, LAB-16-05 | H5 |
| Sorun giderme ve temiz kaldırma | 5.14, 11 | D3 | S9 | LAB-16-06 | H5 |
| Mini proje (PRJ-03 adım 1) | 13 | — | S5 sonu | — | H1, H6 |
