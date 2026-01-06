#!/bin/bash

# Cloudflare DDNS 自动更新脚本
# 版本: 5.0-fixed
# 功能: 自动测速并更新 Cloudflare DNS 记录
# 修复: 日志污染问题 - 所有日志输出到 stderr，数据输出到 stdout

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置变量
CF_API_TOKEN=""
CF_ZONE_ID=""
CF_RECORD_ID=""
CF_DOMAIN=""
CF_RECORD_TYPE="A"
CF_PROXIED="true"
CLOUDFLARESPEEDTEST_PATH="./CloudflareST"
LOG_FILE="./ddns_update.log"

# 日志函数（输出到 stderr 避免污染数据流）
log_info() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] [INFO] $1"
    echo -e "${BLUE}$msg${NC}" >&2
    echo "$msg" >> "$LOG_FILE"
}

log_success() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] [SUCCESS] $1"
    echo -e "${GREEN}$msg${NC}" >&2
    echo "$msg" >> "$LOG_FILE"
}

log_warning() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] [WARNING] $1"
    echo -e "${YELLOW}$msg${NC}" >&2
    echo "$msg" >> "$LOG_FILE"
}

log_error() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] [ERROR] $1"
    echo -e "${RED}$msg${NC}" >&2
    echo "$msg" >> "$LOG_FILE"
}

# 清理 ANSI 颜色代码和控制字符
strip_ansi() {
    local var="$1"
    # 移除 ANSI 转义序列（颜色代码等）
    echo "$var" | sed 's/\x1b\[[0-9;]*m//g' | sed 's/\x1b\[[0-9;]*[A-Za-z]//g'
}

# 清理变量中的空白字符（trim）
trim_whitespace() {
    local var="$1"
    # 移除前导空白字符
    var="${var#"${var%%[![:space:]]*}"}"
    # 移除尾部空白字符
    var="${var%"${var##*[![:space:]]}"}"
    # 移除所有内部空格和换行符
    echo "$var" | tr -d '[:space:]'
}

# 综合清理函数：移除 ANSI 代码、空白字符和换行符
sanitize_variable() {
    local var="$1"
    # 先移除 ANSI 代码
    var=$(strip_ansi "$var")
    # 再清理空白字符
    var=$(trim_whitespace "$var")
    echo "$var"
}

# 验证 IP 地址格式
validate_ip() {
    local ip="$1"
    if echo "$ip" | grep -qE '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$'; then
        return 0
    else
        return 1
    fi
}

# 验证 JSON 格式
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
    
    # 验证 content 字段包含有效的 IP 地址
    local content_value=$(echo "$json_data" | grep -oE '"content"\s*:\s*"[^"]*"' | cut -d'"' -f4)
    if ! validate_ip "$content_value"; then
        log_error "JSON 格式无效: content 字段不是有效的 IP 地址: '$content_value'"
        return 1
    fi
    
    log_info "JSON 格式验证通过"
    return 0
}

