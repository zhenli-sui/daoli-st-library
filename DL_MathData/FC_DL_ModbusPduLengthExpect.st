(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusPduLengthExpect
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 按功能码与数量字段推算 Modbus PDU 的期望字节数（请求或应答），
 *                         用于收帧前预判长度、超长/短帧判别、粘包分包定界。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 6 章各功能码 PDU 定义（请求/应答
 *                         字段表）与 6.1「字节计数」规则；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 BYTE/WORD 比较与 INT 整除，零厂商方言。
 * 接口约定 (Contract)   : 返回期望字节数（含功能码本身）；返回 -1 = 功能码非法或数量越界；
 *                         返回 0 = 该功能码长度不固定（文件记录/诊断类，须靠字节计数域）。
 *                         数量 nQty 为「位数」时按 (nQty+7)/8 上取整换算字节。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nFc      : BYTE ｜ 功能码；高位为 1（16#80 置位）时按异常应答处理
// [IN   ] nQty     : INT  ｜ 请求/应答的数量域（线圈个数或寄存器个数），1..2000 合法
// [IN   ] bRequest : BOOL ｜ TRUE 算请求 PDU，FALSE 算正常应答 PDU
// [RET  ] 字节数   : INT  ｜ -1 非法 / 0 不固定 / >0 期望 PDU 总长（含功能码 1 字节）
// 计算口径 / formula:
//   读位请求/应答 = 5；读位应答 = 2 + ceil(q/8)；读寄存器请求 = 5；读寄存器应答 = 2 + 2q
//   写单个请求/应答 = 5；写多个请求(0x0F) = 6 + ceil(q/8)；(0x10) = 6 + 2q；写多个应答 = 5
// 调用示例 / usage: n := FC_DL_ModbusPduLengthExpect(nFc := 16#03, nQty := 10, bRequest := FALSE);
//   期望 22 字节（1 功能码 + 1 字节计数 + 20 数据），用于收帧前预分配与超时判据
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusPduLengthExpect : INT
VAR_INPUT
    nFc      : BYTE;
    nQty     : INT;
    bRequest : BOOL;
END_VAR
VAR
    wFc   : WORD;
    nByte : INT;
END_VAR

FC_DL_ModbusPduLengthExpect := -1;
wFc := BYTE_TO_WORD(nFc);

(* 异常应答：功能码 | 16#80，PDU = 功能码 + 1 字节异常码 *)
IF (wFc AND 16#0080) <> 0 THEN
    FC_DL_ModbusPduLengthExpect := 2;
    RETURN;
END_IF;

(* 数量域校验：Modbus 规定 1..2000 *)
IF (nQty < 1) OR (nQty > 2000) THEN
    RETURN;                                     (* 保持 -1 *)
END_IF;

nByte := (nQty + 7) / 8;                        (* 位数量→字节数，上取整 *)

CASE wFc OF
    16#01, 16#02:
        IF bRequest THEN
            FC_DL_ModbusPduLengthExpect := 5;
        ELSE
            FC_DL_ModbusPduLengthExpect := 2 + nByte;
        END_IF;
    16#03, 16#04:
        IF bRequest THEN
            FC_DL_ModbusPduLengthExpect := 5;
        ELSE
            FC_DL_ModbusPduLengthExpect := 2 + (2 * nQty);
        END_IF;
    16#05, 16#06:
        FC_DL_ModbusPduLengthExpect := 5;       (* 请求与应答同形：地址 2 + 值 2 *)
    16#0F:
        IF bRequest THEN
            FC_DL_ModbusPduLengthExpect := 6 + nByte;
        ELSE
            FC_DL_ModbusPduLengthExpect := 5;   (* 应答回显 地址+数量 *)
        END_IF;
    16#10:
        IF bRequest THEN
            FC_DL_ModbusPduLengthExpect := 6 + (2 * nQty);
        ELSE
            FC_DL_ModbusPduLengthExpect := 5;
        END_IF;
    16#07, 16#0B, 16#0C:
        FC_DL_ModbusPduLengthExpect := 2;       (* 状态类：功能码 + 1 字节状态 *)
    16#08:
        FC_DL_ModbusPduLengthExpect := 5;       (* 诊断：子功能 2 + 数据 2 *)
ELSE
    FC_DL_ModbusPduLengthExpect := 0;           (* 文件记录/厂商类：长度不固定 *)
END_CASE;

END_FUNCTION
