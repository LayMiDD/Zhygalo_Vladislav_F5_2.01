# Лабораторна робота 3. Транспортний рівень

| Поле | Значення |
|---|---|
| ПІБ | Жигало Владислав |
| Група | F5-2.01 |
| Ідентифікатор | s09 |
| Дата виконання | 23.12.2026 |
| Середовище | GitHub Codespaces (репозиторій `sergeyscherba/opism-lab-TCP`, `python3 gen.py --student s09 --salt opism-2026`, `./up.sh`) |
| Рядок `tcp_congestion_control` з виводу `up.sh` | `s09        tcp_congestion_control=cubic` |
| Версія ядра | `6.8.0-1073-azure` |

Перевірка стенда. Одразу після запуску `up.sh` показав `FAIL` для `srv`:

```text
FAIL srv: srvd and iptables rules (docker compose -f stand/compose.yaml logs srv)
OK   s09        dns=yes http=yes iperf=yes msg=yes netem=yes
     s09        tcp_congestion_control=cubic
```

`check.py` шукає в журналі `srv` рядок `srvd:`. Ймовірно, через 2 с після старту його ще не було. Повторна перевірка того самого стенда без перезапуску дала `OK`, і всі порти завдання 3 поводилися так, як описано в методичці:

```text
OK   srv: srvd and iptables rules
OK   s09        dns=yes http=yes iperf=yes msg=yes netem=yes
     s09        tcp_congestion_control=cubic
```

Усі завдання виконано скриптом [`run_s09_tcp.sh`](run_s09_tcp.sh) у контейнері `s09` (login shell, каталог `/lab/work`). Повний вивід збережено в [`s09_log.txt`](s09_log.txt) і перенесено сюди без змін. Кроки 2.1, 2.3 і 6.1 додатково повторено скриптом [`extra_s09_tcp.sh`](extra_s09_tcp.sh), його вивід — у [`s09_extra.txt`](s09_extra.txt).

## Параметри варіанта

| Параметр | Значення |
|---|---|
| Ваш вузол (IP) | `10.53.1.1` |
| Порти для діагностики | `20015`, `20019`, `20016`, `20017`, `20012` |
| Порт iperf3 | `5201` |
| Вікно для завдання 5, байт | `65536` |
| Втрати для завдання 6 | `1%` |

Стенд під час роботи не перезапускався: завдання 1–6 виконано за один запуск (08:40–08:44 UTC), додаткові повтори — о 08:48–08:49 UTC на тому самому стенді.

## Завдання 1. Порти і встановлення з'єднання

Вивід кроку 1.1:

```text
root@s09:/lab/work# sysctl net.ipv4.ip_local_port_range
net.ipv4.ip_local_port_range = 32768	60999

root@s09:/lab/work# curl -s --limit-rate 200k -o /dev/null http://$SRV/big.bin &
curl -s --limit-rate 200k -o /dev/null http://$SRV/big.bin &
sleep 1; ss -tn dst 10.53.0.80; kill %1 %2
State Recv-Q Send-Q Local Address:Port  Peer Address:PortProcess
ESTAB 117616 0          10.53.1.1:58858   10.53.0.80:80         
ESTAB 51592  0          10.53.1.1:58850   10.53.0.80:80         
```

| З'єднання | Адреса клієнта | Порт клієнта | Адреса сервера | Порт сервера |
|---|---|---|---|---|
| 1 | `10.53.1.1` | 58858 | `10.53.0.80` | 80 |
| 2 | `10.53.1.1` | 58850 | `10.53.0.80` | 80 |

Вивід кроку 1.2 (`tee t1c.txt` лише зберігає рядок `connect=…` для прогнозу в завданні 5):

```text
root@s09:/lab/work# timeout 5 tcpdump -ni eth0 -S -ttt 'host 10.53.0.80 and tcp port 80' > t1.txt 2>/dev/null &
sleep 1
curl -s -o /dev/null -w 'connect=%{time_connect} starttransfer=%{time_starttransfer} total=%{time_total}\n' http://10.53.0.80/small.txt | tee t1c.txt
wait; sed -E 's/, options \[[^]]*\]//' t1.txt
connect=0.020167 starttransfer=0.040529 total=0.040594
 00:00:00.000000 IP 10.53.1.1.41828 > 10.53.0.80.80: Flags [S], seq 377912582, win 64240, length 0
 00:00:00.000051 IP 10.53.0.80.80 > 10.53.1.1.41828: Flags [S.], seq 1786400266, ack 377912583, win 65160, length 0
 00:00:00.020098 IP 10.53.1.1.41828 > 10.53.0.80.80: Flags [.], ack 1786400267, win 502, length 0
 00:00:00.000007 IP 10.53.1.1.41828 > 10.53.0.80.80: Flags [P.], seq 377912583:377912665, ack 1786400267, win 502, length 82: HTTP: GET /small.txt HTTP/1.1
 00:00:00.000067 IP 10.53.0.80.80 > 10.53.1.1.41828: Flags [.], ack 377912665, win 509, length 0
 00:00:00.000176 IP 10.53.0.80.80 > 10.53.1.1.41828: Flags [P.], seq 1786400267:1786400531, ack 377912665, win 509, length 264: HTTP: HTTP/1.1 200 OK
 00:00:00.020023 IP 10.53.1.1.41828 > 10.53.0.80.80: Flags [.], ack 1786400531, win 501, length 0
 00:00:00.000210 IP 10.53.1.1.41828 > 10.53.0.80.80: Flags [F.], seq 377912665, ack 1786400531, win 501, length 0
 00:00:00.000037 IP 10.53.0.80.80 > 10.53.1.1.41828: Flags [F.], seq 1786400531, ack 377912666, win 509, length 0
 00:00:00.020014 IP 10.53.1.1.41828 > 10.53.0.80.80: Flags [.], ack 1786400532, win 501, length 0
```

Початкові номери послідовності: клієнт 377912582, сервер 1786400266.

| № | Напрям | Прапорці | `seq` (відносний) | `ack` (відносний) | `length` |
|---|---|---|---|---|---|
| 1 | К→С | `[S]` | 0 | — | 0 |
| 2 | С→К | `[S.]` | 0 | 1 | 0 |
| 3 | К→С | `[.]` | — (не виводиться) | 1 | 0 |
| 4 | К→С | `[P.]` | 1:83 | 1 | 82 |
| 5 | С→К | `[.]` | — (не виводиться) | 83 | 0 |
| 6 | С→К | `[P.]` | 1:265 | 83 | 264 |
| 7 | К→С | `[.]` | — (не виводиться) | 265 | 0 |
| 8 | К→С | `[F.]` | 83 | 265 | 0 |
| 9 | С→К | `[F.]` | 265 | 84 | 0 |
| 10 | К→С | `[.]` | — (не виводиться) | 266 | 0 |

| Показник | Значення |
|---|---|
| RTT за значенням `connect`, мс | 20,167 (затримка стенда 20 мс) |
| Інтервал між рядками 1 і 2 дампу, мс | 0,051 |
| `starttransfer`, мс, і скільки це RTT | 40,529 мс ≈ 2 RTT: один на рукостискання, другий на запит і відповідь |
| Хто першим надіслав FIN | клієнт (рядок 8) |

1. **Чому `ack` у другому сегменті більший за `seq` першого на 1?** Прапорець SYN займає один номер послідовності, хоча даних у сегменті немає. `ack` — це номер наступного байта, якого очікує отримувач, тому `ack 377912583` = 377912582 + 1 підтверджує саме SYN. Так само враховується FIN: у рядку 9 `ack` = 84, тобто 83 + 1.

