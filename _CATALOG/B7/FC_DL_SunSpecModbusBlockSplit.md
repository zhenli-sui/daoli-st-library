# FC_DL_SunSpecModbusBlockSplit

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 Modbus 应用协议规范 第 6.3 节（读保持寄存器上限 125）与 SunSpec 模型对齐要求

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBaseAddr` | `INT` | — | 起始地址 |
| `nTotalLen` | `INT` | — | 总长度 |
| `nMaxPer` | `INT` | — | 单帧上限 |
| `nAlign` | `INT` | — | 对齐 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `anStart` | `ARRAY[1..8] OF INT` | — | 各片起始地址 |
| `anLen` | `ARRAY[1..8] OF INT` | — | 各片长度 |
| `bTooLong` | `BOOL` | — | TRUE = 超过 8 片，调用方需改策略 |

## 调用示例

```iecst
// 输出需声明同名变量：anStart_o : ARRAY[1..8] OF INT, anLen_o : ARRAY[1..8] OF INT, bTooLong_o : BOOL
r := FC_DL_SunSpecModbusBlockSplit(nBaseAddr := 1, nTotalLen := 1, nMaxPer := 1, nAlign := 1, anStart => anStart_o, anLen => anLen_o, bTooLong => bTooLong_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nBaseAddr` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nTotalLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nMaxPer` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nAlign` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
