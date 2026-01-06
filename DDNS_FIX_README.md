# Cloudflare DDNS 脚本修复说明

## 版本信息
- **版本**: 4.7-debug
- **修复日期**: 2025-01-06

## 问题描述
原始脚本在更新 Cloudflare DNS 记录时出现 HTTP 400 错误："Request body is invalid"。

## 根本原因
在构建 JSON 请求体时，`$current_proxied_status` 变量可能包含了额外的空格或换行符，导致生成的 JSON 格式不正确。

## 修复内容

### 1. 添加了 `trim_whitespace()` 函数
```bash
trim_whitespace() {
    local var="$1"
    # 移除前导空白字符
    var="${var#"${var%%[![:space:]]*}"}"
    # 移除尾部空白字符
    var="${var%"${var##*[![:space:]]}"}"
    # 移除所有内部空格和换行符
    echo "$var" | tr -d '[:space:]'
}
```
**功能**：彻底清理变量中的所有空白字符，包括前导空白、尾部空白、内部空格和换行符。

### 2. 添加了 `validate_json()` 函数
```bash
validate_json() {
    local json_data="$1"
    
    # 基本的 JSON 语法验证
    if ! echo "$json_data" | grep -q '^{.*}$'; then
        log_error "JSON 格式无效: 必须以 { 开始，以 } 结束"
        return 1
    fi
    
    # 检查 JSON 中的基本结构
    if ! echo "$json_data" | grep -q '"type"'; then
        log_error "JSON 格式无效: 缺少 type 字段"
        return 1
    fi
    
    if ! echo "$json_data" | grep -q '"name"'; then
        log_error "JSON 格式无效: 缺少 name 字段"
        return 1
    fi
    
    if ! echo "$json_data" | grep -q '"content"'; then
        log_error "JSON 格式无效: 缺少 content 字段"
        return 1
    fi
    
    if ! echo "$json_data" | grep -q '"proxied"'; then
        log_error "JSON 格式无效: 缺少 proxied 字段"
        return 1
    fi
    
    # 验证 proxied 字段必须是 true 或 false
    if ! echo "$json_data" | grep -E '"proxied"\s*:\s*(true|false)' > /dev/null; then
        log_error "JSON 格式无效: proxied 字段必须是 true 或 false"
        log_error "当前 JSON: $json_data"
        return 1
    fi
    
    log_info "JSON 格式验证通过"
    return 0
}
```
**功能**：在发送请求前验证 JSON 格式，特别检查 `proxied` 字段是否为有效的布尔值（true 或 false）。

### 3. 改进了 `update_dns_record()` 函数
```bash
# 获取当前的 proxied 状态
local current_proxied_status
current_proxied_status=$(get_dns_record)

# 清理 proxied 状态中的所有空白字符
current_proxied_status=$(trim_whitespace "$current_proxied_status")

log_info "清理后的代理状态: '$current_proxied_status'"

# 验证 proxied 状态是否为有效的布尔值
if [ "$current_proxied_status" != "true" ] && [ "$current_proxied_status" != "false" ]; then
    log_warning "代理状态无效，使用默认值: $CF_PROXIED"
    current_proxied_status="$CF_PROXIED"
fi

# 构建 JSON 请求体（确保格式正确）
local update_data
update_data=$(printf '{"type":"%s","name":"%s","content":"%s","ttl":60,"proxied":%s}' \
    "$record_type" "$record_name" "$new_ip" "$current_proxied_status")

log_info "构建的请求数据: $update_data"

# 验证 JSON 格式
if ! validate_json "$update_data"; then
    log_error "JSON 验证失败，终止更新"
    return 1
fi
```
**改进**：
1. 使用 `trim_whitespace()` 清理 `proxied` 状态
2. 添加有效性验证，确保值为 `true` 或 `false`
3. 使用 `printf` 构建 JSON，确保格式正确
4. 在发送请求前验证 JSON 格式
5. 添加详细的日志输出，便于调试

## 使用方法

### 1. 配置脚本
编辑 `ddns_config.conf` 文件，填入你的 Cloudflare 配置：

```bash
# Cloudflare API Token
CF_API_TOKEN="your_api_token_here"

# Cloudflare Zone ID
CF_ZONE_ID="your_zone_id_here"

# 要更新的域名
CF_DOMAIN="your_domain_here"

# DNS 记录类型
CF_RECORD_TYPE="A"

# 是否启用 Cloudflare 代理
CF_PROXIED="true"

# CloudflareST 可执行文件路径（可选）
CLOUDFLARESPEEDTEST_PATH="./CloudflareST"
```

### 2. 运行脚本
```bash
# 添加执行权限
chmod +x cloudflare_ddns.sh

# 运行脚本
./cloudflare_ddns.sh
```

### 3. 选择 IP 获取方式
运行脚本后，会提示是否运行 Cloudflare Speed Test：
- 输入 `y` 或 `Y`：运行测速并选择最佳 IP
- 输入其他任意键：使用当前公网 IP

## 日志输出
脚本会记录详细的日志到 `ddns_update.log` 文件，包括：
- DNS 记录获取信息
- 代理状态清理过程
- JSON 构建和验证过程
- API 请求和响应
- 错误信息（如果有）

## 关键修复点

### 问题1：空白字符污染
**修复前**：
```bash
$current_proxied_status  # 可能包含 " true\n" 或 "false "
```

**修复后**：
```bash
current_proxied_status=$(trim_whitespace "$current_proxied_status")
# 结果: "true" 或 "false"
```

### 问题2：无效的布尔值
**修复前**：
```bash
# 可能的无效值: "TRUE", "False", "1", "0", ""
```

**修复后**：
```bash
if [ "$current_proxied_status" != "true" ] && [ "$current_proxied_status" != "false" ]; then
    log_warning "代理状态无效，使用默认值: $CF_PROXIED"
    current_proxied_status="$CF_PROXIED"
fi
```

### 问题3：JSON 格式验证缺失
**修复前**：
```bash
# 直接发送，不验证 JSON 格式
response=$(curl -s -X PATCH "..." --data "$update_data")
```

**修复后**：
```bash
# 先验证 JSON 格式
if ! validate_json "$update_data"; then
    log_error "JSON 验证失败，终止更新"
    return 1
fi
# 验证通过后再发送
response=$(curl -s -X PATCH "..." --data "$update_data")
```

## 依赖项

- `curl`: 用于 HTTP 请求
- `grep`: 用于文本搜索
- `jq` (可选): 如果需要更复杂的 JSON 处理

## 故障排查

### HTTP 400 错误仍然出现
检查日志中的 "构建的请求数据" 行，确认 JSON 格式是否正确：
```bash
tail -f ddns_update.log
```

### JSON 验证失败
1. 检查 `proxied` 字段是否为 `true` 或 `false`（不是引号包裹的字符串）
2. 确保所有字段都有值
3. 查看日志中的错误信息

### DNS 记录获取失败
1. 检查 API Token 是否有足够的权限
2. 验证 Zone ID 是否正确
3. 确认域名是否正确

## 贡献者
- 修复版本: 4.7-debug
- 修复日期: 2025-01-06
