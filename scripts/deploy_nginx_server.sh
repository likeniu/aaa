#!/bin/bash

# 部署Nginx文件服务器脚本
# 适用于Linux系统

set -e

echo "🚀 开始部署Nginx文件服务器..."

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查是否为root用户
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "此脚本需要root权限运行，请使用 sudo 执行"
        exit 1
    fi
}

# 检查Nginx是否安装
check_nginx() {
    log_info "检查Nginx环境..."
    
    if ! command -v nginx &> /dev/null; then
        log_warning "Nginx未安装，开始安装..."
        install_nginx
    else
        nginx_version=$(nginx -v 2>&1 | awk '{print $3}' | tr -d '/')
        log_success "Nginx已安装: $nginx_version"
    fi
}

# 安装Nginx
install_nginx() {
    log_info "安装Nginx..."
    
    # 检测操作系统类型
    if [ -f /etc/debian_version ]; then
        # Ubuntu/Debian
        log_info "检测到Debian/Ubuntu系统"
        apt update
        apt install -y nginx
    elif [ -f /etc/redhat-release ]; then
        # CentOS/RHEL/Fedora
        log_info "检测到RedHat/CentOS系统"
        yum install -y nginx || dnf install -y nginx
    else
        log_error "不支持的操作系统"
        exit 1
    fi
    
    # 启用并启动Nginx
    systemctl enable nginx
    systemctl start nginx
    
    log_success "Nginx安装完成"
}

# 创建必要的目录
create_directories() {
    log_info "创建目录结构..."
    
    mkdir -p /var/www/files
    mkdir -p /var/log/nginx/file-server
    mkdir -p /etc/nginx/sites-available
    mkdir -p /etc/nginx/sites-enabled
    
    log_success "目录创建完成"
}

# 复制配置文件
copy_configs() {
    log_info "复制Nginx配置文件..."
    
    # 复制主配置文件
    cp config/nginx-file-server.conf /etc/nginx/sites-available/file-server
    
    # 创建符号链接启用站点
    ln -sf /etc/nginx/sites-available/file-server /etc/nginx/sites-enabled/
    
    # 删除默认站点配置 (可选)
    if [ -f /etc/nginx/sites-enabled/default ]; then
        rm -f /etc/nginx/sites-enabled/default
    fi
    
    log_success "配置文件复制完成"
}

# 创建systemd服务
create_systemd_service() {
    log_info "创建Nginx文件服务器服务..."
    
    cat > /etc/systemd/system/file-server.service << 'EOF'
[Unit]
Description=Nginx File Server
After=network.target nginx.service

[Service]
Type=forking
User=www-data
Group=www-data
WorkingDirectory=/var/www/files
ExecStart=/usr/sbin/nginx
ExecReload=/usr/sbin/nginx -s reload
ExecStop=/usr/sbin/nginx -s quit
PrivateTmp=true
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    
    log_success "systemd服务创建完成"
}

# 创建测试文件
create_test_files() {
    log_info "创建测试文件..."
    
    # 创建欢迎页面
    cat > /var/www/files/index.html << 'EOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Nginx文件服务器 - 欢迎页面</title>
    <style>
        body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            margin: 0; 
            padding: 20px; 
            background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
            color: white;
            min-height: 100vh;
        }
        .container { 
            max-width: 800px; 
            margin: 0 auto; 
            text-align: center;
            background: rgba(255,255,255,0.1);
            padding: 40px;
            border-radius: 20px;
            backdrop-filter: blur(10px);
            box-shadow: 0 8px 32px rgba(31, 38, 135, 0.37);
        }
        h1 { 
            font-size: 3em; 
            margin-bottom: 20px;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.3);
        }
        .info {
            font-size: 1.2em;
            margin: 20px 0;
            padding: 15px;
            background: rgba(255,255,255,0.2);
            border-radius: 10px;
        }
        .feature {
            text-align: left;
            margin: 20px 0;
            padding: 15px;
            background: rgba(255,255,255,0.1);
            border-radius: 10px;
        }
        .button {
            display: inline-block;
            padding: 12px 24px;
            margin: 10px;
            background: rgba(255,255,255,0.2);
            color: white;
            text-decoration: none;
            border-radius: 25px;
            border: 2px solid rgba(255,255,255,0.3);
            transition: all 0.3s ease;
        }
        .button:hover {
            background: rgba(255,255,255,0.3);
            transform: translateY(-2px);
            box-shadow: 0 5px 15px rgba(0,0,0,0.2);
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Nginx文件服务器</h1>
        <div class="info">
            <p>🎉 欢迎使用高性能Nginx文件服务器！</p>
            <p>📍 服务器地址: <strong>http://your-server-ip</strong></p>
            <p>📂 共享目录: <code>/var/www/files</code></p>
        </div>
        
        <div class="feature">
            <h3>✨ 服务器特性</h3>
            <ul>
                <li>🔥 高性能Nginx引擎</li>
                <li>📁 自动目录浏览</li>
                <li>🔒 静态文件缓存</li>
                <li>📊 访问日志记录</li>
                <li>🌐 跨平台兼容</li>
            </ul>
        </div>
        
        <a href="/" class="button">🌐 浏览文件</a>
        <a href="javascript:void(0)" class="button">📋 使用说明</a>
    </div>
</body>
</html>
EOF

    # 创建测试文件
    echo "这是一个测试文件 - Nginx服务器" > /var/www/files/test.txt
    echo "Hello, Nginx File Server!" > /var/www/files/hello.txt
    
    # 创建测试目录和文件
    mkdir -p /var/www/files/documents /var/www/files/images /var/www/files/downloads
    
    echo "这是一个文档文件" > /var/www/files/documents/sample.txt
    echo "下载文件示例" > /var/www/files/downloads/example.txt
    
    # 创建一些示例文件
    for i in {1..5}; do
        echo "示例文件 $i" > /var/www/files/file_$i.txt
    done
    
    log_success "测试文件创建完成"
}

