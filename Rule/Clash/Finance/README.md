# Finance (Clash / Mihomo)

- **策略组**：`金融交易`
- **Behavior**：`classical`
- **规则总数**：785 条
- **更新时间**：2026-12-30 01:22:52 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Finance/Finance.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  Finance:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Finance/Finance.yaml"
    path: ./ruleset/Finance.yaml
    interval: 86400

rules:
  - RULE-SET,Finance,金融交易
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 11 |
| DOMAIN-KEYWORD | 68 |
| DOMAIN-SUFFIX | 703 |
| PROCESS-NAME | 3 |
| **TOTAL** | **785** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **1** 条。

