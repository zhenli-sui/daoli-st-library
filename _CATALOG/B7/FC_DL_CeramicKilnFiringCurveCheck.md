# FC_DL_CeramicKilnFiringCurveCheck

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRateNow` | `REAL` | — | 当前升温速率（K/min） / |
| `rRateMin` | `REAL` | — | 工艺速率下限（K/min） / |
| `rRateMax` | `REAL` | — | 工艺速率上限（K/min） / |
| `rSoakMin` | `REAL` | — | 已保温时间（min） / |
| `rSoakReq` | `REAL` | — | 要求保温时间（min） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bRateOk` | `BOOL` | — | 速率合格 / |
| `bSoakOk` | `BOOL` | — | 保温合格 / |
| `bPass` | `BOOL` | — | 整条曲线合格 / |
| `rRateDev` | `REAL` | — | 速率越界量（K/min，0 表示未越界） / |

## 调用示例

```iecst
// 输出需声明同名变量：bRateOk_o : BOOL, bSoakOk_o : BOOL, bPass_o : BOOL, rRateDev_o : REAL
r := FC_DL_CeramicKilnFiringCurveCheck(rRateNow := 1.0, rRateMin := 1.0, rRateMax := 1.0, rSoakMin := 1.0, rSoakReq := 1.0, bRateOk => bRateOk_o, bSoakOk => bSoakOk_o, bPass => bPass_o, rRateDev => rRateDev_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRateNow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRateMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRateMax` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSoakMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
