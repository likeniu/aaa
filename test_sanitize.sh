#!/bin/bash

# 测试清理函数

# 导入清理函数
strip_ansi() {
    local var="$1"
    echo "$var" | sed 's/\x1b\[[0-9;]*m//g' | sed 's/\x1b\[[0-9;]*[A-Za-z]//g'
}

trim_whitespace() {
    local var="$1"
    var="${var#"${var%%[![:space:]]*}"}"
    var="${var%"${var##*[![:space:]]}"}"
    echo "$var" | tr -d '[:space:]'
}

sanitize_variable() {
    local var="$1"
    var=$(strip_ansi "$var")
    var=$(trim_whitespace "$var")
    echo "$var"
}

echo "测试清理函数..."
echo ""

# 测试 1: ANSI 颜色代码
echo "测试 1: 清理 ANSI 颜色代码"
test1=$'\033[0;34m[2025-01-06 12:34:56] [INFO] 测试\033[0m'
echo "原始: '$test1'"
result1=$(strip_ansi "$test1")
echo "结果: '$result1'"
echo ""

# 测试 2: 空白字符
echo "测试 2: 清理空白字符"
test2="  true  "
echo "原始: '$test2'"
result2=$(trim_whitespace "$test2")
echo "结果: '$result2'"
echo ""

# 测试 3: 综合清理（模拟污染的 IP）
echo "测试 3: 综合清理（污染的 IP）"
test3=$'\033[0;34m[INFO] 获取 IP...\033[0m\n  1.2.3.4  \n'
echo "原始: '$test3'"
result3=$(sanitize_variable "$test3")
echo "结果: '$result3'"
echo ""

# 测试 4: 综合清理（污染的 proxied 状态）
echo "测试 4: 综合清理（污染的 proxied 状态）"
test4=$'\033[0;32m[SUCCESS] 获取成功\033[0m\n\033[0;34m[INFO] 状态: true\033[0m\ntrue'
echo "原始内容（长度: ${#test4}）"
result4=$(sanitize_variable "$test4")
echo "结果: '$result4'"
echo "结果长度: ${#result4}"
echo ""

# 验证结果
echo "验证结果:"
if [ "$result1" = "[2025-01-06 12:34:56] [INFO] 测试" ]; then
    echo "✓ 测试 1 通过"
else
    echo "✗ 测试 1 失败"
fi

if [ "$result2" = "true" ]; then
    echo "✓ 测试 2 通过"
else
    echo "✗ 测试 2 失败"
fi

if [ "$result3" = "1.2.3.4" ]; then
    echo "✓ 测试 3 通过"
else
    echo "✗ 测试 3 失败: 期望 '1.2.3.4', 实际 '$result3'"
fi

if [ "$result4" = "true" ]; then
    echo "✓ 测试 4 通过"
else
    echo "✗ 测试 4 失败: 期望 'true', 实际 '$result4'"
fi
