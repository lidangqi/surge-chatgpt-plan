# Apple 智能 × ChatGPT 会员｜Surge 远程实验版

基于 [SirilLM/siri-llm](https://github.com/SirilLM/siri-llm/tree/8e598d6bdfdd4c7921851af7abe29fa25c94a6a5) 1.7.0。保留千问请求拦截、原生响应封装和各项接管开关。只适用于原版能接管 Apple 智能千问请求的 iPhone。无需常驻 Mac、服务器或快捷指令。

**尚未真机登录。** [OpenAI 的开源授权流程](https://developers.openai.com/siwc/token-sharing-open-source/sign-in)要求本机回调监听器。这个实验版没有启动监听器，尝试由用户手动复制 Safari 的回调网址。若 Safari 没有保留完整网址，或浏览器无法提供安全随机数，纯手机流程就无法完成。无法保证所有账号、地区和模型都有权限。仅在接受这一限制时试用。

## 在 Surge 中安装

先停用旧版 Siri 大模型，保留原项目所需的 MITM 设置。在 Surge 的模块页面添加以下远程模块，五个脚本会从本仓库下载。

```text
https://raw.githubusercontent.com/lidangqi/surge-chatgpt-plan/master/ChatGPTPlan.sgmodule
```

也可用 iPhone 相机扫描下方二维码，确认来源后在 Surge 中安装。

<img src="install.png" alt="Surge 安装二维码" width="220">

安装后进入 iOS 设置 → 千问 → 反馈与申诉，使用 Safari 打开面板。请勿为 OpenAI 登录域名开启解密。

## 1.7.1 更新

在 Surge 中更新模块，关闭旧面板，从「反馈与申诉」重新打开。未授权时会员卡片会显示 1.7.1。由 Safari 生成安全随机数，Surge 本地处理 PKCE 和身份签名校验，无需 Surge 脚本提供 Web Crypto。不要分享网络日志或授权地址。

## 首次授权

1. 点「使用 ChatGPT 登录」，再点「在 Safari 中继续授权」。确认登录页属于 auth.openai.com。用有资格的账号授权 Siri LLM Surge 使用方案额度。此流程不会提取 ChatGPT App 的会话。
2. 如果授权后 Safari 提示无法连接，点地址栏核对是否到了 http://127.0.0.1 加随机端口和 /auth/callback 路径。仅当地址包含完整授权参数时，复制整个网址。10 分钟内返回原面板标签页，粘贴到回调输入框，点「完成授权」。不要分享、截图、发送给他人或粘贴到外部网站。用后覆盖剪贴板并关闭回调标签页。
3. 选择账号实际返回的模型，点「启用所选模型」。**启用前仍沿用原服务商。** 确认显示「会员模式已启用」，再点「测试连接」。测试会使用会员额度。可在 ChatGPT 设置中检查授权和用量。
4. 用 Apple 智能的写作工具撰写一句话，再用视觉智能识别一张不含隐私的照片。回到面板检查最近请求是否显示 ChatGPT 会员。识图取决于模型。用户内容和照片会发送至 OpenAI。会员模式不支持画图，也不使用原 API 的 MaxTokens 参数。

## 故障与退出

- 没有完整地址、提示签名校验失败或超时，可重新发起一次授权。仍失败就停止尝试，不要提供密码、Cookie、令牌、回调地址或 Surge 请求日志。只需记录 iOS 和 Surge 版本、失败步骤与已脱敏的错误提示。
- 授权失效或额度不足时，会员模式直接提示错误，不自动改用 API Key。若显示「正在续期」，稍后重试。首次启用前及主动恢复 API 模式后，旧配置可能产生 API 费用。
- 本版面向单个账号，退出后保留客户端注册信息供同账号再次授权。凭证保存在 Surge 的持久存储中，没有额外的钥匙串隔离。只使用可信脚本，不共享存储备份或网络日志。清除常规面板设置不会退出账号。
- 「恢复 API 模式」保留授权。「退出账号」清除本地会话并尝试撤销远端授权。回退前先退出，必要时在 ChatGPT 设置中断开授权，停用实验模块，再启用原模块。仅删除模块不会清除凭证。


基于上游 MIT 许可发布。第三方依赖见 [NOTICE](NOTICE)。
