# FB_DL_PelletMillKnifeTrimSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bAuto` | `BOOL` | — | 自动 [-] TRUE/FALSE / Auto |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rPelletLen` | `REAL` | — | 颗粒长度 [mm] 3~20 / Pellet length |
| `rLenSet` | `REAL` | 9.0 | 长度设定 [mm] 6~12 / Length set |
| `rLenTol` | `REAL` | 1.5 | 长度公差 [mm] 0.5~3 / Tolerance |
| `nMaxStep` | `INT` | 5 | 最大步进 [-] 1~10 / Max step |
| `rKnifeCurrent` | `REAL` | — | 切刀电流 [A] 0~50 / Knife current |
| `rGapPv` | `REAL` | — | 刀距实测 [mm] 0~1 / Gap pv |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_KnifeTrim` | — | 相位 [-] 枚举 / Phase |
| `rGapCmd` | `REAL` | — | 刀距指令 [mm] 0~1 / Gap cmd |
| `rLenError` | `REAL` | — | 长度偏差 [mm] -10~10 / Length error |
| `nStepCount` | `INT` | — | 步进次数 [-] 0~10 / Step count |
| `bAdjustDone` | `BOOL` | — | 调整完成 [-] TRUE/FALSE / Adjust done |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_PelletMillKnifeTrimSeq_0(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rPelletLen := 1.0, rLenSet := 1.0, rLenTol := 1.0, nMaxStep := 1, rKnifeCurrent := 1.0, rGapPv := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAuto` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPelletLen` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
