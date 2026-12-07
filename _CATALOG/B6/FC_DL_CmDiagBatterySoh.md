# FC_DL_CmDiagBatterySoh

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · IEEE 1188 阀控铅酸维护、内阻法 SOH 工程判据

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rC0Ah` | `REAL` | — | 额定容量 Ah / rated capacity |
| `rCAh` | `REAL` | — | 实测容量 Ah / measured capacity |
| `rR0Mohm` | `REAL` | — | 初始内阻 mΩ / initial resistance |
| `rRMohm` | `REAL` | — | 当前内阻 mΩ / current resistance |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSohC` | `REAL` | — | 容量口径 SOH / capacity SOH |
| `rSohR` | `REAL` | — | 内阻口径 SOH / resistance SOH |
| `rSoh` | `REAL` | — | 综合 SOH / combined SOH |
| `iTier` | `INT` | — | 0 良好 1 关注 2 更换 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rSohC_o : REAL, rSohR_o : REAL, rSoh_o : REAL, iTier_o : INT
r := FC_DL_CmDiagBatterySoh(rC0Ah := 1.0, rCAh := 1.0, rR0Mohm := 1.0, rRMohm := 1.0, rSohC => rSohC_o, rSohR => rSohR_o, rSoh => rSoh_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rC0Ah` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCAh` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rR0Mohm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRMohm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
