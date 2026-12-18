# Macro Memory Monitor

Adaptive Linux Memory & Swap Monitoring

Version 1.1.0 — November 2026

Author: Angelo Perna — Macro Network
AI-assisted development: Sara (OpenAI ChatGPT)
Copyright (c) 2026 Macro Network

Website: https://macronetwork.it
License: MIT

## English

### Overview

Macro Memory Monitor is a lightweight Bash monitoring tool designed
for Linux physical servers and virtual environments.

Developed by Macro Network and used in its production infrastructure,
it provides adaptive memory monitoring without automatic corrective
actions or changes to system configuration.

### Features

- Adaptive RAM monitoring using percentage and absolute thresholds.
- Swap occupancy and average swap traffic monitoring.
- Optional Linux Pressure Stall Information (PSI).
- Kernel Out-of-Memory (OOM) event detection.
- Persistent counters and notification state.
- Email notifications through the local mail system.
- Duplicate notification suppression.
- Pending OOM notification retry.
- Concurrent execution protection using flock.
- Automatic local log rotation.
- Dry-run mode.
- 20 embedded classification self-tests.

### Monitoring levels

| Level | Description |
|---|---|
| NORMAL | Available memory within configured limits |
| ADVISORY | High swap occupancy without other warning conditions |
| WARNING | Low available memory, elevated paging or memory pressure |
| CRITICAL | Critical memory conditions or detected OOM events |

High swap occupancy alone does not necessarily indicate a problem.

### Requirements

- Linux with /proc/meminfo and /proc/vmstat.
- Bash.
- Standard Linux utilities, including awk, flock, stat, getconf and timeout.
- A configured local sendmail-compatible mail system for email notifications.
- Cron or another external scheduler for periodic execution.

PSI support is optional.

Universal Linux distribution compatibility is not guaranteed.

### Source integrity

SHA256 of macro-memory-monitor-v1.1.0.sh:

```
e63a254070448aa5743419cfdf07543fe6d67f48cbda10f5d4f835324dffb34f
```

Verify the downloaded source using:

```sh
sha256sum macro-memory-monitor-v1.1.0.sh
```

### Preliminary checks

From the directory containing the downloaded script:

```sh
bash -n macro-memory-monitor-v1.1.0.sh
bash macro-memory-monitor-v1.1.0.sh --version
```

For isolated testing, use a new trusted temporary directory:

```sh
TEST_BASE=$(mktemp -d)
MMM_BASE="$TEST_BASE" bash macro-memory-monitor-v1.1.0.sh --self-test
MMM_BASE="$TEST_BASE" bash macro-memory-monitor-v1.1.0.sh --dry-run
rmdir "$TEST_BASE"
```

The self-test covers 20 classification scenarios.
It is not a complete integration test.

### Manual installation

The following example assumes a new installation using a dedicated
root-owned directory. Do not overwrite an existing installation
without reviewing and backing up its configuration and state.

Run as root:

```sh
install -d -m 700 /opt/macro-memory-monitor
install -m 700 macro-memory-monitor-v1.1.0.sh /opt/macro-memory-monitor/memory-monitor.sh
```

### Email configuration

Create the following configuration file:

```
/opt/macro-memory-monitor/monitor.conf
```

Example:

```sh
MMM_FROM="monitor@example.com"
MMM_TO="admin@example.com"
```

Replace both addresses with valid addresses for your environment.

Protect the configuration:

```sh
chown root:root /opt/macro-memory-monitor/monitor.conf
chmod 600 /opt/macro-memory-monitor/monitor.conf
```

IMPORTANT: monitor.conf is sourced as executable Bash code before
command-line mode selection, including --version, --self-test
and --dry-run.

The configuration, script and working directory must be trusted
and protected against unauthorized modifications.

### Dry-run verification

```sh
bash /opt/macro-memory-monitor/memory-monitor.sh --dry-run
```

With a trusted configuration, dry-run does not send notifications
or write persistent monitoring data.

### Scheduling

Example root crontab entry for monitoring every 30 minutes:

```cron
*/30 * * * * /bin/bash /opt/macro-memory-monitor/memory-monitor.sh
```

Review the configuration and local mail system before enabling
scheduled execution.

### Runtime files

The default working directory is /opt/macro-memory-monitor.

