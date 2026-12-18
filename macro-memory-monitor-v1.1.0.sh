#!/usr/bin/env bash
# MACRO MEMORY MONITOR
# Adaptive Linux Memory & Swap Monitoring
# Version: 1.1.0
# Release: November 2026
# Author: Angelo Perna - Macro Network
# AI-assisted development: Sara (OpenAI ChatGPT)
# Copyright (c) 2026 Macro Network
# Website: https://macronetwork.it
# SPDX-License-Identifier: MIT
#
# Open-source software.
# Designed for physical servers and virtual environments.
# Monitoring only - No automatic system modifications.

set -u
set -o pipefail
umask 077
export LC_ALL=C

VERSION="1.1.0"

# Configuration
BASE="${MMM_BASE:-/opt/macro-memory-monitor}"
STATE="$BASE/monitor.state"
LOG="$BASE/monitor.log"
LOCK="$BASE/monitor.lock"
COUNTERS="$BASE/monitor.counters"

if [[ -r "$BASE/monitor.conf" ]]; then
    source "$BASE/monitor.conf"
fi

FROM="${MMM_FROM:-}"
TO="${MMM_TO:-}"
HOST="$(hostname -f 2>/dev/null || hostname)"

LOG_MAX_BYTES=1048576

# Adaptive memory thresholds
RAM_WARNING=20
RAM_CRITICAL=10
RAM_WARNING_KIB=4194304
RAM_CRITICAL_KIB=2097152
SWAP_ADVISORY=90

# PSI thresholds, percentage
PSI_WARNING=10
PSI_CRITICAL=10

# Average swap traffic, KiB/s
PAGING_WARNING=1024
PAGING_CRITICAL=4096

classify() {
    local ram="$1"
    local swap="$2"
    local swap_enabled="$3"
    local paging="$4"
    local paging_valid="$5"
    local psi_some="$6"
    local psi_full="$7"
    local psi_valid="$8"
    local oom="$9"
    local total_kib="${10:-8388608}"
    local available_kib="${11:-$((total_kib * ram / 100))}"

    local low_ram=0
    local critical_ram=0

    if (( available_kib * 100 < total_kib * RAM_WARNING &&
          available_kib < RAM_WARNING_KIB )); then
        low_ram=1
    fi

    if (( available_kib * 100 < total_kib * RAM_CRITICAL &&
          available_kib < RAM_CRITICAL_KIB )); then
        critical_ram=1
    fi

    LEVEL="NORMAL"
    REASON="Available memory within configured limits"

    if (( oom > 0 )); then
        LEVEL="CRITICAL"
        REASON="New kernel OOM kill detected"
    elif (( critical_ram )); then
        LEVEL="CRITICAL"
        REASON="Available RAM below critical threshold"
    elif (( psi_valid && psi_full >= PSI_CRITICAL * 100 )); then
        LEVEL="CRITICAL"
        REASON="High full memory pressure detected"
    elif (( low_ram && paging_valid && paging >= PAGING_CRITICAL )); then
        LEVEL="CRITICAL"
        REASON="Low RAM combined with high swap traffic"
    elif (( low_ram )); then
        LEVEL="WARNING"
        REASON="Available RAM below warning threshold"
    elif (( psi_valid && psi_some >= PSI_WARNING * 100 )); then
        LEVEL="WARNING"
        REASON="Memory pressure detected by PSI"
    elif (( paging_valid && paging >= PAGING_WARNING )); then
        LEVEL="WARNING"
        REASON="Elevated average swap traffic detected"
    elif (( swap_enabled && swap >= SWAP_ADVISORY )); then
        LEVEL="ADVISORY"
        REASON="High swap occupancy without other detected warning conditions"
    fi
}

# Classification tests without persistent writes
self_test() {
    local expected="$1"
    local description="$2"
    shift 2

    classify "$@"

    if [[ "$LEVEL" == "$expected" ]]; then
        printf 'PASS: %s -> %s\n' "$description" "$LEVEL"
    else
        printf 'FAIL: %s -> %s (expected %s)\n' \
            "$description" "$LEVEL" "$expected"
        return 1
    fi
}

DRY_RUN=0

