# ===== 1. 参数：第一次安装手填；已装过的机器留空，会自动读取现值，不用再输 =====
DOMAIN=""            # 第一次安装换成你的域名；留空则从 /root/cert 目录自动读
PANEL_PORT=""        # 第一次安装换成你 3x-ui 面板当前的端口；留空则从面板数据库自动读
PANEL_PATH=""        # 第一次安装换成你 3x-ui 面板的根路径（必须保留首尾斜杠 /）；留空自动读
[ -z "$DOMAIN" ] && DOMAIN=$(ls /root/cert | head -n1)
[ -z "$PANEL_PORT" ] && PANEL_PORT=$(python3 -c "import sqlite3;print(sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"select value from settings where key='webPort'\").fetchone()[0])")
[ -z "$PANEL_PATH" ] && PANEL_PATH=$(python3 -c "import sqlite3;print(sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"select value from settings where key='webBasePath'\").fetchone()[0])")
echo "域名=$DOMAIN 端口=$PANEL_PORT 路径=$PANEL_PATH"
CERT_DIR="/root/cert/${DOMAIN}" # 3x-ui 默认证书目录

# ===== 2. 安装 Nginx 与 Git 并拉取最新青青草原网页 可自定义=====
apt update && apt install -y nginx git
rm -rf /var/www/qingqingcaoyuan
git clone --depth=1 https://github.com/bigcow666/qingqingcaoyuan-web.git /var/www/qingqingcaoyuan
cp -f /var/www/qingqingcaoyuan/index.htm /var/www/qingqingcaoyuan/index.html 2>/dev/null

# ===== 清理 git 历史隐藏文件（保持目录纯净安全）=====
rm -rf /var/www/qingqingcaoyuan/.git

# ===== 3. Nginx 权限分离：主进程 root 读证书，worker 用 www-data 干活 =====
sed -i 's/^user .*/user www-data;/' /etc/nginx/nginx.conf

# ===== 4. 清理默认站点与旧 sock 文件 =====
rm -f /etc/nginx/sites-enabled/* /etc/nginx/conf.d/default.conf
rm -f /dev/shm/reality.sock

# ===== 5. 写入完整 Nginx 配置（仅启用内部 reality.sock，零端口占用，防证书泄露）=====
cat > /etc/nginx/conf.d/qingqingcaoyuan.conf <<EOF
server {
    listen unix:/dev/shm/reality.sock ssl default_server;
    server_name _;
    ssl_reject_handshake on;
}

server {
    listen unix:/dev/shm/reality.sock ssl http2;

    server_name ${DOMAIN};

    ssl_certificate ${CERT_DIR}/fullchain.pem;
    ssl_certificate_key ${CERT_DIR}/privkey.pem;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    root /var/www/qingqingcaoyuan;
    index index.html index.htm;

    location / {
        try_files \$uri \$uri/ =404;
    }

    location ^~ ${PANEL_PATH} {
        # 默认按面板开启了 HTTPS 反代；若你的面板没开 HTTPS，把下面 https 改成 http 即可
        proxy_pass https://127.0.0.1:${PANEL_PORT};
        proxy_ssl_verify off;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host ${DOMAIN};
        proxy_set_header X-Forwarded-Proto https;
    }
}
EOF

# ===== 6. 配置开机/重启自动清理旧 sock 并赋予 666 权限 =====
mkdir -p /etc/systemd/system/nginx.service.d
cat > /etc/systemd/system/nginx.service.d/override.conf <<EOF
[Service]
ExecStartPre=-/bin/rm -f /dev/shm/reality.sock
ExecStartPost=-/bin/chmod 666 /dev/shm/reality.sock
EOF

# ===== 7. 启动 Nginx 并验证网页与 sock 状态 =====
systemctl daemon-reload
nginx -t && systemctl enable nginx && systemctl restart nginx

echo "=== 检查 reality.sock 与本地网页响应 ==="
ls -l /dev/shm/reality.sock
curl -Ik --unix-socket /dev/shm/reality.sock https://${DOMAIN}
