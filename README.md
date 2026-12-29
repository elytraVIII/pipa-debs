# pipa-debs

Rebuilds **strictly Xiaomi Pad 6 (`pipa` / SM8250)-specific Debian 13 ("Trixie") ARM64 `.deb` packages** — no generic desktop or gaming packages — using the exact upstream sources, patch series, configs, and tuning flags from [`elytraVIII/PKGBUILDs-pipa`](https://github.com/elytraVIII/PKGBUILDs-pipa) (fork of `maakiopus/PKGBUILDs-pipa`).

Every build compiles natively on `ubuntu-24.04-arm` inside a `debian:trixie` container so ABI/glibc matches Debian 13 / LMDE 7 (`gigi`).

## Packages Built
| Package | Arch | Source |
| --- | --- | --- |
| `linux-pipa` (`7.4.0-8`) | `arm64` | `linux-7.4.tar.xz` + `maakiopus/linux-pipa-patches` `v7.4-pipa6` + `config-qcom-sm8250-pipa.aarch64` |
| `firmware-xiaomi-pipa` (`20241230-1`) | `all` | `pipa-mainline/xiaomi-pipa-firmware` (`842d35beffeda8c6d1b0e611b335543bf0e6b41e`) |
| `mesa-pipa` (`26.3.3-1`) | `arm64` | `mesa-26.3.3.tar.xz` + `0011`/`0012` Turnip UBWC patches + Cortex-A77 tuning |
| `device-xiaomi-pipa` (`3-31`) | `all` | `pipa` udev rules, ALSA UCM2, WirePlumber, HexagonRPCD, sensor bridge, sysctl, Wi-Fi power scripts |

## Output
Each CI run produces:
- Individual `.deb` packages
- `Packages`, `Packages.gz`, and `SHA256SUMS` (ready to serve as a flat APT repo or install directly via `dpkg -i`)
- Published as GitHub Release `pipa-debs-<run>`
