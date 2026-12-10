# M06 — VM Provası Kanıt Dizini

Bu dizin, M06 lablarının kursun GCP lab VM'inde (ENV-01, OpenShift Local) yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu her labın "Doğrulama Durumu" tablosunda da yazar.

| Alan | Değer |
|---|---|
| Tarih | 2026-12-10 |
| Ortam | GCP Compute Engine VM (`n2-standard-8`), RHEL 10.3, OpenShift Local (ENV-01 düzeni) |
| Sürümler | OpenShift Local (CRC) 2.65.0, OpenShift 5.0.0 (Kubernetes v1.36.5), `oc` 5.0.0 (Kustomize v5.8.1) |
| OpenShift Local ayarları | `memory` 24576 MiB, `cpus` 6, `enable-cluster-monitoring` `true`; 25 ClusterOperator'ın hepsi `True False False` |
| Kullanıcı | Komutlar çoğunlukla `developer` ile çalıştırıldı; `kubeadmin` (`crc-admin` context'i) yalnızca yönetici gerektiren kontrollerde ve LAB-06-01 Adım 10'da kullanıldı. Linux kullanıcı adı çıktılarda `kullaniciadi` olarak maskelendi |
| Maskeleme | Node IP'si `x.x.x.x`, Pod UID'si `<POD_UID>`, namespace UID'si `<UID>` olarak maskelendi. OpenShift Local'ın iç Pod/Service adresleri (`10.217.x.x`) her kurulumda aynı aralıkta olduğu ve LAB-06-04'te karşılaştırma için gerektiği için olduğu gibi bırakıldı |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-06-01 — Web Console turu | kısmen: Console adımlarının komut satırı karşılıkları, Adım 10 (görünümü aç, izle, geri al) ve temizlik geçti; Console ekranları tarayıcı gerektirdiği için bu provada çekilmedi | Lab metni; `labs/images/LAB-06-01-*.png` |
| LAB-06-02 — `oc` kurulumu ve giriş | kısmen: Yol B (B1–B3) ve Adım C geçti, boş kubeconfig ile ilk giriş ve `oc logout` etkisi denendi; Yol A (ENV-00, kendi bilgisayarınız) ve B4 (Mac) prova edilmedi; Tab tamamlama etkileşimli denenmedi | Lab metni; `labs/images/LAB-06-02-*.png` |
| LAB-06-03 — Project ve namespace | geçti (Yol B, ENV-01); Yol A (Sandbox) prova edilmedi | Lab metni; `labs/images/LAB-06-03-*.png` |
| LAB-06-04 — `oc` ile kaynakları inceleme | geçti (ENV-01) | Lab metni; `labs/images/LAB-06-04-*.png` |
| LAB-06-05 — Katalogdan ilk uygulama | kısmen: komut satırı yolu (`oc new-app` + `oc expose`), build, Route, inceleme ve temizlik geçti; Console katalog formu ve Topology prova edilmedi. Build 54 sn sürdü | Lab metni; `labs/images/LAB-06-05-*.png` |
| LAB-06-06 — Yetki ve kota sınırları (challenge) | kısmen: Görev 6 (ENV-01, `developer`, `lab06-limits`), Görev 3a'nın okuma komutları ve temizlik geçti; Görev 1–5'in birincil ortamı olan ENV-00 (Sandbox) prova edilmedi | Cevaplar ve gerçek çıktılar `instructor/challenge-solutions.md` ile `instructor/images/LAB-06-06-*.png` içinde (öğrenci dosyasında değil) |
| LAB-06-07 — OpenShift Local'a ilk bağlantı | kısmen: Adım 2–5 geçti; Adım 1'de yalnızca durum sorgusu çalıştırıldı (VM ve cluster zaten açıktı); Adım 6 (Console girişi) tarayıcı gerektirdiği için, Adım 7 (`crc stop` / `crc start`) ortak VM'i durdurmamak için çalıştırılmadı | Lab metni; `labs/images/LAB-06-07-*.png` |

Prova sırasında elde edilen gözlemler (OpenShift 5.0'a özgü uyarılar, `oc login` ve `oc logout` davranışı, `can-i` tuzağı vb.) `instructor/field-notes.md` içinde "Prova gözlemi" notlarıyla işaretlidir.

> **Not:** Komut satırı çıktıları doğrudan lab metinlerine "Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10)" başlığıyla işlendi. Terminal görüntüleri bu çıktılardan üretildi; kırmızı çerçeveli numaralar, görüntünün altındaki "Görüntüde neye bakmalısınız?" listesiyle eşleşir. Görüntülerde gösterim kolaylığı için kısaltılan yerler "(çıktı kısaltıldı)" diye işaretlidir.

## Prova sonrası

Provada açılan bütün projeler (`lab06-a`, `lab06-b`, `lab06-x`, `lab06-y`, `lab06-inspect`, `lab06-catalog`, `lab06-limits`, `lab06-status` ve provada açılan `lab06-console`) her labın Temizlik adımıyla silindi ve `developer` ile `oc get projects` komutunun `No resources found` döndürdüğü görüldü. Console operator'ındaki görünüm ayarı (LAB-06-01 Adım 10), prova sonunda başlangıç değerine (`Disabled`) döndürüldü. Cluster, VM ve OpenShift Local çalışır durumda bırakıldı.