| File | Purpose |
|---|---|
| monitor.conf | Local configuration |
| monitor.state | Previous notification state |
| monitor.counters | Kernel counters and pending OOM events |
| monitor.lock | Concurrent execution protection |
| monitor.log | Monitoring history |
| monitor.log.old | Previous rotated log |

The working directory can be overridden using MMM_BASE.

The active log is rotated when its size reaches or exceeds 1 MiB
at the beginning of a normal execution.

### Notification behavior

Notifications are submitted through /usr/sbin/sendmail with a
30-second timeout.

Successful submission indicates acceptance by the local mail system,
not confirmed delivery to the recipient.

Repeated notifications for an unchanged status are suppressed,
except when pending OOM events require notification.

Recovery to NORMAL is recorded locally without a recovery email.

### Limitations

- Paging and OOM detection require a valid previous baseline.
- First execution and reboot can limit counter-based detection.
- Short memory spikes between samples may not be detected.
- PSI availability depends on the Linux kernel.
- The script does not guarantee email delivery.
- No automatic remediation is performed.
- No services are restarted.
- No RAM or swap settings are modified.

### Uninstallation

Remove the corresponding scheduled task and ensure that no monitor
execution is still running.

Back up the configuration, logs and state if required.

The dedicated installation directory can then be removed manually
after verifying its contents.

No automatic uninstaller is provided.

## Italiano

### Presentazione

Macro Memory Monitor è uno strumento leggero di monitoraggio della
memoria Linux, sviluppato da Macro Network e utilizzato nella propria
infrastruttura di produzione.

È progettato per server fisici e ambienti virtualizzati.

Non esegue interventi correttivi automatici e non modifica
la configurazione del sistema operativo.

### Funzionalità

- Monitoraggio adattivo della RAM disponibile.
- Analisi dell'occupazione e del traffico della swap.
- Monitoraggio PSI, quando disponibile.
- Rilevamento degli eventi OOM del kernel.
- Notifiche email.
- Soppressione delle notifiche duplicate.
- Gestione degli eventi OOM in attesa di notifica.
- Protezione dalle esecuzioni concorrenti.
- Rotazione automatica dei log.
- Modalità dry-run.
- 20 test di classificazione integrati.

### Installazione e configurazione

Seguire i comandi riportati nella sezione inglese.

L'installazione manuale prevede una directory dedicata:

```
/opt/macro-memory-monitor
```

Configurare gli indirizzi del mittente e del destinatario
nel file monitor.conf utilizzando MMM_FROM e MMM_TO.

Il file di configurazione viene interpretato come codice Bash
anche prima delle modalità di verifica. Deve quindi essere
protetto da modifiche non autorizzate.

Verificare il funzionamento mediante self-test e dry-run
prima di attivare la pianificazione periodica.

L'intervallo consigliato come esempio è di 30 minuti.

### Notifiche e sicurezza

Il monitor distingue quattro livelli:

- NORMAL: condizioni regolari.
- ADVISORY: occupazione elevata della swap senza altri allarmi.
- WARNING: condizioni di attenzione.
- CRITICAL: condizioni critiche o eventi OOM rilevati.

Il ritorno allo stato NORMAL viene registrato nel log,
senza inviare una mail di ripristino.

L'accettazione della notifica da parte del sistema di posta
locale non garantisce la consegna al destinatario.

Il monitor non riavvia servizi, non libera automaticamente
la memoria e non modifica le impostazioni della swap.

### Limitazioni

Il primo campionamento e il riavvio del server possono limitare
il rilevamento basato sui contatori del kernel.

Non tutti i picchi di memoria tra due campionamenti possono
essere rilevati.

Non viene garantita la compatibilità universale con tutte
le distribuzioni Linux.

### Disinstallazione

Rimuovere la pianificazione Cron, verificare che il monitor
non sia in esecuzione e conservare eventuali backup dei log,
della configurazione e dello stato.

Rimuovere manualmente la directory dedicata dopo averne
verificato il contenuto.

## License

Released under the MIT License.

Copyright (c) 2026 Macro Network.

See the LICENSE file for the complete license terms.

This software is provided without warranty.

---

Developed by Macro Network

Angelo Perna — AI-assisted development: Sara (OpenAI ChatGPT)

Powered by Macro Network
