# FB_DL_RareEarthStripSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rAcidConc` | `REAL` | — | 反萃酸浓度 [mol/L] 0~8 / Strip acid conc |
| `rAcidConcMin` | `REAL` | 3.5 | 酸浓度下限 [mol/L] 2~5 / Acid conc min |
| `rOrgFlow` | `REAL` | — | 有机相流量 [m3/h] 0.2~30 / Organic flow |
| `rAcidFlow` | `REAL` | — | 酸液流量 [m3/h] 0.1~15 / Acid flow |
| `rStripConcPv` | `REAL` | — | 反萃液浓度 [g/L] 0~300 / Strip liquor conc |
| `rStripConcTarget` | `REAL` | 220.0 | 反萃浓度目标 [g/L] 150~280 / Strip conc target |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Strip` | — | 相位 [-] 枚举 / Phase |
| `rStripRatio` | `REAL` | — | 相比 O/A [-] 0~10 / Strip ratio |
| `bAcidValveOpen` | `BOOL` | — | 进酸阀 [-] TRUE/FALSE / Acid valve |
| `bStripDone` | `BOOL` | — | 反萃完成 [-] TRUE/FALSE / Strip done |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_RareEarthStripSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rAcidConc := 1.0, rAcidConcMin := 1.0, rOrgFlow := 1.0, rAcidFlow := 1.0, rStripConcPv := 1.0, rStripConcTarget := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAcidConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
