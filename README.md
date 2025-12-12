# 本地Linux文件服务器部署方案

本项目提供了多种在Linux系统中部署文件服务器的解决方案，适用于不同的使用场景。

## 部署方案概览

1. **Python HTTP服务器** - 最简单快速，适合开发和测试
2. **Nginx文件服务器** - 高性能，适合生产环境
3. **系统服务配置** - 后台运行，支持开机自启
4. **Docker容器化** - 便于部署和迁移

## 快速开始

### 方案1: Python HTTP服务器
```bash
# 运行简单HTTP服务器
./scripts/deploy_python_server.sh

# 或使用Python直接运行
python3 servers/simple_http_server.py
```

### 方案2: Nginx文件服务器
```bash
# 安装并配置Nginx
./scripts/deploy_nginx_server.sh

# 启动服务
sudo systemctl start file-server
sudo systemctl enable file-server
```

### 方案3: Docker容器化
```bash
# 构建并运行Docker容器
./scripts/deploy_docker_server.sh
```

## 文件结构

```
/home/engine/project/
├── servers/                 # 服务器实现
├── scripts/                 # 部署脚本
├── config/                  # 配置文件
├── docker/                  # Docker相关文件
├── docs/                    # 使用文档
└── README.md
```

## 系统要求

- Linux操作系统 (Ubuntu 18.04+, CentOS 7+, Debian 9+)
- Python 3.6+ (可选，用于Python服务器)
- Nginx (可选，用于Nginx服务器)
- Docker (可选，用于容器化部署)

详细使用说明请查看各目录下的文档。