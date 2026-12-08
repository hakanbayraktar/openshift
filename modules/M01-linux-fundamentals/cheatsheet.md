# M01 — Linux Temelleri: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Yalnızca modülde öğretilen komutlar. `sudo` gereken yerler belirtilmiştir. İzin sayıları: `r`=4 `w`=2 `x`=1.

## Shell ve yardım

```bash
ls -la /etc            # gizli dosyalar dahil uzun liste
man ls ; ls --help     # ayrıntılı kılavuz / kısa yardım
man -k password        # kelimeye göre kılavuz ara
type cd ; echo $PATH   # komut türü / arama yolu
echo $? ; cmd1 && cmd2 || cmd3   # çıkış kodu (0 = başarı), koşullu çalıştırma
```

## Dosya ve dizin

```bash
pwd ; cd - ; cd ~      # yer, önceki dizin, ev dizini
mkdir -p a/b/{x,y}     # ara dizinlerle oluştur
cp -r kaynak hedef ; mv eski yeni ; rm -i dosya
less dosya ; head -n 5 dosya ; tail -f dosya
find /etc -name '*.conf' -type f   # ada göre ara
ln -s hedef kisayol    # sembolik bağ (ln: sabit bağ)
tar -czf a.tar.gz dizin ; tar -tzf a.tar.gz ; tar -xzf a.tar.gz -C hedef
```

## İzin, sahiplik, kullanıcı

```bash
ls -l ; stat -c '%a %U:%G %n' dosya   # izin ve sahip
chmod u+x betik.sh ; chmod 640 dosya  # sembolik / sekizlik
sudo chown kul:grup dosya ; chgrp grup dosya
umask                                 # yeni dosya izin maskesi
id ; id kul ; whoami
sudo useradd kul ; sudo passwd kul ; sudo userdel -r kul
sudo groupadd grup ; sudo usermod -aG grup kul ; sudo gpasswd -d kul grup
su - kul ; sudo -i ; exit
```

## Süreç ve paket

```bash
ps aux --sort=-%mem | head -n 4   # en çok bellek kullanan 3 süreç
ps -ef ; pgrep -a sleep ; top     # listele / ara / canlı (q ile çık)
sleep 300 & jobs ; fg %1          # arka plan, iş listesi, ön plana al
kill PID ; kill -9 PID ; pkill ad # SIGTERM, SIGKILL (son çare), ada göre
sudo dnf search/info httpd ; sudo dnf install -y httpd ; sudo dnf remove httpd
sudo dnf provides /usr/bin/tree ; dnf history ; dnf repolist   # GCP PAYG: search/info/provides sudo ister
rpm -q httpd ; rpm -ql httpd ; rpm -qf /dosya/yolu   # yerel veritabanı
```

## Servis ve log

```bash
systemctl status httpd ; systemctl is-active httpd ; systemctl is-enabled httpd
sudo systemctl start|stop|restart|reload httpd
sudo systemctl enable --now httpd     # açılışta + şimdi
sudo systemctl disable --now httpd
systemctl --failed ; systemctl cat httpd
sudo journalctl -u httpd -n 20 --no-pager
sudo journalctl -p err -b --no-pager | tail -n 10
journalctl --since "10 min ago" ; journalctl -u httpd -f
```

## Metin işleme

```bash
cmd > d ; cmd >> d ; cmd 2> d ; cmd > d 2>&1 ; cmd < d ; cmd | cmd2
echo metin | sudo tee /etc/dosya      # sudo ile dosyaya yaz (sudo echo > olmaz)
grep -inE 'hata|uyari' dosya ; grep -v ; grep -c
sort -rn ; uniq -c ; wc -l ; cut -d ':' -f 1 /etc/passwd
sed 's/eski/yeni/g' dosya            # önce -i olmadan dene
awk '{print $1}' access.log ; awk '$9 == 500' access.log
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -n 5
```

## SSH ve ağ (yalnızca okuma)

```bash
ssh kul@sunucu ; scp dosya kul@sunucu:/yol/ ; scp kul@sunucu:/yol/d .
ssh-keygen -t ed25519 -N '' -f ~/.ssh/id_ed25519
chmod 700 ~/.ssh ; chmod 600 ~/.ssh/authorized_keys   # özel anahtar 600
hostnamectl ; ip -br addr ; ip route
ping -c 3 HEDEF ; ss -tlnp ; curl -I URL
```

## Hızlı sorun giderme

| Belirti | İlk bakılacak yer |
|---|---|
| Permission denied | `whoami`, `ls -l`, `namei -l /yol` — `777` yok |
| command not found | yazım, `type`, `echo $PATH`, `./betik.sh` |
| Servis açılışta gelmiyor | `systemctl is-enabled` → `enable` unutuldu |
| Servis başlamıyor | `systemctl status` → `journalctl -u` → `ss -tlnp` |
| SSH anahtarı reddediliyor | `~/.ssh` 700, `authorized_keys` 600, sahibi doğru kullanıcı, `ssh -v` |

> **En sık üç hata:** (1) izin reddinde `chmod 777` yazmak, (2) `start` yapıp `enable` unutmak, (3) `rm -rf` öncesi yolu `ls` ile kontrol etmemek. `>` hedefi sıfırlar, `sed -i` geri alınmaz, `kill -9` son çaredir.
