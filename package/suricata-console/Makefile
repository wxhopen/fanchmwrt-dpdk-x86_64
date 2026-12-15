include $(TOPDIR)/rules.mk

PKG_NAME:=suricata-console
PKG_VERSION:=0.1.0
PKG_RELEASE:=1

# 前端静态资源（标准 tarball，OpenWrt 自动下载并解压）
PKG_SOURCE:=suricata-console-web-0.1.0.tar.gz
PKG_SOURCE_URL:=https://github.com/niezhicheng/suricata-console/releases/download/v0.1.0/
PKG_HASH:=skip

PKG_LICENSE:=Apache-2.0

include $(INCLUDE_DIR)/package.mk

define Package/suricata-console
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Suricata IDS/IPS web console
  URL:=https://github.com/niezhicheng/suricata-console
  DEPENDS:=+dockerd +docker
endef

define Package/suricata-console/description
  Suricata web console (Go backend + Vue frontend).
  Backend is a static Go binary; frontend is prebuilt static assets.
endef

# 下载后端静态二进制（CGO_ENABLED=0，可在 musl 上运行）
define Build/Prepare
	$(call Build/Prepare/Default)
	( curl -L --retry 3 -sS -o $(PKG_BUILD_DIR)/suricata-console \
		https://github.com/niezhicheng/suricata-console/releases/download/v0.1.0/suricata-console-linux-amd64 \
	  || wget -q -O $(PKG_BUILD_DIR)/suricata-console \
		https://github.com/niezhicheng/suricata-console/releases/download/v0.1.0/suricata-console-linux-amd64 ) \
	|| { echo "ERROR: suricata-console binary download failed"; exit 1; }
	chmod +x $(PKG_BUILD_DIR)/suricata-console
endef

# 预编译二进制 + 静态资源，无编译步骤
define Build/Compile
	true
endef

define Package/suricata-console/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_DIR) $(1)/usr/share/suricata-console/web
	$(INSTALL_DIR) $(1)/usr/libexec
	$(INSTALL_DIR) $(1)/etc/init.d

	$(INSTALL_BIN) $(PKG_BUILD_DIR)/suricata-console $(1)/usr/bin/suricata-console
	$(CP) $(PKG_BUILD_DIR)/index.html $(1)/usr/share/suricata-console/web/ 2>/dev/null || true
	$(CP) $(PKG_BUILD_DIR)/assets $(1)/usr/share/suricata-console/web/ 2>/dev/null || true
	$(CP) $(PKG_BUILD_DIR)/favicon.ico $(1)/usr/share/suricata-console/web/ 2>/dev/null || true

	$(INSTALL_BIN) ./files/suricata-console-run.sh $(1)/usr/libexec/suricata-console-run.sh
	$(INSTALL_BIN) ./files/suricata-console.init $(1)/etc/init.d/suricata-console
	$(INSTALL_CONF) ./files/config.yaml $(1)/usr/share/suricata-console/config.yaml
endef

$(eval $(call BuildPackage,suricata-console))
