# 测试文档

本文档说明如何验证日志污染问题已被修复。

## 快速验证

### 1. 语法检查
```bash
bash -n cloudflare_ddns.sh
```
应该没有任何输出（表示语法正确）。

### 2. 测试清理函数
```bash
./test_sanitize.sh
```
这将测试 ANSI 代码和空白字符清理功能。

### 3. 测试 stderr 重定向
```bash
./test_stderr.sh
```
这将演示修复前后的区别：
- **修复前**: 日志被捕获到变量中（变量被污染）
- **修复后**: 日志输出到终端，变量保持纯净

## 详细测试场景

### 场景 1: 验证日志不污染变量

创建测试脚本：
```bash
#!/bin/bash
source cloudflare_ddns.sh

# 测试 get_current_ip
echo "测试 get_current_ip..."
test_ip=$(get_current_ip)
echo "捕获的 IP: '$test_ip'"
echo "IP 长度: ${#test_ip}"

# 验证 IP 格式
if validate_ip "$test_ip"; then
    echo "✓ IP 格式有效"
else
    echo "✗ IP 格式无效"
fi
```

**期望结果**:
- 日志显示在终端（stderr）
- 变量只包含 IP 地址（无日志文本）
- IP 格式验证通过

### 场景 2: 验证 JSON 构建正确

创建测试配置：
```bash
export CF_API_TOKEN="test_token"
export CF_ZONE_ID="test_zone"
export CF_DOMAIN="test.example.com"
```

运行脚本（需要修改为不实际调用 API 的测试模式）：
```bash
./cloudflare_ddns.sh
```

**期望结果**:
- 构建的 JSON 格式正确
- JSON 验证通过
- 没有出现 "Request body is invalid" 错误

### 场景 3: 验证 ANSI 代码清理

```bash
# 测试 ANSI 代码清理
test_string=$'\033[0;34m[INFO] Test\033[0m'
echo "原始: $test_string"

# 导入清理函数
source cloudflare_ddns.sh

cleaned=$(strip_ansi "$test_string")
echo "清理后: $cleaned"

# 验证没有 ANSI 代码
if echo "$cleaned" | grep -q $'\033'; then
    echo "✗ ANSI 代码未清理"
else
    echo "✓ ANSI 代码已清理"
fi
```

**期望结果**:
- ANSI 代码被完全移除
- 只保留纯文本

## 实际运行测试

### 准备工作

1. **创建配置文件**:
```bash
cp ddns_config.conf.example ddns_config.conf
nano ddns_config.conf  # 填入真实配置
```

2. **确保依赖工具已安装**:
```bash
which curl sed grep bash
```

### 运行脚本

```bash
./cloudflare_ddns.sh
```

### 观察输出

**正常输出示例**:
```
==========================================
   Cloudflare DDNS 自动更新脚本 v5.0-fixed
==========================================

[2025-01-06 12:34:56] [INFO] 加载配置文件: ./ddns_config.conf
[2025-01-06 12:34:56] [SUCCESS] 配置文件加载成功
[2025-01-06 12:34:56] [SUCCESS] 配置检查通过
是否运行 Cloudflare Speed Test？[y/N]: n
[2025-01-06 12:34:58] [INFO] 获取当前公网 IP...
[2025-01-06 12:34:59] [INFO] 当前公网 IP: 1.2.3.4
[2025-01-06 12:34:59] [INFO] 准备更新 DNS 记录...
[2025-01-06 12:34:59] [INFO] 目标 IP: 1.2.3.4
[2025-01-06 12:34:59] [INFO] 获取 DNS 记录信息: example.com
[2025-01-06 12:35:00] [SUCCESS] DNS 记录获取成功
[2025-01-06 12:35:00] [INFO] 记录 ID: abc123...
[2025-01-06 12:35:00] [INFO] 当前 IP: 5.6.7.8
[2025-01-06 12:35:00] [INFO] 当前代理状态: true
[2025-01-06 12:35:00] [INFO] 清理后的代理状态: 'true'
[2025-01-06 12:35:00] [INFO] 构建的请求数据: {"type":"A","name":"example.com","content":"1.2.3.4","ttl":60,"proxied":true}
[2025-01-06 12:35:00] [INFO] JSON 格式验证通过
[2025-01-06 12:35:00] [INFO] 发送 DNS 更新请求...
[2025-01-06 12:35:01] [SUCCESS] DNS 记录更新成功
[2025-01-06 12:35:01] [INFO] 新 IP: 1.2.3.4
[2025-01-06 12:35:01] [SUCCESS] DDNS 更新完成！
```

### 验证要点

✅ **日志格式正确**:
- 每行以时间戳和级别标签开始
- 颜色显示正常（终端中）

✅ **JSON 格式正确**:
- 查看 "构建的请求数据" 行
- 应该是单行、格式正确的 JSON
- 没有包含日志文本或 ANSI 代码

✅ **IP 地址纯净**:
- 查看 "目标 IP" 和 "新 IP" 行
- 应该只包含 IP 地址，没有其他文本

✅ **API 调用成功**:
- 看到 "DNS 记录更新成功" 消息
- 没有出现 400 错误

✅ **日志文件干净**:
```bash
cat ddns_update.log
```
- 应该包含日志内容
- 不应该包含 ANSI 颜色代码（`\033[...m`）

## 故障排除

### 如果仍然出现 400 错误

1. **检查 API Token 权限**:
   - 需要 Zone.DNS 编辑权限

2. **验证配置正确**:
   ```bash
   echo "Token: $CF_API_TOKEN"
   echo "Zone ID: $CF_ZONE_ID"
   echo "Domain: $CF_DOMAIN"
   ```

3. **启用详细调试**:
   在脚本开头添加：
   ```bash
   set -x  # 显示执行的每一条命令
   ```

4. **手动测试 API**:
   ```bash
   curl -X GET "https://api.cloudflare.com/client/v4/zones/$CF_ZONE_ID/dns_records" \
     -H "Authorization: Bearer $CF_API_TOKEN" \
     -H "Content-Type: application/json"
   ```

### 如果变量仍然被污染

1. **验证 bash 版本**:
   ```bash
   bash --version  # 应该 >= 4.0
   ```

2. **检查脚本是否被修改**:
   ```bash
   grep ">&2" cloudflare_ddns.sh  # 应该看到多个匹配
   ```

3. **确认使用了正确的脚本版本**:
   ```bash
   head -10 cloudflare_ddns.sh | grep "版本"
   # 应该显示: # 版本: 5.0-fixed
   ```

## 性能测试

测试脚本执行时间：
```bash
time ./cloudflare_ddns.sh
```

正常情况下应该在 5-10 秒内完成（取决于网络速度）。

## 压力测试

连续运行多次，验证稳定性：
```bash
for i in {1..5}; do
    echo "=== 第 $i 次运行 ==="
    ./cloudflare_ddns.sh
    echo ""
done
```

所有运行都应该成功，没有错误。

## 总结

修复后的脚本应该：
- ✅ 日志输出到 stderr，不污染变量
- ✅ JSON 格式完全正确
- ✅ API 调用成功，没有 400 错误
- ✅ 变量只包含纯数据
- ✅ 日志文件不包含 ANSI 代码
- ✅ 终端显示彩色日志
- ✅ 稳定可靠，可重复执行
