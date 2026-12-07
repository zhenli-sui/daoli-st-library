# FC_DL_Can_SigScaleApply

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aData` | `ARRAY[0..7] OF INT` | — |  |
| `nStartBit` | `INT` | — |  |
| `nLength` | `INT` | — |  |
| `bMotorola` | `BOOL` | — |  |
| `fFactor` | `REAL` | — |  |
| `fOffset` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fPhys` | `REAL` | — |  |
| `nRaw` | `INT` | — | 段 3｜物理值 |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fPhys_o : REAL, nRaw_o : INT, bOk_o : BOOL
r := FC_DL_Can_SigScaleApply(aData := [1, 1, 1, 1, 1, 1, 1, 1], nStartBit := 1, nLength := 1, bMotorola := TRUE, fFactor := 1.0, fOffset := 1.0, fPhys => fPhys_o, nRaw => nRaw_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aData` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nStartBit` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nLength` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bMotorola` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
