# Macro Memory Monitor

Adaptive Linux memory and swap monitoring — version 1.1.0.

Author: Angelo Perna — Macro Network. AI-assisted development: Sara (OpenAI ChatGPT).
Copyright (c) 2026 Macro Network. MIT License. https://macronetwork.it

## English

This Bash script classifies available RAM, swap occupancy, average swap traffic,
optional Linux PSI memory pressure and new kernel OOM kills. It distinguishes
NORMAL, ADVISORY, WARNING and CRITICAL states. High idle swap alone is advisory.
It does not restart services, clear caches, modify swap or perform remediation.

Normal operation writes a local log, counters, lock and state files under
`/opt/macro-memory-monitor` (override: `MMM_BASE`). Its log rotates at 1 MiB to
`monitor.log.old`. Concurrent normal runs are protected by a non-blocking flock.
Non-normal transitions can submit notifications through `/usr/sbin/sendmail`,
with a 30-second timeout. Successful submission means local acceptance, not
confirmed delivery. Return to NORMAL is logged and persisted without a recovery
email. Pending OOM notifications may be retried on subsequent runs.

### Configuration and prerequisites

Linux with `/proc/meminfo` and `/proc/vmstat`, Bash, awk and standard utilities
including flock, stat, getconf and timeout. PSI is optional. No universal Linux
distribution compatibility is asserted. Scheduling is external to this script;
no scheduler, installer or uninstaller is included in this preparation.

`MMM_FROM` and `MMM_TO` set the sender and recipient; their defaults are empty.
`monitor.conf` in the base directory is sourced as Bash code before CLI mode
selection. Therefore the configuration and its directory must be trusted and
not writable by untrusted users, including when using the commands below.
This version reads FROM/TO from the MMM_* variables after sourcing the file.
Do not use production settings for an isolated test.

### Commands (not executed automatically)

```sh
bash macro-memory-monitor-v1.1.0.sh --version
bash macro-memory-monitor-v1.1.0.sh --self-test
bash macro-memory-monitor-v1.1.0.sh --dry-run
```

The embedded self-test has 20 classification cases; it does not exercise mail,
rotation, persistence or concurrency. Dry-run reads the host statistics and
does not intentionally persist monitor data or send mail; it still loads any
existing configuration. First samples/reboots can require a new paging/OOM
baseline. Measurements between samples cannot reconstruct every short spike.

Source SHA256:
`e63a254070448aa5743419cfdf07543fe6d67f48cbda10f5d4f835324dffb34f`

## Italiano

Monitor Bash per memoria e swap Linux. Valuta RAM disponibile con soglie
percentuali e assolute, occupazione swap, traffico medio di paging, PSI se
disponibile ed eventi OOM. Non esegue correzioni automatiche.

Il funzionamento ordinario scrive log e stato locali e puo inviare notifiche
tramite sendmail. Il ritorno a NORMAL e registrato nel log, senza email di
ripristino. L'accettazione locale della mail non prova la consegna.

Le modalita `--version`, `--self-test` e `--dry-run` sono descritte sopra.
Il file `monitor.conf` viene eseguito come codice Bash anche prima di queste
modalita: utilizzare soltanto una configurazione fidata. Il self-test contiene
20 casi di classificazione, non un collaudo completo del sistema.

Questa cartella e una preparazione per revisione: non e ancora una release
pubblicata. Le istruzioni definitive di installazione, permessi, configurazione,
pianificazione e disinstallazione devono essere approvate prima della release.
Le evidenze operative interne non sono parte del repository pubblico.

## License

MIT. Preserve the copyright and permission notice when redistributing copies
or substantial portions. No warranty. See LICENSE.
