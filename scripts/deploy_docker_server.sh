#!/bin/bash

# Docker文件服务器部署脚本
# 适用于Linux系统

set -e

echo "🐳 开始部署Docker文件服务器..."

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
    echo -e "${PURPLE}[DOCKER]${NC} $1"
}

# 检查Docker环境
check_docker() {
    log_info "检查Docker环境..."
    
    if ! command -v docker &> /dev/null; then
        log_error "Docker未安装，请先安装Docker"
        echo "Ubuntu/Debian: curl -fsSL https://get.docker.com -o get-docker.sh && sh get-docker.sh"
        echo "CentOS/RHEL: yum install -y docker"
        echo "安装完成后: sudo systemctl start docker && sudo systemctl enable docker"
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null; then
        log_warning "Docker Compose未安装，请先安装Docker Compose"
        echo "安装命令: sudo curl -L \"https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)\" -o /usr/local/bin/docker-compose && sudo chmod +x /usr/local/bin/docker-compose"
        exit 1
    fi
    
    docker_version=$(docker --version)
    compose_version=$(docker-compose --version)
    log_success "Docker版本: $docker_version"
    log_success "Docker Compose版本: $compose_version"
}

# 检查Docker服务状态
check_docker_service() {
    log_info "检查Docker服务状态..."
    
    if ! systemctl is-active --quiet docker; then
        log_warning "Docker服务未运行，尝试启动..."
        sudo systemctl start docker
        sleep 2
    fi
    
    if systemctl is-active --quiet docker; then
        log_success "Docker服务运行正常"
    else
        log_error "Docker服务启动失败"
        exit 1
    fi
}

# 创建必要的目录和文件
prepare_environment() {
    log_info "准备Docker环境..."
    
    # 创建SSL目录
    mkdir -p docker/ssl
    mkdir -p docker/nginx
    
    # 检查SSL证书是否存在
    if [ ! -f "docker/ssl/server.crt" ] || [ ! -f "docker/ssl/server.key" ]; then
        log_warning "SSL证书不存在，生成自签名证书..."
        generate_ssl_cert
    fi
    
    # 复制配置文件
    cp config/nginx-file-server.conf docker/nginx/
    
    log_success "环境准备完成"
}

# 生成SSL证书
generate_ssl_cert() {
    log_info "生成自签名SSL证书..."
    
    cd docker/ssl
    
    # 生成私钥和证书
    openssl req -x509 -newkey rsa:4096 -keyout server.key -out server.crt -days 365 -nodes \
        -subj "/C=CN/ST=Beijing/L=Beijing/O=FileServer/OU=IT/CN=localhost"
    
    chmod 600 server.key
    chmod 644 server.crt
    
    cd - > /dev/null
    
    log_success "SSL证书生成完成"
}

# 创建示例数据
create_sample_data() {
    log_info "创建示例数据..."
    
    # 创建一些测试文件
    mkdir -p sample_data/documents
    mkdir -p sample_data/images
    mkdir -p sample_data/downloads
    
    echo "欢迎使用Docker文件服务器" > sample_data/welcome.txt
    echo "这是一个文档文件" > sample_data/documents/sample.txt
    echo "下载文件示例" > sample_data/downloads/example.zip
    
    # 创建多个文件用于测试
    for i in {1..10}; do
        echo "这是测试文件 $i" > sample_data/test_file_$i.txt
    done
    
    log_success "示例数据创建完成"
}

# 构建Docker镜像
build_images() {
    log_info "构建Docker镜像..."
    
    # 构建Python文件服务器镜像
    log_purple "构建Python HTTP服务器镜像..."
    docker-compose -f docker/docker-compose.yml build file-server-python
    
    log_purple "构建高级文件服务器镜像..."
    docker-compose -f docker/docker-compose.yml build file-server-advanced
    
    log_success "Docker镜像构建完成"
}

# 启动服务
start_services() {
    log_info "启动Docker服务..."
    
    # 启动基础服务
    log_purple "启动Python HTTP服务器..."
    docker-compose -f docker/docker-compose.yml up -d file-server-python
    
    # 等待服务启动
    sleep 5
    
    # 检查服务状态
    if docker-compose -f docker/docker-compose.yml ps | grep -q "Up"; then
        log_success "服务启动成功"
    else
        log_error "服务启动失败"
        docker-compose -f docker/docker-compose.yml ps
        exit 1
    fi
}

