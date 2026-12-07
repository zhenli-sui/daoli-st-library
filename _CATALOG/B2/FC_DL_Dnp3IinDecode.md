# FC_DL_Dnp3IinDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.2.5 节 表 4-9（IIN 位定义）、第 4.3.1 节

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nIin1` | `INT` | — |  |
| `nIin2` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bBroadcast` | `BOOL` | — | 段 1｜IIN1 八位（低位在前） |
| `bClass1` | `BOOL` | — |  |
| `bClass2` | `BOOL` | — |  |
| `bClass3` | `BOOL` | — |  |
| `bNeedTime` | `BOOL` | — |  |
| `bLocalControl` | `BOOL` | — |  |
| `bDeviceTrouble` | `BOOL` | — |  |
| `bRestart` | `BOOL` | — |  |
| `bFuncUnsupported` | `BOOL` | — | 段 2｜IIN2 八位 |
| `bObjUnknown` | `BOOL` | — |  |
| `bParamError` | `BOOL` | — |  |
| `bEventOverflow` | `BOOL` | — |  |
| `bBusy` | `BOOL` | — |  |
| `bConfigCorrupt` | `BOOL` | — |  |
| `nSevHint` | `INT` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bBroadcast_o : BOOL, bClass1_o : BOOL, bClass2_o : BOOL, bClass3_o : BOOL, bNeedTime_o : BOOL, bLocalControl_o : BOOL, bDeviceTrouble_o : BOOL, bRestart_o : BOOL, bFuncUnsupported_o : BOOL, bObjUnknown_o : BOOL, bParamError_o : BOOL, bEventOverflow_o : BOOL, bBusy_o : BOOL, bConfigCorrupt_o : BOOL, nSevHint_o : INT, bOk_o : BOOL
r := FC_DL_Dnp3IinDecode(nIin1 := 1, nIin2 := 1, bBroadcast => bBroadcast_o, bClass1 => bClass1_o, bClass2 => bClass2_o, bClass3 => bClass3_o, bNeedTime => bNeedTime_o, bLocalControl => bLocalControl_o, bDeviceTrouble => bDeviceTrouble_o, bRestart => bRestart_o, bFuncUnsupported => bFuncUnsupported_o, bObjUnknown => bObjUnknown_o, bParamError => bParamError_o, bEventOverflow => bEventOverflow_o, bBusy => bBusy_o, bConfigCorrupt => bConfigCorrupt_o, nSevHint => nSevHint_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nIin1` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nIin2` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
