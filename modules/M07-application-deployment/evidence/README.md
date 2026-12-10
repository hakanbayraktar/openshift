# M07 — VM Provası Kanıt Dizini

Bu dizin, M07 lablarının kursun GCP lab VM'inde (ENV-01, OpenShift Local) yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu her labın "Doğrulama Durumu" tablosundaki "Prova" satırında da yazar.

| Alan | Değer |
|---|---|
| Tarih | 2026-12-10 |
| Ortam | GCP Compute Engine VM, RHEL 10.3, OpenShift Local (ENV-01 düzeni, [`gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)); VM'de `git` kurulu değil (kılavuz kurmaz) |
| Sürümler | OpenShift Local (CRC) 2.65.0, OpenShift 5.0.0 (Kubernetes v1.36.5), `oc` 5.0.0, OpenSSL 3.5.9 |
| Kullanıcı | Bütün lab komutları `developer` ile çalıştırıldı. `kubeadmin` (`crc-admin` context'i) yalnızca okuma amaçlı kontrollerde kullanıldı: router yayınlama stratejisi, `openshift-host-network` etiketleri, router'ın HAProxy yapılandırması (LAB-07-07 teşhisi) ve proje listesinin son kontrolü |
| Tarayıcı | Mac tarayıcısına yalnızca 443 tüneli (G.6) açık olduğu için http Route'lar tarayıcıda açılmadı; Route'lar VM içinde `curl` ile doğrulandı. LAB-07-01 Adım 7'nin iki Console görüntüsü ayrıca çekildi |
| Maskeleme | Linux kullanıcı adı `/home/kullaniciadi` olarak maskelendi. Build loglarındaki `Author:` satırı (kişisel e-posta) metinlere ve görüntülere alınmadı. Webhook sırları, Secret içerikleri (`tls.key`), token ve kubeconfig hiçbir yerde yazdırılmadı; LAB-07-03'te üretilen sertifikaların yalnızca konu/imzalayan/ad satırları gösterildi. OpenShift Local'ın iç Pod/Service adresleri (`10.217.x.x`), M06'daki karara uygun olarak, her kurulumda aynı aralıkta olduğu için olduğu gibi bırakıldı |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-07-01 — Hazır image'dan dağıtım ve Service | geçti (ENV-01, Yol A'; Adım 0–7, Challenge 1–3). Yol B ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-07-01-*.png` |
| LAB-07-02 — Route ile dışarıya açma | geçti (ENV-01; Adım 1–5, Ek-1, Ek-2, Challenge 1–3). Tarayıcı adımı ve ENV-00 prova edilmedi. **Farklı çıkan:** `host-network` seçicisi bu sürümde gerekli değil (`openshift-host-network` `ingress` etiketini de taşıyor); metin düzeltildi | Lab metni; `labs/images/LAB-07-02-*.png` |
| LAB-07-03 — Route TLS sonlandırma türleri | geçti (ENV-01; Adım 1–6, Challenge 1–3). ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-07-03-*.png` |
| LAB-07-04 — Git kaynağından build | geçti (ENV-01; Adım 0–7, Challenge 1 ve 3). Build 1m7s / 56s; Docker stratejili build 58s. `git`'siz VM'de Challenge 1 hata metni farklı çıktı. Challenge 2, 4, yedek builder ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-07-04-*.png` |
| LAB-07-05 — Rollout, rollback ve ölçekleme | geçti (ENV-01; Adım 1–6, Challenge 1, 3, 4). `v2` geçişinde bir `000` (eski Pod kapanırken) | Lab metni; `labs/images/LAB-07-05-*.png` |
| LAB-07-06 — Dağıtım stratejileri | geçti (ENV-01; Adım 1–6, Challenge 1, 3, 4). Recreate kesintisi ~13 sn, Route çevirme 1 sn içinde, 90/10 → `45/5` | Lab metni; `labs/images/LAB-07-06-*.png` |
| LAB-07-07 — Challenge: kanarya yayını | kısmen: Görev 0–4, 6, temizlik ve Challenge 1 geçti (Görev 2 Yol B, build 45 sn). Görev 5 ilk denemede başarısız (Route'un `targetPort: 8080-tcp` değeri adsız portlu `notes-api-v3`'e trafik gitmesini engelledi); port adı eşitlenince ayrı bir denemede geçti, metne uyarı eklendi. Yol A, Challenge 2 ve ENV-00 prova edilmedi | Cevaplar ve gerçek çıktılar bilerek öğrenci dosyasında değil: `instructor/challenge-solutions.md` ve `instructor/images/LAB-07-07-*.png` |

Ders betikleri: `scripts/m07/preflight.sh` proje yokken 14 geçti / 1 uyarı, proje varken 19 / 0 / 0 verdi. `scripts/m07/reset.sh` varsayılan (yalnızca listeleme) ve `--projects` kipinde doğru nesneleri ve `lab07-notes` projesini listeledi, hiçbir şey silmedi. Etkin proje yokken `reset.sh` `error: no project to clean (use --namespace NS, or --projects ...)` ile 2 koduyla çıkar.

Prova sırasında elde edilen gözlemler (`host-network` etiketi, Route port adı tuzağı, RollingUpdate'teki tek `000`, `ENDPOINTS` sütununun hazır olmayan Pod'u da göstermesi, `git`'siz VM davranışı vb.) `instructor/field-notes.md` içinde "Prova gözlemi" notlarıyla işaretlidir.

> **Not:** Komut satırı çıktıları doğrudan lab metinlerine "Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10)" başlığıyla işlendi. Terminal görüntüleri bu çıktılardan üretildi; kırmızı çerçeveli numaralar, görüntünün altındaki "Görüntüde neye bakmalısınız?" listesiyle eşleşir. Görüntülerde kısaltılan yerler "(çıktı kısaltıldı)" diye veya görüntü açıklamasında işaretlidir; `oc rollout status` gibi komutların art arda tekrar eden aynı satırları teke indirilmiştir.

## Prova sonrası

Provada açılan bütün projeler (`lab07-web`, `lab07-other`, `lab07-notes`) labların Temizlik adımlarıyla boşaltıldı ve silindi; `kubeadmin` ile proje listesinde `lab`, `m0` veya `m1` içeren proje kalmadığı görüldü. Cluster, VM ve OpenShift Local çalışır durumda bırakıldı.
