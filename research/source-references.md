# Source References (Phase 1)

1. **`sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware`**
   - URL: https://github.com/sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware
   - Model: JioFi 3 JMR541
   - Firmware Version: `3.10` (`FXN_JMR541_R3.10`)
   - Evidence: Full MTD partition layout (`mount.txt`) and partition images (`mtd0`–`mtd23`).
   - Confidence: High (matches JMR541 Foxconn MDM9207 layout).

2. **`uc-priyadmm/jiofiunlocked`**
   - URL: https://github.com/uc-priyadmm/jiofiunlocked
   - Model: JioFi 3 JMR540 & JMR541 (separate `system` zips for each model)
   - Evidence: `GUIDE.md`, `FAQs.md`, `JMR_541_original_system.zip`, `JMR541_unlocked_system.zip`. Documents Fastboot entry (remove battery, hold reset pinhole while inserting USB until LEDs turn RED).
   - Confidence: High for Fastboot entry procedure and JMR540 vs JMR541 image separation.

3. **Qualcomm MDM9207 Platform Documentation**
   - Evidence: ARM Cortex-A7 embedded Linux modem SoC, 2.4 GHz 802.11b/g/n companion WLAN.
   - Remaining Uncertainty: Exact WLAN chip and `cfg80211`/`qcacld`/`prima` driver interface combinations on JMR541 must be verified from the actual `system.img` and live device.
