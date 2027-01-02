# ChinaMax_Domain (Clash / Mihomo)

- **策略组**：`全球直连`
- **Behavior**：`domain`
- **规则总数**：111452 条
- **更新时间**：2027-01-02 01:15:05 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/ChinaMax_Domain/ChinaMax_Domain.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  ChinaMax_Domain:
    type: http
    behavior: domain
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/ChinaMax_Domain/ChinaMax_Domain.yaml"
    path: ./ruleset/ChinaMax_Domain.yaml
    interval: 86400

rules:
  - RULE-SET,ChinaMax_Domain,全球直连
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 271 |
| DOMAIN-SUFFIX | 111181 |
| **TOTAL** | **111452** |

