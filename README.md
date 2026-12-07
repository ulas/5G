# OpenWrt 24/7 5G & WAN Stabilite Stres Testi

OpenWrt tabanlı yönlendiricilerde (router) 5G modem veya WAN bağlantısının yüksek trafik altındaki kararlılığını, termal dayanıklılığını ve kopma/yeniden bağlanma tepkilerini test etmek için geliştirilmiş hafif ve otonom bir stres testi aracıdır.

## Öne Çıkan Özellikler
* **Sıfır Disk / RAM Tüketimi:** İndirilen veriler doğrudan `/dev/null` üzerine yönlendirilir; cihazın flash belleğine yazma yapmaz ve düşük RAM'li (256 MB vb.) cihazlarda bellek dolmasına yol açmaz.
* **Gerçek Arayüz Hız Ölçümü:** Tahmini değerler yerine doğrudan çekirdek ağ sayacını (`/sys/class/net/<arayuz>/statistics/rx_bytes`) okuyarak gerçek indirme hızını (Mbps) ve veri hacmini kaydeder.
* **Otonom Kurtarma (Watchdog):** `cron` ve PID kilitleme (`/tmp/5g-stress.pid`) mekanizması sayesinde elektrik kesintisi, cihaz yeniden başlaması veya bağlantı kopması sonrası en geç 60 saniye içinde testi otomatik devam ettirir.
* **Tek Kelimelik Yönetim:** SSH üzerinden `durum`, `duraklat`, `devamet` ve `kaldir` komutlarıyla kolay kontrol sağlar.

---

## Hızlı Kurulum

OpenWrt cihazınıza SSH ile bağlandıktan sonra aşağıdaki tek satırlık komutu çalıştırın:

```sh
uclient-fetch --no-check-certificate -qO- https://raw.githubusercontent.com/ulas/5G/main/install.sh) | sh