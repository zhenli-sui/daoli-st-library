# FC_DL_AsrsStackerDecelProfile

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 FEM 9.851 堆垛机行程时间与定位精度条款、VDI 3641 仓储设备运行安全约定

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVel` | `REAL` | — | 当前速度 [m/s] |
| `rDistToGo` | `REAL` | — | 剩余距离 [m] |
| `rDecel` | `REAL` | — | 减速度 [m/s^2] |
| `rCreepVel` | `REAL` | — | 爬行速度 [m/s] |
| `rCreepTime` | `REAL` | — | 爬行段时长 [s] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBrakeDist` | `REAL` | — | 制动距离 [m] |
| `rMargin` | `REAL` | — | 距离余量 [m] |
| `bMustCreep` | `BOOL` | — | 转爬行 |
| `rEtaSec` | `REAL` | — | 预计剩余时间 [s] |

## 调用示例

```iecst
// 输出需声明同名变量：rBrakeDist_o : REAL, rMargin_o : REAL, bMustCreep_o : BOOL, rEtaSec_o : REAL
r := FC_DL_AsrsStackerDecelProfile(rVel := 1.0, rDistToGo := 1.0, rDecel := 1.0, rCreepVel := 1.0, rCreepTime := 1.0, rBrakeDist => rBrakeDist_o, rMargin => rMargin_o, bMustCreep => bMustCreep_o, rEtaSec => rEtaSec_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVel` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDistToGo` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDecel` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCreepVel` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
