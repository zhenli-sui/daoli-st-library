(* ============ DL_Device / FC_DL_BissCrc6Calc ============
   功能：BiSS CRC-6(x^6 + x + 1)逐位移位计算，结果域 6 位
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位 [位]，多项式 [位图]
   算法：MSB 先出，6 位余数寄存器；每拍先判最高位是否要异或，再左移并回填数据位，
        最高位溢出时与多项式低 6 位(x+1 → 16#03)异或
   多项式常量：B_POLY_LOW=16#03、B_CRC_TOP=16#20、B_CRC_MASK=16#3F 全为具名常量，
        正文不出现移位字面量，避免"常量写错位宽"类缺陷
   手算回代：uBits=1，帧 16#0001 → 数据位 1，余数初始 0，最高位 0，
        左移后回填 1 再异或 16#03 → CRC = 16#03
        uBits=8，帧 16#0000 → 数据位恒 0，余数恒 0 → CRC = 16#00
   红线：SHL 首参先赋 DWORD/BYTE 变量；结果用掩码限定 6 位域；循环升序封顶 32
   错误码：0D01 位长越域 / 0D02 CRC 不符(信息级)
   ============================================================ *)
FUNCTION FC_DL_BissCrc6Calc : BYTE
VAR_INPUT
    udFrame : DWORD := DWORD#16#0000_0000;    // 参与计算的数据位串 [位图] / data bits
    uBits   : UINT := 6;                      // 参与计算的位数 [位] / number of data bits
    uCrcRx  : BYTE := 16#00;                  // 帧内收到的 CRC-6 [位图] / received CRC
END_VAR
VAR_OUTPUT
    bCrcMatch : BOOL;    // TRUE=计算值与收到的 CRC 一致 / TRUE when CRC matches
    bOk       : BOOL;    // TRUE=计算可用 / TRUE when the calculation is usable
    bBad      : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    B_POLY_LOW : BYTE := 16#03;    // 多项式低 6 位 (x+1) [位图] / polynomial low six bits
    B_CRC_TOP  : BYTE := 16#20;    // 6 位余数最高位掩码 [位图] / top bit of the remainder
    B_CRC_MASK : BYTE := 16#3F;    // 6 位结果域掩码 [位图] / six bit result mask
    N_BITS_MAX : UINT := 32;        // 参与位上限 [位] / maximum data bits
END_VAR
VAR
    uI     : UINT;    // 升序循环索引 [索引] / ascending loop index
    nBit   : UINT;     // 当前取用的数据位号(MSB 起)[位] / data bit position from MSB
    bData  : BOOL;    // 当前数据位 [位] / current data bit
    bTop   : BOOL;    // 余数最高位 [位] / top bit of the remainder
    uCrc   : BYTE;    // 6 位余数 [位图] / six bit remainder
    dwBit  : DWORD;   // 逐位探针变量，SHL 首参 [位图] / shifting probe variable
END_VAR
FC_DL_BissCrc6Calc := 16#00;    // 返回值预置 0 / preset zero CRC
bCrcMatch := FALSE;    // 比对标志预置 / preset match flag
bOk := FALSE;          // 可用标志预置 / preset usable flag
bBad := FALSE;         // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;  // 码字预置正常 / preset normal code
(* 位长闸：0 位无校验意义，超过 32 位超出 DWORD 容器 *)
IF (uBits < 1) OR (uBits > N_BITS_MAX) THEN
    eErr := 16#0003_0D01;    // 位长越域码 / bit length out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回 0 / return zero
END_IF
uCrc := 16#00;                        // 余数清零 / clear remainder
dwBit := DWORD#16#0000_0001;          // 首参先赋变量 / assign probe to variable first
(* 单趟升序 32 次：数据位从 MSB 起取，逐位移位计算 *)
FOR uI := 0 TO 31 DO
    IF uI < uBits THEN
        nBit := (uBits - 1) - uI;    // MSB 起位号 / bit position from MSB
        dwBit := DWORD#16#0000_0001;              // 探针复位 / reset probe
        dwBit := SHL(dwBit, nBit);                // 探针定位 / locate probe
        bData := ((udFrame AND dwBit) <> DWORD#16#0000_0000);    // 取数据位 / take data bit
        bTop := ((uCrc AND B_CRC_TOP) <> 16#00);                 // 余数最高位 / top bit
        uCrc := SHL(uCrc, 1) AND B_CRC_MASK;                     // 左移并限 6 位 / shift and mask
        IF (bData XOR bTop) THEN
            uCrc := uCrc XOR B_POLY_LOW;    // 最高位溢出则异或多项式 / fold polynomial
        END_IF
    END_IF
END_FOR;
uCrc := uCrc AND B_CRC_MASK;          // 结果限定 6 位域 / keep result in six bits
bCrcMatch := (uCrc = uCrcRx);         // 与收到值比对 / compare with received CRC
IF NOT bCrcMatch THEN
    eErr := 16#0003_0D02;             // CRC 不符信息码 / CRC mismatch info code
END_IF
bOk := TRUE;                          // 计算可用 / calculation usable
FC_DL_BissCrc6Calc := uCrc;           // 统一出口返回 CRC / single exit CRC value
END_FUNCTION
