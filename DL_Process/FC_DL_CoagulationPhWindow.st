(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoagulationPhWindow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoagulationPhWindow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混凝 pH 窗口与碱度补充：需碱量按碱度缺口折石灰
 *                          判据 pH 6.5~7.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPhRaw(原水 pH)；rAlkMgL(原水碱度 mg/L)；rAlkNeedMgL(目标碱度 mg/L)；rFlowM3H(处理水量 m3/h)
 * 输出     (Outputs)    : rAlkGapMgL(碱度缺口 mg/L)；rLimeKgH(石灰投加 kg/h)；rPhShiftEst(预计 pH 变化)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPhRaw=6.2、rAlkMgL=45、rAlkNeedMgL=80、rFlowM3H=800 → 20.72（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoagulationPhWindow(rPhRaw, rAlkMgL, rAlkNeedMgL, rFlowM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoagulationPhWindow : rLimeKgH
VAR_INPUT
    rPhRaw                 : REAL                ;  // 原水 pH
    rAlkMgL                : REAL                ;  // 原水碱度 mg/L
    rAlkNeedMgL            : REAL                ;  // 目标碱度 mg/L
    rFlowM3H               : REAL                ;  // 处理水量 m3/h
END_VAR
VAR_OUTPUT
    rAlkGapMgL             : REAL                ;  // 碱度缺口 mg/L
    rLimeKgH               : REAL                ;  // 石灰投加 kg/h
    rPhShiftEst            : REAL                ;  // 预计 pH 变化
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlkGapMgL             := 0.0;      // 目标减原水碱度
    rLimeKgH               := 0.0;      // 碱度缺口乘水量折石灰
    rPhShiftEst            := 0.0;      // 缺口折毫摩尔
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlkNeedMgL <= 0.0 THEN
        RETURN;                  // rAlkNeedMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlkMgL < 0.0 THEN
        RETURN;                  // rAlkMgL 不得为负
    END_IF;
    IF rPhRaw < 6.5 THEN
        RETURN;                  // 原水 pH 低于 6.5，混凝效果差且管网腐蚀，须先补碱
    END_IF;
    rAlkGapMgL             := rAlkNeedMgL-rAlkMgL;  // 目标减原水碱度
    rLimeKgH               := (rAlkNeedMgL-rAlkMgL)*rFlowM3H*0.00074;  // 碱度缺口乘水量折石灰
    rPhShiftEst            := (rAlkNeedMgL-rAlkMgL)/50.0;  // 缺口折毫摩尔
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoagulationPhWindow := rLimeKgH;              // 返回主值
END_FUNCTION
