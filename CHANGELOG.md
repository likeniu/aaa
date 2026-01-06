# Changelog

All notable changes to this project will be documented in this file.

## [5.0-fixed] - 2025-01-06

### Fixed - 日志污染问题完全修复

#### 核心修复
- **日志输出重定向到 stderr**: 所有 `log_info()`, `log_success()`, `log_warning()`, `log_error()` 函数现在使用 `>&2` 将输出重定向到 stderr
- **数据流分离**: 确保 stdout 仅用于数据输出，stderr 用于日志输出
- **防止变量污染**: 使用命令替换 `$()` 时，只捕获 stdout，不捕获 stderr

#### 新增功能

##### 1. ANSI 代码清理函数
```bash
strip_ansi() - 移除 ANSI 转义序列和颜色代码
```

##### 2. 综合变量清理函数
```bash
sanitize_variable() - 执行完整清理：
  - 移除 ANSI 代码
  - 移除空白字符
  - 移除换行符
```

##### 3. IP 地址验证函数
```bash
validate_ip() - 验证 IPv4 地址格式
```

##### 4. 增强的 JSON 验证
- 验证 JSON 结构完整性
- 验证必填字段存在性
- 验证 proxied 字段为有效布尔值
- **新增**: 验证 content 字段包含有效的 IP 地址

#### 改进的函数

##### get_dns_record()
- 在返回前清理 proxied 值
- 确保输出到 stdout 的数据纯净

##### update_dns_record()
- 接收参数后立即清理 IP 地址
- 在使用前再次清理 proxied 状态
- 添加 IP 地址格式验证
- 增强错误提示信息

##### run_speed_test()
- 提取 IP 后立即清理
- 确保返回的 IP 不包含污染数据

##### get_current_ip()
- 获取 IP 后立即清理
- 确保返回的 IP 不包含污染数据

##### main()
- 所有用户交互输出重定向到 stderr
- 在最终使用前再次清理 IP（最后一道防线）
- 添加最终 IP 确认日志

### Changed
- 版本号从 `4.7-debug` 更新到 `5.0-fixed`
- 优化了日志输出格式
- 改进了错误信息的详细程度

### Added
- 完整的 README.md 文档
- 配置文件示例 `ddns_config.conf.example`
- `.gitignore` 文件
- 测试脚本 `test_sanitize.sh`（测试清理函数）
- 测试脚本 `test_stderr.sh`（演示 stderr 重定向效果）
- CHANGELOG.md 文件

### Technical Details

#### 问题根源
原版本的日志函数使用 `echo` 输出到 stdout，当在函数内部调用日志函数时，使用 `$()` 命令替换会捕获所有输出（包括日志），导致：
1. 变量包含日志文本和 ANSI 颜色代码
2. JSON 请求体格式错误
3. Cloudflare API 返回 400 错误

#### 修复原理
遵循 Unix 标准，将日志和数据分离到不同的文件描述符：
- **FD 1 (stdout)**: 数据输出（被 `$()` 捕获）
- **FD 2 (stderr)**: 日志输出（不被 `$()` 捕获，直接显示在终端）

#### 防护层级
1. **主要防护**: 日志输出到 stderr（防止污染）
2. **次要防护**: ANSI 代码清理（防止颜色代码残留）
3. **辅助防护**: 空白字符清理（防止格式问题）
4. **验证层**: IP 格式验证（确保数据有效）
5. **最终验证**: JSON 格式和内容验证（确保请求正确）

### Migration Guide

从 v4.7-debug 升级到 v5.0-fixed：

1. **直接替换脚本文件**
   ```bash
   cp cloudflare_ddns.sh cloudflare_ddns.sh.backup
   # 下载新版本脚本
   chmod +x cloudflare_ddns.sh
   ```

2. **配置文件无需更改**
   - 配置格式保持兼容
   - 所有配置变量名称不变

3. **测试运行**
   ```bash
   ./cloudflare_ddns.sh
   ```

4. **验证修复**
   - 检查日志文件不包含 ANSI 代码（这是正常的）
   - 终端显示应该有彩色日志（这是正常的）
   - DNS 更新应该成功（不再出现 400 错误）

### Breaking Changes
无破坏性更改。完全向后兼容 v4.7-debug 的配置和使用方式。

### Known Issues
无已知问题。

### Future Plans
- 添加 IPv6 (AAAA 记录) 支持
- 添加多域名批量更新支持
- 添加定时任务配置脚本
- 添加更详细的调试模式

---

## [4.7-debug] - 之前版本

### Features
- 基本的 DDNS 更新功能
- CloudflareSpeedTest 集成
- 公网 IP 获取
- DNS 记录更新
- 配置文件支持

### Issues
- 日志输出污染数据变量
- ANSI 颜色代码混入 JSON
- API 请求失败（400 错误）
