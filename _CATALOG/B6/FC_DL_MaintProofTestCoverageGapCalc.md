# FC_DL_MaintProofTestCoverageGapCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61511-1 第 16.2 节（SIS 定期

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aDaysSince` | `ARRAY[0..5] OF REAL` | — | 距上次试验天数 |
| `aIntervalDays` | `ARRAY[0..5] OF REAL` | — | 规定间隔天数（0 = 槽位不用） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nOverdue` | `INT` | — | 逾期台数 |
| `rMaxRatio` | `REAL` | — | 最严重逾期倍率 |
| `nWorstIdx` | `INT` | — | 最严重项索引，-1 = 无 |
| `nAction` | `INT` | — | 0 无逾期 ｜ 1 本窗口完成 ｜ 2 立即排产 |
| `bAnyOverdue` | `BOOL` | — | TRUE = 至少一台逾期 |

## 调用示例

```iecst
// 输出需声明同名变量：nOverdue_o : INT, rMaxRatio_o : REAL, nWorstIdx_o : INT, nAction_o : INT, bAnyOverdue_o : BOOL
r := FC_DL_MaintProofTestCoverageGapCalc(aDaysSince := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aIntervalDays := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nOverdue => nOverdue_o, rMaxRatio => rMaxRatio_o, nWorstIdx => nWorstIdx_o, nAction => nAction_o, bAnyOverdue => bAnyOverdue_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aDaysSince` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aIntervalDays` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
