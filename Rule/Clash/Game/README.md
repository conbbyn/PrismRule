# Game (Clash / Mihomo)

- **策略组**：`数字游戏`
- **Behavior**：`classical`
- **规则总数**：1551 条
- **更新时间**：2027-01-01 01:26:58 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Game/Game.yaml

## Clash / Mihomo 配置

```yaml
rule-providers:
  Game:
    type: http
    behavior: classical
    url: "https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Clash/Game/Game.yaml"
    path: ./ruleset/Game.yaml
    interval: 86400

rules:
  - RULE-SET,Game,数字游戏
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 145 |
| DOMAIN-KEYWORD | 4 |
| DOMAIN-SUFFIX | 1328 |
| IP-CIDR | 74 |
| **TOTAL** | **1551** |

> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（USER-AGENT / URL-REGEX / 复合 OR）共 **1** 条。

