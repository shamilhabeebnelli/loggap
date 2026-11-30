#!/bin/sh
# Raw pass/fail tests. Run from repo root: sh test.sh
cd "$(dirname "$0")" || exit 2
fail=0
ck() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: expected [$2] got [$3]"; fail=1; fi; }
L="perl ./loggap"
mkdir -p t
cat > t/iso.log <<'X'
2026-11-30T10:00:00Z start
2026-11-30T10:00:30Z ok
continuation line without time
2026-11-30T10:05:31Z back after silence
2026-11-30T15:35:00+05:30 offset form
2026-11-30T10:05:20Z out of order
2026-11-30T12:05:31.250Z later
X
printf 'Nov 30 18:00:01 h a\nNov 30 18:30:01 h b\n' > t/sys.log
printf '1.2.3.4 - - [30/Nov/2026:18:00:10 +0530] "GET / HTTP/1.1" 200 1\n1.2.3.4 - - [30/Nov/2026:18:10:10 +0530] "GET / HTTP/1.1" 200 1\n' > t/apache.log
printf '1790000000 a\n1790000005 b\n1790003605 c\n' > t/epoch.log
out=$($L --min 1m --json t/iso.log 2>/dev/null); rc=$?
ck iso-rc 1 $rc
ck iso-gaps 2 "$(echo "$out" | grep -o '"seconds"' | wc -l | tr -d ' ')"
ck iso-largest-first 7200.25 "$(echo "$out" | sed 's/.*"gaps":\[{"seconds":\([0-9.]*\).*/\1/')"
ck iso-second-gap 301 "$(echo "$out" | sed 's/.*},{"seconds":\([0-9.]*\).*/\1/')"
ck iso-counts '"timestamped_lines":6,"skipped_lines":1,"out_of_order":2' "$(echo "$out" | grep -o '"timestamped_lines":6,"skipped_lines":1,"out_of_order":2')"
out=$($L --min 5m --year 2026 --json t/sys.log 2>/dev/null); ck syslog-secs 1800 "$(echo "$out" | sed 's/.*"seconds":\([0-9.]*\).*/\1/')"
out=$($L --min 5m --json t/apache.log 2>/dev/null); ck apache-offset 600 "$(echo "$out" | sed 's/.*"seconds":\([0-9.]*\).*/\1/')"
out=$($L --min 1h --json t/epoch.log 2>/dev/null); ck epoch 3600 "$(echo "$out" | sed 's/.*"seconds":\([0-9.]*\).*/\1/')"
$L --min 2h t/epoch.log >/dev/null 2>&1; ck no-gap-rc 0 $?
$L --bogus >/dev/null 2>&1; ck bad-option-rc 2 $?
$L --min 5x t/epoch.log >/dev/null 2>&1; ck bad-duration-rc 2 $?
$L /nonexistent >/dev/null 2>&1; ck missing-file-rc 2 $?
ck stdin 1 "$(cat t/epoch.log | $L --min 1h >/dev/null 2>&1; echo $?)"
ck top1 1 "$($L --min 1m --top 1 --json t/iso.log 2>/dev/null | grep -o '"seconds"' | wc -l | tr -d ' ')"
ck multi-file-cross 1 "$($L --min 2h t/iso.log t/sys.log >/dev/null 2>&1; echo $?)"
[ $fail = 0 ] && echo "ALL PASS" || echo "SOME FAILED"
exit $fail
