# FC_DL_BacnetServiceFrameChoice

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ASHRAE 135 BACnet 协议 确认服务（ConfirmedServiceChoice）与非确认服务（UnconfirmedServiceChoice）编号

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byChoice` | `BYTE` | — | 服务选择码 |
| `bConfirmed` | `BOOL` | — | 确认服务 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nServiceId` | `INT` | — | 规范编号 |
| `nClass` | `INT` | — | 归属集合 |
| `bKnown` | `BOOL` | — | 已定义 |
| `bAlarmLike` | `BOOL` | — | 报警/事件类 |

## 调用示例

```iecst
// 输出需声明同名变量：nServiceId_o : INT, nClass_o : INT, bKnown_o : BOOL, bAlarmLike_o : BOOL
r := FC_DL_BacnetServiceFrameChoice(byChoice := 16#01, bConfirmed := TRUE, nServiceId => nServiceId_o, nClass => nClass_o, bKnown => bKnown_o, bAlarmLike => bAlarmLike_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byChoice` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bConfirmed` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
