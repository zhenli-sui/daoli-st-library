# FC_DL_AsrsShuttleTierHandoff

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 立体库搬运设备交接要求、穿梭车（Shuttle）厂商通用作业规程

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bVehOnDeck` | `BOOL` | — | 车在承载区 |
| `bAlignDone` | `BOOL` | — | 平层完成 |
| `bHeartOk` | `BOOL` | — | 心跳正常 |
| `bDeckFree` | `BOOL` | — | 承载区空闲 |
| `bLevelLocked` | `BOOL` | — | 目标层已锁定 |
| `bTargetValid` | `BOOL` | — | 目标层有效 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nHandoffStep` | `INT` | — | 0/1/2 |
| `nBlockReason` | `INT` | — | 拒绝码 |

## 调用示例

```iecst
// 输出需声明同名变量：nHandoffStep_o : INT, nBlockReason_o : INT
r := FC_DL_AsrsShuttleTierHandoff(bVehOnDeck := TRUE, bAlignDone := TRUE, bHeartOk := TRUE, bDeckFree := TRUE, bLevelLocked := TRUE, bTargetValid := TRUE, nHandoffStep => nHandoffStep_o, nBlockReason => nBlockReason_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bVehOnDeck` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAlignDone` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bHeartOk` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bDeckFree` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