2. **Де `tcpdump` бачить вихідний сегмент?** Уже після черги `netem`, у момент передавання пакета інтерфейсу `eth0`. Ядро створило SYN, 20 мс він чекав у черзі `netem`, і лише потім потрапив у дамп. Відповідь `srv` не затримується, тому SYN-ACK з'являється через 0,051 мс. `curl` починає відлік з виклику `connect()`, тобто до черги, і отримує 20,167 мс. У дампі затримка видна там, де наступний крок за клієнтом: третій рядок має інтервал 20,098 мс, бо ACK теж пройшов через чергу.

3. **Який порт тимчасовий?** Порти клієнта 58858 і 58850: їх обрало ядро з діапазону 32768–60999. Порт 80 — відомий порт сервера. Сервер може мати багато з'єднань з моїм вузлом на порту 80, бо з'єднання визначається четвіркою (адреса клієнта, порт клієнта, адреса сервера, порт сервера). У двох з'єднань кроку 1.1 відрізняється порт клієнта, отже четвірки різні.

## Завдання 2. Закриття з'єднання і стан TIME_WAIT

Вивід кроків 2.1 і 2.2 (останній запит `curl -sv` до порту 80 додано для порівняння з 8080):

```text
root@s09:/lab/work# for i in $(seq 20); do curl -s -o /dev/null http://$SRV/; done

root@s09:/lab/work# ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l
19

root@s09:/lab/work# for i in $(seq 20); do curl -s -o /dev/null http://$SRV:8080/; done

root@s09:/lab/work# ss -tan state time-wait '( dport = :8080 )' | tail -n +2 | wc -l
0

root@s09:/lab/work# timeout 4 tcpdump -ni eth0 -S 'host 10.53.0.80 and tcp[tcpflags] & (tcp-fin|tcp-rst) != 0' > t2.txt 2>/dev/null &
sleep 1; curl -s -o /dev/null http://$SRV/; curl -s -o /dev/null http://$SRV:8080/; wait
sed -E 's/, options \[[^]]*\]//' t2.txt
08:41:32.338014 IP 10.53.1.1.33154 > 10.53.0.80.8080: Flags [F.], seq 3239735592, ack 2133551604, win 502, length 0
08:41:33.412777 IP 10.53.1.1.38478 > 10.53.0.80.80: Flags [F.], seq 4167594848, ack 941018182, win 501, length 0
08:41:33.412819 IP 10.53.0.80.80 > 10.53.1.1.38478: Flags [F.], seq 941018182, ack 4167594849, win 509, length 0
08:41:33.459546 IP 10.53.0.80.8080 > 10.53.1.1.33156: Flags [F.], seq 3232814002, ack 813042608, win 509, length 0
08:41:33.479604 IP 10.53.1.1.33156 > 10.53.0.80.8080: Flags [F.], seq 813042608, ack 3232814003, win 502, length 0


root@s09:/lab/work# curl -sv http://$SRV:8080/ 2>&1 | grep -E '^< |Closing|left intact'
< HTTP/1.0 200 OK
< Content-Type: text/plain
< 
* Closing connection

root@s09:/lab/work# curl -sv http://$SRV/ 2>&1 | grep -E '^< |Closing|left intact'
< HTTP/1.1 200 OK
< Server: nginx/1.24.0 (Ubuntu)
< Date: Wed, 23 Dec 2026 08:41:36 GMT
< Content-Type: text/plain
< Content-Length: 39
< Connection: keep-alive
< 
* Connection #0 to host srv.s09.lab left intact
```

Вивід кроків 2.3–2.5:

```text
root@s09:/lab/work# ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l
21

root@s09:/lab/work# U=http://$SRV/

root@s09:/lab/work# curl -s -w '%{num_connects} ' $(for i in $(seq 20); do echo "-o /dev/null $U"; done); echo
1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 

root@s09:/lab/work# ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l
22

root@s09:/lab/work# for i in 1 2 3 4 5 6; do
  curl -sS -o /dev/null --local-port 40100-40104 -w "local port %{local_port}\n" http://$SRV/ 2>&1
done
local port 40100
local port 40101
local port 40102
local port 40103
local port 40104
curl: (45) bind failed with errno 98: Address already in use
local port 0

root@s09:/lab/work# ss -tano state time-wait '( sport >= :40100 and sport <= :40104 )'
Recv-Q Send-Q Local Address:Port  Peer Address:PortProcess                  
0      0          10.53.1.1:40102   10.53.0.80:80   timer:(timewait,59sec,0)
0      0          10.53.1.1:40100   10.53.0.80:80   timer:(timewait,59sec,0)
0      0          10.53.1.1:40103   10.53.0.80:80   timer:(timewait,59sec,0)
0      0          10.53.1.1:40104   10.53.0.80:80   timer:(timewait,59sec,0)
0      0          10.53.1.1:40101   10.53.0.80:80   timer:(timewait,59sec,0)

root@s09:/lab/work# sleep 70

root@s09:/lab/work# curl -sS -o /dev/null --local-port 40100-40104 -w "local port %{local_port}\n" http://$SRV/ 2>&1
local port 40100
```

Додатково: повтор 2.1 і 2.3 з паузою 1 с перед підрахунком. Одне з'єднання в `TIME_WAIT` на початку залишилося від перевірки стенда `check.py`.

```text
root@s09:/lab/work# ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l
1

root@s09:/lab/work# for i in $(seq 20); do curl -s -o /dev/null http://$SRV/; done

root@s09:/lab/work# ss -tan '( dport = :80 )' | tail -n +2 | awk '{print $1}' | sort | uniq -c
      1 FIN-WAIT-1
     20 TIME-WAIT

root@s09:/lab/work# sleep 1; ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l
21

root@s09:/lab/work# curl -s -w '%{num_connects} ' $(for i in $(seq 20); do echo "-o /dev/null $U"; done); echo
1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 

root@s09:/lab/work# sleep 1; ss -tan state time-wait '( dport = :80 )' | tail -n +2 | wc -l
22
```

Додатково: стан на самому `srv` після 20 запитів до порту 8080 (команду виконано через `docker compose exec srv`):

```text
root@s09:/lab/work# for i in $(seq 20); do curl -s -o /dev/null http://$SRV:8080/; done

srv# ss -tan state time-wait '( sport = :8080 )' | tail -n +2 | wc -l
20
```

| Показник | Порт 80 | Порт 8080 |
|---|---|---|
| Кількість `TIME_WAIT` на вашому вузлі після 20 запитів | 19 одразу; у повторі з паузою 1 с — 20 (з 1 до 21) | 0 |
| Хто першим надіслав FIN | клієнт (`10.53.1.1.38478 > 10.53.0.80.80: Flags [F.]`) | сервер (`10.53.0.80.8080 > 10.53.1.1.33156: Flags [F.]`) |
| Як клієнт визначає кінець відповіді | за заголовком `Content-Length: 39` | за закриттям з'єднання сервером (FIN), бо `Content-Length` немає |

Чому 19, а не 20: `ss` виконано одразу після останнього `curl`. FIN останнього з'єднання ще чекав 20 мс у черзі `netem`. У повторі це видно прямо: `1 FIN-WAIT-1` і `20 TIME-WAIT`, а через секунду всі 21 у `TIME_WAIT`. Перший рядок дампу 2.2 (порт 33154) — такий самий «хвіст» останнього запиту до 8080 з кроку 2.1.

