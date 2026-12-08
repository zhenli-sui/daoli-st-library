# FC_DL_AsrsStackerForkDepthGate

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 《自动化立体仓库设计规范》GB/T 28576 货位布置与堆垛机作业条款、FEM 9.851 堆垛机行程与作业循环约定

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rExtendMm` | `REAL` | — | 实测伸出 [mm] |
| `nSlotDepth` | `INT` | — | 货位深度档 |
| `nTargetDepth` | `INT` | — | 目标位深档 |
| `bFrontOccup` | `BOOL` | — | 前位占用 |
| `bRearOccup` | `BOOL` | — | 后位占用 |
| `rDepthPitch` | `REAL` | — | 深位间距 [mm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nVerdict` | `INT` | — | 0 拒 1 取 2 放 3 倒库 |
| `bReachOk` | `BOOL` | — | 到位窗口 |
| `nBlockCount` | `INT` | — | 遮挡位深数 |

## 调用示例

```iecst
// 输出需声明同名变量：nVerdict_o : INT, bReachOk_o : BOOL, nBlockCount_o : INT
r := FC_DL_AsrsStackerForkDepthGate(rExtendMm := 1.0, nSlotDepth := 1, nTargetDepth := 1, bFrontOccup := TRUE, bRearOccup := TRUE, rDepthPitch := 1.0, nVerdict => nVerdict_o, bReachOk => bReachOk_o, nBlockCount => nBlockCount_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rExtendMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nSlotDepth` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nTargetDepth` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bFrontOccup` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
