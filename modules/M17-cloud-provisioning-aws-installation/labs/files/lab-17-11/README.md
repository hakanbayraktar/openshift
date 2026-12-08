# LAB-17-11 dosyaları — Terraform ve Ansible örnekleri

Bu dizin, LAB-17-11'de kullanılan Terraform yapılandırmalarını ve Ansible envanteri, şablonu ve playbook'unu içerir. Lab metni dosyaları buradan kopyalatır; içerikleri lab metninde satır satır açıklanır.

> **Uyarı — `apply` yok:** Bu dosyalarla `terraform apply`, `terraform destroy` ve `--check` olmadan `ansible-playbook` **çalıştırılmaz**. `tf-aws/` uygulanırsa **ücretli** bir Route 53 hosted zone'u ve bir AWS Budgets bütçesi oluşturur; bu yalnızca sahibin açık onayıyla ve onaylı bir bütçeyle yapılır.

| Dosya | Lab bölümü | Amaç |
|---|---|---|
| `tf-local/main.tf` | Bölüm 2 | Bulutsuz Terraform döngüsü: `hashicorp/local` sağlayıcısıyla tek bir yerel dosya |
| `tf-aws/main.tf` | Bölüm 3 | LAB-17-02/03'teki elle yapılan iki işin (public zone, bütçe uyarısı) tarifi; yalnızca okuma ve `plan` |
| `ansible/inventory.ini` | Bölüm 4 | Yalnızca yerel makine (`ansible_connection=local`) |
| `ansible/templates/install-config.yaml.j2` | Bölüm 4 | `install-config.yaml` taslağı için Jinja2 şablonu; sırlar yer tutucu |
| `ansible/site.yml` | Bölüm 4 | Şablonu dolduran playbook; yalnızca `--syntax-check` ve `--check --diff` ile |

## Dosyaları repo dışına kopyalayın

Terraform `init` sırasında `.terraform/` dizinini ve kilit dosyasını, `plan -out` ise plan dosyasını **çalıştığı dizine** yazar. Bu yüzden dosyalar repo içinde değil, lab dizininde çalıştırılır:

```bash
FILES=~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-11
mkdir -p ~/m17/lab-17-11
cp -r "$FILES/tf-local" "$FILES/tf-aws" "$FILES/ansible" ~/m17/lab-17-11/
mkdir -p ~/m17/lab-17-11/ansible/out
ls -R ~/m17/lab-17-11
```

**Açıklama:**

- `cp -r …`: Üç dizini lab dizinine kopyalar; repo çalışma ağacı temiz kalır.
- `mkdir -p …/ansible/out`: Playbook'un çıktı dizini. Playbook bu dizini kendisi oluşturmaz (denetim kipinin saf bir önizleme kalması için); yoksa açık bir hata iletisiyle durur.

## Dosyalardaki korumalar

- **Sürüm kısıtları:** `required_version = ">= 1.5, < 2.0"` (`import` bloğu 1.5 ister); sağlayıcılar `~> 2.9` (`local`) ve `~> 6.0` (`aws`).
- **Değişken doğrulama (`validation`):** `region` AWS bölge kodu biçiminde, `owner` küçük harf/rakam/tire, `base_domain` sonda nokta olmayan bir DNS adı, `budget_limit` pozitif bir tutar, `alert_email` bir e-posta adresi olmalıdır. Hatalı bir değer `plan` sırasında kaynak hesaplanmadan reddedilir.
- **Etiketler:** `tf-aws/` sağlayıcı düzeyinde `default_tags` ile her kaynağa `course` ve `owner` ekler.
- **Varsayılan yok:** `budget_limit` ve `alert_email` için varsayılan değer yoktur; tutar sahibin onayından gelir. Gerçek tutar, e-posta veya alan adı repoya yazılmaz; `-var` ile ya da repo **dışındaki** bir `.tfvars` dosyasıyla (`-var-file`) verilir.
- **Ansible:** Bütün modüller tam adıyla (FQCN, ör. `ansible.builtin.template`) yazılır. Playbook en az iki worker ve `YYYY-MM-DD` biçiminde bir `expiry_date` ister (varsayılan: bugün, yani aynı gün imha kuralı). Şablon `owner` ve `expires` değerlerini tırnak içinde yazar; böylece YAML tarihi metin olarak kalır.

## Doğrulama durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Statik kontrol | `site.yml` YAML olarak ayrıştırıldı; şablon örnek değerlerle doldurulup YAML olarak ayrıştırıldı (`expires` metin) |
| Yapılmadı | `terraform fmt -check`, `terraform validate`, `ansible-playbook --syntax-check`: hazırlık makinesinde `terraform` ve `ansible-playbook` kurulu değildi. Sahibin provasında (`crc-host`) çalıştırılmalı ve sonuç `instructor/field-notes.md`'ye yazılmalı |