| Показник | Значення |
|---|---|
| `num_connects` для 20 запитів однією командою (крок 2.3) | `1 0 0 0 … 0`: одне нове з'єднання на 20 запитів |
| Приріст `TIME_WAIT` у кроці 2.3 | 1 (з 21 до 22; у повторі з паузою теж з 21 до 22) |
| Помилка шостого запиту в кроці 2.4 | `curl: (45) bind failed with errno 98: Address already in use` |
| Значення таймера `timewait` у кроці 2.4 | `timer:(timewait,59sec,0)` для всіх п'яти портів |
| Результат кроку 2.5 | успіх: `local port 40100` |

1. **Чому після запитів до 8080 на моєму вузлі немає `TIME_WAIT`?** `TIME_WAIT` залишається на стороні, яка першою надіслала FIN. На порту 8080 це сервер: відповідь HTTP/1.0 без `Content-Length` закінчується закриттям з'єднання. Тому ці з'єднання перебувають у `TIME_WAIT` на `srv`, що підтверджує додаткова перевірка: `20`.

2. **Чому тексти помилок різні?** Причина однакова: вільних локальних портів для цієї адреси і порту сервера немає, бо всі вони в `TIME_WAIT`. Різниця в тому, хто обирає порт. У кроці 2.4 порт обирає програма: `curl` викликає `bind()` для кожного порту з 40100–40104, порт зайнятий, і `bind()` повертає `EADDRINUSE` (errno 98, `Address already in use`). У ситуації 2 порт обирає ядро під час `connect()`. Воно перебирає весь діапазон, не знаходить вільного і повертає `EADDRNOTAVAIL` (`Cannot assign requested address`).

3. **Найбільша стала частота нових з'єднань.** У діапазоні 60999 − 32768 + 1 = 28232 порти. Кожен порт після закриття зайнятий 60 с. Отже, 28232 / 60 ≈ **470 з'єднань за секунду** до однієї адреси й порту сервера. Повторне використання `TIME_WAIT` тут не допомагає: `net.ipv4.tcp_tw_reuse = 2` дозволяє його лише для loopback.

4. **Що зміниться з одним `curl`?** Обмеження діє на частоту нових з'єднань, а не запитів. У кроці 2.3 20 запитів використали одне з'єднання і один порт, тому за такого самого режиму межа становитиме 470 × 20 ≈ 9400 запитів за секунду. Що більше запитів на з'єднання, то вона вища. На практиці швидкість тоді обмежать RTT (послідовні запити чекають по одному RTT) і сервер, а не порти.

## Завдання 3. Діагностика відмов

Вивід кроку 3.1:

```text
root@s09:/lab/work# echo $P
20015 20019 20016 20017 20012

root@s09:/lab/work# timeout 40 tcpdump -ni eth0 -w t3.pcap 'host 10.53.0.80 and (tcp or icmp)' 2>/dev/null &
sleep 1
for p in $P; do
  echo "=== $p"
  curl -sS -o /dev/null --connect-timeout 5 -m 8 -d 'order=42' \
    -w 'connect=%{time_connect} total=%{time_total} code=%{http_code}\n' http://$SRV:$p/ 2>&1
done
wait
=== 20015
curl: (28) Operation timed out after 8002 milliseconds with 0 bytes received
connect=0.040659 total=8.002257 code=000
=== 20019
curl: (28) Failed to connect to srv.s09.lab port 20019 after 5002 ms: Timeout was reached
connect=0.000000 total=5.002517 code=000
=== 20016
curl: (7) Failed to connect to srv.s09.lab port 20016 after 40 ms: Couldn't connect to server
connect=0.000000 total=0.040566 code=000
=== 20017
curl: (56) Recv failure: Connection reset by peer
connect=0.040593 total=0.061063 code=000
=== 20012
connect=0.040557 total=0.061544 code=200
```

Вивід кроку 3.2:

```text
root@s09:/lab/work# for p in $P; do
  echo "=== $p"
  tcpdump -r t3.pcap -nn -S -ttt "tcp port $p or (icmp and icmp[30:2] = $p)" 2>/dev/null \
    | sed -E 's/, options \[[^]]*\]//'
done
=== 20015
 00:00:00.000000 IP 10.53.1.1.46746 > 10.53.0.80.20015: Flags [S], seq 4291491825, win 64240, length 0
 00:00:00.000045 IP 10.53.0.80.20015 > 10.53.1.1.46746: Flags [S.], seq 3751628545, ack 4291491826, win 65160, length 0
 00:00:00.020028 IP 10.53.1.1.46746 > 10.53.0.80.20015: Flags [.], ack 3751628546, win 502, length 0
 00:00:00.000050 IP 10.53.1.1.46746 > 10.53.0.80.20015: Flags [P.], seq 4291491826:4291491983, ack 3751628546, win 502, length 157
 00:00:00.000015 IP 10.53.0.80.20015 > 10.53.1.1.46746: Flags [.], ack 4291491983, win 508, length 0
 00:00:07.961569 IP 10.53.1.1.46746 > 10.53.0.80.20015: Flags [F.], seq 4291491983, ack 3751628546, win 502, length 0
 00:00:00.040865 IP 10.53.0.80.20015 > 10.53.1.1.46746: Flags [.], ack 4291491984, win 508, length 0
=== 20019
 00:00:00.000000 IP 10.53.1.1.50876 > 10.53.0.80.20019: Flags [S], seq 2550810714, win 64240, length 0
 00:00:01.048872 IP 10.53.1.1.50876 > 10.53.0.80.20019: Flags [S], seq 2550810714, win 64240, length 0
 00:00:01.023753 IP 10.53.1.1.50876 > 10.53.0.80.20019: Flags [S], seq 2550810714, win 64240, length 0
 00:00:01.023997 IP 10.53.1.1.50876 > 10.53.0.80.20019: Flags [S], seq 2550810714, win 64240, length 0
 00:00:01.023997 IP 10.53.1.1.50876 > 10.53.0.80.20019: Flags [S], seq 2550810714, win 64240, length 0
=== 20016
 00:00:00.000000 IP 10.53.1.1.45096 > 10.53.0.80.20016: Flags [S], seq 3904120231, win 64240, length 0
 00:00:00.000032 IP 10.53.0.80.20016 > 10.53.1.1.45096: Flags [R.], seq 0, ack 3904120232, win 0, length 0
=== 20017
 00:00:00.000000 IP 10.53.1.1.51410 > 10.53.0.80.20017: Flags [S], seq 3011070813, win 64240, length 0
 00:00:00.000041 IP 10.53.0.80.20017 > 10.53.1.1.51410: Flags [S.], seq 370601435, ack 3011070814, win 65160, length 0
 00:00:00.020024 IP 10.53.1.1.51410 > 10.53.0.80.20017: Flags [.], ack 370601436, win 502, length 0
 00:00:00.000046 IP 10.53.1.1.51410 > 10.53.0.80.20017: Flags [P.], seq 3011070814:3011070971, ack 370601436, win 502, length 157
 00:00:00.000013 IP 10.53.0.80.20017 > 10.53.1.1.51410: Flags [.], ack 3011070971, win 508, length 0
 00:00:00.000366 IP 10.53.0.80.20017 > 10.53.1.1.51410: Flags [R.], seq 370601436, ack 3011070971, win 508, length 0
=== 20012
 00:00:00.000000 IP 10.53.1.1.47116 > 10.53.0.80.20012: Flags [S], seq 4097222930, win 64240, length 0
 00:00:00.000035 IP 10.53.0.80.20012 > 10.53.1.1.47116: Flags [S.], seq 3410690998, ack 4097222931, win 65160, length 0
 00:00:00.020032 IP 10.53.1.1.47116 > 10.53.0.80.20012: Flags [.], ack 3410690999, win 502, length 0
 00:00:00.000376 IP 10.53.1.1.47116 > 10.53.0.80.20012: Flags [P.], seq 4097222931:4097223088, ack 3410690999, win 502, length 157
 00:00:00.000032 IP 10.53.0.80.20012 > 10.53.1.1.47116: Flags [.], ack 4097223088, win 508, length 0
 00:00:00.000097 IP 10.53.0.80.20012 > 10.53.1.1.47116: Flags [P.], seq 3410690999:3410691067, ack 4097223088, win 508, length 68
 00:00:00.000075 IP 10.53.0.80.20012 > 10.53.1.1.47116: Flags [F.], seq 3410691067, ack 4097223088, win 508, length 0
 00:00:00.019947 IP 10.53.1.1.47116 > 10.53.0.80.20012: Flags [.], ack 3410691067, win 502, length 0
 00:00:00.000546 IP 10.53.1.1.47116 > 10.53.0.80.20012: Flags [F.], seq 4097223088, ack 3410691068, win 502, length 0
 00:00:00.000037 IP 10.53.0.80.20012 > 10.53.1.1.47116: Flags [.], ack 4097223089, win 508, length 0
```

