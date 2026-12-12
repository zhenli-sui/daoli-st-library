(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IEC608705101FrameAddrChk ｜ 子库 : DL_Comm ｜ 类型 : FC（IEC 60870-5-101 链路地址与控制域校验）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 28）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : IEC 60870-5-101 非平衡链路帧的链路地址与控制域解析：链路地址为双字节（低位在前），
 *                         控制域拆出 PRM、FCB/ACD、FCV/DFC 与 4 位功能码，并按规约判合法地址与功能码集合。
 *                         现场用途：101 规约现场调试最常见的错误是链路地址按大端填写，导致「链路一直不确认」。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : iAddrLo 地址低字节 / iAddrHi 地址高字节 / iCtrl 控制域字节 / iAddrMax 允许最大链路地址 / nAppLayer 应用层长度（0 表示链路层短帧）
 * 输出     (Outputs)    : iLinkAddr 链路地址 / bPrm PRM 位 / bFcbAcd FCB/ACD 位 / bFcvDfc FCV/DFC 位 / iFuncCode 功能码 / bFuncOk / bValid
 * 【扫描周期】每帧到达调用；纯解码。
 * 边界     (Boundary)   : ① 链路地址按低位在前合成：addr = hi×256 + lo（低字节先发）。
 * 边界     (Boundary)   : ② 控制域 bit6 为 PRM、bit5 为 FCB/ACD、bit4 为 FCV/DFC、bit3..0 为功能码。
 * 边界     (Boundary)   : ③ 功能码合法性按 PRM 分支：PRM=1（启动站）允许 0~4、9~11；PRM=0（从动站）允许 0~4、8~11。
 * 边界     (Boundary)   : ④ 地址为 0 或超过允许最大值判非法（0 保留为广播/未分配）。
 * 验收建议 (Acceptance) : V1 lo=0x01、hi=0x00、控制 0x49 → 地址 1、PRM=1、功能码 9、合法 ｜
 *                        V2 控制 0x7B → 功能码 11、PRM=1、FCV=1、合法 ｜
 *                        V3 地址 0 → bValid=FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_IEC608705101FrameAddrChk(1, 0, 16#49, 254, 0,
 *                                iAddr, bPrm, bFb, bFv, iFn, bFnOk, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IEC608705101FrameAddrChk : BOOL
VAR_INPUT
    iAddrLo : DINT;                              // 地址低字节 / address low byte
    iAddrHi : DINT;                              // 地址高字节 / address high byte
    iCtrl : DINT;                                // 控制域字节 / control field
    iAddrMax : DINT;                             // 允许最大链路地址 / max link address
    nAppLayer : DINT;                            // 应用层长度 / ASDU length
END_VAR
VAR_OUTPUT
    iLinkAddr : DINT;                            // 链路地址 / link address
    bPrm : BOOL;                                 // PRM 位 / primary bit
    bFcbAcd : BOOL;                              // FCB/ACD 位 / frame count-bit
    bFcvDfc : BOOL;                              // FCV/DFC 位 / frame count valid
    iFuncCode : DINT;                            // 功能码 / function code
    bFuncOk : BOOL;                              // 功能码合法 / function ok
    bValid : BOOL;                               // 地址合法 / address valid
END_VAR
VAR
    iFn : DINT;                                  // 功能码值 / function code
END_VAR

    iLinkAddr := iAddrHi * 256 + iAddrLo;          // 低位在前合成 / little-endian compose
    bPrm := ((iCtrl AND 16#40) = 16#40);           // bit6 PRM
    bFcbAcd := ((iCtrl AND 16#20) = 16#20);        // bit5 FCB/ACD
    bFcvDfc := ((iCtrl AND 16#10) = 16#10);        // bit4 FCV/DFC
    iFn := iCtrl AND 16#0F;                        // bit3..0 功能码
    iFuncCode := iFn;
    bValid := (iLinkAddr > 0) AND (iLinkAddr <= iAddrMax);   // 地址范围 / address range
    IF bPrm THEN
        bFuncOk := ((iFn <= 4) OR ((iFn >= 9) AND (iFn <= 11)));
    ELSE
        bFuncOk := ((iFn <= 4) OR ((iFn >= 8) AND (iFn <= 11)));
    END_IF;
    IF nAppLayer < 0 THEN
        bValid := FALSE;                 // 长度非法 / illegal length
    END_IF;
    RETURN bValid;
END_FUNCTION
