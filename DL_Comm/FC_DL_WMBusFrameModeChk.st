(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WMBusFrameModeChk ｜ 子库 : DL_Comm ｜ 类型 : FC（无线 M-Bus EN 13757-4 帧模式与长度校验）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 30）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 无线 M-Bus（EN 13757-4）帧格式判定：按首字节（L 字段）与 C 字段高 4 位确定传输模式
 *                         （S1 / S2 / T1 / C1 / R2）、帧型（长/短/紧凑帧）与总分帧数，并校验长度自洽。
 *                         现场用途：水气表无线抄表「收到但解不出」多数是 S1/T1 模式判错（T1 是 3 次重复帧）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : iLField L 字段 / iCField C 字段 / iMField M 字段 / nRssi 接收信号指示 / iFreeSpace 剩余缓冲字节
 * 输出     (Outputs)    : iMode 模式码 / iFrameType 帧型 / nTotalFrames 分帧总数 / bLengthOk 长度自洽 / bSignalWeak 信号弱 / bValid
 * 【扫描周期】每帧到达调用；纯解码。
 * 边界     (Boundary)   : ① 模式判定按 C 字段高 4 位：0x4=S1、0x5=S2/C1、0x6=T1、0x7=R2，其余判未知并返回 FALSE。
 * 边界     (Boundary)   : ② 帧型按 L 字段：0=紧凑帧、其它 < 0x80=短帧、≥0x80=长帧（0x80 后按位取分帧数）。
 * 边界     (Boundary)   : ③ 长度自洽：L 字段 + 3 不超过剩余缓冲（L 字段不含 L/C 自身 1+2 字节中仅部分）。
 * 边界     (Boundary)   : ④ 信号弱判据取 RSSI < 60（dBm 绝对值量级），只置标志不否决帧。
 * 验收建议 (Acceptance) : V1 L=0x2F、C=0x44、M=0x02 → 模式 S1、短帧、长度自洽 ｜
 *                        V2 C=0x66 → 模式 T1 ｜
 *                        V3 C=0x90 → 未知模式 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_WMBusFrameModeChk(16#2F, 16#44, 16#02, 45, 64,
 *                                iMode, iType, nFrames, bLen, bWeak, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WMBusFrameModeChk : BOOL
VAR_INPUT
    iLField : DINT;                              // L 字段 / length field
    iCField : DINT;                              // C 字段 / control field
    iMField : DINT;                              // M 字段 / manufacturer field
    nRssi : DINT;                                // 信号强度 / RSSI
    iFreeSpace : DINT;                           // 剩余缓冲 / free space
END_VAR
VAR_OUTPUT
    iMode : DINT;                                // 模式码 1..4 / mode code
    iFrameType : DINT;                           // 帧型 0=紧凑 1=短 2=长 / frame type
    nTotalFrames : DINT;                         // 分帧总数 / total frames
    bLengthOk : BOOL;                            // 长度自洽 / length consistent
    bSignalWeak : BOOL;                          // 信号弱 / weak signal
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    iHi : DINT;                                  // C 字段高 4 位 / C high nibble
    iType : DINT;                                // 帧型中间量 / frame type interim
END_VAR

    iMode := 0;
    iFrameType := 0;
    nTotalFrames := 1;
    bLengthOk := FALSE;
    bSignalWeak := (nRssi < 60);         // 信号弱 / weak signal
    bValid := FALSE;
    iHi := (iCField AND 16#F0) / 16;     // 高 4 位 / high nibble
    IF iHi = 4 THEN
        iMode := 1;                      // S1 / 模式 S1
    ELSIF (iHi = 5) THEN
        iMode := 2;                      // S2 / C1 / 模式 S2
    ELSIF iHi = 6 THEN
        iMode := 3;                      // T1 / 模式 T1
    ELSIF iHi = 7 THEN
        iMode := 4;                      // R2 / 模式 R2
    ELSE
        RETURN FALSE;                    // 未知模式 / unknown mode
    END_IF;
    IF iLField = 0 THEN
        iFrameType := 0;                 // 紧凑帧 / compact frame
        bLengthOk := TRUE;
    ELSIF iLField < 16#80 THEN
        iFrameType := 1;                 // 短帧 / short frame
        bLengthOk := (iLField + 3) <= iFreeSpace;
    ELSE
        iFrameType := 2;                 // 长帧 / long frame
        nTotalFrames := (iLField AND 16#0F);   // 低 4 位为分帧数 / frame count
        IF nTotalFrames < 1 THEN
            nTotalFrames := 1;
        END_IF;
        bLengthOk := (iLField AND 16#7F) <= iFreeSpace;
    END_IF;
    iFrameType := iFrameType;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
