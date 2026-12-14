include $(TOPDIR)/rules.mk

PKG_NAME:=numactl
PKG_VERSION:=2.0.18
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/numactl/numactl.git
PKG_SOURCE_VERSION:=v2.0.18
PKG_MIRROR_HASH:=skip

PKG_LICENSE:=LGPL-2.1-or-later GPL-2.0-or-later
PKG_FIXUP:=autoreconf

include $(INCLUDE_DIR)/package.mk

define Package/numactl
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=NUMA support library (libnuma)
  URL:=https://github.com/numactl/numactl
  DEPENDS:=@TARGET_x86_64
endef

define Package/numactl/description
  numactl provides libnuma, the NUMA (Non-Uniform Memory Access) API
  required by DPDK on x86 for socket-aware memory allocation.
endef

CONFIGURE_ARGS += \
	--libdir=/usr/lib \
	--disable-dependency-tracking

define Build/InstallDev
	$(INSTALL_DIR) $(1)/usr/include
	$(CP) $(PKG_INSTALL_DIR)/usr/include/numa.h $(1)/usr/include/ 2>/dev/null || true
	$(CP) $(PKG_INSTALL_DIR)/usr/include/numaif.h $(1)/usr/include/ 2>/dev/null || true
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/libnuma.so* $(1)/usr/lib/ 2>/dev/null || true
endef

define Package/numactl/install
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/libnuma.so.* $(1)/usr/lib/ 2>/dev/null || true
	$(INSTALL_DIR) $(1)/usr/bin
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/numactl $(1)/usr/bin/ 2>/dev/null || true
endef

$(eval $(call BuildPackage,numactl))
