# FB_DL_PelletMillMainDriveSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rCurrent` | `REAL` | — | 主电机电流 [A] 0~600 / Motor current |
| `rCurrentRated` | `REAL` | 200.0 | 额定电流 [A] 50~500 / Rated current |
| `rWindingTemp` | `REAL` | — | 绕组温度 [degC] 0~200 / Winding temp |
| `rWindingTempMax` | `REAL` | 130.0 | 绕组温度高限 [degC] 100~160 / Winding max |
| `rOilPress` | `REAL` | — | 齿轮箱油压 [MPa] 0~0.6 / Gearbox oil pressure |
| `rOilPressMin` | `REAL` | 0.1 | 油压下限 [MPa] 0.05~0.3 / Oil min |
| `nStartRetryMax` | `INT` | 3 | 最大重试 [-] 1~5 / Max retry |
| `tLoadTimeout` | `TIME` | T#30S | 空载监视时长 [s] 10~120 / Load timeout |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_PelletDrive` | — | 相位 [-] 枚举 / Phase |
| `rLoadPct` | `REAL` | — | 负载率 [%] 0~150 / Load pct |
| `bContactorCmd` | `BOOL` | — | 接触器指令 [-] TRUE/FALSE / Contactor cmd |
| `bLoadReady` | `BOOL` | — | 可带载 [-] TRUE/FALSE / Load ready |
| `nStartRetry` | `INT` | — | 已重试 [-] 0~5 / Start retry |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |
| `tRunTime` | `TIME` | — | 运行时长 [s] 0~86400 / Run time |

## 调用示例

```iecst
FB_DL_PelletMillMainDriveSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rCurrent := 1.0, rCurrentRated := 1.0, rWindingTemp := 1.0, rWindingTempMax := 1.0, rOilPress := 1.0, rOilPressMin := 1.0, nStartRetryMax := 1, tLoadTimeout := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCurrent` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
