# FC_DL_AlarmEventLogCompleteness

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；IEC 62682 第 12 章（报警记录与审计追溯）、21 CFR Part 11（电子记录）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nShould` | `INT` | — |  |
| `nActual` | `INT` | — |  |
| `fLimitPct` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fPct` | `REAL` | — |  |
| `nGap` | `INT` | — |  |
| `bGap` | `BOOL` | — |  |
| `bOver` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fPct_o : REAL, nGap_o : INT, bGap_o : BOOL, bOver_o : BOOL, bOk_o : BOOL
r := FC_DL_AlarmEventLogCompleteness(nShould := 1, nActual := 1, fLimitPct := 1.0, fPct => fPct_o, nGap => nGap_o, bGap => bGap_o, bOver => bOver_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nShould` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nActual` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLimitPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