# 启动高级服务 (可选)
start_advanced_services() {
    log_info "启动高级服务 (可选)..."
    
    read -p "是否启动高级文件服务器 (带认证和SSL)? [y/N]: " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_purple "启动高级文件服务器..."
        docker-compose -f docker/docker-compose.yml --profile advanced up -d file-server-advanced
        
        log_purple "启动Nginx服务器..."
        docker-compose -f docker/docker-compose.yml --profile nginx up -d file-server-nginx
        
        log_success "高级服务启动完成"
    else
        log_info "跳过高级服务启动"
    fi
}

# 显示服务状态
show_service_status() {
    log_info "显示服务状态..."
    
    echo ""
    echo "🐳 Docker容器状态:"
    echo "===================="
    docker-compose -f docker/docker-compose.yml ps
    
    echo ""
    echo "🌐 服务访问地址:"
    echo "================"
    
    # 获取本机IP地址
    local_ip=$(hostname -I | awk '{print $1}')
    
    echo "• Python HTTP服务器:     http://$local_ip:8000"
    echo "• 高级HTTPS服务器:       https://$local_ip:8443"
    echo "• 高级HTTP服务器:        http://$local_ip:8080"
    echo "• Nginx HTTP服务器:      http://$local_ip:80"
    echo "• Nginx HTTPS服务器:     https://$local_ip:443"
    
    echo ""
    echo "📊 Docker资源使用情况:"
    echo "======================"
    docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}"
}

# 显示Docker管理命令
show_management_commands() {
    echo ""
    echo "📋 Docker管理命令:"
    echo "=================="
    echo ""
    echo "服务管理:"
    echo "  启动所有服务:    cd docker && docker-compose up -d"
    echo "  启动高级服务:    cd docker && docker-compose --profile advanced up -d"
    echo "  停止所有服务:    cd docker && docker-compose down"
    echo "  重启服务:        cd docker && docker-compose restart"
    echo "  查看日志:        cd docker && docker-compose logs -f [service_name]"
    echo ""
    echo "容器管理:"
    echo "  进入容器:        docker exec -it file-server-python /bin/bash"
    echo "  查看状态:        docker-compose -f docker/docker-compose.yml ps"
    echo "  查看资源使用:    docker stats"
    echo ""
    echo "数据管理:"
    echo "  查看数据卷:      docker volume ls | grep file-server"
    echo "  备份数据:        docker run --rm -v file_server_file_data:/data -v \$(pwd):/backup alpine tar czf /backup/file_data_backup.tar.gz /data"
    echo "  清理数据:        docker volume rm file_server_file_data"
}

# 显示使用说明
show_usage() {
    echo ""
    echo "🎉 Docker文件服务器部署完成！"
    echo "================================"
    echo ""
    
    # 获取本机IP地址
    local_ip=$(hostname -I | awk '{print $1}')
    
    echo "🌍 访问地址:"
    echo "-----------"
    echo "• 本地访问: http://localhost:8000"
    echo "• 网络访问: http://$local_ip:8000"
    echo ""
    
    echo "📂 数据卷信息:"
    echo "-------------"
    echo "• 文件数据: file_server_file_data"
    echo "• Python日志: file_server_python_logs"
    echo "• 高级服务日志: file_server_advanced_logs"
    echo "• Nginx日志: file_server_nginx_logs"
    echo ""
    
    echo "💾 数据存储位置:"
    echo "---------------"
    echo "• Docker数据卷: /var/lib/docker/volumes/"
    echo "• 示例数据目录: ./sample_data/"
    echo "• 配置文件: ./config/"
    echo ""
}

# 主函数
main() {
    echo "======================================"
    echo "   Docker文件服务器部署脚本"
    echo "======================================"
    echo ""
    
    check_docker
    check_docker_service
    prepare_environment
    create_sample_data
    build_images
    start_services
    start_advanced_services
    show_service_status
    show_management_commands
    show_usage
    
    log_success "🎉 Docker部署完成！"
}

# 执行主函数
main "$@"