# FC_DL_PharmaCipEndpoint

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ASME BPE-2022 第 SD 节（CIP/SIP 设计与验收）、EHEDG 指南 第 8 号

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCond` | `REAL` | — |  |
| `rCondBase` | `REAL` | — |  |
| `rRatioLimit` | `REAL` | — |  |
| `rTemp` | `REAL` | — |  |
| `rTempMin` | `REAL` | — |  |
| `rHoldMin` | `REAL` | — |  |
| `rElapsedMin` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRatio` | `REAL` | — |  |
| `bCondOk` | `BOOL` | — | 段 1｜三条件分别判定，便于定位是哪一项没满足 |
| `bTempOk` | `BOOL` | — |  |
| `bHoldOk` | `BOOL` | — |  |
| `bRinseDone` | `BOOL` | — |  |
| `nReason` | `INT` | — | 0=合格 1=电导未回落 2=温度不足 3=时间不足 4=参数无效 |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rRatio_o : REAL, bCondOk_o : BOOL, bTempOk_o : BOOL, bHoldOk_o : BOOL, bRinseDone_o : BOOL, nReason_o : INT, bValid_o : BOOL
r := FC_DL_PharmaCipEndpoint(rCond := 1.0, rCondBase := 1.0, rRatioLimit := 1.0, rTemp := 1.0, rTempMin := 1.0, rHoldMin := 1.0, rElapsedMin := 1.0, rRatio => rRatio_o, bCondOk => bCondOk_o, bTempOk => bTempOk_o, bHoldOk => bHoldOk_o, bRinseDone => bRinseDone_o, nReason => nReason_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCond` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCondBase` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRatioLimit` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTemp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
