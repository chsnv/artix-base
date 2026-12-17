#!/bin/sh
#
# artix-base — Phase 6: system tweaks (/etc) — zram, battery limit, logs, modules.
# Copyright (c) 2025 Cosqun Hesenov.  MIT licensed (see LICENSE).
#
# Run as your user (needs sudo), after Phase 2. Copies system/etc/ into /etc
# (existing files are backed up), then enables what they need.
#
#   • zram swap (zramen, 50% RAM, zstd) + zswap off   — no swap writes to SSD
#   • battery charge limit 70–80%  (Huawei MateBook only: huawei_wmi)
#   • syslog-ng: kernel.log + errors.log, trimmed at boot (no logrotate)
#   • modprobe/sysctl tweaks (Intel Wi-Fi, i915, hardening)
#
# Hardware-specific: huawei_wmi, i915 and iwlwifi options target THIS laptop
# (Huawei MCLF-XX, Intel Wi-Fi). On other hardware, drop those files first.

REPO="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SRC="$REPO/system/etc"

[ "$(id -u)" -ne 0 ] || { printf 'root ilə işlətmə — normal (wheel) istifadəçi lazımdır.\n' >&2; exit 1; }
[ -d "$SRC" ] || { printf 'tapılmadı: %s\n' "$SRC" >&2; exit 1; }

printf '\n== 1/4 == paketlər (zramen, wireless-regdb)\n'
sudo pacman -S --needed --noconfirm zramen zramen-openrc wireless-regdb

printf '\n== 2/4 == /etc faylları (köhnələr: /etc/*.bak-artix-base)\n'
find "$SRC" -type f | sort | while read -r f; do
	rel=${f#"$SRC"/}
	dst="/etc/$rel"
	[ -e "$dst" ] && ! cmp -s "$f" "$dst" && sudo cp -a "$dst" "$dst.bak-artix-base"
	sudo install -D -m "$( [ -x "$f" ] && echo 755 || echo 644 )" "$f" "$dst"
	printf '  ->  /etc/%s\n' "$rel"
done
# huawei_wmi used to be blacklisted here; the battery limit needs it loaded
sudo rm -f /etc/modprobe.d/huawei_wmi.conf /etc/modprobe.d/blacklist-huawei.conf

printf '\n== 3/4 == syslog-ng: kernel.log + errors.log\n'
CONF=/etc/syslog-ng/syslog-ng.conf
if [ -f "$CONF" ]; then
	[ -f "$CONF.bak-artix-base" ] || sudo cp -a "$CONF" "$CONF.bak-artix-base"
	sudo sed -i \
		-e 's|^\t# filter(f_kernel);|\tfilter(f_kernel);|' \
		-e 's|^\t# destination(d_kernel);|\tdestination(d_kernel);|' \
		-e 's|^\t# filter(f_err);|\tfilter(f_err);|' \
		-e 's|^\t# destination(d_errors);|\tdestination(d_errors);|' \
		"$CONF"
	if sudo syslog-ng --syntax-only --cfgfile "$CONF"; then
		sudo rc-service syslog-ng restart 2>/dev/null || true
	else
		printf '  ! syntax xətası — köhnə ayar qaytarıldı\n' >&2
		sudo cp -a "$CONF.bak-artix-base" "$CONF"
	fi
else
	printf '  ! syslog-ng yoxdur — keçildi\n'
fi

printf '\n== 4/4 == servislər + indi tətbiq et\n'
sudo rc-update add zramen default
sudo rc-update add local default
sudo sysctl --system >/dev/null
sudo rc-service zramen start 2>/dev/null || true
for s in /etc/local.d/zswap-off.start /etc/local.d/battery-limit.start; do
	sudo "$s" 2>/dev/null || printf '  ! %s işləmədi (bu cihazda dəstəklənmir?)\n' "$s"
done

cat <<'EOF'

✅ Faza 6 bitdi. Yoxla:
   zramctl                                                     # /dev/zram0 zstd
   cat /sys/module/zswap/parameters/enabled                    # N
   cat /sys/devices/platform/huawei-wmi/charge_control_thresholds  # 70 80
   ⚠ i915/iwlwifi parametrləri yalnız yenidən başladandan sonra tətbiq olunur.
EOF
