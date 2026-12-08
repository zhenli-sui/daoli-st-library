# FC_DL_AsrsMastSwayLimit

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 FEM 9.851 堆垛机结构与运行精度条款、GB/T 3811 起重机设计规范立柱挠度约定

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMastH` | `REAL` | — | 立柱高 [m] |
| `rAccel` | `REAL` | — | 加速度 [m/s^2] |
| `rLoadKg` | `REAL` | — | 载荷 [kg] |
| `rSectionK` | `REAL` | — | 截面刚度系数 |
| `rForkGap` | `REAL` | — | 插入余量 [mm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSwayMm` | `REAL` | — | 摆动幅值 [mm] |
| `rDerate` | `REAL` | — | 降额系数 |
| `bLimitHit` | `BOOL` | — | 超限 |

## 调用示例

```iecst
// 输出需声明同名变量：rSwayMm_o : REAL, rDerate_o : REAL, bLimitHit_o : BOOL
r := FC_DL_AsrsMastSwayLimit(rMastH := 1.0, rAccel := 1.0, rLoadKg := 1.0, rSectionK := 1.0, rForkGap := 1.0, rSwayMm => rSwayMm_o, rDerate => rDerate_o, bLimitHit => bLimitHit_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rMastH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAccel` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoadKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSectionK` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
