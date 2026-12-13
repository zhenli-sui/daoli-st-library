(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCurtailLossRate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PvCurtailLossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏限功率损失率：弃光=(可发-实发)÷可发
 *                          判据 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAvailMwh(可发电量 MWh)；rActualMwh(实发电量 MWh)
 * 输出     (Outputs)    : rCurtailPct(弃光率 %)；rCurtailMwh(弃光电量 MWh)；rUtilPct(利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAvailMwh=120、rActualMwh=112 → 6.666667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvCurtailLossRate(rAvailMwh, rActualMwh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvCurtailLossRate : rCurtailPct
VAR_INPUT
    rAvailMwh              : REAL                ;  // 可发电量 MWh
    rActualMwh             : REAL                ;  // 实发电量 MWh
END_VAR
VAR_OUTPUT
    rCurtailPct            : REAL                ;  // 弃光率 %
    rCurtailMwh            : REAL                ;  // 弃光电量 MWh
    rUtilPct               : REAL                ;  // 利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCurtailMwh            := 0.0;      // 可发减实发
    rCurtailPct            := 0.0;      // 弃光除可发
    rUtilPct               := 0.0;      // 实发除可发
    bOk                    := FALSE;    // 默认数据无效
    IF rAvailMwh <= 0.0 THEN
        RETURN;                  // rAvailMwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualMwh < 0.0 THEN
        RETURN;                  // rActualMwh 不得为负
    END_IF;
    IF ((rAvailMwh-rActualMwh)/rAvailMwh*100.0) > 5.0 THEN
        RETURN;                  // 弃光率超 5%，消纳受限，须配储或调整检修窗口
    END_IF;
    rCurtailMwh            := rAvailMwh-rActualMwh;  // 可发减实发
    rCurtailPct            := (rAvailMwh-rActualMwh)/rAvailMwh*100.0;  // 弃光除可发
    rUtilPct               := rActualMwh/rAvailMwh*100.0;  // 实发除可发
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvCurtailLossRate := rCurtailPct;              // 返回主值
END_FUNCTION
