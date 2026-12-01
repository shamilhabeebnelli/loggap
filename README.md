# loggap

<img src="logo.svg" width="96" alt="loggap logo">

Find the silent stretches in a log file. One Perl file, core modules only, no install.

```
$ perl loggap --min 5m app.log
GAP 2h  2026-11-30T10:05:31Z -> 2026-11-30T12:05:31Z (UTC)
  line 4: 2026-11-30T10:05:31Z back after silence
  line 7: 2026-11-30T12:05:31.250Z later
1 gap(s) >= 5m in 6 timestamped lines; 1 lines had no timestamp; 2 out-of-order skipped
```

When a service went quiet, the question is usually "from when to when, and what was the last thing it said?" loggap answers that and prints the line before and after each gap.

## Usage

```
loggap [--min 2m] [--top N] [--json] [--year YYYY] [FILE...]
```

- `--min` smallest gap to report: `90`, `30s`, `2m`, `1h`, `1d`. Default 60 seconds.
- `--top N` only the N longest gaps. Gaps print longest first.
- `--json` machine-readable output on stdout.
- `--year` year for syslog lines, which carry none. Default: current year.
- No file, or `-`, reads stdin. Several files are treated as one stream, in the order given.
- Exit code: 0 no gaps, 1 gaps found, 2 usage or file error.

## Timestamps it reads

The first one found in each line:

- ISO 8601: `2026-11-30T10:00:00Z`, `2026-11-30 10:00:00.250+05:30`. No zone means UTC.
- Apache/nginx: `[30/Nov/2026:18:00:10 +0530]`
- Syslog at line start: `Nov 30 18:00:01` (treated as UTC)
- Epoch seconds at line start: `1790000000`

Lines with no timestamp (stack traces, continuations) are skipped and counted. A line whose time is earlier than the latest one seen is skipped too, so a stray out-of-order line does not hide or invent a gap.

## Limits

- All times print in UTC. Syslog has no zone, so it is read as UTC and the printed times are only as right as that guess.
- Only these four formats. Others are skipped and counted, never guessed.
- It reports silence, not cause. A quiet service and a quiet log are different things.

## Alternatives

If you need more, look at [log-gap](https://stromberg.dnsalias.org/~strombrg/log-gap/), the awk/shell answers in [this Unix.SE thread](https://unix.stackexchange.com/questions/639800/log-files-a-command-to-search-for-gaps-of-over-2-minutes-in-logs), or a log viewer such as lnav. loggap is for the case where you want a dependency-free file you can drop on a server.

## Test

```
sh test.sh
```

Fork-and-Use License (permission required to modify).
