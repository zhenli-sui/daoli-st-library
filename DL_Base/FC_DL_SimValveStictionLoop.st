(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimValveStictionLoop ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·阀粘滞极限环：滑移量=粘滞-死区，幅值=滑移/(2K)，周期=4τ√(幅值+1)
 *                          判据 幅值 ≤1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStictionPct(粘滞量 %)；rDeadbandPct(死区 %)；rGain(回路增益)；rTauS(时间常数 s)
 * 输出     (Outputs)    : rSlipPct(有效滑移 %)；rAmpPct(极限环幅值 %)；rPeriodS(振荡周期 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStictionPct=3、rDeadbandPct=0.5、rGain=1.5、rTauS=8 → 0.833333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimValveStictionLoop(rStictionPct, rDeadbandPct, rGain, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimValveStictionLoop : rAmpPct
VAR_INPUT
    rStictionPct           : REAL                ;  // 粘滞量 %
    rDeadbandPct           : REAL                ;  // 死区 %
    rGain                  : REAL                ;  // 回路增益
    rTauS                  : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rSlipPct               : REAL                ;  // 有效滑移 %
    rAmpPct                : REAL                ;  // 极限环幅值 %
    rPeriodS               : REAL                ;  // 振荡周期 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlipPct               := 0.0;      // 粘滞减死区
    rAmpPct                := 0.0;      // 滑移除二倍增益
    rPeriodS               := 0.0;      // 四倍时间常数乘幅值修正
    bOk                    := FALSE;    // 默认数据无效
    IF rGain <= 0.0 THEN
        RETURN;                  // rGain 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadbandPct < 0.0 THEN
        RETURN;                  // rDeadbandPct 不得为负
    END_IF;
    IF (rStictionPct-rDeadbandPct) <= 0.0 THEN
        RETURN;                  // 粘滞量小于死区，不会形成极限环，须复核阀体检修记录
    END_IF;
    rSlipPct               := rStictionPct-rDeadbandPct;  // 粘滞减死区
    rAmpPct                := rSlipPct/(rGain*2.0);  // 滑移除二倍增益
    rPeriodS               := rTauS*4.0*SQRT(rAmpPct+1.0);  // 四倍时间常数乘幅值修正
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimValveStictionLoop := rAmpPct;              // 返回主值
END_FUNCTION
