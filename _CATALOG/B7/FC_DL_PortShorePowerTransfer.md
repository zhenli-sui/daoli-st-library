# FC_DL_PortShorePowerTransfer

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <船舶岸电系统技术规范> 第 5 节同期并网 与 GB/T 25316 岸电连接

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVship` | `REAL` | — | 船侧电压 [V] |
| `rVshore` | `REAL` | — | 岸侧电压 [V] |
| `rFship` | `REAL` | — | 船侧频率 [Hz] |
| `rFshore` | `REAL` | — | 岸侧频率 [Hz] |
| `rPhaseDeg` | `REAL` | — | 相角差 [°] |
| `rPloadKw` | `REAL` | — | 负荷 [kW] |
| `rRampKwPerS` | `REAL` | — | 允许爬坡 [kW/s] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTransferS` | `REAL` | — | 预计转移时长 [s] |
| `bSlowRamp` | `BOOL` | — | TRUE = 需分段合闸 |

## 调用示例

```iecst
// 输出需声明同名变量：rTransferS_o : REAL, bSlowRamp_o : BOOL
r := FC_DL_PortShorePowerTransfer(rVship := 1.0, rVshore := 1.0, rFship := 1.0, rFshore := 1.0, rPhaseDeg := 1.0, rPloadKw := 1.0, rRampKwPerS := 1.0, rTransferS => rTransferS_o, bSlowRamp => bSlowRamp_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVship` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rVshore` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFship` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFshore` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
