# FB_DL_RareEarthWashSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rWashAcidConc` | `REAL` | — | 洗涤酸浓度 [mol/L] 0~2.5 / Wash acid conc |
| `rCrudLevel` | `REAL` | — | 界面污物位 [%] 0~30 / Crud level |
| `rCrudHiLimit` | `REAL` | 8.0 | 污物高限 [%] 5~15 / Crud high limit |
| `nMaxDrainRetry` | `INT` | 3 | 最大排放次数 [-] 1~5 / Max drain retry |
| `tWashTime` | `TIME` | T#420S | 洗涤时长 [s] 300~600 / Wash duration |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Wash` | — | 相位 [-] 枚举 / Phase |
| `bWashPumpOn` | `BOOL` | — | 洗涤泵 [-] TRUE/FALSE / Wash pump |
| `bCrudValveOpen` | `BOOL` | — | 污物排放阀 [-] TRUE/FALSE / Crud valve |
| `nDrainCount` | `INT` | — | 已排放次数 [-] 0~9 / Drain count |
| `bNeedOrganicChange` | `BOOL` | — | 需更换有机相 [-] TRUE/FALSE / Organic change request |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_RareEarthWashSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rWashAcidConc := 1.0, rCrudLevel := 1.0, rCrudHiLimit := 1.0, nMaxDrainRetry := 1, tWashTime := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWashAcidConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
