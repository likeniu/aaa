#!/bin/bash

# 部署Python HTTP文件服务器脚本
# 适用于Linux系统

set -e

echo "🚀 开始部署Python HTTP文件服务器..."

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

# 检查Python环境
check_python() {
    log_info "检查Python环境..."
    
    if ! command -v python3 &> /dev/null; then
        log_error "Python3未安装，请先安装Python3"
        echo "Ubuntu/Debian: sudo apt update && sudo apt install python3"
        echo "CentOS/RHEL: sudo yum install python3"
        echo "Fedora: sudo dnf install python3"
        exit 1
    fi
    
    python_version=$(python3 --version 2>&1 | awk '{print $2}')
    log_success "Python版本: $python_version"
}

# 创建必要的目录
create_directories() {
    log_info "创建目录结构..."
    
    # 创建共享目录
    mkdir -p /var/www/files
    mkdir -p /var/log/file-server
    mkdir -p /etc/file-server
    
    log_success "目录创建完成"
}

# 设置权限
set_permissions() {
    log_info "设置文件权限..."
    
    # 设置脚本执行权限
    chmod +x servers/simple_http_server.py
    chmod +x servers/advanced_http_server.py
    
    # 设置目录权限
    chmod 755 /var/www/files
    chmod 755 /var/log/file-server
    chmod 755 /etc/file-server
    
    log_success "权限设置完成"
}

# 创建systemd服务文件
create_systemd_service() {
    log_info "创建systemd服务..."
    
    cat > /tmp/file-server-python.service << 'EOF'
[Unit]
Description=Python File Server
After=network.target

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=/var/www/files
ExecStart=/usr/bin/python3 /home/engine/project/servers/simple_http_server.py --port 8000 --directory /var/www/files --bind 0.0.0.0
Restart=always
RestartSec=10

# 环境变量
Environment=PYTHONUNBUFFERED=1

# 安全设置
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/var/www/files /var/log/file-server

[Install]
WantedBy=multi-user.target
EOF

    sudo mv /tmp/file-server-python.service /etc/systemd/system/
    sudo systemctl daemon-reload
    
    log_success "systemd服务创建完成"
}

# 复制配置文件
copy_configs() {
    log_info "复制配置文件..."
    
    # 复制用户认证配置
    cp config/users.json /etc/file-server/
    
    log_success "配置文件复制完成"
}

# 创建测试文件
create_test_files() {
    log_info "创建测试文件..."
    
    cat > /var/www/files/index.html << 'EOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>文件服务器 - 欢迎页面</title>
    <style>
        body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            margin: 0; 
            padding: 20px; 
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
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
        <h1>📁 文件服务器</h1>
        <div class="info">
            <p>🎉 欢迎使用Python文件服务器！</p>
            <p>📍 服务器地址: <strong>http://your-server-ip:8000</strong></p>
            <p>📂 共享目录: <code>/var/www/files</code></p>
        </div>
        <a href="/" class="button">🌐 浏览文件</a>
        <a href="javascript:void(0)" class="button">📋 使用说明</a>
    </div>
</body>
</html>
EOF

    # 创建一些测试文件
    echo "这是一个测试文件" > /var/www/files/test.txt
    echo "Hello, File Server!" > /var/www/files/hello.txt
    
    # 创建测试目录
    mkdir -p /var/www/files/documents
    echo "这是一个文档文件" > /var/www/files/documents/sample.txt
    
    log_success "测试文件创建完成"
}

# 启动服务
start_service() {
    log_info "启动文件服务器服务..."
    
    sudo systemctl enable file-server-python
    sudo systemctl start file-server-python
    
    sleep 2
    
    if sudo systemctl is-active --quiet file-server-python; then
        log_success "服务启动成功"
        log_info "服务地址: http://localhost:8000"
    else
        log_error "服务启动失败"
        sudo systemctl status file-server-python
        exit 1
    fi
}

# 显示使用说明
show_usage() {
    echo ""
    echo "🎉 Python文件服务器部署完成！"
    echo "================================"
    echo ""
    echo "📋 服务管理命令:"
    echo "  启动服务: sudo systemctl start file-server-python"
    echo "  停止服务: sudo systemctl stop file-server-python"
    echo "  重启服务: sudo systemctl restart file-server-python"
    echo "  查看状态: sudo systemctl status file-server-python"
    echo "  查看日志: sudo journalctl -u file-server-python -f"
    echo ""
    echo "🌐 访问地址:"
    echo "  本地访问: http://localhost:8000"
    echo "  网络访问: http://$(hostname -I | awk '{print $1}'):8000"
    echo ""
    echo "📂 共享目录: /var/www/files"
    echo "📝 日志目录: /var/log/file-server"
    echo "⚙️  配置目录: /etc/file-server"
    echo ""
    echo "🔧 高级服务器:"
    echo "  运行高级服务器: python3 servers/advanced_http_server.py --auth --port 8443"
    echo "  查看帮助: python3 servers/advanced_http_server.py --help"
    echo ""
}

# 主函数
main() {
    echo "======================================"
    echo "   Python HTTP文件服务器部署脚本"
    echo "======================================"
    echo ""
    
    check_python
    create_directories
    set_permissions
    create_systemd_service
    copy_configs
    create_test_files
    start_service
    show_usage
    
    log_success "🎉 部署完成！"
}

# 执行主函数
main "$@"