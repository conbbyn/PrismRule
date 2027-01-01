# Porn (Clash / Mihomo)

- **策略组**：`节点选择`
- **Behavior**：`classical`
- **规则总数**：6548 条
- **更新时间**：2027-01-01 01:26:58 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Porn/Porn.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  Porn:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Porn/Porn.yaml"
    path: ./ruleset/Porn.yaml
    interval: 86400

rules:
  - RULE-SET,Porn,节点选择
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 3 |
| DOMAIN-KEYWORD | 2 |
| DOMAIN-SUFFIX | 6543 |
| **TOTAL** | **6548** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **1** 条。

