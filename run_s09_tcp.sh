#!/bin/bash
# Лабораторна робота 3 (транспортний рівень) — виконання завдань 1–6 для варіанта s09.
# Запуск у терміналі Codespace, у корені репозиторію opism-lab-TCP:
#     sed -i 's/\r$//' run_s09_tcp.sh && bash run_s09_tcp.sh
# Весь вивід зберігається у файл s09_log.txt.

SID=s09
LOG=${LOG:-s09_log.txt}
C="docker compose -f stand/compose.yaml"

cd "$(dirname "$0")"
: > "$LOG"
exec > >(tee -a "$LOG") 2>&1

hdr() { echo; echo "################################################################"; echo "### $*"; echo "################################################################"; }
# Виконати скрипт зі stdin у контейнері s09 як у терміналі ttyd (login shell, /lab/work).
ct() {
  { echo "P='$P'; W=$W; L=$L"
    echo 'cd /lab/work; p(){ echo; echo "root@s09:/lab/work# $*"; eval "$*"; }'; cat; } \
    | $C exec -T $SID bash -c 'cat > /tmp/run.sh'
  $C exec -T $SID bash -l /tmp/run.sh </dev/null
}

hdr "0. Стенд"
date -u
# Інші стенди курсу займають ту саму мережу 10.53.0.0/16.
for p in $(docker compose ls -aq); do [ "$p" = tplab ] || docker compose -p "$p" down; done
python3 gen.py --student $SID --salt opism-2026
bash ./up.sh
CARD=stand/cards/$SID.md
grep -v 'пароль' $CARD
# Параметри варіанта з картки.
P=$(grep 'Порти для діагностики' $CARD | grep -oE '[0-9]{5}' | tr '\n' ' ')
W=$(grep 'Вікно' $CARD | grep -oE '`[0-9]+`' | tr -d '`')
L=$(grep 'Втрати' $CARD | grep -oE '[0-9.]+%')
echo "P=$P W=$W L=$L"
ct <<'EOF'
p 'uname -r'
p 'sysctl net.ipv4.tcp_congestion_control net.ipv4.tcp_syn_linear_timeouts net.ipv4.tcp_syn_retries net.ipv4.tcp_tw_reuse'
p 'echo SRV=$SRV IPERF_PORT=$IPERF_PORT'
EOF

hdr "1.1"
ct <<'EOF'
p 'sysctl net.ipv4.ip_local_port_range'
p 'curl -s --limit-rate 200k -o /dev/null http://$SRV/big.bin &
curl -s --limit-rate 200k -o /dev/null http://$SRV/big.bin &
sleep 1; ss -tn dst 10.53.0.80; kill %1 %2'
EOF

hdr "1.2"
ct <<'EOF'
p "timeout 5 tcpdump -ni eth0 -S -ttt 'host 10.53.0.80 and tcp port 80' > t1.txt 2>/dev/null &
sleep 1
curl -s -o /dev/null -w 'connect=%{time_connect} starttransfer=%{time_starttransfer} total=%{time_total}\n' http://10.53.0.80/small.txt | tee t1c.txt
wait; sed -E 's/, options \[[^]]*\]//' t1.txt"
# Пауза, щоб TIME_WAIT завдання 1 не потрапили в підрахунок завдання 2.
p 'sleep 65'
EOF

hdr "2.1-2.4"
ct <<'EOF'
p 'for i in $(seq 20); do curl -s -o /dev/null http://$SRV/; done'
p "ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l"
p 'for i in $(seq 20); do curl -s -o /dev/null http://$SRV:8080/; done'
p "ss -tan state time-wait '( dport = :8080 )' | tail -n +2 | wc -l"
p "timeout 4 tcpdump -ni eth0 -S 'host 10.53.0.80 and tcp[tcpflags] & (tcp-fin|tcp-rst) != 0' > t2.txt 2>/dev/null &
sleep 1; curl -s -o /dev/null http://\$SRV/; curl -s -o /dev/null http://\$SRV:8080/; wait
sed -E 's/, options \[[^]]*\]//' t2.txt"
p "curl -sv http://\$SRV:8080/ 2>&1 | grep -E '^< |Closing|left intact'"
p "curl -sv http://\$SRV/ 2>&1 | grep -E '^< |Closing|left intact'"
p "ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l"
p 'U=http://$SRV/'
p "curl -s -w '%{num_connects} ' \$(for i in \$(seq 20); do echo \"-o /dev/null \$U\"; done); echo"
p "ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l"
p 'for i in 1 2 3 4 5 6; do
  curl -sS -o /dev/null --local-port 40100-40104 -w "local port %{local_port}\n" http://$SRV/ 2>&1
done'
p "ss -tano state time-wait '( sport >= :40100 and sport <= :40104 )'"
EOF

