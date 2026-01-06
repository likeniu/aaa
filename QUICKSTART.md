# 快速开始

5 分钟内开始使用 Cloudflare DDNS 自动更新脚本。

## 步骤 1: 获取 Cloudflare API 凭证

### 1.1 获取 API Token

1. 登录 [Cloudflare Dashboard](https://dash.cloudflare.com/)
2. 点击右上角头像 → **My Profile**
3. 左侧菜单选择 **API Tokens**
4. 点击 **Create Token**
5. 使用模板 **Edit zone DNS** 或自定义：
   - Permissions: `Zone` → `DNS` → `Edit`
   - Zone Resources: `Include` → `Specific zone` → 选择你的域名
6. 点击 **Continue to summary** → **Create Token**
7. **复制并保存 Token**（只显示一次）

### 1.2 获取 Zone ID

1. 在 Cloudflare Dashboard 中选择你的域名
2. 右侧栏 **API** 部分找到 **Zone ID**
3. 复制 Zone ID

## 步骤 2: 配置脚本

### 方法 A: 使用配置文件（推荐）

```bash
# 1. 复制示例配置文件
cp ddns_config.conf.example ddns_config.conf

# 2. 编辑配置文件
nano ddns_config.conf

# 3. 填入以下信息：
CF_API_TOKEN="你的_API_Token"
CF_ZONE_ID="你的_Zone_ID"
CF_DOMAIN="你的域名.com"  # 例如: home.example.com
```

### 方法 B: 使用环境变量

```bash
export CF_API_TOKEN="你的_API_Token"
export CF_ZONE_ID="你的_Zone_ID"
export CF_DOMAIN="你的域名.com"
```

## 步骤 3: 运行脚本

```bash
# 赋予执行权限（如果需要）
chmod +x cloudflare_ddns.sh

# 运行脚本
./cloudflare_ddns.sh
```

### 运行时选择

脚本会询问：`是否运行 Cloudflare Speed Test？[y/N]:`

- **输入 `n` 或直接回车**（推荐新手）:
  - 使用当前公网 IP
  - 快速、简单
  - 适合大多数场景

- **输入 `y`**（需要 CloudflareST）:
  - 运行测速，选择最佳 Cloudflare IP
  - 需要下载 [CloudflareST](https://github.com/XIU2/CloudflareSpeedTest/releases)
  - 放在脚本同目录，命名为 `CloudflareST`

## 步骤 4: 验证结果

### 查看终端输出

成功的输出示例：
```
[2025-01-06 12:34:56] [INFO] 获取当前公网 IP...
[2025-01-06 12:34:57] [INFO] 当前公网 IP: 1.2.3.4
[2025-01-06 12:34:57] [INFO] 准备更新 DNS 记录...
[2025-01-06 12:34:58] [SUCCESS] DNS 记录获取成功
[2025-01-06 12:34:59] [INFO] JSON 格式验证通过
[2025-01-06 12:35:00] [SUCCESS] DNS 记录更新成功
[2025-01-06 12:35:00] [SUCCESS] DDNS 更新完成！
```

### 检查 DNS 记录

```bash
# 使用 dig 命令
dig +short 你的域名.com

# 或使用 nslookup
nslookup 你的域名.com
```

应该看到更新后的 IP 地址。

## 常见问题

### Q1: 提示 "缺少 CF_API_TOKEN"
**A**: 检查配置文件路径和内容，或确认环境变量已设置。

### Q2: API 返回 401 错误
**A**: API Token 无效或过期，请重新生成。

### Q3: API 返回 403 错误
**A**: API Token 权限不足，确保有 `Zone.DNS.Edit` 权限。

### Q4: 找不到 DNS 记录
**A**: 确认域名在 Cloudflare 中存在，且 Zone ID 正确。

### Q5: JSON 格式无效
**A**: 这个版本已修复此问题。如果仍出现，请检查脚本版本是否为 `5.0-fixed`。

## 自动化运行（可选）

### 使用 Cron 定时任务

```bash
# 编辑 crontab
crontab -e

# 添加以下行（每 5 分钟运行一次）
*/5 * * * * /path/to/cloudflare_ddns.sh >> /path/to/cron.log 2>&1

# 或每小时运行一次
0 * * * * /path/to/cloudflare_ddns.sh >> /path/to/cron.log 2>&1
```

**注意**: 
- 替换 `/path/to/` 为实际路径
- 确保配置文件在同目录或使用绝对路径
- Cron 任务中的脚本会自动选择 "N"（不运行测速）

### 使用 systemd Timer（推荐）

创建服务文件 `/etc/systemd/system/cloudflare-ddns.service`:
```ini
[Unit]
Description=Cloudflare DDNS Update
After=network.target

[Service]
Type=oneshot
User=你的用户名
WorkingDirectory=/path/to/script
ExecStart=/path/to/cloudflare_ddns.sh
StandardOutput=journal
StandardError=journal
```

创建定时器文件 `/etc/systemd/system/cloudflare-ddns.timer`:
```ini
[Unit]
Description=Cloudflare DDNS Update Timer

[Timer]
OnBootSec=5min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
```

启用定时器：
```bash
sudo systemctl daemon-reload
sudo systemctl enable cloudflare-ddns.timer
sudo systemctl start cloudflare-ddns.timer
```

查看状态：
```bash
sudo systemctl status cloudflare-ddns.timer
sudo journalctl -u cloudflare-ddns.service -f
```

## 下一步

- 📖 阅读 [完整文档](README.md)
- 🧪 运行 [测试脚本](TESTING.md)
- 📝 查看 [更新日志](CHANGELOG.md)
- 🐛 报告问题或贡献代码

## 需要帮助？

如果遇到问题：
1. 查看日志文件 `ddns_update.log`
2. 阅读 [故障排除指南](TESTING.md#故障排除)
3. 检查脚本版本是否为 `5.0-fixed`
4. 提交 Issue 并附上日志信息

---

**安全提示**:
- 不要将 `ddns_config.conf` 提交到公共代码仓库
- 定期轮换 API Token
- 使用最小权限原则（只授予 DNS 编辑权限）