# 获取 DNS 记录信息
get_dns_record() {
    log_info "获取 DNS 记录信息: $CF_DOMAIN"
    
    local response
    response=$(curl -s -X GET "https://api.cloudflare.com/client/v4/zones/$CF_ZONE_ID/dns_records?name=$CF_DOMAIN&type=$CF_RECORD_TYPE" \
        -H "Authorization: Bearer $CF_API_TOKEN" \
        -H "Content-Type: application/json")
    
    if echo "$response" | grep -q '"success":true'; then
        CF_RECORD_ID=$(echo "$response" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
        local current_ip=$(echo "$response" | grep -o '"content":"[^"]*"' | head -1 | cut -d'"' -f4)
        local current_proxied=$(echo "$response" | grep -o '"proxied":[^,}]*' | head -1 | cut -d':' -f2)
        
        # 清理 proxied 值（移除可能的空白字符）
        current_proxied=$(sanitize_variable "$current_proxied")
        
        log_success "DNS 记录获取成功"
        log_info "记录 ID: $CF_RECORD_ID"
        log_info "当前 IP: $current_ip"
        log_info "当前代理状态: $current_proxied"
        
        # 只输出干净的 proxied 值到 stdout
        echo "$current_proxied"
    else
        log_error "DNS 记录获取失败"
        log_error "API 响应: $response"
        exit 1
    fi
}

# 更新 DNS 记录
update_dns_record() {
    local new_ip="$1"
    local record_type="$2"
    local record_name="$3"
    
    # 清理输入的 IP 地址（防止污染）
    new_ip=$(sanitize_variable "$new_ip")
    
    log_info "准备更新 DNS 记录..."
    log_info "目标 IP: $new_ip"
    
    # 验证 IP 地址格式
    if ! validate_ip "$new_ip"; then
        log_error "IP 地址格式无效: '$new_ip'"
        return 1
    fi
    
    # 获取当前的 proxied 状态
    local current_proxied_status
    current_proxied_status=$(get_dns_record)
    
    # 再次清理 proxied 状态（防止任何残留污染）
    current_proxied_status=$(sanitize_variable "$current_proxied_status")
    
    log_info "清理后的代理状态: '$current_proxied_status'"
    
    # 验证 proxied 状态是否为有效的布尔值
    if [ "$current_proxied_status" != "true" ] && [ "$current_proxied_status" != "false" ]; then
        log_warning "代理状态无效（值: '$current_proxied_status'），使用默认值: $CF_PROXIED"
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
    
    log_info "发送 DNS 更新请求..."
    
    local response
    response=$(curl -s -X PATCH "https://api.cloudflare.com/client/v4/zones/$CF_ZONE_ID/dns_records/$CF_RECORD_ID" \
        -H "Authorization: Bearer $CF_API_TOKEN" \
        -H "Content-Type: application/json" \
        --data "$update_data")
    
    if echo "$response" | grep -q '"success":true'; then
        log_success "DNS 记录更新成功"
        log_info "新 IP: $new_ip"
        return 0
    else
        log_error "DNS 记录更新失败"
        local errors=$(echo "$response" | grep -o '"errors":\[[^]]*\]' | sed 's/\\n/\n/g')
        log_error "错误信息: $errors"
        log_error "完整响应: $response"
        return 1
    fi
}

# 运行 Cloudflare Speed Test
run_speed_test() {
    log_info "开始运行 Cloudflare Speed Test..."
    
    if [ ! -f "$CLOUDFLARESPEEDTEST_PATH" ]; then
        log_error "CloudflareST 可执行文件未找到: $CLOUDFLARESPEEDTEST_PATH"
        exit 1
    fi
    
    chmod +x "$CLOUDFLARESPEEDTEST_PATH"
    
    # 运行测速并获取最佳 IP
    local result
    result=$($CLOUDFLARESPEEDTEST_PATH -p 1 2>&1 | tail -20)
    
    # 从结果中提取 IP 地址
    local best_ip
    best_ip=$(echo "$result" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
    
    # 清理提取的 IP（防止污染）
    best_ip=$(sanitize_variable "$best_ip")
    
    if [ -z "$best_ip" ]; then
        log_error "无法从测速结果中提取 IP 地址"
        log_error "测速结果: $result"
        exit 1
    fi
    
    log_success "测速完成，最佳 IP: $best_ip"
    
    # 只输出干净的 IP 到 stdout
    echo "$best_ip"
}

# 获取当前公网 IP
get_current_ip() {
    log_info "获取当前公网 IP..."
    
    local ip
    ip=$(curl -s --max-time 10 ifconfig.me 2>/dev/null || \
         curl -s --max-time 10 ip.sb 2>/dev/null || \
         curl -s --max-time 10 api.ipify.org 2>/dev/null)
    
    # 清理获取的 IP（防止污染）
    ip=$(sanitize_variable "$ip")
    
    if [ -z "$ip" ]; then
        log_error "无法获取公网 IP"
        exit 1
    fi
    
    log_info "当前公网 IP: $ip"
    
    # 只输出干净的 IP 到 stdout
    echo "$ip"
}

# 加载配置文件
load_config() {
    local config_file="./ddns_config.conf"
    
    if [ -f "$config_file" ]; then
        log_info "加载配置文件: $config_file"
        # shellcheck source=/dev/null
        source "$config_file"
        log_success "配置文件加载成功"
    else
        log_warning "配置文件不存在，使用默认配置"
        log_info "请创建配置文件 $config_file 或设置环境变量"
    fi
}

# 检查必要的配置
check_config() {
    local missing_config=false
    
    if [ -z "$CF_API_TOKEN" ]; then
        log_error "缺少 CF_API_TOKEN"
        missing_config=true
    fi
    
    if [ -z "$CF_ZONE_ID" ]; then
        log_error "缺少 CF_ZONE_ID"
        missing_config=true
    fi
    
    if [ -z "$CF_DOMAIN" ]; then
        log_error "缺少 CF_DOMAIN"
        missing_config=true
    fi
    
    if [ "$missing_config" = true ]; then
        log_error "配置不完整，请检查配置文件或环境变量"
        exit 1
    fi
    
    log_success "配置检查通过"
}

# 主函数
main() {
    echo "" >&2
    echo "==========================================" >&2
    echo "   Cloudflare DDNS 自动更新脚本 v5.0-fixed" >&2
    echo "==========================================" >&2
    echo "" >&2
    
    # 加载配置
    load_config
    
    # 检查配置
    check_config
    
    # 选择 IP 获取方式
    local new_ip
    read -p "是否运行 Cloudflare Speed Test？[y/N]: " -n 1 -r >&2
    echo >&2
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        new_ip=$(run_speed_test)
    else
        new_ip=$(get_current_ip)
    fi
    
    # 再次清理获取的 IP（最后一道防线）
    new_ip=$(sanitize_variable "$new_ip")
    
    log_info "最终使用的 IP: $new_ip"
    
    # 更新 DNS 记录
    if update_dns_record "$new_ip" "$CF_RECORD_TYPE" "$CF_DOMAIN"; then
        log_success "DDNS 更新完成！"
    else
        log_error "DDNS 更新失败"
        exit 1
    fi
}

# 执行主函数
main "$@"
