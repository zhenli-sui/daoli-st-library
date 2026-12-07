# FC_DL_PlasticExtrudDieLipGap

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <挤出模具设计手册> 第 7 节口模间隙 与 <吹塑/流延薄膜工艺> 拉伸比定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTargetThkMm` | `REAL` | — | 成品厚度 [mm] |
| `rDieSwellPct` | `REAL` | — | 离模膨胀率 [%] |
| `rDrawRatio` | `REAL` | — | 目标拉伸比 |
| `rLipGapMaxMm` | `REAL` | — | 唇间隙机械上限 [mm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bReach` | `BOOL` | — | TRUE = 上限内可达 |
| `rSwellExtraMm` | `REAL` | — | 膨胀贡献的额外间隙 [mm] |

## 调用示例

```iecst
// 输出需声明同名变量：bReach_o : BOOL, rSwellExtraMm_o : REAL
r := FC_DL_PlasticExtrudDieLipGap(rTargetThkMm := 1.0, rDieSwellPct := 1.0, rDrawRatio := 1.0, rLipGapMaxMm := 1.0, bReach => bReach_o, rSwellExtraMm => rSwellExtraMm_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTargetThkMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDieSwellPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDrawRatio` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLipGapMaxMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
