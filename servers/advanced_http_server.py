#!/usr/bin/env python3
"""
高级HTTP文件服务器
支持SSL、用户认证、访问日志等功能
"""

import http.server
import socketserver
import os
import sys
import argparse
import json
import hashlib
import base64
import logging
from datetime import datetime
from urllib.parse import unquote
import ssl

class AdvancedFileServerHandler(http.server.SimpleHTTPRequestHandler):
    """高级文件服务器处理器"""
    
    def __init__(self, *args, **kwargs):
        self.share_directory = kwargs.pop('share_directory', '.')
        self.auth_enabled = kwargs.pop('auth_enabled', False)
        self.auth_file = kwargs.pop('auth_file', None)
        self.access_log = kwargs.pop('access_log', None)
        super().__init__(*args, **kwargs)
    
    def log_message(self, format, *args):
        """自定义日志格式"""
        timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        message = format % args
        
        # 输出到控制台
        print(f"[{timestamp}] {message}")
        
        # 写入访问日志
        if self.access_log:
            try:
                with open(self.access_log, 'a', encoding='utf-8') as f:
                    f.write(f"[{timestamp}] {self.access_log}: {message}\n")
            except:
                pass
    
    def check_auth(self):
        """检查用户认证"""
        if not self.auth_enabled:
            return True
        
        auth_header = self.headers.get('Authorization')
        if not auth_header:
            return False
        
        try:
            auth_type, auth_string = auth_header.split(' ', 1)
            if auth_type.lower() != 'basic':
                return False
            
            # 解码用户凭据
            decoded = base64.b64decode(auth_string).decode('utf-8')
            username, password = decoded.split(':', 1)
            
            # 验证用户凭据
            if self.auth_file:
                return self.verify_user(username, password)
            else:
                # 简单的默认认证 (用户名: admin, 密码: admin)
                return username == 'admin' and password == 'admin'
        except:
            return False
    
    def verify_user(self, username, password):
        """验证用户凭据"""
        try:
            with open(self.auth_file, 'r') as f:
                users = json.load(f)
            
            if username in users:
                stored_hash = users[username]
                # 简单的哈希验证 (实际生产环境中应使用更安全的方法)
                return hashlib.sha256(password.encode()).hexdigest() == stored_hash
        except:
            pass
        return False
    
    def send_auth_request(self):
        """发送认证请求"""
        self.send_response(401)
        self.send_header('WWW-Authenticate', 'Basic realm="File Server"')
        self.send_header('Content-type', 'text/html')
        self.end_headers()
        
        auth_page = '''
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <title>需要认证 - 文件服务器</title>
            <style>
                body { font-family: Arial, sans-serif; margin: 50px; background-color: #f5f5f5; }
                .container { max-width: 400px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
                h1 { color: #333; text-align: center; }
                .error { color: #d32f2f; background: #ffebee; padding: 10px; border-radius: 4px; margin-bottom: 20px; }
            </style>
        </head>
        <body>
            <div class="container">
                <h1>🔒 需要认证</h1>
                <div class="error">请输入有效的用户名和密码访问文件服务器</div>
                <p>默认账号: admin / admin</p>
            </div>
        </body>
        </html>
        '''
        
        self.wfile.write(auth_page.encode('utf-8'))
    
    def do_GET(self):
        """处理GET请求"""
        # 检查认证
        if not self.check_auth():
            self.send_auth_request()
            return
        
        # 改变工作目录
        os.chdir(self.share_directory)
        
        # 记录访问
        client_ip = self.client_address[0]
        self.log_message(f"访问: {client_ip} - {self.path}")
        
        return super().do_GET()
    
    def do_HEAD(self):
        """处理HEAD请求"""
        if not self.check_auth():
            self.send_auth_request()
            return
        
        os.chdir(self.share_directory)
        return super().do_HEAD()

def create_ssl_context(cert_file, key_file):
    """创建SSL上下文"""
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(cert_file, key_file)
    return context

def main():
    parser = argparse.ArgumentParser(description='高级文件服务器')
    parser.add_argument('--port', '-p', type=int, default=8443, help='服务器端口 (默认: 8443)')
    parser.add_argument('--directory', '-d', type=str, default='.', help='共享目录 (默认: 当前目录)')
    parser.add_argument('--bind', '-b', type=str, default='0.0.0.0', help='绑定地址 (默认: 0.0.0.0)')
    parser.add_argument('--auth', action='store_true', help='启用用户认证')
    parser.add_argument('--auth-file', type=str, help='用户认证文件路径')
    parser.add_argument('--ssl', action='store_true', help='启用SSL加密')
    parser.add_argument('--cert-file', type=str, default='server.crt', help='SSL证书文件')
    parser.add_argument('--key-file', type=str, default='server.key', help='SSL私钥文件')
    parser.add_argument('--log-file', type=str, help='访问日志文件路径')
    
    args = parser.parse_args()
    
    # 检查共享目录
    share_dir = os.path.abspath(args.directory)
    if not os.path.exists(share_dir):
        print(f"错误: 目录 '{share_dir}' 不存在")
        sys.exit(1)
    
    # 检查SSL文件
    if args.ssl:
        if not os.path.exists(args.cert_file):
            print(f"SSL证书文件 '{args.cert_file}' 不存在")
            print("请使用以下命令生成自签名证书:")
            print(f"openssl req -x509 -newkey rsa:4096 -keyout {args.key_file} -out {args.cert_file} -days 365 -nodes")
            sys.exit(1)
        
        if not os.path.exists(args.key_file):
            print(f"SSL私钥文件 '{args.key_file}' 不存在")
            sys.exit(1)
    
    print(f"🚀 启动高级文件服务器...")
    print(f"📁 共享目录: {share_dir}")
    print(f"🌐 绑定地址: {args.bind}:{args.port}")
    print(f"🔐 认证: {'启用' if args.auth else '禁用'}")
    print(f"🔒 SSL: {'启用' if args.ssl else '禁用'}")
    print("-" * 50)
    
    try:
        with socketserver.TCPServer((args.bind, args.port), 
                                   lambda *args, **kwargs: AdvancedFileServerHandler(
                                       *args, 
                                       share_directory=share_dir,
                                       auth_enabled=args.auth,
                                       auth_file=args.auth_file,
                                       access_log=args.log_file,
                                       **kwargs)) as httpd:
            
            if args.ssl:
                print("🔒 配置SSL加密...")
                context = create_ssl_context(args.cert_file, args.key_file)
                httpd.socket = context.wrap_socket(httpd.socket, server_side=True)
                print(f"🌐 HTTPS访问地址: https://{args.bind}:{args.port}")
            else:
                print(f"🌐 HTTP访问地址: http://{args.bind}:{args.port}")
            
            print(f"按 Ctrl+C 停止服务器")
            httpd.serve_forever()
            
    except KeyboardInterrupt:
        print("\n✅ 服务器已停止")
    except OSError as e:
        if e.errno == 98:
            print(f"错误: 端口 {args.port} 已被占用")
        else:
            print(f"错误: {e}")
        sys.exit(1)

if __name__ == '__main__':
    main()