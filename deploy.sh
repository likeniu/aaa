#!/bin/bash

# 统一文件服务器部署脚本
# 提供多种部署方案选择

set -e

echo "🚀 文件服务器部署向导"
echo "======================"
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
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

log_purple() {
    echo -e "${PURPLE}[CHOICE]${NC} $1"
}

# 检查系统信息
check_system() {
    log_info "检查系统信息..."
    
    # 检查操作系统
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$NAME
        VER=$VERSION_ID
        log_success "操作系统: $OS $VER"
    else
        log_warning "无法识别操作系统版本"
        OS="Unknown"
    fi
    
    # 检查架构
    ARCH=$(uname -m)
    log_info "系统架构: $ARCH"
    
    # 检查是否为root用户
    if [[ $EUID -eq 0 ]]; then
        log_info "以root权限运行"
        NEED_ROOT=true
    else
        log_info "非root权限运行"
        NEED_ROOT=false
    fi
}

# 显示部署方案选择
show_deployment_options() {
    echo ""
    echo "📋 请选择部署方案:"
    echo "=================="
    echo ""
    echo "1. 🐍 Python HTTP服务器"
    echo "   • 简单快速，适合开发和测试"
    echo "   • 支持目录浏览和文件下载"
    echo "   • 端口: 8000"
    echo ""
    echo "2. 🚀 Nginx文件服务器"
    echo "   • 高性能，适合生产环境"
    echo "   • 支持静态文件缓存"
    echo "   • 端口: 80"
    echo ""
    echo "3. 🐳 Docker容器化部署"
    echo "   • 便于部署和迁移"
    echo "   • 支持多种服务器配置"
    echo "   • 端口: 8000, 8443, 80, 443"
    echo ""
    echo "4. 🔧 高级Python服务器"
    echo "   • 支持SSL和用户认证"
    echo "   • 适合安全要求较高的环境"
    echo "   • 端口: 8443 (HTTPS), 8080 (HTTP)"
    echo ""
    echo "5. 📖 显示所有方案使用说明"
    echo "6. 🚪 退出"
    echo ""
}

# 等待用户选择
get_user_choice() {
    while true; do
        read -p "请输入选择 (1-6): " choice
        case $choice in
            1|2|3|4|5|6)
                echo $choice
                break
                ;;
            *)
                log_error "无效选择，请输入 1-6 之间的数字"
                ;;
        esac
    done
}

# 执行Python HTTP服务器部署
deploy_python_server() {
    log_info "开始部署Python HTTP服务器..."
    
    if [ "$NEED_ROOT" = true ]; then
        bash scripts/deploy_python_server.sh
    else
        log_warning "某些操作需要root权限，尝试使用sudo..."
        sudo bash scripts/deploy_python_server.sh
    fi
}

# 执行Nginx服务器部署
deploy_nginx_server() {
    log_info "开始部署Nginx文件服务器..."
    
    if [ "$NEED_ROOT" = true ]; then
        bash scripts/deploy_nginx_server.sh
    else
        sudo bash scripts/deploy_nginx_server.sh
    fi
}

# 执行Docker服务器部署
deploy_docker_server() {
    log_info "开始部署Docker文件服务器..."
    bash scripts/deploy_docker_server.sh
}

# 部署高级Python服务器
deploy_advanced_server() {
    log_info "开始部署高级Python服务器..."
    
    # 设置可执行权限
    chmod +x servers/advanced_http_server.py
    
    echo ""
    log_info "高级服务器选项:"
    echo "1. 仅启动HTTP服务器 (端口: 8080)"
    echo "2. 启动带认证的HTTPS服务器 (端口: 8443)"
    echo "3. 启动完整配置服务器 (HTTP + HTTPS + 认证)"
    echo ""
    
    read -p "请选择配置 (1-3): " config_choice
    
    case $config_choice in
        1)
            echo "启动HTTP服务器..."
            python3 servers/advanced_http_server.py --port 8080 --directory . --bind 0.0.0.0
            ;;
        2)
            echo "启动HTTPS服务器..."
            # 检查SSL证书
            if [ ! -f "ssl/server.crt" ] || [ ! -f "ssl/server.key" ]; then
                log_info "生成SSL证书..."
                mkdir -p ssl
                openssl req -x509 -newkey rsa:4096 -keyout ssl/server.key -out ssl/server.crt -days 365 -nodes \
                    -subj "/C=CN/ST=Beijing/L=Beijing/O=FileServer/OU=IT/CN=localhost"
            fi
            python3 servers/advanced_http_server.py --ssl --cert-file ssl/server.crt --key-file ssl/server.key --port 8443 --directory . --bind 0.0.0.0 --auth
            ;;
        3)
            echo "启动完整配置服务器..."
            # 检查SSL证书
            if [ ! -f "ssl/server.crt" ] || [ ! -f "ssl/server.key" ]; then
                log_info "生成SSL证书..."
                mkdir -p ssl
                openssl req -x509 -newkey rsa:4096 -keyout ssl/server.key -out ssl/server.crt -days 365 -nodes \
                    -subj "/C=CN/ST=Beijing/L=Beijing/O=FileServer/OU=IT/CN=localhost"
            fi
            # 后台启动HTTP服务器
            python3 servers/advanced_http_server.py --port 8080 --directory . --bind 0.0.0.0 --auth &
            # 前台启动HTTPS服务器
            python3 servers/advanced_http_server.py --ssl --cert-file ssl/server.crt --key-file ssl/server.key --port 8443 --directory . --bind 0.0.0.0 --auth
            ;;
        *)
            log_error "无效选择"
            ;;
    esac
}

