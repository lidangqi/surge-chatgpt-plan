# Apple 智能 × ChatGPT 会员｜Surge 远程实验版

基于 [SirilLM/siri-llm](https://github.com/SirilLM/siri-llm/tree/8e598d6bdfdd4c7921851af7abe29fa25c94a6a5) 1.7.0。保留千问请求拦截、原生响应封装和各项接管开关。只适用于原版能接管 Apple 智能千问请求的 iPhone。无需常驻 Mac、服务器或快捷指令。

**1.7.3 实验版，尚未验证真实账号登录。** [OpenAI 登录规范](https://developers.openai.com/siwc/token-sharing-open-source/sign-in)要求登录浏览器所在设备能接收本机回调。Surge 的代理端口不保证能处理这种请求。不要为检测开启局域网共享或关闭安全保护。不要分享登录链接、回调、截图或网络日志。

## 在 Surge 中安装

先停用旧版 Siri 大模型，保留原项目所需的 MITM 设置。在 Surge 的模块页面添加以下远程模块，五个脚本会从本仓库下载。

```text
https://raw.githubusercontent.com/lidangqi/surge-chatgpt-plan/master/ChatGPTPlan.sgmodule
```

也可用 iPhone 相机扫描下方二维码，确认来源后在 Surge 中安装。

<img src="install.png" alt="Surge 安装二维码" width="220">

安装后进入 iOS 设置 → 千问 → 反馈与申诉，使用 Safari 打开面板。请勿为 OpenAI 登录域名开启解密。

## 先试 iPhone 本机检测

更新模块后关闭旧面板，从「反馈与申诉」重新打开。未授权的卡片应显示 1.7.3。

1. 点「iPhone 本机检测」→「检测本机接收端」。只发送一次性检测值，不含授权码。地址为本机 127.0.0.1 的 6152 端口。此步骤不会启动代理服务。
2. 只有看到「检测成功」才回原面板点「确认检测结果」→「在本机授权」。确认登录页属于 auth.openai.com。授权后跳到 127.0.0.1 属于正常流程，看到「已收到授权」后回原面板刷新，点「选择模型」并启用。
3. 若不能连接、出现其他网页或检测未通过，不要在检测页输入任何信息。关闭新页，使用下方 Mac 方式。每次切换方式都会使上一次登录链接失效。

## Mac 临时接收

1. 在 Mac 下载 [ChatGPT-Callback.command](https://github.com/lidangqi/surge-chatgpt-plan/blob/master/ChatGPT-Callback.command)，用 Python 3 运行。终端输入 python3 和空格，拖入工具文件再回车。接收页仅在本机开放，等待 30 分钟。
2. 在 iPhone 原面板点「使用 ChatGPT 登录」→「复制到 Mac 授权」。手机留在面板，用自己的通用剪贴板把链接粘贴到 Mac 接收页。不要直接粘到浏览器地址栏。仅使用自己生成的链接。
3. 在 Mac 接收页启动监听后，浏览器会进入 auth.openai.com。登录后在 Mac 本机页点「复制回调网址」。立即回到原 iPhone 面板粘贴，点「完成授权」，选择模型并启用。不要再生成新链接。关闭回调页，覆盖剪贴板。监听收到匹配回调后退出，最长 10 分钟。
4. 日常问答不经过 Mac。若需重新授权，可能还需要临时接收。测试使用方案额度，会员模式不支持画图。

## 故障与退出

- 没有完整地址、提示签名校验失败或超时，可重新发起一次授权。仍失败就停止尝试，不要提供密码、Cookie、令牌、回调地址或 Surge 请求日志。只需记录 iOS 和 Surge 版本、失败步骤与已脱敏的错误提示。
- 授权失效或额度不足时，会员模式直接提示错误，不自动改用 API Key。若显示「正在续期」，稍后重试。首次启用前及主动恢复 API 模式后，旧配置可能产生 API 费用。
- 本版面向单个账号，退出后保留客户端注册信息供同账号再次授权。凭证保存在 Surge 的持久存储中，没有额外的钥匙串隔离。只使用可信脚本，不共享存储备份或网络日志。清除常规面板设置不会退出账号。
- 「恢复 API 模式」保留授权。「退出账号」清除本地会话并尝试撤销远端授权。回退前先退出，必要时在 ChatGPT 设置中断开授权，停用实验模块，再启用原模块。仅删除模块不会清除凭证。


基于上游 MIT 许可发布。第三方依赖见 [NOTICE](NOTICE)。
