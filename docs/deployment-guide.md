# 文件服务器部署指南

本指南详细说明如何在Linux系统中部署和配置文件服务器。

## 📋 目录

- [快速开始](#快速开始)
- [方案对比](#方案对比)
- [Python HTTP服务器](#python-http服务器)
- [Nginx文件服务器](#nginx文件服务器)
- [Docker容器化](#docker容器化)
- [高级配置](#高级配置)
- [安全设置](#安全设置)
- [故障排除](#故障排除)

## 🚀 快速开始

### 方式1: 使用部署向导

```bash
# 运行统一的部署向导
./deploy.sh
```

按照提示选择最适合您需求的部署方案。

### 方式2: 快速启动Python服务器

```bash
# 最简单的启动方式
python3 servers/simple_http_server.py

# 指定目录和端口
python3 servers/simple_http_server.py --port 8080 --directory /path/to/share
```

### 方式3: Docker一键部署

```bash
# 运行Docker部署脚本
bash scripts/deploy_docker_server.sh
```

## 📊 方案对比

| 特性 | Python HTTP | Nginx | Docker | 高级Python |
|------|-------------|-------|--------|------------|
| 部署难度 | ⭐ | ⭐⭐ | ⭐⭐⭐ | ⭐⭐ |
| 性能 | ⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ |
| 功能丰富度 | ⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| 安全性 | ⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| 可维护性 | ⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ |
| 适用场景 | 开发/测试 | 生产环境 | 容器化环境 | 安全要求高 |

## 🐍 Python HTTP服务器

### 特性

- ✅ 简单快速启动
- ✅ 目录浏览和文件下载
- ✅ 自定义UI界面
- ✅ 支持中文文件名
- ✅ 文件大小显示
- ✅ 导航功能

### 基本使用

```bash
# 共享当前目录
python3 servers/simple_http_server.py

# 共享指定目录
python3 servers/simple_http_server.py --directory /var/www/files

# 绑定到特定IP和端口
python3 servers/simple_http_server.py --bind 192.168.1.100 --port 8080

# 设置访问密码
python3 servers/simple_http_server.py --password mypassword
```

### 参数说明

| 参数 | 短参数 | 默认值 | 说明 |
|------|--------|--------|------|
| `--port` | `-p` | 8000 | 服务器端口 |
| `--directory` | `-d` | `.` | 共享目录 |
| `--bind` | `-b` | `0.0.0.0` | 绑定地址 |
| `--password` | - | - | 访问密码 |

### 系统服务配置

```bash
# 使用部署脚本自动配置
sudo bash scripts/deploy_python_server.sh

# 手动管理服务
sudo systemctl start file-server-python
sudo systemctl enable file-server-python
sudo systemctl status file-server-python
```

## 🚀 Nginx文件服务器

### 特性

- ✅ 高性能静态文件服务
- ✅ 自动目录浏览
- ✅ 静态文件缓存
- ✅ 访问日志记录
- ✅ 安全访问控制
- ✅ Gzip压缩支持

### 部署步骤

```bash
# 1. 运行部署脚本
sudo bash scripts/deploy_nginx_server.sh

# 2. 检查配置
sudo nginx -t

# 3. 启动服务
sudo systemctl restart nginx
```

### 配置说明

主要配置文件: `/etc/nginx/sites-available/file-server`

```nginx
# 核心配置说明
server {
    listen 80;                           # 监听端口
    server_name localhost;               # 服务器名称
    
    root /var/www/files;                 # 文件根目录
    autoindex on;                        # 启用目录浏览
    autoindex_exact_size on;             # 显示精确文件大小
    autoindex_localtime on;              # 显示本地时间
    
    location ~* \.(jpg|jpeg|png|gif|ico|css|js)$ {  # 静态文件缓存
        expires 1y;
    }
}
```

### 自定义配置

1. 修改端口:
```nginx
listen 8080;  # 改为8080端口
```

2. 启用SSL:
```nginx
listen 443 ssl http2;
ssl_certificate /path/to/certificate.crt;
ssl_certificate_key /path/to/private.key;
```

3. 添加访问控制:
```nginx
# 限制IP访问
allow 192.168.1.0/24;
deny all;
```

## 🐳 Docker容器化

### 特性

- ✅ 一键部署多服务
- ✅ 容器隔离安全
- ✅ 数据持久化
- ✅ 便于迁移和扩展
- ✅ 支持多架构

### 服务架构

```
┌─────────────────────────────────────────┐
│              Load Balancer              │
└─────────────────┬───────────────────────┘
                  │
    ┌─────────────┼─────────────┐
    │             │             │
┌───▼───┐    ┌────▼────┐   ┌───▼───┐
│ Nginx │    │ Python  │   │ Python│
│  :80  │    │  :8000  │   │ :8443 │
└───────┘    └─────────┘   └───────┘
    │             │             │
    └─────────────┼─────────────┘
                  │
         ┌────────▼────────┐
         │   Data Volumes  │
         │   /var/www/files│
         └─────────────────┘
```

### 部署方式

#### 方式1: 使用部署脚本

```bash
bash scripts/deploy_docker_server.sh
```

#### 方式2: 手动部署

```bash
# 1. 构建镜像
docker-compose -f docker/docker-compose.yml build

# 2. 启动基础服务
docker-compose -f docker/docker-compose.yml up -d

# 3. 启动高级服务
docker-compose -f docker/docker-compose.yml --profile advanced up -d

# 4. 查看状态
docker-compose -f docker/docker-compose.yml ps
```

### 服务端口

| 服务 | 端口 | 描述 |
|------|------|------|
| Python HTTP | 8000 | 基础HTTP服务 |
| Python HTTPS | 8443 | 高级HTTPS服务 |
| Advanced HTTP | 8080 | 高级HTTP服务 |
| Nginx HTTP | 80 | Nginx HTTP服务 |
| Nginx HTTPS | 443 | Nginx HTTPS服务 |

### 数据管理

```bash
# 查看数据卷
docker volume ls | grep file-server

# 备份数据
docker run --rm -v file_server_file_data:/data -v $(pwd):/backup alpine tar czf /backup/backup.tar.gz /data

# 恢复数据
docker run --rm -v file_server_file_data:/data -v $(pwd):/backup alpine tar xzf /backup/backup.tar.gz -C /

# 清理数据
docker-compose -f docker/docker-compose.yml down -v
```

## 🔧 高级配置

### SSL证书配置

#### 生成自签名证书

```bash
# 使用OpenSSL生成
openssl req -x509 -newkey rsa:4096 -keyout server.key -out server.crt -days 365 -nodes \
  -subj "/C=CN/ST=Beijing/L=Beijing/O=FileServer/OU=IT/CN=localhost"

# 使用脚本生成
mkdir ssl
bash -c "openssl req -x509 -newkey rsa:4096 -keyout ssl/server.key -out ssl/server.crt -days 365 -nodes -subj '/C=CN/ST=Beijing/L=Beijing/O=FileServer/OU=IT/CN=localhost'"
```

#### 证书自动续期

创建定时任务:
```bash
# 编辑crontab
crontab -e

# 添加以下行（每月1号续期证书）
0 0 1 * * /path/to/renew-ssl-cert.sh
```

### 用户认证配置

#### 创建用户文件

```bash
# 使用Python生成密码哈希
python3 -c "
import hashlib
password = 'your_password'
hashed = hashlib.sha256(password.encode()).hexdigest()
print(f'Password hash: {hashed}')
"

# 编辑用户配置文件
cat > config/users.json << EOF
{
  "admin": "8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918",
  "user1": "240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9"
}
EOF
```

### 访问控制

#### IP白名单 (Nginx)

```nginx
location / {
    allow 192.168.1.0/24;    # 允许内网
    allow 10.0.0.0/8;        # 允许VPN
    deny all;                 # 拒绝其他IP
    autoindex on;
}
```

#### 密码保护 (Nginx with Basic Auth)

```bash
# 安装Apache工具
sudo apt install apache2-utils  # Ubuntu/Debian
sudo yum install httpd-tools    # CentOS/RHEL

# 创建密码文件
sudo htpasswd -c /etc/nginx/.htpasswd username

# Nginx配置
location / {
    auth_basic "Restricted Area";
    auth_basic_user_file /etc/nginx/.htpasswd;
    autoindex on;
}
```

## 🔒 安全设置

### 防火墙配置

#### UFW (Ubuntu)

```bash
# 启用UFW
sudo ufw enable

# 允许必要端口
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 8000/tcp  # Python HTTP
sudo ufw allow 8443/tcp  # Python HTTPS

# 查看状态
sudo ufw status
```

#### FirewallD (CentOS/RHEL)

```bash
# 启动FirewallD
sudo systemctl enable firewalld
sudo systemctl start firewalld

# 允许端口
sudo firewall-cmd --permanent --add-service=http
sudo firewall-cmd --permanent --add-service=https
sudo firewall-cmd --permanent --add-port=8000/tcp
sudo firewall-cmd --permanent --add-port=8443/tcp

# 重载配置
sudo firewall-cmd --reload

# 查看状态
sudo firewall-cmd --list-all
```

### 文件权限设置

```bash
# 设置合理的文件权限
chmod 755 /var/www/files        # 目录权限
chmod 644 /var/www/files/*      # 文件权限
chown -R www-data:www-data /var/www/files  # 设置所有者

# 隐藏敏感文件
chmod 600 /etc/file-server/users.json
```

### 监控和日志

#### 日志文件位置

| 服务 | 访问日志 | 错误日志 |
|------|----------|----------|
| Python HTTP | `/var/log/file-server/access.log` | 控制台输出 |
| Nginx | `/var/log/nginx/file-server-access.log` | `/var/log/nginx/file-server-error.log` |
| Docker | `docker-compose logs` | `docker-compose logs` |

#### 实时监控

```bash
# 监控Nginx访问日志
sudo tail -f /var/log/nginx/file-server-access.log

# 监控Python服务器日志
sudo journalctl -u file-server-python -f

# 监控Docker容器日志
docker-compose -f docker/docker-compose.yml logs -f
```

## 🚨 故障排除

### 常见问题

#### 1. 端口被占用

```bash
# 查找占用端口的进程
sudo netstat -tulpn | grep :8000
sudo lsof -i :8000

# 杀死占用进程
sudo kill -9 <PID>
```

#### 2. 权限错误

```bash
# 检查文件权限
ls -la /var/www/files

# 修复权限
sudo chown -R www-data:www-data /var/www/files
sudo chmod -R 755 /var/www/files
```

#### 3. 服务无法启动

```bash
# 检查服务状态
sudo systemctl status nginx
sudo systemctl status file-server-python

# 查看错误日志
sudo journalctl -xe

# 重启服务
sudo systemctl restart nginx
```

#### 4. Docker容器问题

```bash
# 查看容器状态
docker-compose -f docker/docker-compose.yml ps

# 查看容器日志
docker-compose -f docker/docker-compose.yml logs [service_name]

# 重启容器
docker-compose -f docker/docker-compose.yml restart

# 重建容器
docker-compose -f docker/docker-compose.yml up -d --force-recreate
```

#### 5. SSL证书问题

```bash
# 检查证书文件
ls -la ssl/

# 验证证书
openssl x509 -in ssl/server.crt -text -noout

# 检查证书有效期
openssl x509 -in ssl/server.crt -noout -dates
```

### 性能优化

#### Nginx优化

```nginx
# 增加工作进程数
worker_processes auto;

# 调整连接数
worker_connections 1024;

# 启用文件缓存
open_file_cache max=1000 inactive=20s;
open_file_cache_valid 30s;
open_file_cache_min_uses 2;
open_file_cache_errors on;
```

#### Python服务器优化

```bash
# 使用多线程版本
python3 -m http.server 8000 --bind 0.0.0.0

# 或使用uWSGI
pip install uwsgi
uwsgi --http 0.0.0.0:8000 --wsgi-file server.py
```

### 备份策略

#### 自动备份脚本

```bash
#!/bin/bash
# backup-file-server.sh

BACKUP_DIR="/backup/file-server"
SOURCE_DIR="/var/www/files"
DATE=$(date +%Y%m%d_%H%M%S)

# 创建备份目录
mkdir -p $BACKUP_DIR

# 备份文件
tar -czf $BACKUP_DIR/files_backup_$DATE.tar.gz -C $SOURCE_DIR .

# 保留最近30天的备份
find $BACKUP_DIR -name "files_backup_*.tar.gz" -mtime +30 -delete

echo "Backup completed: files_backup_$DATE.tar.gz"
```

#### 定时备份

```bash
# 添加到crontab
crontab -e

# 每天凌晨2点备份
0 2 * * * /path/to/backup-file-server.sh
```

## 📞 支持

如遇到问题，请检查:

1. 系统日志: `journalctl -xe`
2. 服务状态: `systemctl status [service]`
3. 网络连接: `netstat -tulpn`
4. 防火墙设置: `ufw status` 或 `firewall-cmd --list-all`

更多帮助请查看项目README或提交Issue。