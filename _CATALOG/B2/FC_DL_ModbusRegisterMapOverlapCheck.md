# FC_DL_ModbusRegisterMapOverlapCheck

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Modbus 应用协议规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aStart` | `ARRAY[0..31] OF INT` | — |  |
| `aLen` | `ARRAY[0..31] OF INT` | — |  |
| `nBlocks` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bOverlap` | `BOOL` | — |  |
| `nPairs` | `INT` | — |  |
| `nFirstA` | `INT` | — |  |
| `nFirstB` | `INT` | — |  |
| `nHoleRegs` | `INT` | — | 重叠时"空洞"无意义，避免给出误导性数字 |
| `nLowAddr` | `INT` | — |  |
| `nHighAddr` | `INT` | — |  |
| `bDense` | `BOOL` | — |  |
| `bTruncated` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bOverlap_o : BOOL, nPairs_o : INT, nFirstA_o : INT, nFirstB_o : INT, nHoleRegs_o : INT, nLowAddr_o : INT, nHighAddr_o : INT, bDense_o : BOOL, bTruncated_o : BOOL
r := FC_DL_ModbusRegisterMapOverlapCheck(aStart := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], aLen := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nBlocks := 1, bOverlap => bOverlap_o, nPairs => nPairs_o, nFirstA => nFirstA_o, nFirstB => nFirstB_o, nHoleRegs => nHoleRegs_o, nLowAddr => nLowAddr_o, nHighAddr => nHighAddr_o, bDense => bDense_o, bTruncated => bTruncated_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aStart` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aLen` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nBlocks` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