| Порт | Помилка `curl` | `connect`, мс | `total`, мс | Що видно в дампі | Спосіб поведінки | Що перевіряти власнику сервісу |
|---|---|---|---|---|---|---|
| 20015 | `(28) Operation timed out after 8002 milliseconds with 0 bytes received` | 40,659 | 8002,257 | рукостискання, запит 157 байтів підтверджено (`ack 4291491983`), даних від сервера немає, через 8 с клієнт надсилає FIN | сервер приймає з'єднання, але не читає запит і не відповідає | процес сервера: чи не завис, чи не вичерпано робочі потоки, чи не чекає він на базу або інший сервіс |
| 20019 | `(28) Failed to connect … after 5002 ms: Timeout was reached` | 0 (не встановлено) | 5002,517 | п'ять SYN з тим самим `seq`, жодної відповіді | пакети відкидаються без відповіді | правила фільтрації (DROP) на вузлі та на шляху до нього, групи безпеки, адресу і маршрут |
| 20016 | `(7) Failed to connect … after 40 ms: Couldn't connect to server` | 0 (не встановлено) | 40,566 | на SYN одразу приходить `[R.]` від `10.53.0.80.20016` | порт ніхто не прослуховує | чи запущено сервіс, на якому порту і якій адресі він слухає (`ss -tlnp`) |
| 20017 | `(56) Recv failure: Connection reset by peer` | 40,593 | 61,063 | рукостискання, запит підтверджено, через 0,366 мс сервер надсилає `[R.]` | сервер скасовує з'єднання після отримання запиту | журнал застосунку: аварійне завершення, обробку цього запиту, обмеження або проксі, що розриває з'єднання |
| 20012 | немає, `code=200` | 40,557 | 61,544 | рукостискання, запит, відповідь 68 байтів, закриття через FIN з обох боків | порт працює | нічого |

`connect` тут ≈ 40 мс, а не 20, бо запит іде за іменем: ще один RTT займає пошук імені в резолвері.

1. **Хто відхилив з'єднання на порту з `Couldn't connect to server`?** Такий порт у мене один — 20016. Відмовило ядро вузла `srv` сегментом RST: `10.53.0.80.20016 > 10.53.1.1.45096: Flags [R.], seq 0, ack 3904120232`. `ack` дорівнює номеру мого SYN + 1, отже це відповідь саме на нього. За другого способу, відхилення повідомленням ICMP, після SYN у дампі був би не сегмент TCP, а рядок на зразок `IP 10.53.0.80 > 10.53.1.1: ICMP 10.53.0.80 tcp port … unreachable`. Його надсилає правило фільтрації (REJECT), причому адресою відправника може бути й проміжний маршрутизатор. `curl` в обох випадках швидко повертає код 7, тому розрізнити їх можна лише за дампом.

2. **Чим відрізняються два порти з кодом 28?** Для 20015 `connect=0.040659`: з'єднання встановлено, у дампі є повне рукостискання і підтверджений запит. Час вийшов на очікуванні відповіді (`-m 8`). Для 20019 `connect=0.000000`: з'єднання не встановлено, у дампі лише повторні SYN, спрацював `--connect-timeout 5`. Отже, для 20015 мережа і порт справні, причину слід шукати в застосунку. Для 20019 до застосунку справа не дійшла: перевіряти треба фільтрацію, маршрут і сам вузол.

3. **Чи отримав `srv` тіло `order=42` на порту 20015?** Так, вузол отримав. Запит разом з тілом займає байти 4291491826–4291491982 (157 байтів), і сервер підтвердив їх усі:

   ```text
    00:00:00.000015 IP 10.53.0.80.20015 > 10.53.1.1.46746: Flags [.], ack 4291491983, win 508, length 0
   ```

   Висновку, що замовлення оброблено, зробити не можна. ACK надсилає ядро, коли дані потрапили в буфер сокета. Він не означає, що програма їх прочитала, а тим більше обробила. Підтвердженням обробки може бути лише відповідь застосунку.

4. **На якому етапі надійшов RST на порту 20017?** Після рукостискання і після того, як сервер підтвердив увесь запит (`ack 3011070971`), але до відповіді: `10.53.0.80.20017 > 10.53.1.1.51410: Flags [R.]` через 0,366 мс. Про виконання запиту клієнт не може сказати нічого певного: сервер міг розірвати з'єднання як до обробки, так і після неї. Повторювати такий POST безпечно лише тоді, коли операція ідемпотентна, наприклад має унікальний ідентифікатор замовлення.

5. **Скільки SYN надіслано на порт 20019?** П'ять: перший і чотири повтори з інтервалами 1,049, 1,024, 1,024 і 1,024 с. Початковий тайм-аут повтору SYN дорівнює 1 с. У старіших ядрах він щоразу подвоювався б (1, 2, 4 с…). У ядрі 6.8 діє параметр `net.ipv4.tcp_syn_linear_timeouts = 4` (з'явився у 6.5): перші чотири повтори йдуть з однаковим інтервалом ≈1 с, і лише потім починається подвоєння. До нього не дійшло, бо `curl` припинив спроби через 5 с.

## Завдання 4. Потік байтів і дейтаграми

Вивід кроків 4.1 і 4.2:

```text
root@s09:/lab/work# timeout 4 tcpdump -ni eth0 -S 'host 10.53.0.80 and tcp port 9000 and tcp[tcpflags] & tcp-push != 0' > t4.txt 2>/dev/null &
sleep 1; msg-client tcp; wait
sed -E 's/, options \[[^]]*\]//' t4.txt
connected from port 58968; waiting 0.5 s before reading
recv #1: 23 bytes: 1:GOLF;2:OSCAR;3:TANGO;
connection closed by server; recv() calls with data: 1
08:43:31.344490 IP 10.53.0.80.9000 > 10.53.1.1.58968: Flags [P.], seq 2096318731:2096318738, ack 4090195751, win 510, length 7
08:43:31.364660 IP 10.53.0.80.9000 > 10.53.1.1.58968: Flags [P.], seq 2096318738:2096318746, ack 4090195751, win 510, length 8
08:43:31.385126 IP 10.53.0.80.9000 > 10.53.1.1.58968: Flags [P.], seq 2096318746:2096318754, ack 4090195751, win 510, length 8


