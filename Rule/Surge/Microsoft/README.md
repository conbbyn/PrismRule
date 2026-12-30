# Microsoft

- **策略组**：`微软服务`
- **规则总数**：1045 条
- **更新时间**：2026-12-30 01:22:52 UTC
- **Raw 链接**：https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Surge/Microsoft/Microsoft.list

## Surge 配置

```ini
RULE-SET,https://raw.githubusercontent.com/conbbyn/PrismRule/main/Rule/Surge/Microsoft/Microsoft.list,微软服务,update-interval=86400
```

## 规则统计

| 类型 | 数量 |
|---|---:|
| DOMAIN | 7 |
| DOMAIN-KEYWORD | 44 |
| DOMAIN-SUFFIX | 988 |
| DOMAIN-WILDCARD | 1 |
| PROCESS-NAME | 2 |
| USER-AGENT | 3 |
| **TOTAL** | **1045** |

## 来源列表

- [Microsoft](https://raw.githubusercontent.com/conbbyn/ios_rule_script/master/rule/Surge/Microsoft/Microsoft.list)
- [MicrosoftEdge](https://raw.githubusercontent.com/conbbyn/ios_rule_script/master/rule/Surge/MicrosoftEdge/MicrosoftEdge.list)
- [OneDrive](https://raw.githubusercontent.com/conbbyn/ios_rule_script/master/rule/Surge/OneDrive/OneDrive.list)
- [Bing](https://raw.githubusercontent.com/conbbyn/ios_rule_script/master/rule/Surge/Bing/Bing.list)
- [Teams](https://raw.githubusercontent.com/conbbyn/ios_rule_script/master/rule/Surge/Teams/Teams.list)
- [Intel](https://raw.githubusercontent.com/conbbyn/ios_rule_script/master/rule/Surge/Intel/Intel.list)

> 另外从参考库（MultiClientProxyCore / SynlenceRule）补充了 **136** 条规则。

> 已剔除拆分至其他策略组的子服务规则（Copilot / GitHub / Xbox）共 **91** 条。
