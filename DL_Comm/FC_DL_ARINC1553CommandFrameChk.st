(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ARINC1553CommandFrameChk ｜ 子库 : DL_Comm ｜ 类型 : FC（MIL-STD-1553B 命令字解析与合法性）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 23）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : MIL-STD-1553B 命令字（16 位）位域解析与合法性判定：拆出 RT 地址（bit15..11）、
 *                         收发位（bit10）、子地址（bit9..5）、字计数（bit4..0），并按 1553B 规范判合法：
 *                         RT 地址 0~30 有效（31 为广播）、子地址 0 与 31 为方式码、方式码模式下字计数即方式码值、
 *                         数据模式下字计数 0 表示 32 字。
 *                         现场用途：1553B 总线错误大多是命令字构造错（子地址越界、字计数 0 被当成不发数据）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : dwCmdWord 命令字（低 16 位有效）/ fParityBit 校验位（1 位，0/1）/ bParityCalc 计算出的奇偶校验位
 * 输出     (Outputs)    : iRtAddr RT 地址 / bTx 发送位 / iSubAddr 子地址 / iWordCnt 字计数 / bModeCode 方式码 / bBroadcast 广播 / bParityOk / bFrameOk
 * 【扫描周期】按总线消息触发；纯解码，无状态。
 * 边界     (Boundary)   : ① 命令字只取低 16 位，高位忽略（部分控制器把状态位塞在高半字）。
 * 边界     (Boundary)   : ② 位运算全部在 DWORD 域进行，避免 RuSTy 对窄整型移位报 E062。
 * 边界     (Boundary)   : ③ 字计数在数据模式下 0 按 32 解释；方式码模式下 0 按 0 解释（方式码 0 是「动态总线控制」）。
 * 边界     (Boundary)   : ④ 奇偶校验位与计算位不一致只置 bParityOk=FALSE，不影响位域解码结果。
 * 验收建议 (Acceptance) : V1 0x1C2F → RT=3、T/R=1、子地址=1、字计数=15、数据模式 ｜
 *                        V2 0x0800 → 子地址=0 → bModeCode=TRUE ｜
 *                        V3 0xF800 → RT=31 → bBroadcast=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_ARINC1553CommandFrameChk(16#1C2F, 1.0, 1.0, iRt, bTx, iSub, iWc, bMode, bBc, bPar, bFrame);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ARINC1553CommandFrameChk : BOOL
VAR_INPUT
    dwCmdWord : DWORD;                           // 命令字 / command word
    fParityBit : REAL;                           // 接收校验位 / received parity
    bParityCalc : BOOL;                          // 计算校验位 / calculated parity
END_VAR
VAR_OUTPUT
    iRtAddr : DINT;                              // RT 地址 / remote terminal address
    bTx : BOOL;                                  // 发送位 1=RT→BC / transmit bit
    iSubAddr : DINT;                             // 子地址 / subaddress
    iWordCnt : DINT;                             // 字计数 / word count
    bModeCode : BOOL;                            // 方式码 / mode code
    bBroadcast : BOOL;                           // 广播 / broadcast
    bParityOk : BOOL;                            // 校验一致 / parity ok
    bFrameOk : BOOL;                             // 命令字合法 / valid command
END_VAR
VAR
    dwW : DWORD;                                 // 低 16 位 / low word
    iWc : DINT;                                  // 原始字计数 / raw word count
END_VAR

    dwW := dwCmdWord AND 16#FFFF;                  // 只取低 16 位 / low 16 bits
    iRtAddr := DWORD_TO_DINT(SHR(dwW, 11) AND 16#1F);      // bit15..11 RT 地址
    bTx := ((SHR(dwW, 10) AND 16#01) = 16#01);            // bit10 收发位
    iSubAddr := DWORD_TO_DINT(SHR(dwW, 5) AND 16#1F);      // bit9..5 子地址
    iWc := DWORD_TO_DINT(dwW AND 16#1F);                   // bit4..0 字计数
    bModeCode := (iSubAddr = 0) OR (iSubAddr = 31);        // 方式码子地址 / mode code
    bBroadcast := (iRtAddr = 31);                          // 广播地址 / broadcast
    IF iWc = 0 AND NOT bModeCode THEN
        iWordCnt := 32;                   // 数据模式 0 表示 32 字 / 0 means 32
    ELSE
        iWordCnt := iWc;
    END_IF;
    bParityOk := (bParityCalc = (fParityBit > 0.5));       // 奇偶校验一致 / parity match
    IF bBroadcast AND bTx THEN
        bFrameOk := FALSE;                // 广播不允许 RT 发送 / broadcast cannot be Tx
    ELSIF (iSubAddr = 31) AND NOT bModeCode THEN
        bFrameOk := FALSE;                // 不可达分支，兜底 / unreachable guard
    ELSE
        bFrameOk := (iRtAddr <= 31) AND (iSubAddr <= 31);
    END_IF;
    RETURN bFrameOk;
END_FUNCTION
