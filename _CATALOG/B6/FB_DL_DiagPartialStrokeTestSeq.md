# FB_DL_DiagPartialStrokeTestSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-2 表 A.14（部分行程测试

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bStart` | `BOOL` | — | 上升沿启动一次 PST |
| `bAbort` | `BOOL` | — | 中止（联锁或人工） |
| `rPosFb` | `REAL` | — | 阀位反馈 [%] |
| `rPosClosed` | `REAL` | — | 全关位对应读数 [%]（阀门可能不是 0） |
| `rCmdTarget` | `REAL` | — | PST 目标行程 [%]，相对全关位 |
| `rPosTol` | `REAL` | — | 到位容差 [%] |
| `rMinTravel` | `REAL` | — | 最小有效行程 [%] |
| `tTravel` | `TIME` | — | 到位允许时间 |
| `tHold` | `TIME` | — | 保持观察时间 |
| `tReturn` | `TIME` | — | 回位允许时间 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bCmdActive` | `BOOL` | — | TRUE = 正在下发 PST 指令（驱动阀到目标位） |
| `rCmdPct` | `REAL` | — | 当前指令阀位 [%]（未测试时等于 rPosClosed） |
| `nState` | `INT` | — |  |
| `bInTest` | `BOOL` | — | TRUE = 测试进行中 |
| `bPass` | `BOOL` | — | TRUE = 本次测试通过（保持到下次启动） |
| `bFail` | `BOOL` | — | TRUE = 本次测试失败（保持到下次启动） |
| `nFailCode` | `INT` | — | 0 无 ｜ 1 未到位 ｜ 2 行程不足 ｜ 3 未回位 ｜ 4 中止 |
| `rTravelPct` | `REAL` | — | 实测行程 [%] |

## 调用示例

```iecst
FB_DL_DiagPartialStrokeTestSeq_0(bStart := TRUE, bAbort := TRUE, rPosFb := 1.0, rPosClosed := 1.0, rCmdTarget := 1.0, rPosTol := 1.0, rMinTravel := 1.0, tTravel := T#100ms, tHold := T#100ms, tReturn := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAbort` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPosFb` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPosClosed` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
