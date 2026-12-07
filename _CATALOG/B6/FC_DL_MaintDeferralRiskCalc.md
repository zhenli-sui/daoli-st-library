# FC_DL_MaintDeferralRiskCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 55000 资产管理（风险-based

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nDaysDeferred` | `INT` | — | 已延期天数 |
| `rDegradePerDayPct` | `REAL` | — | 劣化速率 [%/天]（由趋势斜率折算） |
| `nConsequence` | `INT` | — | 后果等级 1~4 |
| `rDetectFactor` | `REAL` | — | 检出因子 0.5~2.0（越大越容易被发现） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDailyCost` | `REAL` | — | 每日风险消耗 [分/天] |
| `rRiskIndex` | `REAL` | — | 风险指数 0~100 |
| `nMaxDeferDays` | `INT` | — | 预算内允许的最大延期天数 |
| `nAction` | `INT` | — | 0 继续观察 ｜ 1 排入下一窗口 ｜ 2 本周期必须处理 |
| `bOverdue` | `BOOL` | — | TRUE = 预算耗尽 |

## 调用示例

```iecst
// 输出需声明同名变量：rDailyCost_o : REAL, rRiskIndex_o : REAL, nMaxDeferDays_o : INT, nAction_o : INT, bOverdue_o : BOOL
r := FC_DL_MaintDeferralRiskCalc(nDaysDeferred := 1, rDegradePerDayPct := 1.0, nConsequence := 1, rDetectFactor := 1.0, rDailyCost => rDailyCost_o, rRiskIndex => rRiskIndex_o, nMaxDeferDays => nMaxDeferDays_o, nAction => nAction_o, bOverdue => bOverdue_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nDaysDeferred` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDegradePerDayPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nConsequence` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDetectFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
