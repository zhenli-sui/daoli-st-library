# FC_DL_Dnp3AppCtrlParse

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.2.1 节（应用层控制字节与 SEQ 语义）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nCtrl` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bFir` | `BOOL` | — |  |
| `bFin` | `BOOL` | — |  |
| `bCon` | `BOOL` | — |  |
| `bUns` | `BOOL` | — |  |
| `nSeq` | `INT` | — |  |
| `bSolicited` | `BOOL` | — |  |
| `bSingleFrag` | `BOOL` | — | FIR 且 FIN：单帧报文 |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bFir_o : BOOL, bFin_o : BOOL, bCon_o : BOOL, bUns_o : BOOL, nSeq_o : INT, bSolicited_o : BOOL, bSingleFrag_o : BOOL, bOk_o : BOOL
r := FC_DL_Dnp3AppCtrlParse(nCtrl := 1, bFir => bFir_o, bFin => bFin_o, bCon => bCon_o, bUns => bUns_o, nSeq => nSeq_o, bSolicited => bSolicited_o, bSingleFrag => bSingleFrag_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nCtrl` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
