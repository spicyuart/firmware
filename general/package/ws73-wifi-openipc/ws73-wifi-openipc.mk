################################################################################
#
# ws73-wifi-openipc
#
################################################################################

WS73_WIFI_OPENIPC_VERSION = 0de1ca2f4f9947ffa64ff82b2c975673e35a94b6
WS73_WIFI_OPENIPC_SITE = $(call github,gtxaspec,ws73v100-wifi,$(WS73_WIFI_OPENIPC_VERSION))
# host-python3: the platform target runs hconfig_to_ini.py to make ws73_cfg.ini.
WS73_WIFI_OPENIPC_DEPENDENCIES = host-python3 linux

# shortcut: upstream ships no LICENSE file; its modules declare
# MODULE_LICENSE("GPL"). Say so until upstream states a version.
WS73_WIFI_OPENIPC_LICENSE = GPL-2.0

WS73_WIFI_OPENIPC_CFG = $(@D)/build/config/ws73_default.config

# The tree's default config hardcodes its author's toolchain and kernel paths.
# _PRE_WLAN_WIRELESS_EXT is turned off: it pulls in the wext scan code
# (iwe_stream_*), which needs CONFIG_CFG80211_WEXT, and wpa_supplicant talks
# nl80211 anyway.
# The tree's default is SDIO; the WS73 here sits on USB (ffff:3733), so the bus
# is forced to USB. Upstream's default paths are /etc/ws73*; they go back to
# /system/wifi, where the files are linked (see the install step).
# The tree's default power gpio is -1 (no power control); the chip here was
# tested with gpio 0, level 0 (the values in the ini of the first build that
# ran on the camera); -1 was not tried on hardware.
define WS73_WIFI_OPENIPC_CONFIGURE_CMDS
	$(SED) 's|^WSCFG_CROSS_COMPILE=.*|WSCFG_CROSS_COMPILE="$(TARGET_CROSS)"|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|^WSCFG_KERNEL_DIR=.*|WSCFG_KERNEL_DIR="$(LINUX_DIR)"|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|^_PRE_WLAN_WIRELESS_EXT=y|# _PRE_WLAN_WIRELESS_EXT is not set|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|^WSCFG_BUS_SDIO=y|# WSCFG_BUS_SDIO is not set|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|^# WSCFG_BUS_USB is not set|WSCFG_BUS_USB=y|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|="/etc/ws73|="/system/wifi/ws73|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|^CONFIG_INI_HOST_GPIO=.*|CONFIG_INI_HOST_GPIO=0|' $(WS73_WIFI_OPENIPC_CFG)
	$(SED) 's|^CONFIG_INI_HOST_GPIO_POWER_ON_LEVEL=.*|CONFIG_INI_HOST_GPIO_POWER_ON_LEVEL=0|' $(WS73_WIFI_OPENIPC_CFG)
endef

# One job at the top level: the sub-makes pick their own -j, and an outer
# jobserver broke the config step.
define WS73_WIFI_OPENIPC_BUILD_CMDS
	$(MAKE1) -C $(@D) platform
	$(MAKE1) -C $(@D) wifi
endef

# The driver opens its firmware and ini under /system/wifi (CONFIG_INI_FILE_PATH
# and the plat module's blob paths). The files live in /usr/etc/ws73, where the
# vendor's own images keep them, and /system/wifi points there.
# firmware/us/ is the upstream set; firmware/e/ is the other regional build.
define WS73_WIFI_OPENIPC_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0644 $(@D)/output/bin/ws73v100_plat.ko \
		$(TARGET_DIR)/lib/modules/$(LINUX_VERSION_PROBED)/extra/ws73v100_plat.ko
	$(INSTALL) -D -m 0644 $(@D)/output/bin/ws73v100.ko \
		$(TARGET_DIR)/lib/modules/$(LINUX_VERSION_PROBED)/extra/ws73v100.ko
	$(INSTALL) -d -m 0755 $(TARGET_DIR)/usr/etc/ws73
	$(INSTALL) -m 0644 -t $(TARGET_DIR)/usr/etc/ws73 \
		$(@D)/firmware/us/ws73.bin \
		$(@D)/firmware/us/wifi_cali.bin \
		$(@D)/firmware/us/btc_cali.bin \
		$(@D)/firmware/us/wow.bin \
		$(@D)/output/bin/ws73_cfg.ini
	$(INSTALL) -d -m 0755 $(TARGET_DIR)/system/wifi
	ln -snf /usr/etc/ws73 $(TARGET_DIR)/system/wifi/ws73
	ln -snf /usr/etc/ws73/ws73_cfg.ini $(TARGET_DIR)/system/wifi/ws73_cfg.ini
endef

$(eval $(generic-package))
