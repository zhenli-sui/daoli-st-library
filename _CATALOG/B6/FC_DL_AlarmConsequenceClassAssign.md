# FC_DL_AlarmConsequenceClassAssign

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 表 8-1（响应时间上限）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bSafety` | `BOOL` | — |  |
| `bEnviron` | `BOOL` | — |  |
| `bQuality` | `BOOL` | — |  |
| `bOutput` | `BOOL` | — |  |
| `bCost` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nClass` | `INT` | — |  |
| `nLimitSec` | `INT` | — |  |
| `bAutoAct` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nClass_o : INT, nLimitSec_o : INT, bAutoAct_o : BOOL, bValid_o : BOOL
r := FC_DL_AlarmConsequenceClassAssign(bSafety := TRUE, bEnviron := TRUE, bQuality := TRUE, bOutput := TRUE, bCost := TRUE, nClass => nClass_o, nLimitSec => nLimitSec_o, bAutoAct => bAutoAct_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bSafety` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bEnviron` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bQuality` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bOutput` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