case "${1:-}" in
    --dry-run)
        DRY_RUN=1
        ;;
    --version)
        printf 'Macro Memory Monitor v%s\n' "$VERSION"
        exit 0
        ;;
    --self-test)
        self_test NORMAL "Healthy memory" 60 0 1 0 1 0 0 0 0 || exit 1
        self_test ADVISORY "Full idle swap" 60 100 1 0 1 0 0 0 0 || exit 1
        self_test NORMAL "Healthy without swap" 60 0 0 0 0 0 0 0 0 || exit 1
        self_test WARNING "Low RAM without swap" 15 0 0 0 0 0 0 0 0 || exit 1
        self_test CRITICAL "Critical RAM" 5 0 0 0 0 0 0 0 0 || exit 1
        self_test WARNING "High swap traffic" 60 40 1 2048 1 0 0 0 0 || exit 1
        self_test CRITICAL "Low RAM and paging" 15 90 1 8192 1 0 0 0 0 || exit 1
        self_test WARNING "PSI some pressure" 60 0 1 0 0 1500 0 1 0 || exit 1
        self_test CRITICAL "PSI full pressure" 60 0 1 0 0 2000 1500 1 0 || exit 1
        self_test CRITICAL "New OOM kill" 60 0 1 0 0 0 0 0 1 || exit 1
        
self_test WARNING "2 GiB - 300 MiB available" 14 0 0 0 0 0 0 0 0 2097152 307200 || exit 1
self_test CRITICAL "4 GiB - 300 MiB available" 7 0 0 0 0 0 0 0 0 4194304 307200 || exit 1
self_test WARNING "8 GiB - 1 GiB available" 12 0 0 0 0 0 0 0 0 8388608 1048576 || exit 1
self_test NORMAL "16 GiB - 4 GiB available" 25 0 0 0 0 0 0 0 0 16777216 4194304 || exit 1
self_test WARNING "32 GiB - 3 GiB available" 9 0 0 0 0 0 0 0 0 33554432 3145728 || exit 1
self_test NORMAL "64 GiB - 8 GiB available" 12 0 0 0 0 0 0 0 0 67108864 8388608 || exit 1
self_test NORMAL "128 GiB - 10 GiB available" 7 0 0 0 0 0 0 0 0 134217728 10485760 || exit 1
self_test NORMAL "512 GiB - 20 GiB available" 3 0 0 0 0 0 0 0 0 536870912 20971520 || exit 1
self_test CRITICAL "512 GiB - 1 GiB available" 0 0 0 0 0 0 0 0 0 536870912 1048576 || exit 1
self_test CRITICAL "512 GiB - OOM detected" 50 0 0 0 0 0 0 0 1 536870912 268435456 || exit 1

echo "ALL CLASSIFICATION TESTS PASSED"
        exit 0
        ;;
    "")
        ;;
    *)
        echo "Usage: $0 [--dry-run|--version|--self-test]"
        exit 2
        ;;
esac

log() {
    local entry
    entry="$(date '+%F %T %Z') | $*"

    if (( DRY_RUN )); then
        printf '%s\n' "$entry"
    else
        printf '%s\n' "$entry" >> "$LOG"
    fi
}

# Concurrency protection and log rotation
if (( ! DRY_RUN )); then
    [[ -d "$BASE" ]] || exit 1
    exec 9>"$LOCK" || exit 1
    flock -n 9 || exit 0

    if [[ -f "$LOG" ]]; then
        LOG_SIZE=$(stat -c %s "$LOG") || exit 1
        if (( LOG_SIZE >= LOG_MAX_BYTES )); then
            mv -f "$LOG" "$LOG.old" || exit 1
        fi
    fi
fi

# Read Linux memory statistics
if ! DATA=$(awk '
    /^MemTotal:/     { total=$2; mt=1 }
    /^MemAvailable:/ { avail=$2; ma=1 }
    /^SwapTotal:/    { swap=$2; st=1 }
    /^SwapFree:/     { free=$2; sf=1 }
    END {
        if (!mt || !ma || !st || !sf ||
            total <= 0 || avail < 0 ||
            avail > total || swap < 0 ||
            free < 0 || free > swap)
            exit 1
        printf "%.0f %.0f %.0f %.0f\n",
               total, avail, swap, free
    }
' /proc/meminfo); then
    log "ERROR: unable to read memory statistics"
    exit 1
fi

read -r RAM_TOTAL RAM_AVAILABLE SWAP_TOTAL SWAP_FREE <<< "$DATA"

RAM_TOTAL_MB=$((RAM_TOTAL / 1024))
RAM_MB=$((RAM_AVAILABLE / 1024))
RAM_PCT=$((RAM_AVAILABLE * 100 / RAM_TOTAL))

SWAP_USED=$((SWAP_TOTAL - SWAP_FREE))
SWAP_TOTAL_MB=$((SWAP_TOTAL / 1024))
SWAP_MB=$((SWAP_USED / 1024))
SWAP_PCT=0

if (( SWAP_TOTAL > 0 )); then
    SWAP_PCT=$((SWAP_USED * 100 / SWAP_TOTAL))
fi

# Kernel counters and reboot detection
PAGE_SIZE=$(getconf PAGESIZE 2>/dev/null || printf '0')
NOW=$(date +%s)
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || true)

