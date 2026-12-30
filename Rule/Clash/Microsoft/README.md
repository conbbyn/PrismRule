# Microsoft (Clash / Mihomo)

- **策略组**：`微软服务`
- **Behavior**：`classical`
- **规则总数**：1042 条
- **更新时间**：2026-12-30 01:22:52 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Microsoft/Microsoft.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  Microsoft:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Microsoft/Microsoft.yaml"
    path: ./ruleset/Microsoft.yaml
    interval: 86400

rules:
  - RULE-SET,Microsoft,微软服务
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 7 |
| DOMAIN-KEYWORD | 44 |
| DOMAIN-SUFFIX | 988 |
| DOMAIN-WILDCARD | 1 |
| PROCESS-NAME | 2 |
| **TOTAL** | **1042** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **3** 条。

