# FC_DL_PlasticExtrudMeltTempWindow

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <塑料热降解与停留时间> 第 3 节温度-时间等效 与 <挤出工艺卡> 熔温窗口

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMeltC` | `REAL` | — | 熔体温度 [°C] |
| `rLoC` | `REAL` | — | 窗口下限 [°C] |
| `rHiC` | `REAL` | — | 窗口上限 [°C] |
| `rDtS` | `REAL` | — | 周期 [s] |
| `rOverMinAcc` | `REAL` | — | 历史累计超温 [°C·min] |
| `rOverLimit` | `REAL` | — | 累计上限 [°C·min] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAccOut` | `REAL` | — | 本周期末累计 [°C·min] |
| `rOverC` | `REAL` | — | 本周期超温量 [°C] |
| `bOverHi` | `BOOL` | — | TRUE = 超上限 |
| `bOverLo` | `BOOL` | — | TRUE = 低于下限（欠塑化） |

## 调用示例

```iecst
// 输出需声明同名变量：rAccOut_o : REAL, rOverC_o : REAL, bOverHi_o : BOOL, bOverLo_o : BOOL
r := FC_DL_PlasticExtrudMeltTempWindow(rMeltC := 1.0, rLoC := 1.0, rHiC := 1.0, rDtS := 1.0, rOverMinAcc := 1.0, rOverLimit := 1.0, rAccOut => rAccOut_o, rOverC => rOverC_o, bOverHi => bOverHi_o, bOverLo => bOverLo_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rMeltC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rHiC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDtS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
