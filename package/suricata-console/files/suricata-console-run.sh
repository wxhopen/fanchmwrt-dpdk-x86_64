#!/bin/sh
# 切到配置目录再启动（后端从 CWD 读取 config.yaml）
cd /etc/suricata-console
exec /usr/bin/suricata-console
