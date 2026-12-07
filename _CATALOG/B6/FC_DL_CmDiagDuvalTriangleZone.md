# FC_DL_CmDiagDuvalTriangleZone

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · IEEE C57.104 / IEC 60599 杜瓦尔三角（简化判据）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCH4` | `REAL` | — | 甲烷 / methane |
| `rC2H4` | `REAL` | — | 乙烯 / ethylene |
| `rC2H2` | `REAL` | — | 乙炔 / acetylene |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPch4` | `REAL` | — | CH4 百分比 / CH4 pct |
| `rPc2h4` | `REAL` | — | C2H4 百分比 / C2H4 pct |
| `rPc2h2` | `REAL` | — | C2H2 百分比 / C2H2 pct |
| `iZone` | `INT` | — | 0 无效 1 PD 2 T1 3 T2 4 T3 5 D1 6 D2 / zone |

## 调用示例

```iecst
// 输出需声明同名变量：rPch4_o : REAL, rPc2h4_o : REAL, rPc2h2_o : REAL, iZone_o : INT
r := FC_DL_CmDiagDuvalTriangleZone(rCH4 := 1.0, rC2H4 := 1.0, rC2H2 := 1.0, rPch4 => rPch4_o, rPc2h4 => rPc2h4_o, rPc2h2 => rPc2h2_o, iZone => iZone_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCH4` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rC2H4` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rC2H2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