SWAP_IN=0
SWAP_OUT=0
OOM_COUNT=-1
COUNTERS_AVAILABLE=0
PAGING_AVAILABLE=0
OOM_AVAILABLE=0
PAGING_KBPS=0
OOM_DELTA=0
PENDING_COUNT=0

if VM_DATA=$(awk '
    /^pswpin /   { pin=$2; i=1 }
    /^pswpout /  { pout=$2; o=1 }
    /^oom_kill / { oom=$2; k=1 }
    END {
        if (!i || !o) exit 1
        printf "%.0f %.0f %.0f\n",
               pin, pout, (k ? oom : -1)
    }
' /proc/vmstat 2>/dev/null); then

    read -r SWAP_IN SWAP_OUT OOM_COUNT <<< "$VM_DATA"

    if [[ -n "$BOOT_ID" ]]; then
        COUNTERS_AVAILABLE=1
    fi
fi

if (( COUNTERS_AVAILABLE )) && [[ -r "$COUNTERS" ]]; then
    if read -r OLD_BOOT OLD_TIME OLD_IN OLD_OUT OLD_OOM OLD_PENDING < "$COUNTERS"; then
        if [[ "${OLD_PENDING:-0}" =~ ^[0-9]+$ ]]; then
            PENDING_COUNT=${OLD_PENDING:-0}
        else
            log "ERROR: invalid pending OOM counter"
            exit 1
        fi

        if [[ "$OLD_BOOT" == "$BOOT_ID" &&
              "$OLD_TIME" =~ ^[0-9]+$ &&
              "$OLD_IN" =~ ^[0-9]+$ &&
              "$OLD_OUT" =~ ^[0-9]+$ &&
              "$OLD_OOM" =~ ^(-1|[0-9]+)$ ]]; then

            if (( NOW > OLD_TIME &&
                  SWAP_IN >= OLD_IN &&
                  SWAP_OUT >= OLD_OUT )); then

                ELAPSED=$((NOW - OLD_TIME))

                if [[ "$PAGE_SIZE" =~ ^[0-9]+$ ]] && (( PAGE_SIZE > 0 )); then
                    DELTA_IN=$((SWAP_IN - OLD_IN))
                    DELTA_OUT=$((SWAP_OUT - OLD_OUT))
                    PAGING_KBPS=$(( (DELTA_IN + DELTA_OUT) * PAGE_SIZE / 1024 / ELAPSED ))
                    PAGING_AVAILABLE=1
                fi

                if (( OOM_COUNT >= 0 &&
                      OLD_OOM >= 0 &&
                      OOM_COUNT >= OLD_OOM )); then
                    OOM_DELTA=$((OOM_COUNT - OLD_OOM))
                    OOM_AVAILABLE=1
                fi
            fi
        fi
    fi
fi

# Optional Pressure Stall Information
PSI_AVAILABLE=0
PSI_SOME=0
PSI_FULL=0

if [[ -r /proc/pressure/memory ]]; then
    if PSI_DATA=$(awk '
        $1 == "some" {
            for (i=2; i<=NF; i++) {
                if ($i ~ /^avg10=/) {
                    split($i,a,"=")
                    some=a[2]
                    s=1
                }
            }
        }
        $1 == "full" {
            for (i=2; i<=NF; i++) {
                if ($i ~ /^avg10=/) {
                    split($i,a,"=")
                    full=a[2]
                    f=1
                }
            }
        }
        END {
            if (!s || !f) exit 1
            printf "%d %d\n", some*100, full*100
        }
    ' /proc/pressure/memory); then
        read -r PSI_SOME PSI_FULL <<< "$PSI_DATA"
        PSI_AVAILABLE=1
    fi
fi

classify "$RAM_PCT" "$SWAP_PCT" "$((SWAP_TOTAL > 0))" \
    "$PAGING_KBPS" "$PAGING_AVAILABLE" \
    "$PSI_SOME" "$PSI_FULL" "$PSI_AVAILABLE" "$OOM_DELTA" "$RAM_TOTAL" "$RAM_AVAILABLE"

# Human-readable statistics
PAGING_TEXT="unavailable (baseline required)"
PSI_TEXT="unavailable"
OOM_TEXT="unavailable (baseline required)"

if (( PAGING_AVAILABLE )); then
    PAGING_TEXT="${PAGING_KBPS} KiB/s"
fi

if (( PSI_AVAILABLE )); then
    PSI_TEXT=$(printf 'some=%d.%02d%% full=%d.%02d%%' \
        "$((PSI_SOME / 100))" "$((PSI_SOME % 100))" \
        "$((PSI_FULL / 100))" "$((PSI_FULL % 100))")
fi

if (( OOM_AVAILABLE )); then
    OOM_TEXT="$OOM_DELTA"
fi

SWAP_DISPLAY_PCT="0.0"
if (( SWAP_TOTAL > 0 )); then
    SWAP_DISPLAY_PCT=$(awk -v u="$SWAP_USED" -v t="$SWAP_TOTAL" 'BEGIN {printf "%.1f", u*100/t}')
fi

SWAP_TEXT="${SWAP_MB}/${SWAP_TOTAL_MB} MiB (${SWAP_DISPLAY_PCT}%)"

if (( SWAP_TOTAL == 0 )); then
    SWAP_TEXT="disabled"
fi

log "v$VERSION | RAM available=${RAM_MB}/${RAM_TOTAL_MB} MiB (${RAM_PCT}%) | Swap=$SWAP_TEXT | Paging=$PAGING_TEXT | PSI=$PSI_TEXT | OOM=$OOM_TEXT | Status=$LEVEL | Reason=$REASON" || exit 1

# Dry-run never writes persistent data or sends mail
if (( DRY_RUN )); then
    printf '\nDRY RUN COMPLETE\n'
    printf 'Status: %s\n' "$LEVEL"
    printf 'Reason: %s\n' "$REASON"
    printf 'No email sent.\n'
    printf 'No persistent files modified.\n'
    exit 0
fi

# Persistent state
save_state() {
    printf '%s\n' "$1" > "$STATE.tmp" &&
        mv -f "$STATE.tmp" "$STATE"
}

save_counters() {
    if (( COUNTERS_AVAILABLE )); then
        printf '%s %s %s %s %s %s\n' \
            "$BOOT_ID" "$NOW" "$SWAP_IN" \
            "$SWAP_OUT" "$OOM_COUNT" "$PENDING_COUNT" > "$COUNTERS.tmp" &&
            mv -f "$COUNTERS.tmp" "$COUNTERS"
    else
        return 0
    fi
}

# Preserve unreported OOM events
PENDING_COUNT=$((PENDING_COUNT + OOM_DELTA))

# Persist measurements independently of mail delivery
save_counters || exit 1

if (( PENDING_COUNT > 0 )); then
    LEVEL="CRITICAL"
    REASON="Unreported kernel OOM events: $PENDING_COUNT"
    OOM_TEXT="$PENDING_COUNT pending notification"
    log "PENDING ALERT: $REASON" || exit 1
fi

PREVIOUS="NORMAL"

if [[ -r "$STATE" ]]; then
    read -r PREVIOUS < "$STATE" || PREVIOUS="NORMAL"
fi

case "$PREVIOUS" in
    NORMAL|ADVISORY|WARNING|CRITICAL)
        ;;
    *)
        PREVIOUS="NORMAL"
        ;;
