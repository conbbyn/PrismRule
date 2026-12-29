# YouTube (Clash / Mihomo)

- **策略组**：`油管视频`
- **Behavior**：`classical`
- **规则总数**：204 条
- **更新时间**：2026-12-29 02:59:42 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/YouTube/YouTube.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  YouTube:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/YouTube/YouTube.yaml"
    path: ./ruleset/YouTube.yaml
    interval: 86400

rules:
  - RULE-SET,YouTube,油管视频
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 4 |
| DOMAIN-KEYWORD | 1 |
| DOMAIN-SUFFIX | 193 |
| DOMAIN-WILDCARD | 3 |
| IP-CIDR | 2 |
| IP-CIDR6 | 1 |
| **TOTAL** | **204** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **7** 条。

