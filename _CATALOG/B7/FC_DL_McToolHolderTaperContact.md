# FC_DL_McToolHolderTaperContact

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 10944 工具柄锥度、HSK 空心锥柄标准（ISO 12164）夹紧力与接触要求

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rClampForceN` | `REAL` | — | 夹紧力 [N] |
| `rTaperAreaMm2` | `REAL` | — | 接触面积 [mm^2] |
| `rRpm` | `REAL` | — | 转速 [rpm] |
| `rBaseMpa` | `REAL` | — | 静态需求 [MPa] |
| `rSpeedRef` | `REAL` | — | 转速基准 [rpm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rContactMpa` | `REAL` | — | 实际压强 [MPa] |
| `rNeedMpa` | `REAL` | — | 需求压强 [MPa] |
| `bContactOk` | `BOOL` | — | 合格 |

## 调用示例

```iecst
// 输出需声明同名变量：rContactMpa_o : REAL, rNeedMpa_o : REAL, bContactOk_o : BOOL
r := FC_DL_McToolHolderTaperContact(rClampForceN := 1.0, rTaperAreaMm2 := 1.0, rRpm := 1.0, rBaseMpa := 1.0, rSpeedRef := 1.0, rContactMpa => rContactMpa_o, rNeedMpa => rNeedMpa_o, bContactOk => bContactOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rClampForceN` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTaperAreaMm2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBaseMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
