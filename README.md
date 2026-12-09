# macOS Chrome 账号隔离启动器

用同一个 Google Chrome 安装运行三个独立账号环境。Swift 启动器给每个实例指定自己的浏览器数据目录和本地 SOCKS5 入口，Clash Verge 的扩展脚本把入口绑定到指定节点。

| 启动器 | 数据目录名 | 本地代理 |
| --- | --- | --- |
| Chrome 账号 1 | `Account 1` | `127.0.0.1:17898` |
| Chrome 账号 2 | `Account 2` | `127.0.0.1:17899` |
| Chrome 安全账号 | `Secure Account` | `127.0.0.1:17897` |

三个目录都位于 `~/Library/Application Support/Chrome Accounts/`，各自存放 Cookie、登录数据、历史记录和站点存储。安全账号默认用无痕模式启动并禁用扩展。首次启动时写入 HTTPS 优先、定位和 WebRTC 的初始偏好，已有偏好文件会保留。

## 运行方法

1. 在 macOS 上安装 Google Chrome、Xcode Command Line Tools 和使用 Mihomo 内核的 Clash Verge。
2. 编辑 [代理脚本](browser-routes.js) 顶部的三个 `node` 和 `protocol`。填入订阅中确切的节点名称和协议类型，再把脚本应用到当前订阅。如果订阅已有扩展脚本，将这段路由逻辑合并进去，并保留原有逻辑。
3. 运行 `bash build.sh`。脚本会构建并本地签名三个 `.app`，输出目录位于 `.build/`。退出使用相同数据目录的 Chrome 实例后，从 Finder 打开对应的启动器。
4. 通过各入口查询公网 IP，确认需要隔离的两个账号返回不同的 IP。

```bash
curl -fsS --noproxy '' --proxy socks5h://127.0.0.1:17898 https://cloudflare.com/cdn-cgi/trace | grep '^ip='
curl -fsS --noproxy '' --proxy socks5h://127.0.0.1:17899 https://cloudflare.com/cdn-cgi/trace | grep '^ip='
curl -fsS --noproxy '' --proxy socks5h://127.0.0.1:17897 https://cloudflare.com/cdn-cgi/trace | grep '^ip='
```

## 断线行为

入口缺少匹配的节点或协议时，重新加载配置会把该入口指向 `REJECT`。节点还在配置中但线路断开时，请求会失败或超时。每个启动器只配置一个代理入口，代理脚本也只给该入口指定一个出站节点。

这套配置提供网页出口隔离和断线保护。高延迟、丢包和出口 IP 变化目前没有主动熔断规则。三个本地端口本身无法保证公网 IP 不同，需要用实际出口验证。

## 仓库内容

仓库包含启动器源码、构建脚本、示例代理配置和安全账号的初始偏好。订阅凭据、浏览器数据和实际出口参数留在本机。
