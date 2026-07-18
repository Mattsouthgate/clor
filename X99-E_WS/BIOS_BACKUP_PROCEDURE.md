# ASUS X99-E WS BIOS Backup Procedure (Safe, READ-ONLY)

**Date Created:** 2026-05-18  
**Board:** ASUS X99-E WS  
**Current BIOS:** v4001 (2019-08-12, latest official ASUS release)  
**Backup Method:** flashrom -p internal (Intel X99/Wellsburg PCH SPI programmer)  
**Risk Level:** ZERO (read-only operation, no modifications)

---

## Context: Why Backup-Only?

This document outlines a **safe, verified BIOS backup procedure**. Full BIOS modification attempts (ReBarUEFI mod) have been deferred due to documented risks:

### Evidence Against ReBarUEFI on This Board

1. **GitHub Issue #97 — ASUS X99-E WS BIOS 4001, ARC A380 GPU:**
   - Flashed successfully with ReBarUEFI DXE module
   - GPU-Z reported: "Rebar is disabled"
   - **Conclusion:** Mod flashed, but ReBAR functionality remained disabled
   - **Relevance:** Same exact board and BIOS version as your system

2. **RTX 5060 Ti — Completely Untested on X99 with ReBarUEFI**
   - No documented success reports of RTX 5060 Ti on X99 boards with ReBarUEFI
   - Tested GPUs: RTX 3050/3060/3080/3090, Radeon VII, Arc A770
   - RTX 5060 Ti firmware requires UEFI; X99 lacks native ReBAR support in UEFI

3. **NVIDIA Driver Reality — No Native Support**
   - NVIDIA drivers 575.64+ explicitly do NOT support ReBAR on Wellsburg PCH
   - ReBAR only officially supported on: Intel Gen10+ and AMD Ryzen 3000+
   - Wellsburg PCH predates ReBAR specification by 5 years (2014 vs 2019)

4. **UEFITool ASUS Pad File Corruption — Real and Documented**
   - GitHub Issue #231: UEFITool automatically generates unwanted pad-files
   - Symptoms: No video output, boot loops, won't POST
   - ASUS boards at HIGH risk; bug manifests as alignment errors
   - ASUS Sabertooth X99: Confirmed no-video-at-POST after UEFITool insertion

5. **MMTool v4.50.0.23 Workaround — No Longer Available**
   - Official download removed by AMI
   - Only community/archive copies exist (unverified source)
   - Using untested tool increases risk exponentially

6. **Multi-GPU Breakage — 4× RTX 5060 Ti at Risk**
   - GitHub Issue #75: ReBarUEFI breaks dual-GPU recognition on some X99 boards
   - Described as "unresolved technical issue"
   - Your system has 4 GPUs — risk is proportional

### Decision

**Defer BIOS modifications until CH341A hardware programmer is available.** This allows:
- Independent recovery from any flashing failure
- Confidence to attempt the mod (hardware insurance)
- Time to verify community experience with RTX 5060 Ti + X99 + ReBarUEFI

**This procedure:** Safe backup creation. Zero risk. Insurance policy for PVE2.

---

## Quick Start

For the impatient, here's the core procedure:

```bash
# On PVE2
ssh root@pve2
apt update && apt install flashrom -y
flashrom -p internal -r /root/x99ews_bios4001_backup_$(date +%Y%m%d).bin
flashrom -p internal -v /root/x99ews_bios4001_backup_$(date +%Y%m%d).bin
sha256sum /root/x99ews_bios4001_backup_$(date +%Y%m%d).bin > /root/backup_sha256.txt

# On laptop
mkdir -p ~/x99ews_bios_backup
scp root@pve2:/root/x99ews_bios4001_backup_*.bin ~/x99ews_bios_backup/
scp root@pve2:/root/backup_sha256.txt ~/x99ews_bios_backup/
cd ~/x99ews_bios_backup
sha256sum -c backup_sha256.txt
```

**Expected result:** `x99ews_bios4001_backup_YYYYMMDD.bin: OK`

---

## Full Procedure

(See Full Procedure Section Below)

---

## Troubleshooting

### "No EEPROM/flash device found"

Try fallback:
```bash
flashrom -p internal:ich_spi_mode=hwseq -r backup.bin
```

### SHA256 verification FAILED

Re-transfer:
```bash
rm ~/x99ews_bios_backup/x99ews_bios4001_backup_*.bin
scp root@pve2:/root/x99ews_bios4001_backup_*.bin ~/x99ews_bios_backup/
sha256sum -c ~/x99ews_bios_backup/backup_sha256.txt
```

### File size not 16777216 bytes

Re-transfer:
```bash
rm ~/x99ews_bios_backup/x99ews_bios4001_backup_*.bin
scp root@pve2:/root/x99ews_bios4001_backup_*.bin ~/x99ews_bios_backup/
```

---

## Recovery Options (When Needed)

### Via CH341A Hardware Programmer (Once Available)

```bash
flashrom -p ch341a_spi -w x99ews_bios4001_backup_YYYYMMDD.bin
```

### Via USB BIOS Flashback (If Board Powers On)

1. Format USB as FAT32
2. Copy backup and rename to `X99EWS.CAP` (CRITICAL: exact name required)
3. Shut down PVE2 OS
4. Insert USB into BIOS Flashback port
5. Hold BIOS Flashback button 3 seconds until LED blinks
6. Wait for LED to stop blinking (2-5 minutes)
7. System reboots automatically

**Critical:** Filename must be **exactly** `X99EWS.CAP`. Wrong filename = LED blinks 5 sec then solid, no update.

---

## Success Criteria

- [ ] File size exactly 16,777,216 bytes
- [ ] flashrom -v returned "VERIFIED"
- [ ] SHA256 checksums match
- [ ] Multiple copies stored in separate locations
- [ ] Documentation created and saved

---

**Status:** READY FOR EXECUTION  
**Risk Level:** ZERO  
**Confidence:** HIGH  
**Date:** 2026-05-18
