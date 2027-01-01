# Google (Clash / Mihomo)

- **策略组**：`谷歌服务`
- **Behavior**：`classical`
- **规则总数**：845 条
- **更新时间**：2027-01-01 01:26:58 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Google/Google.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  Google:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Google/Google.yaml"
    path: ./ruleset/Google.yaml
    interval: 86400

rules:
  - RULE-SET,Google,谷歌服务
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 28 |
| DOMAIN-KEYWORD | 8 |
| DOMAIN-SUFFIX | 773 |
| IP-CIDR | 28 |
| PROCESS-NAME | 8 |
| **TOTAL** | **845** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **4** 条。

