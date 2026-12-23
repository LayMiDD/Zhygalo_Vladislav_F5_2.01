#!/bin/bash
# Додаткові перевірки до run_s09_tcp.sh: стан стенда, повтор 2.1 і 2.3 з паузою 1 с, три повтори 6.1.
C="docker compose -f stand/compose.yaml"
date -u
python3 check.py --stand stand
$C logs srv 2>&1 | tail -5
cat > /tmp/x.sh <<'EOF'
cd /lab/work; p(){ echo; echo "root@s09:/lab/work# $*"; eval "$*"; }
T="ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l"
p "$T"
p 'for i in $(seq 20); do curl -s -o /dev/null http://$SRV/; done'
p "ss -tan '( dport = :80 )' | tail -n +2 | awk '{print \$1}' | sort | uniq -c"
p "sleep 1; $T"
U=http://$SRV/
p "curl -s -w '%{num_connects} ' \$(for i in \$(seq 20); do echo \"-o /dev/null \$U\"; done); echo"
p "sleep 1; $T"
for n in 1 2 3; do
p "tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'"
p 'iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6r.txt 2>&1 & sleep 5; tcp-info $IPERF_PORT; wait; tail -5 t6r.txt'
done
p "tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'"
EOF
$C exec -T s09 bash -c 'cat > /tmp/x.sh' < /tmp/x.sh
$C exec -T s09 bash -l /tmp/x.sh </dev/null
date -u
