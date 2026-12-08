# FC_DL_McAtcArmInterlock

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 机床安全防护通用要求（GB 5226.1 机械电气安全）换刀机构互锁条款

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bUnclampDone` | `BOOL` | — | 松刀到位 |
| `bMagStill` | `BOOL` | — | 刀库静止 |
| `bSpindleZero` | `BOOL` | — | 主轴零速 |
| `bDoorClosed` | `BOOL` | — | 门关闭 |
| `bNoReq2` | `BOOL` | — | 无冲突请求 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bPermit` | `BOOL` | — | 许可 |
| `nDenyCode` | `INT` | — | 拒绝码 |

## 调用示例

```iecst
// 输出需声明同名变量：bPermit_o : BOOL, nDenyCode_o : INT
r := FC_DL_McAtcArmInterlock(bUnclampDone := TRUE, bMagStill := TRUE, bSpindleZero := TRUE, bDoorClosed := TRUE, bNoReq2 := TRUE, bPermit => bPermit_o, nDenyCode => nDenyCode_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bUnclampDone` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bMagStill` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSpindleZero` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bDoorClosed` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
