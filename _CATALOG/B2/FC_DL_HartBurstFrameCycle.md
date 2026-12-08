# FC_DL_HartBurstFrameCycle

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 HART 突发模式更新周期约定（HCF_SPEC 突发模式配置，常见 0.5/1/2 s）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPeriodSec` | `REAL` | — | 突发周期 [s] |
| `rElapsedSec` | `REAL` | — | 已过时间 [s] |
| `nMissAllow` | `INT` | — | 允许丢失周期数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bFrameDue` | `BOOL` | — | 到期 |
| `rUntilDueSec` | `REAL` | — | 距到期 [s] |
| `bLinkLost` | `BOOL` | — | 链路断 |

## 调用示例

```iecst
// 输出需声明同名变量：bFrameDue_o : BOOL, rUntilDueSec_o : REAL, bLinkLost_o : BOOL
r := FC_DL_HartBurstFrameCycle(rPeriodSec := 1.0, rElapsedSec := 1.0, nMissAllow := 1, bFrameDue => bFrameDue_o, rUntilDueSec => rUntilDueSec_o, bLinkLost => bLinkLost_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPeriodSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rElapsedSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nMissAllow` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
