# FC_DL_DpSlaveStatusFrameBits

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 PI PROFIBUS DP 规范 诊断报文 Station_status_1/2 标准位定义（厂商扩展位以 GSD 为准）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bySta1` | `BYTE` | — | 状态 1 |
| `bySta2` | `BYTE` | — | 状态 2 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bPrmReq` | `BOOL` | — | 参数化请求 |
| `bCfgErr` | `BOOL` | — | 配置错 |
| `bDiagValid` | `BOOL` | — | 诊断有效 |
| `bFrozen` | `BOOL` | — | 功能冻结 |
| `bForceMode` | `BOOL` | — | 强制模式 |
| `bStaticDiag` | `BOOL` | — | 静态诊断 |
| `bClearReq` | `BOOL` | — | 清除请求 |

## 调用示例

```iecst
// 输出需声明同名变量：bPrmReq_o : BOOL, bCfgErr_o : BOOL, bDiagValid_o : BOOL, bFrozen_o : BOOL, bForceMode_o : BOOL, bStaticDiag_o : BOOL, bClearReq_o : BOOL
r := FC_DL_DpSlaveStatusFrameBits(bySta1 := 16#01, bySta2 := 16#01, bPrmReq => bPrmReq_o, bCfgErr => bCfgErr_o, bDiagValid => bDiagValid_o, bFrozen => bFrozen_o, bForceMode => bForceMode_o, bStaticDiag => bStaticDiag_o, bClearReq => bClearReq_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bySta1` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bySta2` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