root@s09:/lab/work# timeout 4 tcpdump -ni eth0 'host 10.53.0.80 and udp port 9000' > t4u.txt 2>/dev/null &
sleep 1; msg-client udp; wait
cat t4u.txt
sent 1 datagram from port 47592; waiting 0.5 s before reading
recvfrom #1: 7 bytes: 1:GOLF;
recvfrom #2: 8 bytes: 2:OSCAR;
recvfrom #3: 8 bytes: 3:TANGO;
no more datagrams for 2 s; recvfrom() calls with data: 3
08:43:35.336420 IP 10.53.1.1.47592 > 10.53.0.80.9000: UDP, length 5
08:43:35.336580 IP 10.53.0.80.9000 > 10.53.1.1.47592: UDP, length 7
08:43:35.336593 IP 10.53.0.80.9000 > 10.53.1.1.47592: UDP, length 8
08:43:35.336599 IP 10.53.0.80.9000 > 10.53.1.1.47592: UDP, length 8
```

Вивід кроків 4.3 і 4.4 (додатково виведено сам дамп `t4d.txt`):

```text
root@s09:/lab/work# timeout 5 tcpdump -ni eth0 '(dst host 10.53.0.53 and dst port 53) or (src host 10.53.0.53 and src port 53)' > t4d.txt 2>/dev/null &
sleep 1; dig +short $SRV; dig +short +tcp $SRV; wait
echo "TCP: $(grep -c Flags t4d.txt)  UDP: $(grep -v Flags t4d.txt | grep -c IP)"
10.53.0.80
10.53.0.80
TCP: 10  UDP: 2

root@s09:/lab/work# cat t4d.txt
08:43:39.583607 IP 10.53.1.1.40753 > 10.53.0.53.53: 55958+ [1au] A? srv.s09.lab. (52)
08:43:39.583692 IP 10.53.0.53.53 > 10.53.1.1.40753: 55958 1/0/1 A 10.53.0.80 (56)
08:43:39.622897 IP 10.53.1.1.41359 > 10.53.0.53.53: Flags [S], seq 28147007, win 64660, options [mss 1220,sackOK,TS val 2641561007 ecr 0,nop,wscale 7], length 0
08:43:39.622941 IP 10.53.0.53.53 > 10.53.1.1.41359: Flags [S.], seq 1188475642, ack 28147008, win 65160, options [mss 1460,sackOK,TS val 4091430315 ecr 2641561007,nop,wscale 7], length 0
08:43:39.642964 IP 10.53.1.1.41359 > 10.53.0.53.53: Flags [.], ack 1, win 506, options [nop,nop,TS val 2641561027 ecr 4091430315], length 0
08:43:39.643014 IP 10.53.1.1.41359 > 10.53.0.53.53: Flags [P.], seq 1:55, ack 1, win 506, options [nop,nop,TS val 2641561027 ecr 4091430315], length 54 29518+ [1au] A? srv.s09.lab. (52)
08:43:39.643026 IP 10.53.0.53.53 > 10.53.1.1.41359: Flags [.], ack 55, win 509, options [nop,nop,TS val 4091430335 ecr 2641561027], length 0
08:43:39.643083 IP 10.53.0.53.53 > 10.53.1.1.41359: Flags [P.], seq 1:59, ack 55, win 509, options [nop,nop,TS val 4091430335 ecr 2641561027], length 58 29518 1/0/1 A 10.53.0.80 (56)
08:43:39.663104 IP 10.53.1.1.41359 > 10.53.0.53.53: Flags [.], ack 59, win 506, options [nop,nop,TS val 2641561047 ecr 4091430335], length 0
08:43:39.663220 IP 10.53.1.1.41359 > 10.53.0.53.53: Flags [F.], seq 55, ack 59, win 506, options [nop,nop,TS val 2641561047 ecr 4091430335], length 0
08:43:39.663260 IP 10.53.0.53.53 > 10.53.1.1.41359: Flags [F.], seq 59, ack 56, win 509, options [nop,nop,TS val 4091430355 ecr 2641561047], length 0
08:43:39.683276 IP 10.53.1.1.41359 > 10.53.0.53.53: Flags [.], ack 60, win 506, options [nop,nop,TS val 2641561067 ecr 4091430355], length 0


root@s09:/lab/work# timeout 8 tcpdump -ni eth0 -ttt 'host 10.53.0.80 and (udp portrange 5398-5399 or icmp)' > t4i.txt 2>/dev/null &
sleep 1
dig @10.53.0.80 -p 5399 +tries=3 +time=1 $SRV | grep -E '^;; (comm|no )'
dig @10.53.0.80 -p 5398 +tries=3 +time=1 $SRV | grep -E '^;; (comm|no )'
wait; cat t4i.txt
;; communications error to 10.53.0.80#5399: connection refused
;; communications error to 10.53.0.80#5399: connection refused
;; communications error to 10.53.0.80#5399: connection refused
;; no servers could be reached
;; communications error to 10.53.0.80#5398: timed out
;; communications error to 10.53.0.80#5398: timed out
;; communications error to 10.53.0.80#5398: timed out
;; no servers could be reached
 00:00:00.000000 IP 10.53.1.1.48825 > 10.53.0.80.5399: UDP, length 52
 00:00:00.000070 IP 10.53.0.80 > 10.53.1.1: ICMP 10.53.0.80 udp port 5399 unreachable, length 88
 00:00:00.020211 IP 10.53.1.1.45318 > 10.53.0.80.5399: UDP, length 52
 00:00:00.000040 IP 10.53.0.80 > 10.53.1.1: ICMP 10.53.0.80 udp port 5399 unreachable, length 88
 00:00:00.020090 IP 10.53.1.1.36328 > 10.53.0.80.5399: UDP, length 52
 00:00:00.000050 IP 10.53.0.80 > 10.53.1.1: ICMP 10.53.0.80 udp port 5399 unreachable, length 88
 00:00:00.041417 IP 10.53.1.1.50656 > 10.53.0.80.5398: UDP, length 52
 00:00:01.000322 IP 10.53.1.1.37670 > 10.53.0.80.5398: UDP, length 52
 00:00:01.001101 IP 10.53.1.1.59588 > 10.53.0.80.5398: UDP, length 52
```

| Показник | TCP | UDP |
|---|---|---|
| Кількість повідомлень, надісланих сервером | 3 | 3 |
| Кількість сегментів або дейтаграм з даними в дампі | 3 (7, 8 і 8 байтів) | 3 від сервера (7, 8 і 8 байтів) і 1 запит клієнта (5 байтів) |
| Кількість викликів читання з даними на клієнті | 1 (23 байти) | 3 |
| Пакетів для одного запиту DNS (крок 4.3) | 10 | 2 |

| Порт UDP | Що відповів сервер (за дампом) | Повідомлення `dig` | Хто виконав повторні спроби |
|---|---|---|---|
| 5399 | на кожну дейтаграму `ICMP 10.53.0.80 udp port 5399 unreachable` | `communications error to 10.53.0.80#5399: connection refused` (3 рази) | `dig`: три дейтаграми з різних портів 48825, 45318, 36328 |
| 5398 | нічого | `communications error to 10.53.0.80#5398: timed out` (3 рази) | `dig`: три дейтаграми з портів 50656, 37670, 59588 з інтервалом 1 с |

