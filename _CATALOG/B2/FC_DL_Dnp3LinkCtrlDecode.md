# FC_DL_Dnp3LinkCtrlDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 5.2.2 节（控制字节位定义）、表 5-2（功能码）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nCtrl` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bFromMaster` | `BOOL` | — | DIR=1 |
| `bPrimary` | `BOOL` | — | PRM=1 |
| `bFcb` | `BOOL` | — |  |
| `bFcv` | `BOOL` | — |  |
| `bFcbValid` | `BOOL` | — | 仅 PRM=1 且 FUNC=2 时 FCB 有意义 |
| `nFunc` | `INT` | — | 0..15 |
| `bNeedAck` | `BOOL` | — | 必须回确认帧 |
| `bIsReset` | `BOOL` | — | FUNC=0 复位链路 |
| `bIsStatusReq` | `BOOL` | — | FUNC=4 请求链路状态 |
| `bInvalid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bFromMaster_o : BOOL, bPrimary_o : BOOL, bFcb_o : BOOL, bFcv_o : BOOL, bFcbValid_o : BOOL, nFunc_o : INT, bNeedAck_o : BOOL, bIsReset_o : BOOL, bIsStatusReq_o : BOOL, bInvalid_o : BOOL
r := FC_DL_Dnp3LinkCtrlDecode(nCtrl := 1, bFromMaster => bFromMaster_o, bPrimary => bPrimary_o, bFcb => bFcb_o, bFcv => bFcv_o, bFcbValid => bFcbValid_o, nFunc => nFunc_o, bNeedAck => bNeedAck_o, bIsReset => bIsReset_o, bIsStatusReq => bIsStatusReq_o, bInvalid => bInvalid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nCtrl` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
