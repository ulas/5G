#!/bin/sh

# OpenWrt 24/7 5G & WAN Stabilite Stres Testi
# Kurulum ve Kaldirma Betigi

uninstall_all() {
    echo "=========================================="
    echo " OpenWrt 5G Stres Testi Kaldiriliyor..."
    echo "=========================================="

    # Cron kaydini temizle ve servisi yenile
    if [ -f /etc/crontabs/root ]; then
        sed -i '/5g-stress-test.sh/d' /etc/crontabs/root
        /etc/init.d/cron restart >/dev/null 2>&1
    fi

    # Calisan surecleri durdur
    killall -9 5g-stress-test.sh uclient-fetch curl 2>/dev/null

    # Tum dosyalari ve kisayollari sil
    rm -f /usr/bin/5g-stress-test.sh \
          /usr/bin/duraklat \
          /usr/bin/devamet \
          /usr/bin/durum \
          /usr/bin/kaldir \
          /tmp/5g-stress.log \
          /tmp/5g-stress.log.tmp \
          /tmp/5g-stress.pid

    echo "[OK] Kaldirma tamamlandi. Tum betikler, kisayollar ve cron kayitlari silindi."
    exit 0
}

# Parametre kontrolu (Kaldirma)
case "$1" in
    uninstall|--uninstall|-u|kaldir|--kaldir)
        uninstall_all
        ;;
esac

echo "=========================================="
echo " OpenWrt 5G Stres Testi Kuruluyor..."
echo "=========================================="

# Aktif WAN arayuzunu otomatik tespit et (Bulunamazsa varsayilan: eth1)
DETECTED_IFACE=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") print $(i+1); exit}')
TARGET_IFACE="${DETECTED_IFACE:-eth1}"
echo "[Bilgi] Izlenecek Ag Arayuzu: $TARGET_IFACE"

# Eski calisan surecleri temizle
killall -9 5g-stress-test.sh uclient-fetch curl 2>/dev/null
rm -f /tmp/5g-stress.pid

# 1. Ana stres testi betigini olustur
cat << EOF > /usr/bin/5g-stress-test.sh
#!/bin/sh
echo \$\$ > /tmp/5g-stress.pid

LOG_FILE="/tmp/5g-stress.log"
URL1="https://fsn1-speed.hetzner.com/1GB.bin"
URL2="https://proof.ovh.net/files/1Gb.dat"
PARALLEL=4
IFACE="$TARGET_IFACE"

echo "[\$(date '+%Y-%m-%d %H:%M:%S')] 5G Stabilite Testi Baslatildi (Arayuz: \$IFACE | Paralel: \$PARALLEL)" >> "\$LOG_FILE"

while true; do
    START_TS=\$(date +%s)
    RX1=\$(cat /sys/class/net/\$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)

    for i in \$(seq 1 \$PARALLEL); do
        (uclient-fetch --no-check-certificate -q -T 20 -O /dev/null "\$URL1" || curl -4 -k -s -L --max-time 20 -o /dev/null "\$URL2") &
    done
    wait

    END_TS=\$(date +%s)
    RX2=\$(cat /sys/class/net/\$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)

    ELAPSED=\$((END_TS - START_TS))
    [ "\$ELAPSED" -lt 1 ] && ELAPSED=1

    DIFF_BYTES=\$((RX2 - RX1))
    REAL_MB=\$((DIFF_BYTES / 1048576))
    SPEED_MBPS=\$(( (DIFF_BYTES * 8) / (ELAPSED * 1000000) ))

    if [ "\$REAL_MB" -lt 15 ]; then
        echo "[\$(date '+%Y-%m-%d %H:%M:%S')] KOPMA/HATA: Veri akisi yok (Inen: \${REAL_MB}MB | Sure: \${ELAPSED}sn), 5sn bekleniyor..." >> "\$LOG_FILE"
        sleep 5
    else
        echo "[\$(date '+%Y-%m-%d %H:%M:%S')] OK | Gercek Inen: \${REAL_MB}MB | Sure: \${ELAPSED}sn | Gercek Hiz: \${SPEED_MBPS} Mbps" >> "\$LOG_FILE"
    fi

    tail -n 200 "\$LOG_FILE" > "\${LOG_FILE}.tmp" && mv "\${LOG_FILE}.tmp" "\$LOG_FILE"
