# FC_DL_TexFabricGsmCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nWarpPer10cm` | `INT` | — |  |
| `nWeftPer10cm` | `INT` | — |  |
| `fTexWarp` | `REAL` | — |  |
| `fTexWeft` | `REAL` | — |  |
| `fCrimpPct` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fGsm` | `REAL` | — | 段 2｜织缩修正与合计 |
| `fWarpSharePct` | `REAL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fGsm_o : REAL, fWarpSharePct_o : REAL, bOk_o : BOOL
r := FC_DL_TexFabricGsmCalc(nWarpPer10cm := 1, nWeftPer10cm := 1, fTexWarp := 1.0, fTexWeft := 1.0, fCrimpPct := 1.0, fGsm => fGsm_o, fWarpSharePct => fWarpSharePct_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nWarpPer10cm` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nWeftPer10cm` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fTexWarp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fTexWeft` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
