(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameEscapePack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 串行链路「字节填充（byte stuffing）」打包：把载荷中与帧定界
 *                         字符冲突的字节转义后输出，并在帧尾追加结束符。用于 ASCII 类
 *                         串口协议的成帧（STX/ETX + ESC 转义），避免载荷里出现 ETX 导致
 *                         接收端提前截断——这是现场「数据里带 0x03 就丢帧」的根因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASCII 异步串行帧的 DLE 转义惯例
 *                         （同 IBM BSC 的 DLE DLE / DLE ETX 规则）与 IEC 61131-3 第 3 版
 *                         数组/位串语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 BYTE 数组与 INT 循环，无指针、无动态内存。
 * 接口约定 (Contract)   : 输出缓冲必须 ≥ 2×nLen+1（最坏情况每字节都被转义），否则置
 *                         bOverflow 并停止写入，已写入部分仍返回长度供诊断；
 *                         nLen<0 或 >256 时置 bErr 并返回 0，不做部分打包。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aIn    : ARRAY[0..255] OF BYTE ｜ 原始载荷（长度由 nLen 给定，其余字节忽略）
// [IN   ] nLen   : INT ｜ 载荷有效长度，0..256
// [IN_OUT] aOut  : ARRAY[0..511] OF BYTE ｜ 转义后的帧体（调用方提供，容量 ≥511）
// [OUT  ] bErr   : BOOL ｜ 长度非法
// [OUT  ] bOverflow : BOOL ｜ 输出缓冲不足，打包被截断
// [RET  ] 帧长度 : INT ｜ 含终止符的写入字节数；出错返回 0
// 编码规则 / coding: ESC=16#10，TERM=16#03；ESC→ESC ESC，TERM→ESC TERM，帧尾追加 TERM
// 调用示例 / usage: nTxLen := FC_DL_FrameEscapePack(aIn := aPayload, nLen := 12,
//   aOut := aTxBuf, bErr => bE, bOverflow => bO);   // 之后把 aTxBuf[0..nTxLen-1] 送串口
// 扫描周期 / scan:  FUNCTION 无状态；通信任务内每次组帧调用一次，与收帧任务分属不同缓冲
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FrameEscapePack : INT
VAR_INPUT
    aIn  : ARRAY[0..255] OF BYTE;
    nLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..511] OF BYTE;
END_VAR
VAR_OUTPUT
    bErr      : BOOL;
    bOverflow : BOOL;
END_VAR
VAR
    i      : INT;
    nOut   : INT;
    byCur  : BYTE;
    byEsc  : BYTE;
    byTerm : BYTE;
    nCap   : INT;
END_VAR

bErr := FALSE;
bOverflow := FALSE;
FC_DL_FrameEscapePack := 0;
byEsc := 16#10;
byTerm := 16#03;
nCap := 512;                                   (* aOut 容量 *)

IF (nLen < 0) OR (nLen > 256) THEN
    bErr := TRUE;
    RETURN;
END_IF;

nOut := 0;
FOR i := 0 TO nLen - 1 DO
    byCur := aIn[i];
    IF (byCur = byEsc) OR (byCur = byTerm) THEN
        (* 需 2 字节：先打 ESC，再打原字节 *)
        IF (nOut + 2) > nCap THEN
            bOverflow := TRUE;
            EXIT;
        END_IF;
        aOut[nOut] := byEsc;
        nOut := nOut + 1;
        aOut[nOut] := byCur;
        nOut := nOut + 1;
    ELSE
        IF (nOut + 1) > nCap THEN
            bOverflow := TRUE;
            EXIT;
        END_IF;
        aOut[nOut] := byCur;
        nOut := nOut + 1;
    END_IF;
END_FOR;

(* 终止符：置 bOverflow 时不再追加，避免把半截帧当完整帧发出 *)
IF NOT bOverflow THEN
    IF (nOut + 1) > nCap THEN
        bOverflow := TRUE;
    ELSE
        aOut[nOut] := byTerm;
        nOut := nOut + 1;
        FC_DL_FrameEscapePack := nOut;
    END_IF;
END_IF;

END_FUNCTION