hdr "2.5"
ct <<'EOF'
p 'sleep 70'
p 'curl -sS -o /dev/null --local-port 40100-40104 -w "local port %{local_port}\n" http://$SRV/ 2>&1'
EOF

hdr "2 (додатково): TIME_WAIT на srv після 20 запитів до 8080"
ct <<'EOF'
p 'for i in $(seq 20); do curl -s -o /dev/null http://$SRV:8080/; done'
EOF
echo; echo "srv# ss -tan state time-wait '( sport = :8080 )' | tail -n +2 | wc -l"
$C exec -T srv bash -c "ss -tan state time-wait '( sport = :8080 )' | tail -n +2 | wc -l" </dev/null

hdr "3.1"
ct <<'EOF'
p 'echo $P'
p "timeout 40 tcpdump -ni eth0 -w t3.pcap 'host 10.53.0.80 and (tcp or icmp)' 2>/dev/null &
sleep 1
for p in \$P; do
  echo \"=== \$p\"
  curl -sS -o /dev/null --connect-timeout 5 -m 8 -d 'order=42' \\
    -w 'connect=%{time_connect} total=%{time_total} code=%{http_code}\n' http://\$SRV:\$p/ 2>&1
done
wait"
EOF

hdr "3.2"
ct <<'EOF'
p "for p in \$P; do
  echo \"=== \$p\"
  tcpdump -r t3.pcap -nn -S -ttt \"tcp port \$p or (icmp and icmp[30:2] = \$p)\" 2>/dev/null \\
    | sed -E 's/, options \[[^]]*\]//'
done"
EOF

hdr "4.1, 4.2"
ct <<'EOF'
p "timeout 4 tcpdump -ni eth0 -S 'host 10.53.0.80 and tcp port 9000 and tcp[tcpflags] & tcp-push != 0' > t4.txt 2>/dev/null &
sleep 1; msg-client tcp; wait
sed -E 's/, options \[[^]]*\]//' t4.txt"
p "timeout 4 tcpdump -ni eth0 'host 10.53.0.80 and udp port 9000' > t4u.txt 2>/dev/null &
sleep 1; msg-client udp; wait
cat t4u.txt"
EOF

hdr "4.3, 4.4"
ct <<'EOF'
p "timeout 5 tcpdump -ni eth0 '(dst host 10.53.0.53 and dst port 53) or (src host 10.53.0.53 and src port 53)' > t4d.txt 2>/dev/null &
sleep 1; dig +short \$SRV; dig +short +tcp \$SRV; wait
echo \"TCP: \$(grep -c Flags t4d.txt)  UDP: \$(grep -v Flags t4d.txt | grep -c IP)\""
p 'cat t4d.txt'
p "timeout 8 tcpdump -ni eth0 -ttt 'host 10.53.0.80 and (udp portrange 5398-5399 or icmp)' > t4i.txt 2>/dev/null &
sleep 1
dig @10.53.0.80 -p 5399 +tries=3 +time=1 \$SRV | grep -E '^;; (comm|no )'
dig @10.53.0.80 -p 5398 +tries=3 +time=1 \$SRV | grep -E '^;; (comm|no )'
wait; cat t4i.txt"
EOF

hdr "5.1-5.3"
ct <<'EOF'
# Прогноз до вимірювання: W*8/RTT, RTT = connect із завдання 1.
awk -v w=$W -F'[= ]' '{rtt=$2; printf "Прогноз: RTT=%.3f мс, W=%d, W*8/RTT=%.2f Мбіт/с\n", rtt*1000, w, w*8/rtt/1e6}' t1c.txt
p "iperf3 -c \$SRV -p \$IPERF_PORT -C cubic -t 8 -w $W > t5w.txt 2>&1 &
sleep 4; tcp-info \$IPERF_PORT; wait
tail -4 t5w.txt"
sleep 2
p "iperf3 -c \$SRV -p \$IPERF_PORT -C cubic -t 8 -w $((2*W)) > t5w2.txt 2>&1 &
sleep 4; tcp-info \$IPERF_PORT; wait
tail -4 t5w2.txt"
sleep 2
p "iperf3 -c \$SRV -p \$IPERF_PORT -C cubic -t 8 > t5auto.txt 2>&1 &
sleep 4; tcp-info \$IPERF_PORT; wait
tail -4 t5auto.txt"
EOF

hdr "6.1"
ct <<'EOF'
p "tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'"
p 'iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6a.txt 2>&1'
p "tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'"
p 'cat t6a.txt'
p 'tc qdisc show dev eth0'
EOF

hdr "6.2"
ct <<'EOF'
p "lab-loss $L"
p "tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'"
p 'iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6b.txt 2>&1'
p "tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'"
p 'cat t6b.txt'
p 'lab-loss 0'
EOF

hdr "КІНЕЦЬ"
date -u
