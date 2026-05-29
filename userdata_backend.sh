#!/bin/bash
set -euxo pipefail
exec > /var/log/user-data.log 2>&1

APP_DIR="/home/ec2-user/app"

dnf update -y
dnf install -y nodejs npm git nginx
systemctl disable --now firewalld || true

mkdir -p "$APP_DIR"
chown -R ec2-user:ec2-user "$APP_DIR"

if [ -n "${github_token}" ]; then
  REPO_URL="https://${github_token}@${github_backend_repo}.git"
else
  REPO_URL="https://${github_backend_repo}.git"
fi

sudo -u ec2-user git clone --branch main "$REPO_URL" "$APP_DIR"

cd "$APP_DIR"
sudo -u ec2-user npm install --omit=dev

cat > "$APP_DIR/.env" <<ENVVARS
PORT=3000
USE_JSON_STORAGE=false
DB_HOST=${db_host}
DB_USER=${db_user}
DB_PASSWORD=${db_password}
DB_NAME=${db_name}
ENVVARS

chown ec2-user:ec2-user "$APP_DIR/.env"

cat > /etc/systemd/system/backend.service <<'SERVICE'
[Unit]
Description=Node backend
After=network.target
[Service]
Type=simple
User=ec2-user
WorkingDirectory=/home/ec2-user/app
EnvironmentFile=/home/ec2-user/app/.env
ExecStart=/usr/bin/npm start
Restart=always
RestartSec=5
[Install]
WantedBy=multi-user.target
SERVICE

cat > /etc/nginx/conf.d/backend.conf <<'NGINX'
server {
    listen 80;
    server_name _;
    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
NGINX

rm -f /etc/nginx/conf.d/default.conf || true
systemctl daemon-reload
systemctl enable --now backend
systemctl enable --now nginx
echo "Backend setup complete"