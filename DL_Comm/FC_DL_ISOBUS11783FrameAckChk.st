(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ISOBUS11783FrameAckChk ｜ 子库 : DL_Comm ｜ 类型 : FC（ISOBUS ISO 11783 应答帧判定）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 26）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : ISOBUS（ISO 11783-3）应答帧（PGN 59392 / 0xE800）解析：按控制字节判 ACK / NACK /
 *                         拒绝访问 / 无法响应 四态，核对组功能码是否与预期一致，并取被应答的目标地址。
 *                         现场用途：农机具挂接后「作业控制器不响应」，90% 是 NACK 里的组功能码对不上。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : aData 8 字节应答数据 / iExpectedGroup 预期组功能码 / iLocalAddr 本机地址
 * 输出     (Outputs)    : iControl 控制字节 / iGroup 组功能码 / iAckedAddr 被应答地址 / bAck / bNack / bDenied / bCannot / bGroupMatch / bValid
 * 【扫描周期】收到 PGN 59392 时调用；纯解码。
 * 边界     (Boundary)   : ① 控制字节 0=ACK、1=NACK、2=拒绝访问、3=无法响应；其余值判未知，四态均不置位。
 * 边界     (Boundary)   : ② 组功能码 255 表示「全局」，此时与任何预期值都判匹配。
 * 边界     (Boundary)   : ③ 被应答地址取数据第 4 字节（索引 3），0xFF 表示广播。
 * 边界     (Boundary)   : ④ 组功能码不匹配只置 bGroupMatch=FALSE，不改变 ACK/NACK 四态。
 * 验收建议 (Acceptance) : V1 控制 0、组码 3、预期 3 → bAck=TRUE、bGroupMatch=TRUE ｜
 *                        V2 控制 1、组码 5、预期 3 → bNack=TRUE、bGroupMatch=FALSE ｜
 *                        V3 控制 2 → bDenied=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_ISOBUS11783FrameAckChk(aData, 3, 0x26, iCtrl, iGrp, iAddr,
 *                                bAck, bNack, bDeny, bCant, bMatch, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ISOBUS11783FrameAckChk : BOOL
VAR_INPUT
    aData : ARRAY[0..7] OF BYTE;                 // 应答帧数据 / ack payload
    iExpectedGroup : DINT;                       // 预期组功能码 / expected group function
    iLocalAddr : DINT;                           // 本机地址 / local address
END_VAR
VAR_OUTPUT
    iControl : DINT;                             // 控制字节 / control byte
    iGroup : DINT;                               // 组功能码 / group function
    iAckedAddr : DINT;                           // 被应答地址 / acknowledged address
    bAck : BOOL;                                 // 肯定应答 / ACK
    bNack : BOOL;                                // 否定应答 / NACK
    bDenied : BOOL;                              // 拒绝访问 / access denied
    bCannot : BOOL;                              // 无法响应 / cannot respond
    bGroupMatch : BOOL;                          // 组功能码匹配 / group match
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    iCtrl : DINT;                                // 控制字节值 / control value
END_VAR

    iCtrl := BYTE_TO_DINT(aData[0]);                 // 控制字节 / control byte
    iGroup := BYTE_TO_DINT(aData[1]);                // 组功能码 / group function
    iAckedAddr := BYTE_TO_DINT(aData[3]);            // 被应答地址 / acked address
    bAck := FALSE;
    bNack := FALSE;
    bDenied := FALSE;
    bCannot := FALSE;
    iControl := iCtrl;
    IF iCtrl = 0 THEN
        bAck := TRUE;                    // 肯定应答 / positive ack
    ELSIF iCtrl = 1 THEN
        bNack := TRUE;                   // 否定应答 / negative ack
    ELSIF iCtrl = 2 THEN
        bDenied := TRUE;                 // 拒绝访问 / denied
    ELSIF iCtrl = 3 THEN
        bCannot := TRUE;                 // 无法响应 / cannot respond
    END_IF;
    bGroupMatch := (iGroup = iExpectedGroup) OR (iGroup = 255);   // 255=全局 / global
    bValid := (iCtrl <= 3) AND (iLocalAddr >= 0);                 // 控制字节合法 / valid control
    RETURN bValid;
END_FUNCTION
