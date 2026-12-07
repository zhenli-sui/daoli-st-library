# FB_DL_FaultFreezeFrameCapture

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务 0x19 读取 DTC

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEn` | `BOOL` | — |  |
| `bFault` | `BOOL` | — |  |
| `aValue` | `ARRAY[0..7] OF REAL` | — |  |
| `dwNowMs` | `DWORD` | — |  |
| `bClear` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nNewest` | `INT` | — |  |
| `nFrameCount` | `INT` | — |  |
| `dwLastTsMs` | `DWORD` | — |  |

## 调用示例

```iecst
FB_DL_FaultFreezeFrameCapture_0(bEn := TRUE, bFault := TRUE, aValue := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], dwNowMs := 16#01, bClear := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEn` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bFault` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aValue` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `dwNowMs` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
