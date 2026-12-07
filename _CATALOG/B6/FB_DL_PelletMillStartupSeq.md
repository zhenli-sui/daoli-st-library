# FB_DL_PelletMillStartupSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bStop` | `BOOL` | — | 停车 [-] TRUE/FALSE / Stop |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `bDustFanFb` | `BOOL` | — | 除尘风机反馈 [-] TRUE/FALSE / Dust fan fb |
| `bConveyFb` | `BOOL` | — | 输送反馈 [-] TRUE/FALSE / Conveyor fb |
| `bCoolerFb` | `BOOL` | — | 冷却器反馈 [-] TRUE/FALSE / Cooler fb |
| `rMainCurrent` | `REAL` | — | 主电机电流 [A] 0~600 / Main current |
| `rMainCurrentRated` | `REAL` | 200.0 | 主电机额定电流 [A] 50~500 / Main rated |
| `rCondTemp` | `REAL` | — | 调质温度 [degC] 0~120 / Conditioner temp |
| `rSteamPress` | `REAL` | — | 蒸汽压力 [MPa] 0~1 / Steam pressure |
| `bCutterFb` | `BOOL` | — | 切刀反馈 [-] TRUE/FALSE / Cutter fb |
| `rFeederHz` | `REAL` | — | 喂料变频 [Hz] 0~50 / Feeder Hz |
| `bSafetyDoorClosed` | `BOOL` | — | 安全门关闭 [-] TRUE/FALSE / Safety door closed |
| `tPhaseTimeout` | `TIME` | T#120S | 单相超时 [s] 30~300 / Phase timeout |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_PelletStartup` | — | 相位 [-] 枚举 / Phase |
| `rFeederCmdPct` | `REAL` | — | 喂料指令 [%] 0~100 / Feeder cmd |
| `bSeqComplete` | `BOOL` | — | 顺序完成 [-] TRUE/FALSE / Seq complete |
| `nFirstFaultSource` | `INT` | — | 首个故障环节 [-] 1~9 / First fault source |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~26 / Fault code |
| `sPhaseName` | `STRING(32)` | — | 相位名 [-] 文本 / Phase name |
| `tTotalStartTime` | `TIME` | — | 启动总时长 [s] 0~1800 / Total start time |

## 调用示例

```iecst
FB_DL_PelletMillStartupSeq_0(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, bDustFanFb := TRUE, bConveyFb := TRUE, bCoolerFb := TRUE, rMainCurrent := 1.0, rMainCurrentRated := 1.0, rCondTemp := 1.0, rSteamPress := 1.0, bCutterFb := TRUE, rFeederHz := 1.0, bSafetyDoorClosed := TRUE, tPhaseTimeout := T#100ms);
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
