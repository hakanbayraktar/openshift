# Runbook'lar

Bu klasör, kursta karşılaşılan arızalar için adım adım teşhis ve çözüm rehberlerini, yani arıza el kitaplarını (runbook) içerir. Her runbook önce salt okunur komutlarla kanıt toplatır, kök nedeni bir cümleyle yazdırır, sonra en küçük düzeltmeyi ve doğrulamasını verir.

Runbook kimlikleri `RB-NNN` biçimindedir. Runbook'larda başka runbook'lara verilen bazı kimlikler (ör. `RB-017`, `RB-040`) ilgili modüller yazıldıkça eklenecektir; aşağıdaki tablo yalnızca bu klasörde **var olan** dosyaları listeler.

| Runbook | Konu | Kategori | İlk geçtiği modül | Canlandırma | Durum |
|---|---|---|---|---|---|
| [`RB-018`](RB-018-crashloopbackoff.md) | `CrashLoopBackOff`: container sürekli çıkıyor ve yeniden başlatılıyor | İş yükleri | M08 (LAB-08-03, LAB-08-06, LAB-08-07) | [`scripts/m08/break-and-fix.sh`](../scripts/m08/break-and-fix.sh) (LAB-08-07) | `DOCUMENTED` |
| [`RB-019`](RB-019-imagepullbackoff.md) | `ErrImagePull` / `ImagePullBackOff`: image çekilemiyor | İş yükleri | M06 (mini proje), M08 (LAB-08-07) | [`scripts/m08/break-and-fix.sh`](../scripts/m08/break-and-fix.sh) (LAB-08-07) | `DOCUMENTED` |

> **Not:** `DOCUMENTED`, runbook'un resmî belgelere dayanarak yazıldığı ama henüz gerçek bir olayda veya labda baştan sona çalıştırılarak doğrulanmadığı anlamına gelir. Durum her runbook'un başındaki tabloda da yazar.
