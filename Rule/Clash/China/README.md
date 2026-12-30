# China (Clash / Mihomo)

- **策略组**：`全球直连`
- **Behavior**：`classical`
- **规则总数**：6997 条
- **更新时间**：2026-12-30 01:22:52 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/China/China.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  China:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/China/China.yaml"
    path: ./ruleset/China.yaml
    interval: 86400

rules:
  - RULE-SET,China,全球直连
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 135 |
| DOMAIN-KEYWORD | 237 |
| DOMAIN-SUFFIX | 6302 |
| IP-ASN | 1 |
| IP-CIDR | 217 |
| IP-CIDR6 | 93 |
| PROCESS-NAME | 12 |
| **TOTAL** | **6997** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **42** 条。

