# AI (Clash / Mihomo)

- **策略组**：`人工智能`
- **Behavior**：`classical`
- **规则总数**：643 条
- **更新时间**：2026-12-26 00:08:06 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/AI/AI.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  AI:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/AI/AI.yaml"
    path: ./ruleset/AI.yaml
    interval: 86400

rules:
  - RULE-SET,AI,人工智能
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 188 |
| DOMAIN-KEYWORD | 20 |
| DOMAIN-SUFFIX | 402 |
| IP-ASN | 2 |
| IP-CIDR | 5 |
| IP-CIDR6 | 2 |
| PROCESS-NAME | 24 |
| **TOTAL** | **643** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **1** 条。

