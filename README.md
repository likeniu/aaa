# Cloudflare DDNS 自动更新脚本 v5.0-fixed

## 修复说明

本版本修复了日志污染问题，确保脚本能正确与 Cloudflare API 通信。

### 主要修复内容

#### 1. 日志输出重定向到 stderr
- **问题**：原版本的 `log_*()` 函数将日志输出到 stdout，导致使用 `$()` 命令替换时捕获到日志内容
- **修复**：所有日志函数现在使用 `>&2` 将输出重定向到 stderr
- **影响**：数据变量（如 IP 地址、proxied 状态）不再被日志污染

```bash
# 修复前
log_info() {
    echo -e "${BLUE}$msg${NC}"  # 输出到 stdout
}

# 修复后
log_info() {
    echo -e "${BLUE}$msg${NC}" >&2  # 输出到 stderr
}
```

#### 2. ANSI 颜色代码清理
新增 `strip_ansi()` 函数，移除所有 ANSI 转义序列：
```bash
strip_ansi() {
    local var="$1"
    echo "$var" | sed 's/\x1b\[[0-9;]*m//g' | sed 's/\x1b\[[0-9;]*[A-Za-z]//g'
}
```

#### 3. 综合变量清理
新增 `sanitize_variable()` 函数，执行完整的变量清理：
- 移除 ANSI 颜色代码
- 移除前后空白字符
- 移除内部空格和换行符

```bash
sanitize_variable() {
    local var="$1"
    var=$(strip_ansi "$var")
    var=$(trim_whitespace "$var")
    echo "$var"
}
```

#### 4. IP 地址验证
新增 `validate_ip()` 函数，验证 IP 地址格式：
```bash
validate_ip() {
    local ip="$1"
    if echo "$ip" | grep -qE '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$'; then
        return 0
    else
        return 1
    fi
}
```

#### 5. 增强的 JSON 验证
在原有基础上，新增了对 `content` 字段的验证：
- 确保 content 字段包含有效的 IP 地址
- 防止污染的数据被发送到 API

#### 6. 多层防护
在关键位置添加了多层清理：
- `get_dns_record()`: 清理 proxied 值后再返回
- `run_speed_test()`: 清理提取的 IP 地址
- `get_current_ip()`: 清理获取的公网 IP
- `update_dns_record()`: 在接收参数后立即清理，使用前再次清理

### 修复的具体问题

#### 问题 1: 公网 IP 变量污染
**原因**：`get_current_ip()` 中的 `log_info()` 输出被 `$()` 捕获

**表现**：
```bash
# 污染的变量内容
new_ip="[2025-01-06 12:34:56] [INFO] 获取当前公网 IP...
[2025-01-06 12:34:56] [INFO] 当前公网 IP: 1.2.3.4
1.2.3.4"
```

**修复后**：
```bash
# 干净的变量内容
new_ip="1.2.3.4"
```

#### 问题 2: proxied 状态污染
**原因**：`get_dns_record()` 中的多个 `log_*()` 输出被捕获

**表现**：
```bash
# 污染的变量内容包含日志和 ANSI 代码
current_proxied_status="\033[0;34m[2025-01-06 12:34:56] [INFO] 获取 DNS 记录信息...\033[0m
\033[0;32m[2025-01-06 12:34:56] [SUCCESS] DNS 记录获取成功\033[0m
true"
```

**修复后**：
```bash
# 干净的变量内容
current_proxied_status="true"
```

#### 问题 3: JSON 请求体错误
**原因**：污染的变量被用于构建 JSON

**表现**：
```json
{
  "type": "A",
  "name": "example.com",
  "content": "[2025-01-06 12:34:56] [INFO] 当前公网 IP: 1.2.3.4\n1.2.3.4",
  "ttl": 60,
  "proxied": true
}
```

**API 错误**：`400 Bad Request: "Request body is invalid"`

**修复后**：
```json
{
  "type": "A",
  "name": "example.com",
  "content": "1.2.3.4",
  "ttl": 60,
  "proxied": true
}
```

## 使用方法

### 1. 配置脚本

创建配置文件 `ddns_config.conf`：

```bash
# Cloudflare API 配置
CF_API_TOKEN="你的_Cloudflare_API_Token"
CF_ZONE_ID="你的_Zone_ID"
CF_DOMAIN="你的域名.com"
CF_RECORD_TYPE="A"
CF_PROXIED="true"

# CloudflareST 路径（可选）
CLOUDFLARESPEEDTEST_PATH="./CloudflareST"

# 日志文件路径
LOG_FILE="./ddns_update.log"
```

或者使用环境变量：

```bash
export CF_API_TOKEN="你的_Cloudflare_API_Token"
export CF_ZONE_ID="你的_Zone_ID"
export CF_DOMAIN="你的域名.com"
```

### 2. 运行脚本

```bash
chmod +x cloudflare_ddns.sh
./cloudflare_ddns.sh
```

脚本会询问是否运行 CloudflareSpeedTest：
- 输入 `y` 或 `Y`：运行测速，使用最佳 IP
- 输入 `n` 或直接回车：使用当前公网 IP

### 3. 查看日志

日志会输出到：
- **终端（stderr）**：彩色日志，实时显示
- **日志文件**：纯文本日志，保存到 `ddns_update.log`

## 技术细节

### 数据流分离

脚本遵循 Unix 标准，将不同类型的输出分离：

- **stdout (FD 1)**: 数据输出（IP 地址、proxied 状态等）
- **stderr (FD 2)**: 日志输出（信息、警告、错误等）

这确保了使用命令替换 `$()` 时只捕获数据，不捕获日志。

### 防护层级

1. **日志隔离**：所有日志输出到 stderr
2. **ANSI 清理**：移除所有颜色代码和控制字符
3. **空白清理**：移除所有空格、制表符、换行符
4. **格式验证**：验证 IP 地址格式
5. **JSON 验证**：验证 JSON 结构和内容
6. **多次清理**：在数据获取、传递、使用时多次清理

## 依赖项

- `bash` (>= 4.0)
- `curl`
- `sed`
- `grep`
- CloudflareST (可选，用于测速)

## 故障排除

### 日志文件中没有颜色代码
这是正常的，日志文件只保存纯文本。颜色代码只在终端显示。

### IP 验证失败
检查变量是否被污染：
```bash
# 添加调试输出查看原始变量
echo "原始 IP: '$new_ip'" >&2
echo "IP 长度: ${#new_ip}" >&2
echo "IP 十六进制: $(echo -n "$new_ip" | xxd)" >&2
```

### JSON 验证失败
脚本会自动输出详细的错误信息，包括：
- 缺少的字段
- 无效的 proxied 值
- 无效的 IP 地址

## 版本历史

- **v5.0-fixed**: 完整修复日志污染问题
  - 日志输出重定向到 stderr
  - 添加 ANSI 代码清理
  - 添加综合变量清理函数
  - 增强 IP 和 JSON 验证
  - 多层防护确保数据纯净

- **v4.7-debug**: 尝试修复（未完全解决）
  - 添加了 trim_whitespace 函数
  - 添加了基本的 JSON 验证

## 许可证

MIT License

## 贡献

欢迎提交 Issue 和 Pull Request。
