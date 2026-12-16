#!/bin/sh
# 去掉登录界面：把 userStore 的 isLogin 置真，并预填后端固定 token
# 定位 store 初始化片段：t=zt(!1) 是 isLogin，o=zt("") 是 accessToken，s=zt("") 是 refreshToken
for f in "$@"; do
  perl -i -pe 's/\Qt=zt(!1),n=zt(!1),r=zt(""),a=zt({}),i=zt([]),o=zt(""),s=zt("")\E/t=zt(!0),n=zt(!1),r=zt(""),a=zt({}),i=zt([]),o=zt("suricata-console-token"),s=zt("suricata-console-token")/' "$f"
done
