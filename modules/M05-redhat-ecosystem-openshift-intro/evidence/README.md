# M05 — VM Provası Kanıt Dizini

Bu dizin, M05 lablarının kursun GCP lab VM'inde (ENV-01, OpenShift Local) yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu labın "Doğrulama Durumu" tablosundaki "Prova" satırında da yazar.

| Alan | Değer |
|---|---|
| Tarih | 2026-12-10 |
| Ortam | GCP Compute Engine VM, RHEL 10.3, OpenShift Local (ENV-01 düzeni, [`gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)) |
| Sürümler | OpenShift Local (CRC) 2.65.0, OpenShift 5.0.0 (Kubernetes v1.36.5), `oc` 5.0.0 |
| Kullanıcı | Bütün lab komutları `developer` (`crc-developer` context'i) ile çalıştırıldı |
| Maskeleme | Linux kullanıcı adı `kullaniciadi` olarak maskelendi. Prova sırasında aynı kümede çalışan başka bir lab'ın projesi (`oc get projects` satırı ve `/etc/hosts`'taki Route adı) metinlerden ve görüntülerden çıkarıldı. Token, kubeconfig ve parola hiçbir yerde yazdırılmadı. OpenShift Local'ın iç Pod/Service adresleri (`10.217.x.x`) her kurulumda aynı aralıkta olduğu için olduğu gibi bırakıldı |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-05-01 — Red Hat portalları turu | prova edilmedi (tarayıcı ve kişisel hesap gerektirir) | — |
| LAB-05-02 — Kubernetes manifest'i OpenShift'te | ENV-01 (Yol B): geçti (ön kontrol, B1–B7, Doğrulama, Temizlik; Challenge 1–4). ENV-00 (Yol A, Developer Sandbox) ve 4.22.14 prova edilmedi. **Farklı çıkanlar:** `developer` için `oc version` `Server Version` yazmıyor; Adım B3'te PodSecurity uyarısı görünmedi; Route adları VM'in `/etc/hosts` dosyasına kendiliğinden ekleniyor; root Pod iletisinde `restricted-v3` iki kez; silinmiş projeye `developer` `Forbidden` alıyor; `oc expose` sonrası ilk istekler birkaç saniye `503` | Lab metni; `labs/images/LAB-05-02-*.png`. Challenge çıktıları bilerek öğrenci dosyasında değil: `instructor/challenge-solutions.md` ve `instructor/images/LAB-05-02-challenge-*.png` |
| LAB-05-03 — Ürün seçimi vaka çalışması | NOT_APPLICABLE (yazılı çalışma; cluster gerekmez) | — |

Prova sırasında elde edilen gözlemler `instructor/field-notes.md` içinde "Prova gözlemi" notlarıyla işaretlidir.

> **Not:** Komut satırı çıktıları doğrudan lab metnine "Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10)" başlığıyla işlendi. Terminal görüntüleri bu çıktılardan üretildi; kırmızı çerçeveli numaralar, görüntünün altındaki "Görüntüde neye bakmalısınız?" listesiyle eşleşir. Görüntülerde kısaltılan veya kaydırılan uzun satırlar görüntü başlığında işaretlidir; `oc rollout status` gibi komutların art arda tekrar eden bekleme satırları metinlerde çıkarılmıştır.

## Prova sonrası

Provada açılan iki proje (`lab05`, `lab05b`) labın Temizlik adımlarıyla silindi; `developer` ile `oc get project lab05` `Forbidden`, `kubeadmin` ile iki proje de `NotFound` döndü. VM'deki `~/m05/lab-05-02/` dizininde yalnızca sır içermeyen manifest dosyaları kaldı. Cluster, VM ve OpenShift Local çalışır durumda bırakıldı.
