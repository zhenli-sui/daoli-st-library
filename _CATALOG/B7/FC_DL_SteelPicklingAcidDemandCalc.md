# FC_DL_SteelPicklingAcidDemandCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 酸洗段酸耗化学计量（Fe+2HCl->FeCl2+H2）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rWidthMm` | `REAL` | — | 带钢宽度 mm / strip width |
| `rSpeedMpm` | `REAL` | — | 机组速度 m/min / line speed |
| `rScaleGsm` | `REAL` | — | 氧化皮面密度 g/m2 / scale weight |
| `rFeFrac` | `REAL` | — | 氧化皮中铁质量占比 / iron fraction |
| `rAcidPct` | `REAL` | — | 盐酸质量浓度 % / acid concentration |
| `rTankM3` | `REAL` | — | 酸槽有效容积 m3 / tank volume |
| `rFe2Now` | `REAL` | — | 当前 Fe2+ 浓度 g/L / current Fe2+ |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFeRate` | `REAL` | — | 铁溶解速率 kg/min / iron rate |
| `rHclRate` | `REAL` | — | 100% HCl 需求 kg/min / HCl demand |
| `rCommLph` | `REAL` | — | 商品酸补加 L/h（密度按 1.16） / make-up flow |
| `rFe2Gpl` | `REAL` | — | Fe2+ 累积速率 g/(L*h) / Fe2+ build-up |
| `rHourLeft` | `REAL` | — | 距 Fe2+ 上限的小时数 / hours to limit |
| `iTier` | `INT` | — | 0 正常 1 Fe2+ 偏高 2 需换酸 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rFeRate_o : REAL, rHclRate_o : REAL, rCommLph_o : REAL, rFe2Gpl_o : REAL, rHourLeft_o : REAL, iTier_o : INT
r := FC_DL_SteelPicklingAcidDemandCalc(rWidthMm := 1.0, rSpeedMpm := 1.0, rScaleGsm := 1.0, rFeFrac := 1.0, rAcidPct := 1.0, rTankM3 := 1.0, rFe2Now := 1.0, rFeRate => rFeRate_o, rHclRate => rHclRate_o, rCommLph => rCommLph_o, rFe2Gpl => rFe2Gpl_o, rHourLeft => rHourLeft_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rWidthMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSpeedMpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rScaleGsm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeFrac` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
