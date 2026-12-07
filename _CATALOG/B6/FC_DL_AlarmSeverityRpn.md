# FC_DL_AlarmSeverityRpn

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60812:2018（FMEA 风险优先数）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nS` | `INT` | — |  |
| `nO` | `INT` | — |  |
| `nD` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nRpn` | `INT` | — | 段 2｜乘积（最大 1000，INT 足够；不转 LREAL，避免不同平台浮点差异） |
| `nClass` | `INT` | — |  |
| `bSafety` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nRpn_o : INT, nClass_o : INT, bSafety_o : BOOL, bValid_o : BOOL
r := FC_DL_AlarmSeverityRpn(nS := 1, nO := 1, nD := 1, nRpn => nRpn_o, nClass => nClass_o, bSafety => bSafety_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nS` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nO` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nD` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
