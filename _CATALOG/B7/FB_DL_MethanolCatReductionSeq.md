# FB_DL_MethanolCatReductionSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rH2Pct` | `REAL` | — | 还原气氢含量 [%] 0~10 / H2 content |
| `rH2PctMax` | `REAL` | 3.0 | 氢含量上限 [%] 1~5 / H2 max |
| `rPress` | `REAL` | — | 还原压力 [MPa] 0~1.2 / Reduction pressure |
| `rBedTemp` | `REAL` | — | 床层温度 [degC] 0~260 / Bed temp |
| `rTempRiseRate` | `REAL` | 10.0 | 升温速率 [degC/h] 1~30 / Heat rate |
| `rWaterRate` | `REAL` | — | 出水速率 [g/h] 0~50 / Water rate |
| `rWaterRateEnd` | `REAL` | 5.0 | 终点出水速率 [g/h] 1~10 / Water end |
| `tSoakTime` | `TIME` | T#20H | 恒温时长 [h] 10~30 / Soak time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_CatReduction` | — | 相位 [-] 枚举 / Phase |
| `rH2SetPct` | `REAL` | — | 氢含量设定 [%] 0~5 / H2 setpoint |
| `bHeaterOn` | `BOOL` | — | 加热器 [-] TRUE/FALSE / Heater |
| `rSoakElapsed` | `TIME` | — | 恒温已历时 [s] 0~108000 / Soak elapsed |
| `rHeatProgressPct` | `REAL` | — | 升温进度 [%] 0~100 / Heat progress |
| `bReductionDone` | `BOOL` | — | 还原完成 [-] TRUE/FALSE / Reduction done |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_MethanolCatReductionSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rH2Pct := 1.0, rH2PctMax := 1.0, rPress := 1.0, rBedTemp := 1.0, rTempRiseRate := 1.0, rWaterRate := 1.0, rWaterRateEnd := 1.0, tSoakTime := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rH2Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
