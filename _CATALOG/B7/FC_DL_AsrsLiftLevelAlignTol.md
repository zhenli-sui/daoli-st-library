# FC_DL_AsrsLiftLevelAlignTol

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 垂直输送设备平层要求、FEM 9.851 定位精度条款

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLevelPitch` | `REAL` | — | 层高 [mm] |
| `rStopDev` | `REAL` | — | 停位偏差 [mm] |
| `nLevelNo` | `INT` | — | 层号 |
| `rRailErr` | `REAL` | — | 导轨误差 [mm/层] |
| `rForkGap` | `REAL` | — | 插入间隙 [mm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rWinHalf` | `REAL` | — | 允许半宽 [mm] |
| `rConsumed` | `REAL` | — | 窗口消耗 [%] |
| `bAlignOk` | `BOOL` | — | 可交接 |

## 调用示例

```iecst
// 输出需声明同名变量：rWinHalf_o : REAL, rConsumed_o : REAL, bAlignOk_o : BOOL
r := FC_DL_AsrsLiftLevelAlignTol(rLevelPitch := 1.0, rStopDev := 1.0, nLevelNo := 1, rRailErr := 1.0, rForkGap := 1.0, rWinHalf => rWinHalf_o, rConsumed => rConsumed_o, bAlignOk => bAlignOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLevelPitch` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rStopDev` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nLevelNo` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRailErr` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
