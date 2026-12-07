# FC_DL_PlasticExtrudVacuumVentCheck

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <排气式挤出机工艺手册> 第 5 节真空段 与 <塑料水分与挥发分测试> 第 2 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVacKpaAbs` | `REAL` | — | 真空段绝对压力 [kPa] |
| `rVacTargetKpa` | `REAL` | — | 目标上限 [kPa] |
| `rLeakKpaMin` | `REAL` | — | 泄漏率 [kPa/min] |
| `rLeakLimitKpaMin` | `REAL` | — | 泄漏率上限 [kPa/min] |
| `rVolatPpm` | `REAL` | — | 原料挥发分 [ppm] |
| `rVolatLimitPpm` | `REAL` | — | 挥发分上限 [ppm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bLeakFail` | `BOOL` | — | TRUE = 泄漏超限（密封圈/法兰） |
| `bVolFail` | `BOOL` | — | TRUE = 原料挥发分超限（需预干燥） |

## 调用示例

```iecst
// 输出需声明同名变量：bLeakFail_o : BOOL, bVolFail_o : BOOL
r := FC_DL_PlasticExtrudVacuumVentCheck(rVacKpaAbs := 1.0, rVacTargetKpa := 1.0, rLeakKpaMin := 1.0, rLeakLimitKpaMin := 1.0, rVolatPpm := 1.0, rVolatLimitPpm := 1.0, bLeakFail => bLeakFail_o, bVolFail => bVolFail_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVacKpaAbs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rVacTargetKpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLeakKpaMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLeakLimitKpaMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