1. **Де повідомлення об'єдналися?** У буфері приймання сокета на моєму вузлі. Три сегменти надійшли за ≈40 мс, а клієнт почав читати через 0,5 с, тому один `recv(4096)` повернув усе накопичене: `23 bytes: 1:GOLF;2:OSCAR;3:TANGO;` (7 + 8 + 8). TCP передає потік байтів і меж між викликами `send` не зберігає. Без символу `;` межі має задавати протокол застосунку: довжина перед кожним повідомленням або повідомлення фіксованого розміру. Клієнт читає байти в буфер і виділяє повідомлення сам.

2. **Чому через UDP вийшло три результати?** Кожен `sendto` створює окрему дейтаграму, і ядро зберігає її в черзі сокета як окремий елемент. Один `recvfrom` повертає рівно одну дейтаграму, навіть якщо в черзі їх кілька. Тому пауза 0,5 с нічого не змінила.

3. **Чому DNS через TCP потребує 10 пакетів?** Самих даних два пакети, як і в UDP: запит і відповідь. Решта — службові: 3 на встановлення (SYN, SYN-ACK, ACK), 3 на закриття (FIN, FIN, ACK) і 2 підтвердження даних. Отже, на встановлення і закриття припадає 6 з 10. За часом це теж дорожче: обмін UDP — один RTT, TCP — два (рукостискання і запит).

4. **Чому `connection refused`, якщо з'єднання UDP немає?** Ядро `srv` не знайшло сокета на порту 5399 і надіслало ICMP Port Unreachable. У ньому є заголовок моєї дейтаграми, за яким ядро мого вузла знайшло сокет `dig` і повернуло програмі помилку `ECONNREFUSED`. Текст `connection refused` — лише назва цього коду помилки. Відмінність від завдання 3: там відмову повідомив сам TCP сегментом RST, а UDP власного засобу відмови не має, тому використовується окремий протокол ICMP. Якщо ICMP відфільтровано, відмова виглядатиме як тайм-аут, як на порту 5398.

## Завдання 5. Вікно і RTT

**Прогноз** (обчислено скриптом до вимірювання, перший рядок виводу нижче). RTT із завдання 1: 20,167 мс. Найбільша швидкість для вікна `<W>`: 26,0 Мбіт/с. Розрахунок: 65536 × 8 / 0,020167 = 25 997 322 біт/с ≈ 26,0 Мбіт/с.

Вивід кроків 5.2 і 5.3:

```text
Прогноз: RTT=20.167 мс, W=65536, W*8/RTT=26.00 Мбіт/с

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 8 -w 65536 > t5w.txt 2>&1 &
sleep 4; tcp-info $IPERF_PORT; wait
tail -4 t5w.txt
10.53.1.1:38164 -> 10.53.0.80:5201 cubic  rtt:20.036/0.008 cwnd:146 bytes_acked:16615642 rwnd_limited:2747ms(71.2%) sndbuf_limited:1022ms(26.5%) snd_wnd:95530
10.53.1.1:38156 -> 10.53.0.80:5201 cubic  rtt:20.074/5.665 cwnd:10 bytes_acked:201 snd_wnd:65024
[  5]   0.00-8.00   sec  33.5 MBytes  35.1 Mbits/sec    0             sender
[  5]   0.00-8.02   sec  33.4 MBytes  34.9 Mbits/sec                  receiver

iperf Done.

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 8 -w 131072 > t5w2.txt 2>&1 &
sleep 4; tcp-info $IPERF_PORT; wait
tail -4 t5w2.txt
10.53.1.1:42838 -> 10.53.0.80:5201 cubic  rtt:20.053/5.65 cwnd:10 bytes_acked:202 snd_wnd:65024
10.53.1.1:42848 -> 10.53.0.80:5201 cubic  rtt:20.073/0.035 cwnd:305 bytes_acked:31778002 rwnd_limited:3703ms(95.4%) sndbuf_limited:60ms(1.5%) snd_wnd:150756
[  5]   0.00-8.00   sec  63.4 MBytes  66.4 Mbits/sec    0             sender
[  5]   0.00-8.02   sec  63.4 MBytes  66.3 Mbits/sec                  receiver

iperf Done.

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 8 > t5auto.txt 2>&1 &
sleep 4; tcp-info $IPERF_PORT; wait
tail -4 t5auto.txt
10.53.1.1:40880 -> 10.53.0.80:5201 cubic  rtt:20.056/0.005 cwnd:5945 bytes_acked:551258862 rwnd_limited:1905ms(49.1%) sndbuf_limited:30ms(0.8%) snd_wnd:4443776
10.53.1.1:40866 -> 10.53.0.80:5201 cubic  rtt:20.051/5.644 cwnd:10 bytes_acked:186 snd_wnd:65024
[  5]   0.00-8.00   sec  1.25 GBytes  1.35 Gbits/sec    0             sender
[  5]   0.00-8.02   sec  1.25 GBytes  1.34 Gbits/sec                  receiver

iperf Done.
```

| Вимірювання | Ключ `-w` | `snd_wnd`, байт | `rtt`, мс | `snd_wnd × 8 / rtt`, Мбіт/с | Виміряно `iperf3`, Мбіт/с | `rwnd_limited` |
|---|---|---|---|---|---|---|
| 5.2 | 65536 | 95530 | 20,036 | 38,1 | 35,1 | 2747 мс (71,2 %) |
| 5.3 | 131072 (2 × `<W>`) | 150756 | 20,073 | 60,1 | 66,4 | 3703 мс (95,4 %) |
| 5.3 | без ключа | 4443776 | 20,056 | 1772,5 | 1350 | 1905 мс (49,1 %) |

Прогноз 26,0 Мбіт/с виявився заниженим: виміряно 35,1. Причина в тому, що справжнє вікно більше за значення `-w` (питання 1).

1. **Чому `snd_wnd` не дорівнює `-w`?** Ключ `-w` задає розмір буфера сокета, а не вікно. Linux подвоює це значення, бо в буфері зберігаються ще й службові структури: 65536 → 131072 байти. Оголошене вікно — це лише частина буфера, відведена під дані: 95530 із 131072 (73 %) і 150756 із 262144 (58 %). Для розрахунку потрібне саме `snd_wnd`, бо це вікно, яке оголосив отримувач: більше непідтверджених даних відправник надіслати не може.

2. **Що означає `rwnd_limited`?** Це час, протягом якого відправник мав дані, але чекав, бо вичерпав вікно отримувача. З `-w` вікно мале (0,1–0,15 МБ), тож відправник надсилає його за частку RTT і далі чекає ACK: 71,2 % і 95,4 %. У вимірюванні 5.2 до цього додається ще `sndbuf_limited` 26,5 %, бо буфер відправника теж обмежено. Без ключа ядро саме збільшує буфер, вікно зростає до 4,4 МБ, і частка падає до 49,1 % (у трьох повторах завдання 6.1 — 25,8–32,2 %). Різниця помітна, але не до нуля: на такій швидкості вікно 4,4 МБ теж частково обмежує передавання.

3. **Чи більше `rtt` без ключа `-w`?** У моєму вимірюванні — ні: 20,056 мс проти 20,167 мс за `connect` у завданні 1 (в останнє входить ще робота самого `curl`). Додаткова затримка з'являється, коли даних у дорозі більше, ніж пропускає канал, і надлишок стоїть у черзі. На цьому стенді `netem` лише затримує пакети і не обмежує швидкість, а відправника стримує вікно, тому помітної черги не виникло. Слабкий ефект видно лише в повторах завдання 6.1: 20,103–20,137 мс, тобто близько 0,1 мс понад 20,0.

