# FC_DL_PharmaBlendRsdUniformity

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 《中国药典》2020 版四部 通则 0941（含量均匀度）、通则 9014（混合

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aAssay` | `ARRAY[1..10] OF REAL` | — |  |
| `nN` | `INT` | — |  |
| `rRsdLimit` | `REAL` | — |  |
| `rLo` | `REAL` | — |  |
| `rHi` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMean` | `REAL` | — |  |
| `rSd` | `REAL` | — |  |
| `rRsd` | `REAL` | — |  |
| `rMin` | `REAL` | — | 段 2｜样本标准差（n-1 分母）与极值 |
| `rMax` | `REAL` | — |  |
| `nOutlier` | `INT` | — | 段 4｜单点越界统计 |
| `nWorstIdx` | `INT` | — |  |
| `bPass` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rMean_o : REAL, rSd_o : REAL, rRsd_o : REAL, rMin_o : REAL, rMax_o : REAL, nOutlier_o : INT, nWorstIdx_o : INT, bPass_o : BOOL, bValid_o : BOOL
r := FC_DL_PharmaBlendRsdUniformity(aAssay := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nN := 1, rRsdLimit := 1.0, rLo := 1.0, rHi := 1.0, rMean => rMean_o, rSd => rSd_o, rRsd => rRsd_o, rMin => rMin_o, rMax => rMax_o, nOutlier => nOutlier_o, nWorstIdx => nWorstIdx_o, bPass => bPass_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aAssay` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nN` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRsdLimit` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLo` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
