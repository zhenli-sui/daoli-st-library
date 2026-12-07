# FB_DL_MethanolRectifierSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bStop` | `BOOL` | — | 停车 [-] TRUE/FALSE / Stop |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rTopTempP` | `REAL` | — | 加压塔顶温 [degC] 60~120 / Pressure column top temp |
| `rTopTempPSet` | `REAL` | 95.0 | 加压塔顶温设定 [degC] 85~105 / P top set |
| `rTopTempA` | `REAL` | — | 常压塔顶温 [degC] 40~90 / Atm column top temp |
| `rTopTempASet` | `REAL` | 65.0 | 常压塔顶温设定 [degC] 55~75 / A top set |
| `rColPress` | `REAL` | — | 塔压 [MPa] 0~1 / Column pressure |
| `rColPressMax` | `REAL` | 0.75 | 塔压高限 [MPa] 0.5~0.9 / Pressure max |
| `rRefluxFlow` | `REAL` | — | 回流量 [m3/h] 0~60 / Reflux flow |
| `rFeedFlow` | `REAL` | — | 进料量 [m3/h] 0~80 / Feed flow |
| `rPurity` | `REAL` | — | 产品纯度 [%] 90~100 / Purity |
| `rWaterPct` | `REAL` | — | 产品水分 [%] 0~1 / Water content |
| `rReboilerSteam` | `REAL` | — | 再沸蒸汽 [kg/h] 0~20000 / Reboiler steam |
| `rKettleLevel` | `REAL` | — | 塔釜液位 [%] 0~100 / Kettle level |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Rectifier` | — | 相位 [-] 枚举 / Phase |
| `rRefluxRatio` | `REAL` | — | 回流比 [-] 0~10 / Reflux ratio |
| `rRefluxRatioCmd` | `REAL` | — | 回流比指令 [-] 0~10 / Reflux ratio cmd |
| `bProductValveOpen` | `BOOL` | — | 产品阀 [-] TRUE/FALSE / Product valve |
| `bReboilerOn` | `BOOL` | — | 再沸器 [-] TRUE/FALSE / Reboiler |
| `rProductFlow` | `REAL` | — | 产品流量 [m3/h] 0~40 / Product flow |
| `bOffSpec` | `BOOL` | — | 不合格 [-] TRUE/FALSE / Off spec |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~25 / Fault code |
| `tTotalRefluxElapsed` | `TIME` | — | 全回流历时 [s] 0~7200 / Total reflux elapsed |

## 调用示例

```iecst
FB_DL_MethanolRectifierSeq_0(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, rTopTempP := 1.0, rTopTempPSet := 1.0, rTopTempA := 1.0, rTopTempASet := 1.0, rColPress := 1.0, rColPressMax := 1.0, rRefluxFlow := 1.0, rFeedFlow := 1.0, rPurity := 1.0, rWaterPct := 1.0, rReboilerSteam := 1.0, rKettleLevel := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStop` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
