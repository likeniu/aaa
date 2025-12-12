# 使用官方Python镜像
FROM python:3.9-slim

# 设置工作目录
WORKDIR /app

# 复制服务器脚本
COPY servers/ ./servers/
COPY config/ ./config/

# 安装依赖
RUN pip install --no-cache-dir flask

# 创建必要的目录
RUN mkdir -p /var/www/files /var/log/file-server

# 设置权限
RUN chmod +x servers/*.py

# 暴露端口
EXPOSE 8000 8443

# 设置环境变量
ENV PYTHONUNBUFFERED=1

# 启动命令
CMD ["python3", "servers/simple_http_server.py", "--directory", "/var/www/files", "--bind", "0.0.0.0", "--port", "8000"]