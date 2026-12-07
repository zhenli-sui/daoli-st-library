# FC_DL_PharmaTabletFriability

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 中国药典 2020 版 通则 0923（脆碎度检查法）、通则 0712（硬度检查）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rM0` | `REAL` | — |  |
| `rM1` | `REAL` | — |  |
| `rHardness` | `REAL` | — |  |
| `rFriLimit` | `REAL` | — |  |
| `rHardLo` | `REAL` | — |  |
| `rHardHi` | `REAL` | — |  |
| `nBroken` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFriPct` | `REAL` | — | 段 1｜脆碎度（分母为试验前质量） |
| `bFriOk` | `BOOL` | — | 段 3｜三项独立判据，全部成立才合格（不允许互相抵消） |
| `bHardOk` | `BOOL` | — |  |
| `bBrokenOk` | `BOOL` | — |  |
| `bPass` | `BOOL` | — |  |
| `bDataBad` | `BOOL` | — | 质量损失为负或超出 5%（称量/记录错误） |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rFriPct_o : REAL, bFriOk_o : BOOL, bHardOk_o : BOOL, bBrokenOk_o : BOOL, bPass_o : BOOL, bDataBad_o : BOOL, bValid_o : BOOL
r := FC_DL_PharmaTabletFriability(rM0 := 1.0, rM1 := 1.0, rHardness := 1.0, rFriLimit := 1.0, rHardLo := 1.0, rHardHi := 1.0, nBroken := 1, rFriPct => rFriPct_o, bFriOk => bFriOk_o, bHardOk => bHardOk_o, bBrokenOk => bBrokenOk_o, bPass => bPass_o, bDataBad => bDataBad_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rM0` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rM1` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rHardness` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFriLimit` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
