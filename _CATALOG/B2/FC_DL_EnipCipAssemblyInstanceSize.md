# FC_DL_EnipCipAssemblyInstanceSize

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-6.4 节

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nDecO2T` | `INT` | — |  |
| `nDecT2O` | `INT` | — |  |
| `nActO2T` | `INT` | — |  |
| `nActT2O` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — |  |
| `bMatch` | `BOOL` | — |  |
| `nDiffO2T` | `INT` | — | 段 3｜差值（声明 − 实际），符号即诊断方向 |
| `nDiffT2O` | `INT` | — |  |
| `bTooLarge` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, bMatch_o : BOOL, nDiffO2T_o : INT, nDiffT2O_o : INT, bTooLarge_o : BOOL
r := FC_DL_EnipCipAssemblyInstanceSize(nDecO2T := 1, nDecT2O := 1, nActO2T := 1, nActT2O := 1, bValid => bValid_o, bMatch => bMatch_o, nDiffO2T => nDiffO2T_o, nDiffT2O => nDiffT2O_o, bTooLarge => bTooLarge_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nDecO2T` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nDecT2O` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nActO2T` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nActT2O` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
