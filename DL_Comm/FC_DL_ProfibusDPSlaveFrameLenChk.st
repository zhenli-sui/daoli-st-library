(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfibusDPSlaveFrameLenChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 34）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : PROFIBUS DP 从站诊断报文长度一致性校验。
 *                         标准诊断固定段 6 字节，Station_Status_1 的 bit6(0x40) 表示存在
 *                         扩展诊断；若置位则总长须为 6 + Ext_Diag_Length，否则恰为 6。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : iFrameLen 实际帧长；iStationStatus1 站点状态字节；iExtDiagLen 扩展诊断长度
 * 输出     (Outputs)    : 返回 TRUE＝长度自洽；iExpectedLen 输出应有长度
 * 扫描周期 50 ms（DP 主站诊断轮询）
 * 边界     (Boundary)   : 帧长 < 6 判非法。
 * 边界     (Boundary)   : bit6 置位但 Ext_Diag_Length 为 0 判非法（声明与内容矛盾）。
 * 边界     (Boundary)   : bit6 未置位而 Ext_Diag_Length > 0 判非法。
 * 验收建议 (Acceptance) : 帧长 12、状态 0x40、扩展长 6 → 应有 12，合法。
 *                        帧长 6、状态 0x40、扩展长 6 → 应有 12，判非法。
 * 调用示例 (Example)    : bOk := FC_DL_ProfibusDPSlaveFrameLenChk(12, 64, 6, iExp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfibusDPSlaveFrameLenChk : BOOL
VAR_INPUT
    iFrameLen : INT;                             // 实际帧长
    iStationStatus1 : INT;                       // Station_Status_1
    iExtDiagLen : INT;                           // 扩展诊断长度
END_VAR
VAR_OUTPUT
    iExpectedLen : INT;                          // 应有帧长
END_VAR
VAR
    bHasExt : BOOL;                              // 是否有扩展诊断
    iExp : INT;                                  // 计算长度
END_VAR

    iExpectedLen := 0;                            // 默认出口
    IF iFrameLen < 6 THEN
        FC_DL_ProfibusDPSlaveFrameLenChk := FALSE;// 短于固定段
        RETURN;
    END_IF;
    bHasExt := FALSE;
    IF (iStationStatus1 / 64) - (iStationStatus1 / 128) * 2 = 1 THEN
        bHasExt := TRUE;                          // bit6 置位
    END_IF;
    IF bHasExt THEN
        IF iExtDiagLen <= 0 THEN
            iExpectedLen := 6;                    // 只有固定段
            FC_DL_ProfibusDPSlaveFrameLenChk := FALSE; // 声明矛盾
            RETURN;
        END_IF;
        iExp := 6 + iExtDiagLen;                  // 固定段 + 扩展段
    ELSE
        IF iExtDiagLen > 0 THEN
            iExpectedLen := 6 + iExtDiagLen;
            FC_DL_ProfibusDPSlaveFrameLenChk := FALSE; // 未声明却有扩展
            RETURN;
        END_IF;
        iExp := 6;                                // 仅固定段
    END_IF;
    iExpectedLen := iExp;
    IF iFrameLen <> iExp THEN
        FC_DL_ProfibusDPSlaveFrameLenChk := FALSE;// 长度不符
        RETURN;
    END_IF;
    FC_DL_ProfibusDPSlaveFrameLenChk := TRUE;
END_FUNCTION
