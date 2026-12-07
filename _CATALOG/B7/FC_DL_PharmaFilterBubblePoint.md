# FC_DL_PharmaFilterBubblePoint

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ASTM F316-03(2019)（起泡点与孔径测定）、PDA TR 26（除菌过滤验证）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBpMeasured` | `REAL` | — |  |
| `rBpLimit` | `REAL` | — |  |
| `rDiffFlow` | `REAL` | — |  |
| `rDiffLimit` | `REAL` | — |  |
| `rArea` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNormFlow` | `REAL` | — | 段 1｜按面积归一化（不归一化则大滤芯恒超标） |
| `bBpOk` | `BOOL` | — | 段 2｜两路判据独立求值 |
| `bDiffOk` | `BOOL` | — |  |
| `bPass` | `BOOL` | — |  |
| `nFailCode` | `INT` | — | 0=合格 1=起泡点不足 2=扩散流超限 3=两项均不合格 4=参数无效 |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rNormFlow_o : REAL, bBpOk_o : BOOL, bDiffOk_o : BOOL, bPass_o : BOOL, nFailCode_o : INT, bValid_o : BOOL
r := FC_DL_PharmaFilterBubblePoint(rBpMeasured := 1.0, rBpLimit := 1.0, rDiffFlow := 1.0, rDiffLimit := 1.0, rArea := 1.0, rNormFlow => rNormFlow_o, bBpOk => bBpOk_o, bDiffOk => bDiffOk_o, bPass => bPass_o, nFailCode => nFailCode_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rBpMeasured` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBpLimit` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDiffFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDiffLimit` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