4. **Мінімальне вікно для 1 Гбіт/с.** Вікно = швидкість × RTT. За мого RTT: 10⁹ × 0,020167 / 8 = 2 520 875 байтів ≈ **2,5 МБ**. За RTT 150 мс: 10⁹ × 0,150 / 8 = 18 750 000 байтів ≈ **18,75 МБ**, тобто в 7,4 раза більше.

## Завдання 6. Втрати і перевантаження

Вивід кроку 6.1:

```text
root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 1655215744 bytes 1094766 pkt (dropped 0, overlimits 0 requeues 0) 

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6a.txt 2>&1

root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 3622744843 bytes 2394673 pkt (dropped 0, overlimits 0 requeues 0) 

root@s09:/lab/work# cat t6a.txt
Connecting to host srv.s09.lab, port 5201
[  5] local 10.53.1.1 port 35200 connected to 10.53.0.80 port 5201
[ ID] Interval           Transfer     Bitrate         Retr  Cwnd
[  5]   0.00-1.00   sec   142 MBytes  1.19 Gbits/sec    0   7.99 MBytes       
[  5]   1.00-2.00   sec   186 MBytes  1.56 Gbits/sec    0   8.24 MBytes       
[  5]   2.00-3.00   sec   187 MBytes  1.57 Gbits/sec    0   8.24 MBytes       
[  5]   3.00-4.00   sec   180 MBytes  1.51 Gbits/sec    0   8.24 MBytes       
[  5]   4.00-5.00   sec   182 MBytes  1.53 Gbits/sec    0   8.24 MBytes       
[  5]   5.00-6.00   sec   186 MBytes  1.56 Gbits/sec    0   8.24 MBytes       
[  5]   6.00-7.00   sec   184 MBytes  1.54 Gbits/sec    0   8.24 MBytes       
[  5]   7.00-8.00   sec   183 MBytes  1.54 Gbits/sec    0   8.24 MBytes       
[  5]   8.00-9.00   sec   186 MBytes  1.56 Gbits/sec    0   8.24 MBytes       
[  5]   9.00-10.00  sec   179 MBytes  1.50 Gbits/sec    0   8.24 MBytes       
- - - - - - - - - - - - - - - - - - - - - - - - -
[ ID] Interval           Transfer     Bitrate         Retr
[  5]   0.00-10.00  sec  1.75 GBytes  1.51 Gbits/sec    0             sender
[  5]   0.00-10.02  sec  1.75 GBytes  1.50 Gbits/sec                  receiver

iperf Done.

root@s09:/lab/work# tc qdisc show dev eth0
qdisc netem 8001: root refcnt 3 limit 1000 delay 20ms
```

Додатково: три повтори кроку 6.1. Початкове значення `dropped 41` залишилося від кроку 6.2.

```text
root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 3817648199 bytes 2523680 pkt (dropped 41, overlimits 0 requeues 0) 

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6r.txt 2>&1 & sleep 5; tcp-info $IPERF_PORT; wait; tail -5 t6r.txt
10.53.1.1:56546 -> 10.53.0.80:5201 cubic  rtt:20.056/5.645 cwnd:10 bytes_acked:187 snd_wnd:65024
10.53.1.1:56552 -> 10.53.0.80:5201 cubic  rtt:20.114/0.024 cwnd:5937 bytes_acked:892796446 rwnd_limited:1446ms(29.6%) sndbuf_limited:98ms(2.0%) snd_wnd:3824256
[ ID] Interval           Transfer     Bitrate         Retr
[  5]   0.00-10.00  sec  1.74 GBytes  1.49 Gbits/sec    0             sender
[  5]   0.00-10.02  sec  1.74 GBytes  1.49 Gbits/sec                  receiver

iperf Done.

root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 5769484130 bytes 3813218 pkt (dropped 41, overlimits 0 requeues 0) 

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6r.txt 2>&1 & sleep 5; tcp-info $IPERF_PORT; wait; tail -5 t6r.txt
10.53.1.1:52572 -> 10.53.0.80:5201 cubic  rtt:20.038/5.639 cwnd:10 bytes_acked:187 snd_wnd:65024
10.53.1.1:52580 -> 10.53.0.80:5201 cubic  rtt:20.103/0.059 cwnd:5811 bytes_acked:896597534 rwnd_limited:1261ms(25.8%) sndbuf_limited:141ms(2.9%) snd_wnd:4669056
[ ID] Interval           Transfer     Bitrate         Retr
[  5]   0.00-10.00  sec  1.76 GBytes  1.51 Gbits/sec    0             sender
[  5]   0.00-10.02  sec  1.76 GBytes  1.51 Gbits/sec                  receiver

iperf Done.

root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 7744343592 bytes 5117965 pkt (dropped 41, overlimits 0 requeues 0) 

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6r.txt 2>&1 & sleep 5; tcp-info $IPERF_PORT; wait; tail -5 t6r.txt
10.53.1.1:56512 -> 10.53.0.80:5201 cubic  rtt:20.036/5.638 cwnd:10 bytes_acked:187 snd_wnd:65024
10.53.1.1:56524 -> 10.53.0.80:5201 cubic  rtt:20.137/0.126 cwnd:5809 bytes_acked:893254934 rwnd_limited:1568ms(32.2%) sndbuf_limited:91ms(1.9%) snd_wnd:2820480
[ ID] Interval           Transfer     Bitrate         Retr
[  5]   0.00-10.00  sec  1.76 GBytes  1.51 Gbits/sec    0             sender
[  5]   0.00-10.02  sec  1.76 GBytes  1.51 Gbits/sec                  receiver

iperf Done.

root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 9720502474 bytes 6423577 pkt (dropped 41, overlimits 0 requeues 0) 
```

Вивід кроку 6.2:

```text
root@s09:/lab/work# lab-loss 1%
qdisc netem 8001: root refcnt 3 limit 1000  loss 1%
 Sent 3622745240 bytes 2394679 pkt (dropped 0, overlimits 0 requeues 0) 

root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 3622745240 bytes 2394679 pkt (dropped 0, overlimits 0 requeues 0) 

root@s09:/lab/work# iperf3 -c $SRV -p $IPERF_PORT -C cubic -t 10 > t6b.txt 2>&1

root@s09:/lab/work# tc -s qdisc show dev eth0 | grep -E 'Sent|dropped'
 Sent 3649746445 bytes 2412535 pkt (dropped 41, overlimits 0 requeues 0) 

root@s09:/lab/work# cat t6b.txt
Connecting to host srv.s09.lab, port 5201
[  5] local 10.53.1.1 port 58744 connected to 10.53.0.80 port 5201
[ ID] Interval           Transfer     Bitrate         Retr  Cwnd
[  5]   0.00-1.00   sec  14.4 MBytes   120 Mbits/sec   96   36.8 KBytes       
[  5]   1.00-2.00   sec  2.25 MBytes  18.9 Mbits/sec    6   17.0 KBytes       
[  5]   2.00-3.00   sec  0.00 Bytes  0.00 bits/sec    6   24.0 KBytes       
[  5]   3.00-4.00   sec  1.12 MBytes  9.44 Mbits/sec    9   14.1 KBytes       
[  5]   4.00-5.00   sec  1.12 MBytes  9.44 Mbits/sec    3   33.9 KBytes       
[  5]   5.00-6.00   sec  2.25 MBytes  18.9 Mbits/sec    8   38.2 KBytes       
[  5]   6.00-7.00   sec  1.12 MBytes  9.43 Mbits/sec    8   28.3 KBytes       
[  5]   7.00-8.00   sec  1.12 MBytes  9.44 Mbits/sec    2   52.3 KBytes       
[  5]   8.00-9.00   sec  2.25 MBytes  18.9 Mbits/sec    4   52.3 KBytes       
[  5]   9.00-10.00  sec  1.12 MBytes  9.44 Mbits/sec   10   14.1 KBytes       
- - - - - - - - - - - - - - - - - - - - - - - - -
[ ID] Interval           Transfer     Bitrate         Retr
[  5]   0.00-10.00  sec  26.8 MBytes  22.4 Mbits/sec  152             sender
[  5]   0.00-10.02  sec  24.5 MBytes  20.5 Mbits/sec                  receiver

iperf Done.

root@s09:/lab/work# lab-loss 0
qdisc netem 8001: root refcnt 3 limit 1000 
 Sent 3649746445 bytes 2412535 pkt (dropped 41, overlimits 0 requeues 0) 
```