# 设置权限
set_permissions() {
    log_info "设置文件权限..."
    
    # 设置目录权限
    chown -R www-data:www-data /var/www/files
    chmod -R 755 /var/www/files
    
    # 设置日志权限
    chown -R www-data:adm /var/log/nginx/file-server
    chmod 755 /var/log/nginx/file-server
    
    log_success "权限设置完成"
}

# 测试Nginx配置
test_nginx_config() {
    log_info "测试Nginx配置..."
    
    if nginx -t; then
        log_success "Nginx配置测试通过"
    else
        log_error "Nginx配置测试失败"
        exit 1
    fi
}

# 启动服务
start_service() {
    log_info "启动Nginx文件服务器..."
    
    # 重载Nginx配置
    systemctl reload nginx
    
    # 启用并启动文件服务器服务
    systemctl enable file-server
    systemctl start file-server
    
    sleep 2
    
    if systemctl is-active --quiet file-server; then
        log_success "服务启动成功"
    else
        log_warning "服务状态检查失败，但Nginx主服务可能正常运行"
    fi
    
    # 检查Nginx主服务状态
    if systemctl is-active --quiet nginx; then
        log_success "Nginx服务运行正常"
    else
        log_error "Nginx服务未运行"
        systemctl status nginx
        exit 1
    fi
}

# 配置防火墙
configure_firewall() {
    log_info "配置防火墙..."
    
    # 检测防火墙类型并配置
    if command -v ufw &> /dev/null; then
        # Ubuntu/Debian UFW
        log_info "配置UFW防火墙..."
        ufw allow 80/tcp
        ufw allow 443/tcp
        log_success "UFW防火墙配置完成"
    elif command -v firewall-cmd &> /dev/null; then
        # CentOS/RHEL FirewallD
        log_info "配置FirewallD..."
        firewall-cmd --permanent --add-service=http
        firewall-cmd --permanent --add-service=https
        firewall-cmd --reload
        log_success "FirewallD配置完成"
    else
        log_warning "未检测到防火墙或防火墙配置跳过"
    fi
}

# 显示使用说明
show_usage() {
    echo ""
    echo "🎉 Nginx文件服务器部署完成！"
    echo "================================"
    echo ""
    echo "📋 服务管理命令:"
    echo "  重启服务: sudo systemctl restart nginx"
    echo "  重载配置: sudo systemctl reload nginx"
    echo "  查看状态: sudo systemctl status nginx"
    echo "  查看配置: sudo nginx -t"
    echo ""
    echo "🌐 访问地址:"
    echo "  本地访问: http://localhost"
    echo "  网络访问: http://$(hostname -I | awk '{print $1}')"
    echo ""
    echo "📂 共享目录: /var/www/files"
    echo "📝 访问日志: /var/log/nginx/file-server-access.log"
    echo "⚠️  错误日志: /var/log/nginx/file-server-error.log"
    echo "⚙️  配置文件: /etc/nginx/sites-available/file-server"
    echo ""
    echo "📊 性能优化:"
    echo "  • 启用静态文件缓存"
    echo "  • 支持大文件传输"
    echo "  • 自动目录浏览"
    echo "  • 安全访问控制"
    echo ""
}

# 主函数
main() {
    echo "======================================"
    echo "   Nginx文件服务器部署脚本"
    echo "======================================"
    echo ""
    
    check_root
    check_nginx
    create_directories
    copy_configs
    create_systemd_service
    create_test_files
    set_permissions
    test_nginx_config
    start_service
    configure_firewall
    show_usage
    
    log_success "🎉 部署完成！"
}

# 执行主函数
main "$@"