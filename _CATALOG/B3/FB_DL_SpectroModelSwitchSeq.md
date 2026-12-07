# FB_DL_SpectroModelSwitchSeq

- 类型：**FB** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bSwitchReq` | `BOOL` | — | 切换请求 [-] TRUE/FALSE / Switch request |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `nTargetModelId` | `INT` | — | 目标模型号 [-] 1~99 / Target model |
| `nCurrentModelId` | `INT` | 1 | 当前模型号 [-] 1~99 / Current model |
| `rStdPred` | `REAL` | — | 标准样预测 [%] 0~100 / Std prediction |
| `rStdRef` | `REAL` | — | 标准样真值 [%] 0~100 / Std reference |
| `rRmsep` | `REAL` | 0.20 | RMSEP [%] 0.01~5 / RMSEP |
| `rRefDev` | `REAL` | — | 参比偏差 [%] 0~10 / Ref deviation |
| `rTempPv` | `REAL` | — | 温度 [degC] 0~60 / Temperature |
| `rTempBand` | `REAL` | 2.0 | 温度带宽 [degC] 0.5~5 / Temp band |
| `bCommOk` | `BOOL` | — | 通信正常 [-] TRUE/FALSE / Comm ok |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_ModelSwitch` | — | 相位 [-] 枚举 / Phase |
| `nActiveModelId` | `INT` | — | 在用模型号 [-] 1~99 / Active model |
| `bRolledBack` | `BOOL` | — | 已回退 [-] TRUE/FALSE / Rolled back |
| `rStdDevPct` | `REAL` | — | 标准样偏差 [%] -100~100 / Std deviation |
| `nPostCheckPass` | `INT` | — | 后检通过次数 [-] 0~5 / Post check pass |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~25 / Fault code |
| `sModelVersion` | `STRING(16)` | — | 模型版本 [-] 文本 / Model version |

## 调用示例

```iecst
FB_DL_SpectroModelSwitchSeq_0(bEnable := TRUE, bSwitchReq := TRUE, bReset := TRUE, nTargetModelId := 1, nCurrentModelId := 1, rStdPred := 1.0, rStdRef := 1.0, rRmsep := 1.0, rRefDev := 1.0, rTempPv := 1.0, rTempBand := 1.0, bCommOk := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSwitchReq` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nTargetModelId` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