| Показник | 6.1 (без втрат) | 6.2 (втрати `1%`) |
|---|---|---|
| Швидкість, Мбіт/с | 1510 (отримувач 1500) | 22,4 (отримувач 20,5) |
| `Retr` за весь час | 0 (у трьох повторах теж 0) | 152 |
| Приріст `dropped` у `tc -s qdisc` | 0 | 41 |
| Найменше і найбільше `Cwnd` за секундами | 7,99 і 8,24 МБ | 14,1 і 52,3 КБ |

Розрахунок за формулою Матіса для RTT 20,167 мс і втрат 1 %:

- MSS / RTT = 1448 × 8 / 0,020167 ≈ 574 400 біт/с;
- 1 / √p = 1 / √0,01 = 10;
- швидкість ≈ 1,22 × 574 400 × 10 ≈ **7,0 Мбіт/с** (без коефіцієнта 1,22 — 5,7 Мбіт/с).

Виміряно 22,4 Мбіт/с, тобто приблизно втричі більше.

1. **Що відкинуло сегменти в кроці 6.1?** У моєму вимірюванні нічого: `Retr` = 0, а лічильник `tc` до і після передавання показує `dropped 0`. Щоб перевірити, чи це не випадковість, я повторив крок ще тричі: `Retr` щоразу 0, `dropped` не змінився (41 до і після). Якби `Retr` був більшим за нуль, перший кандидат — черга `netem` з межею `limit 1000` пакетів: під час повільного старту вікно росте швидко, і черга може переповнитися. Тоді зросло б `dropped`:

   ```text
    Sent 3622744843 bytes 2394673 pkt (dropped 0, overlimits 0 requeues 0) 
   ```

   Тут у дорозі одночасно було близько 1,51 Гбіт/с × 20 мс ≈ 3,8 МБ, або 2600 сегментів, але переповнення не сталося. Моє пояснення: ядро передає в чергу не окремі сегменти, а великі блоки (GSO, до 64 КБ), і межа 1000 рахується в блоках.

2. **`Retr` і кількість сегментів × 1 %.** Відправлено 26,8 МБ: 26,8 × 1048576 / 1448 ≈ 19 400 сегментів, 1 % від них ≈ 194. Якщо рахувати за доставленими 24,5 МБ, то ≈ 17 700 сегментів і 177 втрат. Виміряно 152: порядок збігається, а відхилення пояснюється випадковістю втрат. Водночас `dropped` зріс лише на 41. Ймовірна причина та сама: `netem` відкидає цілий блок GSO і рахує його як один, а в блоці кілька сегментів. У середньому 152 / 41 ≈ 3,7 повторного сегмента на одну втрату.

3. **Чому виміряна швидкість більша за оцінку?** Причин кілька.
   - Формула описує усталений режим, а перша секунда — це повільний старт до перших втрат: 14,4 із 26,8 МБ передано саме тоді (`120 Mbits/sec`). За решту 9 с швидкість у середньому ≈ 11,5 Мбіт/с.
   - Формула припускає окремі незалежні втрати. Тут сегменти губилися групами, а TCP зменшує вікно один раз на групу. Якщо взяти частоту подій 41 / 17856 ≈ 0,23 %, де 17856 — приріст лічильника пакетів `tc`, оцінка становитиме ≈ 14,6 Мбіт/с. Це вже близько до 11,5.
   - Формулу виведено для Reno, який зменшує вікно вдвічі. CUBIC зменшує його лише до 0,7.

4. **Що було б за вдвічі більшого RTT?** У формулі швидкість обернено пропорційна RTT, тому вона зменшилася б удвічі: 1,22 × 1448 × 8 / (0,040334 × 0,1) ≈ 3,5 Мбіт/с замість 7,0. За тією самою логікою виміряні 22,4 Мбіт/с знизилися б приблизно до 11. Причина: вікно росте на певну величину за кожен RTT, тож за більшого RTT воно і відновлюється довше, і передається рідше.

## Висновки

**Що виявилося несподіваним.** За методичкою я очікував у кроці 6.1 `Retr` більше нуля через переповнення черги. Насправді повторних передавань не було ні в основному вимірюванні, ні в трьох повторах:

```text
[  5]   0.00-10.00  sec  1.75 GBytes  1.51 Gbits/sec    0             sender
 Sent 3622744843 bytes 2394673 pkt (dropped 0, overlimits 0 requeues 0) 
```

Також не збігся прогноз завдання 5: замість 26,0 Мбіт/с виміряно 35,1. Я вважав, що `-w 65536` і є вікном, а отримувач оголосив `snd_wnd:95530`.

**Яке питання залишилося без відповіді.** У вимірюванні з `-w 131072` швидкість виявилася вищою, ніж дозволяє показане вікно:

```text
10.53.1.1:42848 -> 10.53.0.80:5201 cubic  rtt:20.073/0.035 cwnd:305 bytes_acked:31778002 rwnd_limited:3703ms(95.4%) sndbuf_limited:60ms(1.5%) snd_wnd:150756
[  5]   0.00-8.00   sec  63.4 MBytes  66.4 Mbits/sec    0             sender
```

За `snd_wnd:150756` межа дорівнює 60,1 Мбіт/с, а отримано 66,4, хоча передавання 95,4 % часу обмежувало саме вікно. Для 66,4 Мбіт/с середнє вікно мало б бути близько 166 600 байтів. RTT як причину я перевірив: `rtt:20.073/0.035` майже не змінюється. Моє припущення: `snd_wnd` — миттєве значення, і воно коливається, бо отримувач зменшує вікно, поки програма не прочитала дані з буфера. Я зняв його лише один раз, на четвертій секунді, тому перевірити це за наявним виводом не можу. Потрібно було б виводити `tcp-info` багато разів протягом передавання.

## Декларація використання ШІ

Використовувалися інструменти ШІ: <!-- так / ні -->

<!-- Якщо так, заповнити таблицю: один рядок на кожне звернення, що вплинуло на звіт. Промпт наводити дослівно. -->

| № | Інструмент | Промпт (дослівно) | Що використано у звіті і що змінено самостійно |
|---|---|---|---|
| 1 |Claude (Claude Code, Anthropic) |«створи сценарій для автоматичного виконання інструкцій із збереженням протоколу» |Нейромережа розробила уніфікований shell-код для спрощення повторюваних дій у консолі |
| 2 |Claude (Claude Code, Anthropic) |«Посприяй у впорядкуванні тез до перевірочних завдань щодо сервісів мережі та проконтролюй, чи коректно я трактую результати роботи тестувальних утиліт із командного рядка Linux» |Алгоритм посприяв у групуванні теоретичної бази й складанні попереднього варіанту трактувань за зібраними журналами — поділив пояснення на послідовні тези, аби простіше було зіставити їх із конспектом та підготуватися до опитування. |