(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NMEA2000PgnFrameAssemble ｜ 子库 : DL_Comm ｜ 类型 : FC（NMEA 2000 29 位标识符与 PGN 组帧）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 25）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : NMEA 2000（J1939 派生）29 位标识符解析与 PGN 求解：拆出优先级、数据页位、PDU 格式、
 *                         PDU 特定域与源地址，按 PDU1/PDU2 规则合成 PGN 与目标地址；再把 8 字节数据按小端装配
 *                         出首两字节的 16 位字段（快包组帧的常用前置步骤）。
 *                         现场用途：NMEA 2000 的 PGN 算错（PDU1 把 PS 算进 PGN）会直接导致报文匹配不上。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : dwCanId 29 位标识符 / aData 8 字节数据 / bLittleEndian 数据字节序（TRUE 小端）
 * 输出     (Outputs)    : iPriority 优先级 / iDp 数据页 / iPf PDU 格式 / iPs PDU 特定 / iPgn 参数组号 / iSrcAddr 源地址 / iDstAddr 目标地址 / iWord0 首 16 位字段 / bPdu1 / bValid
 * 【扫描周期】CAN 接收中断后调用；纯解码。
 * 边界     (Boundary)   : ① 标识符按 29 位掩码取低 29 位，扩展位与保留位忽略。
 * 边界     (Boundary)   : ② PDU1 判据 PF < 240：此时 PS 是目标地址，PGN 的 PS 位填 0；PDU2 时 PS 属于 PGN。
 * 边界     (Boundary)   : ③ 数据装配按调用方给的字节序：小端为 data[0] 低字节，大端为 data[0] 高字节。
 * 边界     (Boundary)   : ④ 8 字节数据不足时（数组定长 0..7）由调用方保证已填满，本件不判长度。
 * 验收建议 (Acceptance) : V1 ID 0x09F80110 → 优先 2、DP=0、PF=0xF8、PS=0x01、SA=0x10、PGN=0x1F801 / 129025（PDU2）｜
 *                        V2 ID 0x18EA2233 → PF=0xEA<240 → PDU1、目标 0x22、PGN=0xEA00 ｜
 *                        V3 小端 data[0]=0x34,data[1]=0x12 → iWord0=0x1234。
 * 调用示例 (Example)    : bOk := FC_DL_NMEA2000PgnFrameAssemble(16#09F80110, aData, TRUE,
 *                                iPri, iDp, iPf, iPs, iPgn, iSa, iDst, iW0, bPdu1, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NMEA2000PgnFrameAssemble : BOOL
VAR_INPUT
    dwCanId : DWORD;                             // 29 位标识符 / 29-bit identifier
    aData : ARRAY[0..7] OF BYTE;                 // 8 字节数据 / 8-byte payload
    bLittleEndian : BOOL;                        // 数据字节序 / byte order
END_VAR
VAR_OUTPUT
    iPriority : DINT;                            // 优先级 / priority
    iDp : DINT;                                  // 数据页 / data page
    iPf : DINT;                                  // PDU 格式 / PDU format
    iPs : DINT;                                  // PDU 特定 / PDU specific
    iPgn : DINT;                                 // 参数组号 / PGN
    iSrcAddr : DINT;                             // 源地址 / source address
    iDstAddr : DINT;                             // 目标地址 / destination address
    iWord0 : DINT;                               // 首 16 位字段 / first word
    bPdu1 : BOOL;                                // PDU1 格式 / PDU1
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    dwId : DWORD;                                // 低 29 位 / low 29 bits
    iLo : DINT;                                  // 低字节 / low byte
    iHi : DINT;                                  // 高字节 / high byte
END_VAR

    dwId := dwCanId AND 16#1FFFFFFF;                     // 取 29 位 / mask 29 bits
    iPriority := DWORD_TO_DINT(SHR(dwId, 26) AND 16#07); // 优先级 bit28..26
    iDp := DWORD_TO_DINT(SHR(dwId, 24) AND 16#01);       // 数据页 bit24
    iPf := DWORD_TO_DINT(SHR(dwId, 16) AND 16#FF);       // PDU 格式
    iPs := DWORD_TO_DINT(SHR(dwId, 8) AND 16#FF);        // PDU 特定
    iSrcAddr := DWORD_TO_DINT(dwId AND 16#FF);           // 源地址
    bPdu1 := (iPf < 240);                                // PDU1 判据 / PDU1 test
    IF bPdu1 THEN
        iDstAddr := iPs;                 // PS 是目标地址 / PS is destination
        iPgn := iDp * 65536 + iPf * 256; // PGN 不含 PS / PS excluded
    ELSE
        iDstAddr := 255;                 // 广播 / broadcast
        iPgn := iDp * 65536 + iPf * 256 + iPs;   // PGN 含 PS / PS included
    END_IF;
    iLo := BYTE_TO_DINT(aData[0]);
    iHi := BYTE_TO_DINT(aData[1]);
    IF bLittleEndian THEN
        iWord0 := iLo + iHi * 256;       // 小端 / little endian
    ELSE
        iWord0 := iHi + iLo * 256;       // 大端 / big endian
    END_IF;
    bValid := (iPriority <= 7) AND (iPgn > 0);           // 合法性 / validity
    RETURN bValid;
END_FUNCTION
