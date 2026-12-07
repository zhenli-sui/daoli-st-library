# FC_DL_GrindClassifyCirculatingLoad

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFeedGradePct` | `REAL` | — | 给矿 −0.074mm 含量 % / Feed fines content |
| `fOverflowPct` | `REAL` | — | 溢流 −0.074mm 含量 % / Overflow fines content |
| `fSandPct` | `REAL` | — | 返砂 −0.074mm 含量 % / Sand fines content |
| `fFreshTph` | `REAL` | — | 新给矿 t/h / Fresh feed rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCircLoad` | `REAL` | — | 循环负荷比 C / Circulating load ratio |
| `fSandTph` | `REAL` | — | 返砂量 t/h / Sand return rate |
| `fTotalTph` | `REAL` | — | 磨机通过量 t/h / Mill throughput |
| `bAbnormal` | `BOOL` | — | C 超出 1.5~3.0 常规带 / Abnormal circulating load |

## 调用示例

```iecst
// 输出需声明同名变量：fCircLoad_o : REAL, fSandTph_o : REAL, fTotalTph_o : REAL, bAbnormal_o : BOOL
r := FC_DL_GrindClassifyCirculatingLoad(fFeedGradePct := 1.0, fOverflowPct := 1.0, fSandPct := 1.0, fFreshTph := 1.0, fCircLoad => fCircLoad_o, fSandTph => fSandTph_o, fTotalTph => fTotalTph_o, bAbnormal => bAbnormal_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fFeedGradePct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fOverflowPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSandPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFreshTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
