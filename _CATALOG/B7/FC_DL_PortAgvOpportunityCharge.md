# FC_DL_PortAgvOpportunityCharge

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <自动化集装箱码头 AGV 调度规范> 第 4 节电量管理 与 锂电池循环寿命曲线

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSocPct` | `REAL` | — | 当前 SOC [%] |
| `rSocSafePct` | `REAL` | — | 安全下限 [%] |
| `rSocTargetPct` | `REAL` | — | 目标 [%] |
| `rIdleMin` | `REAL` | — | 空闲时长 [min] |
| `rChargeKw` | `REAL` | — | 充电功率 [kW] |
| `rCapKwh` | `REAL` | — | 容量 [kWh] |
| `rChargeEff` | `REAL` | — | 效率 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rChargeMin` | `REAL` | — | 充到目标所需 [min] |
| `rDeficitKwh` | `REAL` | — | 缺口电量 [kWh] |

## 调用示例

```iecst
// 输出需声明同名变量：rChargeMin_o : REAL, rDeficitKwh_o : REAL
r := FC_DL_PortAgvOpportunityCharge(rSocPct := 1.0, rSocSafePct := 1.0, rSocTargetPct := 1.0, rIdleMin := 1.0, rChargeKw := 1.0, rCapKwh := 1.0, rChargeEff := 1.0, rChargeMin => rChargeMin_o, rDeficitKwh => rDeficitKwh_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rSocPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSocSafePct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSocTargetPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rIdleMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
