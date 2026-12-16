include $(TOPDIR)/rules.mk

PKG_NAME:=dpdk
PKG_VERSION:=24.11
PKG_RELEASE:=1

PKG_SOURCE:=dpdk-$(PKG_VERSION).tar.xz
PKG_SOURCE_URL:=https://fast.dpdk.org/rel/
PKG_HASH:=0b1abc1fda430192ac7eb2ac9f8d83f268a32cd1bb7995b1d6ee8009c67f8f8f

PKG_LICENSE:=BSD-3-Clause

include $(INCLUDE_DIR)/package.mk
include $(INCLUDE_DIR)/meson.mk

define Package/dpdk
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=Data Plane Development Kit (net/igc PMD)
  URL:=https://www.dpdk.org
  DEPENDS:=@TARGET_x86_64 +numactl +zlib +jansson +libpcap +libelf
endef

define Package/dpdk/description
  DPDK user-space data plane with the Intel net/igc PMD (I225/I226 2.5G),
  plus testpmd and l2fwd example applications.
endef

# 最小化构建：只编译 net/igc 等所需驱动与 testpmd/l2fwd，缩短时间、减小体积。
MESON_ARGS += \
	-Ddefault_library=shared \
	-Dplatform=generic \
	-Dcpu_instruction_set=generic \
	-Denable_drivers=net/igc,net/igb,net/e1000,net/ixgbe,net/i40e,net/ring,net/tap,net/null \
	-Denable_apps=test-pmd \
	-Dexamples=l2fwd \
	-Denable_docs=false \
	-Dtests=false

define Package/dpdk/install
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/librte_*.so* $(1)/usr/lib/ 2>/dev/null || true
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/libdpdk*.so* $(1)/usr/lib/ 2>/dev/null || true
	$(INSTALL_DIR) $(1)/usr/bin
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/dpdk-testpmd $(1)/usr/bin/ 2>/dev/null || true
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/dpdk-l2fwd $(1)/usr/bin/ 2>/dev/null || true
	$(INSTALL_DIR) $(1)/usr/libexec
	$(INSTALL_BIN) ./files/dpdk-bind.sh $(1)/usr/libexec/dpdk-bind.sh
	$(INSTALL_BIN) ./files/dpdk-apply.sh $(1)/usr/libexec/dpdk-apply.sh
endef

$(eval $(call BuildPackage,dpdk))
