# ASN.China (Clash / Mihomo)

- **策略组**：`DIRECT`
- **Behavior**：`classical`
- **规则总数**：5449 条
- **更新时间**：2026-12-26 00:08:06 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/ASN.China/ASN.China.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  ASN.China:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/ASN.China/ASN.China.yaml"
    path: ./ruleset/ASN.China.yaml
    interval: 86400

rules:
  - RULE-SET,ASN.China,DIRECT
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| IP-ASN | 5449 |
| **TOTAL** | **5449** |

