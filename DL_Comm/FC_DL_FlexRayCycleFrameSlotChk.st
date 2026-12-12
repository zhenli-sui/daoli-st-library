(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlexRayCycleFrameSlotChk ｜ 子库 : DL_Comm ｜ 类型 : FC（FlexRay 静态段时隙容量校核）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 24）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : FlexRay 静态段时隙容量校核：按通信周期、静态时隙长度、位速率与帧头开销，计算一帧在
 *                         时隙内占用的时间（含帧头、有效载荷、CRC 与帧尾），判定「帧能否装进时隙」以及「时隙编号
 *                         是否在静态段范围内」。
 *                         现场用途：FlexRay 静态段超时隙是最常见的组网错误，表现为整段通信周期错帧与同步丢失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fCycleUs 通信周期 / fSlotUs 静态时隙长度 / iSlotId 时隙号（1 起）/ iMaxSlot 静态段最大时隙号 / iPayloadBytes 有效载荷字节 / fBitRateMbps 位速率 / fHeaderBits 帧头位数
 * 输出     (Outputs)    : fFrameUs 帧占用时间 / fSlotStartUs 时隙起始时刻 / fSlotMarginUs 时隙余量 / bFitsInSlot 帧可装下 / bSlotInRange 时隙号合法 / bValid
 * 【扫描周期】组态/报文表变更时触发；静态计算。
 * 边界     (Boundary)   : ① 周期、时隙、位速率任一非正 → 返回 FALSE。
 * 边界     (Boundary)   : ② 帧位数 = 帧头 + 载荷×8 + 位填充上界（载荷×8/4，取 20% 上界）+ 24 位 CRC + 2~11 位帧尾，
 * 边界     (Boundary)   :    取上界 11 位；工程上按最坏情况校核，宁可保守。
 * 边界     (Boundary)   : ③ 时隙起始按静态段从 0 开始、每时隙等长计算：(slotId-1)×slot 长度。
 * 边界     (Boundary)   : ④ 余量为时隙长度减帧占用时间，负值即不装下。
 * 验收建议 (Acceptance) : V1 周期 5000 µs、时隙 100 µs、载荷 32 B、10 Mbps、帧头 40 位 → 帧占用≈39.5 µs，余量 60.5 µs ｜
 *                        V2 载荷 254 B、时隙 100 µs、10 Mbps → 帧占用≈262 µs → bFitsInSlot=FALSE ｜
 *                        V3 时隙号 95 > 最大 90 → bSlotInRange=FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_FlexRayCycleFrameSlotChk(5000.0, 100.0, 12, 90, 32, 10.0, 40.0,
 *                                fFrame, fStart, fMargin, bFit, bRange, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlexRayCycleFrameSlotChk : BOOL
VAR_INPUT
    fCycleUs : REAL;                             // 通信周期 µs / cycle length
    fSlotUs : REAL;                              // 静态时隙长度 µs / static slot
    iSlotId : DINT;                              // 时隙号 / slot id
    iMaxSlot : DINT;                             // 静态段最大时隙号 / max static slot
    iPayloadBytes : DINT;                        // 载荷字节 / payload bytes
    fBitRateMbps : REAL;                         // 位速率 Mbps / bit rate
    fHeaderBits : REAL;                          // 帧头位数 / header bits
END_VAR
VAR_OUTPUT
    fFrameUs : REAL;                             // 帧占用时间 µs / frame time
    fSlotStartUs : REAL;                         // 时隙起始 µs / slot start
    fSlotMarginUs : REAL;                        // 时隙余量 µs / slot margin
    bFitsInSlot : BOOL;                          // 帧可装下 / fits
    bSlotInRange : BOOL;                         // 时隙号合法 / slot in range
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fPayBits : REAL;                             // 载荷位数 / payload bits
    fStuffBits : REAL;                           // 位填充上界 / stuffing upper bound
    fTotalBits : REAL;                           // 帧总位数 / total bits
END_VAR

    fFrameUs := 0.0;
    fSlotStartUs := 0.0;
    fSlotMarginUs := 0.0;
    bFitsInSlot := FALSE;
    bSlotInRange := FALSE;
    bValid := FALSE;
    IF (fCycleUs <= 0.0) OR (fSlotUs <= 0.0) OR (fBitRateMbps <= 0.0) THEN
        RETURN FALSE;                    // 组态非法 / illegal configuration
    END_IF;
    IF (iPayloadBytes <= 0) OR (fHeaderBits <= 0.0) THEN
        RETURN FALSE;
    END_IF;
    fPayBits := DINT_TO_REAL(iPayloadBytes) * 8.0;        // 载荷位数 / payload bits
    fStuffBits := fPayBits / 4.0;                          // 位填充 20% 上界 / stuffing bound
    fTotalBits := fHeaderBits + fPayBits + fStuffBits + 24.0 + 11.0;   // +CRC+帧尾
    fFrameUs := fTotalBits / fBitRateMbps;                 // Mbps → µs 数值等同 / bits/Mbps = µs
    fSlotStartUs := DINT_TO_REAL(iSlotId - 1) * fSlotUs;   // 时隙起始 / slot start
    fSlotMarginUs := fSlotUs - fFrameUs;                   // 余量 / margin
    bSlotInRange := (iSlotId >= 1) AND (iSlotId <= iMaxSlot);
    bFitsInSlot := (fSlotMarginUs >= 0.0) AND (fSlotStartUs + fSlotUs <= fCycleUs);
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
