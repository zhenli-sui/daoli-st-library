# FC_DL_SunSpecModbusBitfieldStatus

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 SunSpec Modbus 规范 第 7 节 Bitfield16 与厂商状态位定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nWord` | `INT` | — | 状态字 |
| `nDefMask` | `INT` | — | 已定义位掩码 |
| `bIs32` | `BOOL` | — | 32 位标志（保留） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `abBit` | `ARRAY[0..15] OF BOOL` | — | 逐位结果 |
| `nReserved` | `INT` | — | 保留位中为 1 的个数 |
| `bDefMismatch` | `BOOL` | — | TRUE = 有保留位为 1 |

## 调用示例

```iecst
// 输出需声明同名变量：abBit_o : ARRAY[0..15] OF BOOL, nReserved_o : INT, bDefMismatch_o : BOOL
r := FC_DL_SunSpecModbusBitfieldStatus(nWord := 1, nDefMask := 1, bIs32 := TRUE, abBit => abBit_o, nReserved => nReserved_o, bDefMismatch => bDefMismatch_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nWord` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nDefMask` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bIs32` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
