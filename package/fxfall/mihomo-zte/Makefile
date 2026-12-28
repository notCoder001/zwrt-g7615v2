#
# Prebuilt Mihomo core for ZTE ZX279133 (ZXSEC) targets.
#
# 目的：把 core 固化进固件 squashfs（/usr/bin/mihomo），
#   1) prism-ctl 的 resolve 链本就会回落到 /usr/bin/mihomo；
#   2) /lib/upgrade/prism.sh 只在 /rom/usr/bin/mihomo 不存在时才保留 overlay 的 core，
#      所以固件一旦自带 core，升级后会自动丢弃 overlay 里的旧 core，不再出现"旧 core 遮蔽新固件"。
#
include $(TOPDIR)/rules.mk

PKG_NAME:=mihomo-zte
PKG_VERSION:=1.19.34.5
PKG_RELEASE:=1

# 上游 release tag 与二进制文件名仍使用 1.19.34-zxsec.5；
# OpenWrt 25.12 的 apk 包版本号只接受数字和点，因此包版本号写成 1.19.34.5。
MIHOMO_UPSTREAM_VERSION:=1.19.34-zxsec.5

PKG_SOURCE:=mihomo-linux-arm64-v$(MIHOMO_UPSTREAM_VERSION).gz
PKG_SOURCE_URL:=https://github.com/v62p7w24s9-pixel/mihomo-zte/releases/download/v$(MIHOMO_UPSTREAM_VERSION)
PKG_HASH:=7ec63a1d8c813b3fea314e4a2080713f8868135aefe3d3be314cb9f0031c907c

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define Package/mihomo-zte
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=Web Servers/Proxies
  TITLE:=Mihomo core (ZTE ZX279133 ZXSEC build)
  URL:=https://github.com/v62p7w24s9-pixel/mihomo-zte
  DEPENDS:=@aarch64
  PROVIDES:=mihomo
endef

define Package/mihomo-zte/description
  Prebuilt Mihomo (Meta) core built for ZTE ZX279133 with ZXSEC hardware
  acceleration support, installed to /usr/bin/mihomo so that Prism always
  falls back to a firmware-provided core of known version.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	gzip -dc $(DL_DIR)/$(PKG_SOURCE) > $(PKG_BUILD_DIR)/mihomo
	chmod 0755 $(PKG_BUILD_DIR)/mihomo
endef

define Build/Configure
endef

define Build/Compile
endef

define Package/mihomo-zte/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/mihomo $(1)/usr/bin/mihomo
endef

$(eval $(call BuildPackage,mihomo-zte))
