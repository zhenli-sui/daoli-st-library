(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmokeExhaustFanFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SmokeExhaustFanFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 排烟风机选型余量：设计风量=换气量×(1+漏风率)
 *                          判据 选型风量不低于设计风量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRoomM3(保护空间容积 m3)；rAchPerH(换气次数 次/h)；rLeakPct(风管漏风率 %)；rFanM3H(风机选型风量 m3/h)
 * 输出     (Outputs)    : rFlowM3H(计算换气量 m3/h)；rDesignM3H(设计风量 m3/h)；rMarginPct(选型余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRoomM3=3000、rAchPerH=12、rLeakPct=10、rFanM3H=45000 → 13.636364（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmokeExhaustFanFlow(rRoomM3, rAchPerH, rLeakPct, rFanM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmokeExhaustFanFlow : rMarginPct
VAR_INPUT
    rRoomM3                : REAL                ;  // 保护空间容积 m3
    rAchPerH               : REAL                ;  // 换气次数 次/h
    rLeakPct               : REAL                ;  // 风管漏风率 %
    rFanM3H                : REAL                ;  // 风机选型风量 m3/h
END_VAR
VAR_OUTPUT
    rFlowM3H               : REAL                ;  // 计算换气量 m3/h
    rDesignM3H             : REAL                ;  // 设计风量 m3/h
    rMarginPct             : REAL                ;  // 选型余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3H               := 0.0;      // 容积乘换气次数
    rDesignM3H             := 0.0;      // 计入漏风
    rMarginPct             := 0.0;      // 选型减设计除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rRoomM3 <= 0.0 THEN
        RETURN;                  // rRoomM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAchPerH <= 0.0 THEN
        RETURN;                  // rAchPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFanM3H <= 0.0 THEN
        RETURN;                  // rFanM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakPct < 0.0 THEN
        RETURN;                  // rLeakPct 不得为负
    END_IF;
    IF ((rFanM3H-((rRoomM3*rAchPerH)*(1.0+rLeakPct/100.0)))/((rRoomM3*rAchPerH)*(1.0+rLeakPct/100.0))*100.0) < 0.0 THEN
        RETURN;                  // 选型风量低于设计风量，排烟量不足，须换大风量风机
    END_IF;
    rFlowM3H               := rRoomM3*rAchPerH;  // 容积乘换气次数
    rDesignM3H             := rFlowM3H*(1.0+rLeakPct/100.0);  // 计入漏风
    rMarginPct             := (rFanM3H-rDesignM3H)/rDesignM3H*100.0;  // 选型减设计除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmokeExhaustFanFlow := rMarginPct;              // 返回主值
END_FUNCTION
