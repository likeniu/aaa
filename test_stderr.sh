#!/bin/bash

# 测试 stderr 重定向的效果

echo "================================"
echo "测试 stdout/stderr 分离"
echo "================================"
echo ""

# 模拟修复前的日志函数（输出到 stdout）
log_old() {
    echo "[LOG] $1"
}

# 模拟修复后的日志函数（输出到 stderr）
log_new() {
    echo "[LOG] $1" >&2
}

# 模拟一个返回数据的函数（修复前）
get_data_old() {
    log_old "正在获取数据..."
    log_old "处理中..."
    echo "true"
}

# 模拟一个返回数据的函数（修复后）
get_data_new() {
    log_new "正在获取数据..."
    log_new "处理中..."
    echo "true"
}

echo "1. 修复前（日志输出到 stdout）："
echo "   使用命令替换捕获数据..."
result_old=$(get_data_old)
echo "   捕获的内容: '$result_old'"
echo "   内容长度: ${#result_old}"
if [ "$result_old" = "true" ]; then
    echo "   ✓ 数据纯净"
else
    echo "   ✗ 数据被污染（包含日志）"
fi
echo ""

echo "2. 修复后（日志输出到 stderr）："
echo "   使用命令替换捕获数据..."
result_new=$(get_data_new)
echo "   捕获的内容: '$result_new'"
echo "   内容长度: ${#result_new}"
if [ "$result_new" = "true" ]; then
    echo "   ✓ 数据纯净"
else
    echo "   ✗ 数据被污染（包含日志）"
fi
echo ""

echo "3. 演示 stderr 重定向："
echo "   运行 get_data_new 并显示 stderr..."
echo "   ---- stderr 输出开始 ----"
result_demo=$(get_data_new 2>&1 >/dev/null)
echo "$result_demo"
echo "   ---- stderr 输出结束 ----"
echo ""

echo "4. 完整演示（修复后的效果）："
echo "   运行函数，日志显示在终端，数据保存到变量..."
result_final=$(get_data_new)
echo "   变量内容: '$result_final'"
echo ""

echo "================================"
echo "总结："
echo "- 修复前: 日志和数据都输出到 stdout，变量被污染"
echo "- 修复后: 日志输出到 stderr，数据输出到 stdout，变量纯净"
echo "- 这确保了 \$() 命令替换只捕获数据，不捕获日志"
echo "================================"
