# M08 — VM Provası Kanıt Dizini

Bu dizin, M08 lablarının kursun GCP lab VM'inde (ENV-01, OpenShift Local) yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu her labın "Doğrulama Durumu" tablosundaki "Prova" satırında da yazar.

| Alan | Değer |
|---|---|
| Tarih | 2026-12-10 |
| Ortam | GCP Compute Engine VM, RHEL 10.3, OpenShift Local (ENV-01 düzeni, [`gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)); küme izlemesi (monitoring) açık; VM'de `git` ve `skopeo` kurulu değil |
| Sürümler | OpenShift Local (CRC) 2.65.0, OpenShift 5.0.0 (Kubernetes v1.36.5), `oc` 5.0.0; Helm `v3.22.1+95.el9` (LAB-08-05 Adım 1'de VM'e, `~/bin` altına kuruldu) |
| Kullanıcı | Bütün lab komutları `developer` ile, `lab08-notes` projesinde çalıştırıldı. `kubeadmin` (`crc-admin` context'i) yalnızca labların yönetici adımlarında `--context=` ile kullanıldı: LAB-08-03 8-B kotası (temizlikte kaldırıldı), PV listeleri ve proje listesinin son kontrolü |
| Maskeleme | Linux kullanıcı adı `/home/kullaniciadi`, GCP proje kimliği `PROJE_ID` olarak maskelendi; VM'in IP adresleri hiçbir görüntüye alınmadı. Build loglarındaki `Author:` satırı (kişisel e-posta) metinlere ve görüntülere alınmadı. Kubeadmin parolası, token, pull secret, kubeconfig içeriği ve Secret değerleri hiçbir yerde yazdırılmadı; LAB-08-01, 02 ve 05'teki veritabanı parolası VM'de `openssl rand` ile üretildi ve görüntülere girmedi. OpenShift Local'ın iç Pod/Service adresleri (`10.217.x.x`), M06'daki karara uygun olarak, her kurulumda aynı aralıkta olduğu için olduğu gibi bırakıldı |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-08-01 — ConfigMap ve Secret | geçti (ENV-01; hızlı kurulum, Adım 1–8). ConfigMap volume güncellemesi 61–81 sn; Secret dosya izni `0440`. Challenge'lar ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-08-01-*.png` |
| LAB-08-02 — PVC ile kalıcı veri | geçti (ENV-01; Adım 1–8, Challenge 1). **Farklı çıkan:** hostpath PVC'nin `CAPACITY` sütunu `79Gi`; metin, demo senaryosu ve slayt düzeltildi. Challenge 2–3 ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-08-02-*.png` |
| LAB-08-03 — Probe'lar, istekler, limitler | geçti (ENV-01; Adım 1–9, 8-B, Ek `preStop` deneyi, Challenge 3). **Farklı çıkan:** kota event'inde Pod adı tam ve rastgele ekli; Kubernetes 1.36 event önekleri (`spec.containers{…}:`). Adım 8-A (Sandbox), Challenge 1–2 prova edilmedi | Lab metni; `labs/images/LAB-08-03-*.png`; Challenge 3: `instructor/images/LAB-08-03-challenge-3.png` |
| LAB-08-04 — Elle ölçekleme ve HPA | geçti (ENV-01; ön kontrol, Adım 1–9, Temizlik). HPA 26 sn'de 1 → 3 (`402%`); küçülme son yüksek ölçümden tam 5 dk sonra. Challenge'lar ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-08-04-*.png` |
| LAB-08-05 — Helm ve Kustomize | geçti (ENV-01; Adım 1–11, SHA-256 doğrulaması). Build'ler ~1 dk. `helm uninstall` PVC'yi tuttu; Kustomize PVC'yi uyarıyla devraldı, veri korundu. Helm v4, macOS/Windows blokları, Challenge'lar ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-08-05-*.png` |
| LAB-08-06 — İlk teşhis | geçti (ENV-01; ön kontrol, Adım 1–9, 11, Doğrulama, Temizlik, Challenge 3). Adım 10 (Console), Challenge 1–2 ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-08-06-*.png`; Challenge 3: `instructor/images/LAB-08-06-challenge-3.png` |
| LAB-08-07 — Challenge: break-and-fix | geçti (ENV-01; Adım 1, beş ticket'ın teşhisi ve model düzeltmeleri, K1–K5, Temizlik; T3 ikinci turda tekrarlandı). **Farklı çıkan:** Pod `Error` durumundayken `oc logs --previous` hata verdi; `podman search --list-tags` `--limit` olmadan hedef etiketi göstermedi. Rapor (Adım 3), `--legacy-image` ve ENV-00 prova edilmedi | Öğrenci dosyasında yalnızca kurulum, genel durum, doğrulama ve temizlik: `labs/images/LAB-08-07-*.png`. Teşhis ve düzeltmeler bilerek öğrenci dosyasında değil: `instructor/challenge-solutions.md` ve `instructor/images/LAB-08-07-*.png` |

Ders betiği: `scripts/m08/break-and-fix.sh` ön izleme kipinde `8 pass`, `--apply`'da `7 pass`, `--status`'ta 5/5 sağlıklıyken `0` çıkış kodu, `--delete --yes`'te `4 pass` verdi ve yalnızca `course-lab=lab-08-07` etiketli 21 nesneyi sildi. Betikte değişiklik gerekmedi.

Prova sırasında elde edilen gözlemler (`--previous` davranışı, `preStop` deneyi, event önekleri, eski Pod'u seçen komutlar, `oc status --suggest`'in `anyuid` önerisi, `skopeo`'suz VM vb.) `instructor/field-notes.md` içinde "Prova gözlemi" notlarıyla işaretlidir.

> **Not:** Komut satırı çıktıları doğrudan lab metinlerine "Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10)" başlığıyla işlendi. Terminal görüntüleri bu çıktılardan üretildi; kırmızı çerçeveli numaralar, görüntünün altındaki "Görüntüde neye bakmalısınız?" listesiyle eşleşir. Görüntülerde kısaltılan yerler "… (kısaltıldı)" satırlarıyla veya görüntü başlığında işaretlidir; `oc rollout status` gibi komutların art arda tekrar eden aynı satırları teke indirilmiştir. Bazı görüntülerdeki `exit=N` satırları provada çıkış kodunu görmek için eklenmiştir; lab komutlarının parçası değildir.

## Prova sonrası

- LAB-08-01–LAB-08-05 ve LAB-08-07'nin nesneleri labların Temizlik adımlarıyla silindi; LAB-08-03 8-B kotası kaldırıldı; Helm release'i yok; `~/m08` altındaki lab dosyaları silindi.
- **Bilerek bırakılan:** `lab08-notes` projesinde LAB-08-06 Adım 1'in bozuk durumu (iki iş yükü `CrashLoopBackOff`), ders öncesi gösterim için çalışır halde bırakıldı. `notes-api:latest`, LAB-08-06'nın hızlı kurulumuyla (`oc new-build` + `oc set image-lookup notes-api`) yeniden build edildi. `oc get pods -l course-lab=lab-08-06` → iki Pod, ikisi de `CrashLoopBackOff`. Kaldırmak için (`developer`):

```bash
oc delete all,configmap -l course-lab=lab-08-06 -n lab08-notes
oc delete buildconfig,imagestream -l build=notes-api -n lab08-notes
oc delete project lab08-notes
```

- **PV durumu:** Silinen PVC'lerden kalan üç PV `Released` durumda bırakıldı (`reclaimPolicy: Retain`; claim'leri `lab08-notes/notes-db` iki kez ve `lab08-notes/pvc-vjzs8`). Düğümdeki `/var/lib/csi-hostpath-data/` altında aynı adlı dizinler duruyor (salt okunur `ls` ile görüldü; dizin adı = PV adı). Prova, cluster düzeyindeki bu nesneleri silmedi; isteğe bağlı temizlik `instructor/notes.md` → "Kalan PV'ler".
- `kubeadmin` ile proje listesinde `lab08-notes` dışında `lab`, `m0` veya `m1` içeren proje kalmadığı görüldü. Cluster, VM ve OpenShift Local çalışır durumda bırakıldı.
