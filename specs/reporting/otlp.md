# 自托管上报

Apple 前台通过 HTTPS POST /v1/metrics 发送 OTLP JSON Gauge，Authorization 使用 Bearer。接收端返回 HTTP/1.1 200。每个指标一个 timeUnixNano 时间戳和 asDouble 值。service.name 为 PocketStats。存储空间不上报。

使用 [家庭网关签发流程](https://github.com/henryzhuhr/infra-monitor/tree/main/devices/ios) 或兼容服务器。按 [配置格式](../schemas/config.schema.json) 为每台设备生成独立 JSON，最大 64 KiB。address 和 gateway 必须是不同的规范私有 IPv4。certificate 为含服务器 IP SAN 的 DER 叶证书的 Base64。令牌须随机且不可复用。

通过安全渠道交付，在“数据上报”导入，独立核对服务器管理员提供的 SHA-256 指纹，保存后再授权。匹配网关不等于认证服务器，TLS 仍须验证叶证书和 IP。服务器侧注册和保留由管理员控制。不要把配置放进 Git 或公开 Issue。