esac

# Suppress duplicate notifications
if [[ "$LEVEL" == "$PREVIOUS" ]] && (( PENDING_COUNT == 0 )); then
    exit 0
fi

if [[ "$LEVEL" == "NORMAL" ]]; then
    log "RECOVERY: $PREVIOUS -> NORMAL"
    save_state "NORMAL"
    exit $?
fi

# Validate mail configuration
if [[ -z "$FROM" || -z "$TO" ]]; then
    log "ERROR: mail configuration missing"
    exit 1
fi

# Submit notification to local mail system
if timeout 30 /usr/sbin/sendmail -oi -f "$FROM" -t <<MAIL
From: Macro Memory Monitor <$FROM>
To: $TO
Subject: [$LEVEL] Macro Memory Monitor - $HOST
Content-Type: text/plain; charset=UTF-8

MACRO MEMORY MONITOR v$VERSION
Macro Network - Managed IT & Cloud Services

Server: $HOST
Date: $(date '+%F %T %Z')

Previous status: $PREVIOUS
Current status: $LEVEL
Reason: $REASON

Total RAM: ${RAM_TOTAL_MB} MiB
Available RAM: ${RAM_MB} MiB (${RAM_PCT}%)
Swap: $SWAP_TEXT
Average swap traffic: $PAGING_TEXT
Memory pressure PSI: $PSI_TEXT
New OOM kills: $OOM_TEXT

Manual verification recommended.

No automatic corrective action has been performed.
No services have been restarted.
No memory or swap settings have been modified.

Macro Network
https://macronetwork.it

Open-source software - MIT License
MAIL
then
    save_state "$LEVEL" || exit 1
    PENDING_COUNT=0
    save_counters || exit 1
    log "ALERT accepted by local mail system: $LEVEL"
else
    log "ERROR: mail submission failed"
    exit 1
fi

exit 0