# 显示使用说明
show_usage_guide() {
    cat << 'EOF'

📖 文件服务器使用说明
====================

🐍 Python HTTP服务器
--------------------
快速启动:
  python3 servers/simple_http_server.py --port 8000 --directory /path/to/share

参数说明:
  --port, -p: 服务器端口 (默认: 8000)
  --directory, -d: 共享目录 (默认: 当前目录)
  --bind, -b: 绑定地址 (默认: 0.0.0.0)
  --password: 访问密码 (可选)

示例:
  # 共享当前目录
  python3 servers/simple_http_server.py
  
  # 共享指定目录
  python3 servers/simple_http_server.py --directory /var/www/files --port 8080
  
  # 绑定到特定IP
  python3 servers/simple_http_server.py --bind 192.168.1.100

🚀 Nginx文件服务器
------------------
配置文件: config/nginx-file-server.conf

主要特性:
  • 高性能静态文件服务
  • 自动目录浏览
  • 静态文件缓存
  • 访问日志记录

部署命令:
  sudo bash scripts/deploy_nginx_server.sh

访问地址: http://localhost

🐳 Docker容器化
---------------
启动命令:
  bash scripts/deploy_docker_server.sh

服务端口:
  • Python HTTP: 8000
  • 高级HTTPS: 8443
  • 高级HTTP: 8080
  • Nginx HTTP: 80
  • Nginx HTTPS: 443

Docker管理:
  cd docker
  docker-compose up -d                    # 启动所有服务
  docker-compose --profile advanced up -d # 启动高级服务
  docker-compose down                     # 停止所有服务
  docker-compose logs -f [service]        # 查看日志

🔧 高级Python服务器
------------------
功能特性:
  • SSL/HTTPS支持
  • 用户认证
  • 访问日志
  • 安全性增强

启动命令:
  # 基础HTTPS服务器
  python3 servers/advanced_http_server.py --ssl --cert-file server.crt --key-file server.key
  
  # 带认证的服务器
  python3 servers/advanced_http_server.py --auth --auth-file config/users.json
  
  # 完整配置
  python3 servers/advanced_http_server.py --ssl --auth --cert-file server.crt --key-file server.key --auth-file config/users.json

参数说明:
  --ssl: 启用SSL加密
  --cert-file: SSL证书文件
  --key-file: SSL私钥文件
  --auth: 启用用户认证
  --auth-file: 用户认证文件
  --log-file: 访问日志文件

🔒 SSL证书生成
--------------
生成自签名证书:
  openssl req -x509 -newkey rsa:4096 -keyout server.key -out server.crt -days 365 -nodes \
    -subj "/C=CN/ST=Beijing/L=Beijing/O=FileServer/OU=IT/CN=localhost"

📁 目录结构
----------
/home/engine/project/
├── servers/           # 服务器实现
├── scripts/           # 部署脚本
├── config/            # 配置文件
├── docker/            # Docker相关文件
├── docs/              # 使用文档
└── README.md

🌐 网络访问
-----------
本地访问: http://localhost:8000
网络访问: http://$(hostname -I | awk '{print $1}'):8000

⚠️ 注意事项
-----------
1. 确保防火墙允许相应端口
2. 定期备份重要文件
3. 生产环境建议使用HTTPS
4. 合理设置文件权限
5. 监控访问日志

EOF
}

# 主函数
main() {
    check_system
    
    while true; do
        show_deployment_options
        choice=$(get_user_choice)
        
        case $choice in
            1)
                deploy_python_server
                break
                ;;
            2)
                deploy_nginx_server
                break
                ;;
            3)
                deploy_docker_server
                break
                ;;
            4)
                deploy_advanced_server
                break
                ;;
            5)
                show_usage_guide
                echo ""
                read -p "按回车键继续..." -r
                ;;
            6)
                echo "👋 感谢使用，再见！"
                exit 0
                ;;
            *)
                log_error "无效选择"
                ;;
        esac
    done
}

# 脚本入口
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi