# FC_DL_ModbusDevIdObjectParse

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Modbus 应用协议规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aPdu` | `ARRAY[0..63] OF BYTE` | — |  |
| `nLen` | `INT` | — |  |
| `nFirstObj` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bStructOk` | `BOOL` | — |  |
| `nObjCount` | `INT` | — |  |
| `nNextId` | `INT` | — |  |
| `bMore` | `BOOL` | — |  |
| `nStdMask` | `INT` | — |  |
| `nFirstOff` | `INT` | — |  |
| `nBadAt` | `INT` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bStructOk_o : BOOL, nObjCount_o : INT, nNextId_o : INT, bMore_o : BOOL, nStdMask_o : INT, nFirstOff_o : INT, nBadAt_o : INT
r := FC_DL_ModbusDevIdObjectParse(aPdu := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nLen := 1, nFirstObj := 1, bStructOk => bStructOk_o, nObjCount => nObjCount_o, nNextId => nNextId_o, bMore => bMore_o, nStdMask => nStdMask_o, nFirstOff => nFirstOff_o, nBadAt => nBadAt_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aPdu` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nFirstObj` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
