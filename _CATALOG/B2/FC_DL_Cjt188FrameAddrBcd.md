# FC_DL_Cjt188FrameAddrBcd

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 表号（7 字节 BCD）编码规则

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byA0` | `BYTE` | — | 表号字节 0 |
| `byA1` | `BYTE` | — | 表号字节 1 |
| `byA2` | `BYTE` | — | 表号字节 2 |
| `byA3` | `BYTE` | — | 表号字节 3 |
| `byA4` | `BYTE` | — | 表号字节 4 |
| `byA5` | `BYTE` | — | 表号字节 5 |
| `byA6` | `BYTE` | — | 表号字节 6 |
| `nByteOrder` | `INT` | — | 1 直拼 2 反序 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bBcdValid` | `BOOL` | — | BCD 合法 |
| `nVendorCode` | `DINT` | — | 厂商码 |
| `nSerialNo` | `DINT` | — | 序号 |
| `nBadNibble` | `INT` | — | 非法位置 |

## 调用示例

```iecst
// 输出需声明同名变量：bBcdValid_o : BOOL, nVendorCode_o : DINT, nSerialNo_o : DINT, nBadNibble_o : INT
r := FC_DL_Cjt188FrameAddrBcd(byA0 := 16#01, byA1 := 16#01, byA2 := 16#01, byA3 := 16#01, byA4 := 16#01, byA5 := 16#01, byA6 := 16#01, nByteOrder := 1, bBcdValid => bBcdValid_o, nVendorCode => nVendorCode_o, nSerialNo => nSerialNo_o, nBadNibble => nBadNibble_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byA0` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byA1` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byA2` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byA3` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
