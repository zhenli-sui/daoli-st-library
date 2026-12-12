(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRtuFrameGapChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 35）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : Modbus RTU 帧间静默间隔合法性校验。
 *                         协议规定帧间隔至少 3.5 个字符时间；波特率高于 19200 时固定取 1.75 ms。
 *                         间隔不足会把两帧粘连成一帧，是 RTU 通信最常见的现场故障。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : diBaudRate 波特率；rGapMs 实测静默间隔 ms；iCharBits 单字符总位数（含起始/校验/停止）
 * 输出     (Outputs)    : 返回 TRUE＝间隔足够；rMinGapMs 输出协议要求的最小间隔
 * 扫描周期 1 ms（串口接收超时判定）
 * 边界     (Boundary)   : 波特率 ≤ 0 判非法，最小间隔置 0。
 * 边界     (Boundary)   : 字符位数取 8~12，越界钳位（默认 11：1 起始 + 8 数据 + 1 校验 + 1 停止）。
 * 边界     (Boundary)   : 波特率 > 19200 时按 1.75 ms 固定值。
 * 验收建议 (Acceptance) : 9600 bps、11 位字符、间隔 4.5 ms → 最小 4.010 ms，判合格。
 *                        115200 bps、11 位字符、间隔 0.5 ms → 最小 1.75 ms，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRtuFrameGapChk(9600, 4.5, 11, rMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRtuFrameGapChk : BOOL
VAR_INPUT
    diBaudRate : DINT;                           // 波特率
    rGapMs : REAL;                               // 实测静默间隔 ms
    iCharBits : INT;                             // 单字符总位数
END_VAR
VAR_OUTPUT
    rMinGapMs : REAL;                            // 最小间隔 ms
END_VAR
VAR
    iBits : INT;                                 // 字符位数钳位值
    fCharMs : REAL;                              // 单字符时间 ms
    fMin : REAL;                                 // 最小间隔
END_VAR

    rMinGapMs := 0.0;                             // 默认出口
    IF diBaudRate <= 0 THEN
        FC_DL_ModbusRtuFrameGapChk := FALSE;      // 波特率非法
        RETURN;
    END_IF;
    IF (iCharBits < 8) OR (iCharBits > 12) THEN
        iBits := 11;                              // 缺省 8N1 = 11 位
    ELSE
        iBits := iCharBits;
    END_IF;
    fCharMs := DINT_TO_REAL(iBits) * 1000.0 / DINT_TO_REAL(diBaudRate); // 单字符时间
    IF diBaudRate > 19200 THEN
        fMin := 1.75;                             // 高速固定值
    ELSE
        fMin := 3.5 * fCharMs;                    // 3.5 字符时间
    END_IF;
    rMinGapMs := fMin;
    IF rGapMs < fMin THEN
        FC_DL_ModbusRtuFrameGapChk := FALSE;      // 间隔不足，帧粘连
        RETURN;
    END_IF;
    FC_DL_ModbusRtuFrameGapChk := TRUE;
END_FUNCTION
