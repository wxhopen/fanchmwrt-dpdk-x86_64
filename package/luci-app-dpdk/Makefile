include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI app for DPDK port binding
LUCI_PKGARCH:=all
LUCI_DEPENDS:=+luci-compat +luci-base +dpdk +pciutils

PKG_NAME:=luci-app-dpdk
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