done
EOF

# 2. Yonetim kisayollarini olustur (duraklat, devamet, durum, kaldir)
cat << 'EOF' > /usr/bin/duraklat
#!/bin/sh
sed -i 's/^\* \* \* \* \*.*5g-stress-test.sh/#&/' /etc/crontabs/root 2>/dev/null
/etc/init.d/cron restart >/dev/null 2>&1
killall -9 5g-stress-test.sh uclient-fetch curl 2>/dev/null
rm -f /tmp/5g-stress.pid
echo "5G Stres Testi DURAKLATILDI. Internet tamamen size ayrildi."
EOF

cat << 'EOF' > /usr/bin/devamet
#!/bin/sh
sed -i 's/^#\(\* \* \* \* \*.*5g-stress-test.sh\)/\1/' /etc/crontabs/root 2>/dev/null
/etc/init.d/cron restart >/dev/null 2>&1
if ! [ -f /tmp/5g-stress.pid ] || ! kill -0 $(cat /tmp/5g-stress.pid) 2>/dev/null; then
    /usr/bin/5g-stress-test.sh >/dev/null 2>&1 &
fi
echo "5G Stres Testi BASLATILDI. Arka planda tam hiz devam ediyor."
EOF

cat << EOF > /usr/bin/durum
#!/bin/sh
IFACE="$TARGET_IFACE"
if [ -f /tmp/5g-stress.pid ] && kill -0 \$(cat /tmp/5g-stress.pid) 2>/dev/null; then
    echo "Durum: AKTIF (Calisiyor - PID: \$(cat /tmp/5g-stress.pid))"
else
    echo "Durum: DURAKLATILDI"
fi
RX1=\$(cat /sys/class/net/\$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
sleep 2
RX2=\$(cat /sys/class/net/\$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
awk -v r1=\$RX1 -v r2=\$RX2 'BEGIN{printf "Anlik Hiz ('\$IFACE'): %.2f Mbps\n", (r2-r1)*8/2000000}'
awk '{printf "Toplam Indirilen (Acilistan Beri): %.2f GB (%.2f TB)\n", \$1/1073741824, \$1/1099511627776}' /sys/class/net/\$IFACE/statistics/rx_bytes 2>/dev/null
free -m | awk '/Mem:/{printf "Kullanilabilir Bos RAM: %d MB / %d MB\n", \$7, \$2}'
echo "--- Son Log Kayitlari ---"
tail -n 5 /tmp/5g-stress.log 2>/dev/null
EOF

cat << 'EOF' > /usr/bin/kaldir
#!/bin/sh
sed -i '/5g-stress-test.sh/d' /etc/crontabs/root 2>/dev/null
/etc/init.d/cron restart >/dev/null 2>&1
killall -9 5g-stress-test.sh uclient-fetch curl 2>/dev/null
rm -f /usr/bin/5g-stress-test.sh /usr/bin/duraklat /usr/bin/devamet /usr/bin/durum /tmp/5g-stress.log /tmp/5g-stress.log.tmp /tmp/5g-stress.pid /usr/bin/kaldir
echo "Kaldirma tamamlandi. Tum betikler, kisayollar ve cron kayitlari silindi."
EOF

chmod +x /usr/bin/5g-stress-test.sh /usr/bin/duraklat /usr/bin/devamet /usr/bin/durum /usr/bin/kaldir

# 3. Cron otomatik kurtarma kaydini ekle
mkdir -p /etc/crontabs
touch /etc/crontabs/root
sed -i '/5g-stress-test.sh/d' /etc/crontabs/root
echo '* * * * * [ -f /tmp/5g-stress.pid ] && kill -0 $(cat /tmp/5g-stress.pid) 2>/dev/null || /usr/bin/5g-stress-test.sh >/dev/null 2>&1 &' >> /etc/crontabs/root
/etc/init.d/cron enable >/dev/null 2>&1
/etc/init.d/cron restart >/dev/null 2>&1

# 4. Testi hemen baslat
/usr/bin/5g-stress-test.sh >/dev/null 2>&1 &
sleep 1

echo "[OK] Kurulum tamamlandi ve test arka planda baslatildi!"
echo "Kullanilabilir komutlar: durum | duraklat | devamet | kaldir"