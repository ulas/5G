# OpenWrt 24/7 5G & WAN Stabilite Stres Testi

OpenWrt tabanlı yönlendiricilerde 5G modem veya WAN bağlantısının sürekli yüksek trafik altındaki kararlılığını, termal dayanıklılığını ve bağlantı kopması/yeniden bağlanma tepkilerini test etmek için tasarlanmış hafif ve otonom bir stres testi aracıdır.

## Temel Özellikler

* **Sıfır Flash & Düşük RAM Tüketimi:** İndirilen test verileri doğrudan `/dev/null` üzerine aktarılır. Cihazın flash depolamasına yazma yapmaz ve 256 MB RAM gibi düşük bellekli cihazlarda bellek taşmasına yol açmaz.
* **Gerçek Çekirdek Sayaç Ölçümü:** Tahmini uygulama hızları yerine doğrudan Linux çekirdeğinin ağ arayüzü sayacını (`/sys/class/net/eth1/statistics/rx_bytes`) okuyarak gerçek indirme hızını (Mbps) ve veri hacmini kaydeder.
* **Otomatik WAN Arayüzü Algılama:** Kurulum sırasında aktif internet çıkış arayüzünü (`eth1`, `wwan0`, `eth0` vb.) otomatik olarak tespit eder.
* **Otonom Kurtarma (Watchdog):** `cron` ve PID kilitleme (`/tmp/5g-stress.pid`) mekanizması sayesinde elektrik kesintisi, modem yeniden başlaması veya bağlantı kopması sonrası en geç 60 saniye içinde testi otomatik yeniden başlatır.
* **Dönen Log Hafızası:** `/tmp/5g-stress.log` dosyasında yalnızca son 200 döngünün özetini tutarak RAM kullanımını sabitler.

---

## Kurulum ve Kaldırma

OpenWrt cihazınıza SSH ile bağlandıktan sonra aşağıdaki komutları doğrudan yapıştırıp çalıştırabilirsiniz.

### Kurulum
```sh
uclient-fetch --no-check-certificate -qO- https://raw.githubusercontent.com/ulas/5G/main/install.sh | sh
```

### Kaldırma (GitHub Üzerinden)
```sh
uclient-fetch --no-check-certificate -qO- [https://raw.githubusercontent.com/ulas/5G/main/install.sh | sh -s -- uninstall
```

### Yardım ve Parametre Listesi
```sh
uclient-fetch --no-check-certificate -qO- https://raw.githubusercontent.com/ulas/5G/main/install.sh | sh -s -- help
```

---

## Sistem Geneli Yönetim Komutları

Kurulum tamamlandıktan sonra SSH terminalinde herhangi bir dizindeyken aşağıdaki tek kelimelik komutları kullanabilirsiniz:

| Komut | Görevi |
| :--- | :--- |
| **`durum`** | Testin aktif/duraklatılmış durumunu (PID dahil), anlık arayüz hızını (Mbps), toplam indirilen GB/TB hacmini, kullanılabilir boş RAM miktarını, başarılı/hatalı döngü sayısını ve **son 15 log kaydını** tek ekranda gösterir. |
| **`log`** | Log dosyasını okur ve filtreler. |
| **`duraklat`** | Yoğun internet kullanım saatlerinde testi ve `cron` tetikleyicisini geçici olarak durdurur, bant genişliğini tamamen size bırakır. |
| **`devamet`** | Duraklatılmış testi ve `cron` korumasını yeniden devreye alır. |
| **`kaldir`** | İnternet bağlantısına ihtiyaç duymadan testi sonlandırır ve tüm dosyaları sistemden tamamen siler. |

---

## Log Okuma Komutları

Test kayıtlarını (`/tmp/5g-stress.log`) incelemek için aşağıdaki komutları kullanabilirsiniz:

### Son 30 Kaydı Göster
```sh
log
```

### Son 100 Kaydı Göster
```sh
log 100
```

### Tüm Kayıtları Göster (Son 200 Döngü)
```sh
log tam
```

### Sadece Kopma ve Hata Kayıtlarını Filtrele
```sh
log hata
```

### Log Dosyasını Canlı İzle
```sh
log canli
```

### Örnek Log Çıktısı
```text
[2026-12-07 19:00:01] 5G Stabilite Testi Baslatildi (Arayuz: eth1 | Paralel: 4)
[2026-12-07 19:03:18] OK | Gercek Inen: 4098MB | Sure: 197sn | Gercek Hiz: 174 Mbps
[2026-12-07 19:06:32] OK | Gercek Inen: 4102MB | Sure: 194sn | Gercek Hiz: 177 Mbps
```

---

## Teknik Yapı ve Dosya Konumları

Kurulum sırasında sistemde oluşturulan dosyalar ve görevleri:

* `/usr/bin/5g-stress-test.sh` — 4 paralel HTTPS bağlantısı (Hetzner & OVH CDN) üzerinden veri çeken ve arayüz hızını hesaplayan ana döngü betiği.
* `/usr/bin/durum`, `/usr/bin/log`, `/usr/bin/duraklat`, `/usr/bin/devamet`, `/usr/bin/kaldir` — Sistem geneli yönetim komutları.
* `/etc/crontabs/root` — Her dakika `/tmp/5g-stress.pid` dosyasını kontrol ederek test durduysa otomatik başlatan zamanlanmış görev.
* `/tmp/5g-stress.log` — Geçici RAM disk (`/tmp`) üzerinde tutulan son 200 döngülük test günlüğü.
* `/tmp/5g-stress.pid` — Çift süreç çalışmasını önleyen aktif işlem kimliği (PID) kilit dosyası.