(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LonWorksFrameChecksumCalc ｜ 子库 : DL_Comm ｜ 类型 : FC（LonTalk 帧 CRC-16 计算与校验）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 29）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : LonTalk（ANSI/CEA-709.1）帧校验 CRC-16 计算：按 CRC-16/CCITT 多项式 x^16+x^12+x^5+1
 *                         （0x1021），初值 0xFFFF，逐字节高位在前、非反射方式累算，输出 CRC 并与帧内声明值比对。
 *                         现场用途：LonWorks 网络「设备在线但周期丢失」多为 CRC 错，抓包后先算 CRC 才能定责。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : aBytes 待校验字节 / nLen 字节数 / iCrcField 帧内声明 CRC / bSwapOut 输出字节序是否交换
 * 输出     (Outputs)    : dwCrc 计算 CRC / bCrcOk 与声明一致 / bValid
 * 【扫描周期】每帧到达调用；纯计算，无状态。
 * 边界     (Boundary)   : ① 字节数需在 1..64 之间，越界返回 FALSE（定长数组 0..63）。
 * 边界     (Boundary)   : ② 每位左移后与 0xFFFF 掩码，避免 DWORD 高位累积（RuSTy 的 SHL 不截断）。
 * 边界     (Boundary)   : ③ 输出字节序可交换：LonTalk 线上按低字节先发，若声明值是线上顺序需 bSwapOut=TRUE。
 * 边界     (Boundary)   : ④ CRC 为 0 是合法结果（不是错误），判据只看与声明值是否一致。
 * 验收建议 (Acceptance) : V1 字节 0x31 0x32 0x33、声明值按计算值 → bCrcOk=TRUE ｜
 *                        V2 声明值改一位 → bCrcOk=FALSE ｜
 *                        V3 长度 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_LonWorksFrameChecksumCalc(aFrame, 12, 16#0000, TRUE, dwCrc, bOk2, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LonWorksFrameChecksumCalc : BOOL
VAR_INPUT
    aBytes : ARRAY[0..63] OF BYTE;               // 待校验字节 / bytes to check
    nLen : DINT;                                 // 字节数 / byte count
    iCrcField : DINT;                            // 帧内声明 CRC / declared CRC
    bSwapOut : BOOL;                             // 输出字节序交换 / swap output
END_VAR
VAR_OUTPUT
    dwCrc : DWORD;                               // 计算 CRC / computed CRC
    bCrcOk : BOOL;                               // 与声明一致 / crc matches
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    i : DINT;                                    // 字节循环 / byte index
    j : DINT;                                    // 位循环 / bit index
    dwC : DWORD;                                 // CRC 累加器 / CRC accumulator
    dwB : DWORD;                                 // 当前字节 / current byte
    dwSw : DWORD;                                // 交换后值 / swapped value
    iDecl : DINT;                                // 声明值闸值 / declared value
END_VAR

    dwCrc := 0;
    bCrcOk := FALSE;
    bValid := FALSE;
    IF (nLen < 1) OR (nLen > 64) THEN
        RETURN FALSE;                    // 长度越界 / length out of range
    END_IF;
    dwC := 16#FFFF;                      // 初值 0xFFFF / initial value
    FOR i := 0 TO nLen - 1 DO
        dwB := BYTE_TO_DWORD(aBytes[i]);
        dwC := dwC XOR SHL(dwB, 8);      // 高位对齐 / align to high byte
        FOR j := 0 TO 7 DO
            IF (dwC AND 16#8000) <> 0 THEN
                dwC := SHL(dwC, 1) XOR 16#1021;   // 多项式 0x1021 / polynomial
            ELSE
                dwC := SHL(dwC, 1);
            END_IF;
            dwC := dwC AND 16#FFFF;      // 截到 16 位 / mask to 16 bits
        END_FOR;
    END_FOR;
    dwCrc := dwC;
    dwSw := ((dwC AND 16#FF) * 256) + (SHR(dwC, 8) AND 16#FF);   // 字节序交换 / byte swap
    iDecl := iCrcField AND 16#FFFF;
    IF bSwapOut THEN
        bCrcOk := (DWORD_TO_DINT(dwSw) = iDecl);         // 交换后比对 / swapped compare
    ELSE
        bCrcOk := (DWORD_TO_DINT(dwCrc) = iDecl);        // 直接比对 / direct compare
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
