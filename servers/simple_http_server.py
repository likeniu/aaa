#!/usr/bin/env python3
"""
简单HTTP文件服务器
支持目录浏览和文件下载
"""

import http.server
import socketserver
import os
import sys
import argparse
import mimetypes
import io
from pathlib import Path

class CustomHTTPRequestHandler(http.server.SimpleHTTPRequestHandler):
    """自定义HTTP请求处理器"""
    
    def __init__(self, *args, **kwargs):
        # 设置文件服务器根目录
        self.share_directory = kwargs.pop('share_directory', '.')
        super().__init__(*args, **kwargs)
    
    def do_GET(self):
        """处理GET请求"""
        # 改变工作目录到共享目录
        os.chdir(self.share_directory)
        return super().do_GET()
    
    def list_directory(self, path):
        """自定义目录列表页面"""
        try:
            list = os.listdir(path)
        except OSError:
            self.send_error(404, "No permission to list directory")
            return None
        
        list.sort(key=lambda a: a.lower())
        r = []
        try:
            displaypath = os.path.relpath(path, self.share_directory)
        except ValueError:
            displaypath = path
        
        # HTML头部
        r.append('<!DOCTYPE html>')
        r.append('<html>')
        r.append('<head>')
        r.append('<meta charset="UTF-8">')
        r.append('<title>文件服务器 - %s</title>' % displaypath)
        r.append('<style>')
        r.append('''
        body { font-family: Arial, sans-serif; margin: 20px; background-color: #f5f5f5; }
        .container { max-width: 1000px; margin: 0 auto; background: white; padding: 20px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h1 { color: #333; border-bottom: 2px solid #007acc; padding-bottom: 10px; }
        .path { color: #666; font-size: 14px; margin-bottom: 20px; }
        .file-list { list-style: none; padding: 0; }
        .file-item { padding: 10px; border-bottom: 1px solid #eee; display: flex; align-items: center; }
        .file-item:hover { background-color: #f8f9fa; }
        .file-icon { margin-right: 10px; width: 20px; text-align: center; }
        .file-name { flex: 1; }
        .file-size { color: #666; font-size: 12px; margin-left: 10px; }
        .directory { color: #007acc; }
        .file { color: #333; }
        </style>
        ''')
        r.append('</head>')
        r.append('<body>')
        r.append('<div class="container">')
        
        # 标题和路径
        r.append('<h1>📁 文件服务器</h1>')
        r.append('<div class="path">当前路径: /%s</div>' % displaypath.replace('\\', '/'))
        
        # 导航链接
        if displaypath != '.':
            parent = os.path.dirname(displaypath)
            if parent == '.':
                parent = ''
            r.append('<p><a href="/">🏠 根目录</a>')
            if parent:
                r.append(' &nbsp;|&nbsp; <a href="/%s">⬆️ 上级目录</a>' % parent)
            r.append('</p>')
        
        # 文件列表
        r.append('<ul class="file-list">')
        
        # 父目录链接
        if displaypath != '.':
            r.append('<li class="file-item">')
            r.append('<span class="file-icon">📁</span>')
            r.append('<a class="file-name directory" href="../">..</a>')
            r.append('</li>')
        
        # 当前目录文件
        for name in list:
            fullname = os.path.join(path, name)
            displayname = linkname = name
            try:
                stat = os.stat(fullname)
                size = stat.st_size
            except OSError:
                continue
            
            # 判断是否为目录
            is_dir = os.path.isdir(fullname)
            if is_dir:
                icon = '📁'
                class_name = 'directory'
                linkname = name + '/'
            else:
                icon = '📄'
                class_name = 'file'
                # 格式化文件大小
                if size < 1024:
                    size_str = f'{size} B'
                elif size < 1024 * 1024:
                    size_str = f'{size/1024:.1f} KB'
                elif size < 1024 * 1024 * 1024:
                    size_str = f'{size/(1024*1024):.1f} MB'
                else:
                    size_str = f'{size/(1024*1024*1024):.1f} GB'
            
            r.append('<li class="file-item">')
            r.append('<span class="file-icon">%s</span>' % icon)
            r.append('<a class="file-name %s" href="%s">%s</a>' % (class_name, linkname, displayname))
            if not is_dir:
                r.append('<span class="file-size">%s</span>' % size_str)
            r.append('</li>')
        
        r.append('</ul>')
        
        # 页脚信息
        r.append('<hr>')
        r.append('<p style="color: #666; font-size: 12px;">')
        r.append('服务器信息: Python HTTP Server<br>')
        r.append('共享目录: %s<br>' % os.path.abspath(self.share_directory))
        r.append('</p>')
        r.append('</div>')
        r.append('</body>')
        r.append('</html>')
        
        # 编码为字节
        encoded = '\n'.join(r).encode('utf-8', 'surrogateescape')
        self.send_response(200)
        self.send_header("Content-type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        return io.BytesIO(encoded)

def main():
    parser = argparse.ArgumentParser(description='本地文件服务器')
    parser.add_argument('--port', '-p', type=int, default=8000, help='服务器端口 (默认: 8000)')
    parser.add_argument('--directory', '-d', type=str, default='.', help='共享目录 (默认: 当前目录)')
    parser.add_argument('--bind', '-b', type=str, default='0.0.0.0', help='绑定地址 (默认: 0.0.0.0)')
    parser.add_argument('--password', type=str, help='访问密码 (可选)')
    
    args = parser.parse_args()
    
    # 检查共享目录是否存在
    share_dir = os.path.abspath(args.directory)
    if not os.path.exists(share_dir):
        print(f"错误: 目录 '{share_dir}' 不存在")
        sys.exit(1)
    
    if not os.path.isdir(share_dir):
        print(f"错误: '{share_dir}' 不是一个目录")
        sys.exit(1)
    
    print(f"🚀 启动文件服务器...")
    print(f"📁 共享目录: {share_dir}")
    print(f"🌐 访问地址: http://{args.bind}:{args.port}")
    print(f"🔗 完整路径: file://{share_dir}")
    print(f"按 Ctrl+C 停止服务器")
    print("-" * 50)
    
    try:
        with socketserver.TCPServer((args.bind, args.port), 
                                   lambda *args, **kwargs: CustomHTTPRequestHandler(
                                       *args, share_directory=share_dir, **kwargs)) as httpd:
            httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n✅ 服务器已停止")
    except OSError as e:
        if e.errno == 98:  # Address already in use
            print(f"错误: 端口 {args.port} 已被占用")
        else:
            print(f"错误: {e}")
        sys.exit(1)

if __name__ == '__main__':
    main()