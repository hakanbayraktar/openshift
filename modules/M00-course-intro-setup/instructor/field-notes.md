# M00 — Öğrenirken Notlarım

Bu dosya, M00'ı öğrenci gözüyle çalışırken aldığım notlar içindir: takıldığım yerler, beklenmedik çıktılar, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir.

> **Not:** Gerçek komut çıktılarını buraya değil, kişisel bilgilerden (kullanıcı adı, e-posta, seri numarası, IP, token) arındırarak `evidence/LAB-00-NN/` altına koyun; burada yalnızca bağlantısını verin.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Çalıştığım ortam | (ör. GCP Linux VM / yerel macOS / yerel Windows / WSL2) |
| İşletim sistemi ve mimari | |
| Araç sürümleri | Git: · Podman: · Editör: |
| `LINUX_LAB_IMAGE` değeri | |

## Ölçtüğüm süreler

| Lab | Planlanan | Ölçülen | Bekleme (indirme vb.) | Not |
|---|---|---|---|---|
| LAB-00-01 | 20 dk | | | |
| LAB-00-02 | 25 dk | | | |
| LAB-00-03 | 25 dk | | | |
| LAB-00-04 | 15 dk | | | |
| LAB-00-05 | 30 dk | | | |
| Mini proje | — | | | |

## Takıldığım yerler

| # | Lab / adım | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Komut | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Çalıştırırken kontrol edilecek "doğrulanmalı" maddeleri

Materyalde "doğrulanmalı" diye işaretlenen ve gerçek bir çalıştırmada kolayca gözlemlenebilecek maddeler. Gözleminizi sağ sütuna yazın; materyal buna göre güncellenir.

| # | Madde | Nerede | Gözlemim |
|---|---|---|---|
| 1 | Türkçe Windows'ta `systeminfo` Hyper-V bölümünün etiketleri | `LAB-00-01` Adım 6 | |
| 2 | Developer Sandbox kayıt akışı: düğme adları, telefon/SMS doğrulaması (+90), onay beklemesi, hazırlanma süresi | `LAB-00-04` Adım 2 | |
| 3 | Web Console giriş yöntemi adı ("DevSandbox"?) ve atanan proje adı (`<kullanıcı>-dev`?) | `LAB-00-04` Adım 3–4 | |
| 4 | Sandbox'taki OpenShift sürümü; Help → About menüsünün yeri; yeni hesapta hazır kaynak olup olmadığı | `LAB-00-04` Challenge | |
| 5 | Red Hat hesabında e-posta doğrulamasının zorunlu olup olmadığı | `LAB-00-04` Adım 1 | |
| 6 | `podman machine init` varsayılan CPU/bellek/disk değerleri ve indirme süresi | `LAB-00-05` Adım 3 | |
| 7 | `linux-lab` içinde `/proc/1/comm` ve `systemctl is-system-running` sonucu (rootless) | `LAB-00-05` Adım 7 | |
| 8 | `quay.io/podman/hello` çıktısının gerçek metni | `LAB-00-05` Adım 5 | |
| 9 | macOS'ta Podman'ı kaldırma yolu | `LAB-00-05` Temizlik | |
| 10 | GCP VM içinde Podman + `linux-lab` çalışıyor mu (iç içe sanallaştırma gerekmez; Linux'ta Podman doğrudan çalışır) | `LAB-00-05` Alternatif yol | |
