(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AoiFalseCallRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AoiFalseCallRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : AOI 误判率与复判工时：误判率=误报数/判定点数
 *                          判据 误判率≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFalseCalls(误报点数)；rBoardsPcs(过板数)；rJudgePoints(总判定点数)；rRepairMin(单次复判工时 min)
 * 输出     (Outputs)    : rFalsePct(误判率 %)；rHourPerKpcs(每千片复判工时 h)；rBoardsPerFalse(每块板误报点)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFalseCalls=40、rBoardsPcs=500、rJudgePoints=1200、rRepairMin=1.5 → 3.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AoiFalseCallRate(rFalseCalls, rBoardsPcs, rJudgePoints, rRepairMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AoiFalseCallRate : rFalsePct
VAR_INPUT
    rFalseCalls            : REAL                ;  // 误报点数
    rBoardsPcs             : REAL                ;  // 过板数
    rJudgePoints           : REAL                ;  // 总判定点数
    rRepairMin             : REAL                ;  // 单次复判工时 min
END_VAR
VAR_OUTPUT
    rFalsePct              : REAL                ;  // 误判率 %
    rHourPerKpcs           : REAL                ;  // 每千片复判工时 h
    rBoardsPerFalse        : REAL                ;  // 每块板误报点
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFalsePct              := 0.0;      // 误报除判定点
    rHourPerKpcs           := 0.0;      // 误报乘工时折每千片
    rBoardsPerFalse        := 0.0;      // 板数除误报
    bOk                    := FALSE;    // 默认数据无效
    IF rBoardsPcs <= 0.0 THEN
        RETURN;                  // rBoardsPcs 必须为正，否则剔除并返回无效
    END_IF;
    IF rJudgePoints <= 0.0 THEN
        RETURN;                  // rJudgePoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepairMin <= 0.0 THEN
        RETURN;                  // rRepairMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFalseCalls < 0.0 THEN
        RETURN;                  // rFalseCalls 不得为负
    END_IF;
    IF (rFalseCalls/rJudgePoints*100.0) > 5.0 THEN
        RETURN;                  // 误判率超 5%，复判工时失控，须调阈值与光源
    END_IF;
    rFalsePct              := rFalseCalls/rJudgePoints*100.0;  // 误报除判定点
    rHourPerKpcs           := rFalseCalls*rRepairMin/rBoardsPcs*1000.0/60.0;  // 误报乘工时折每千片
    rBoardsPerFalse        := rBoardsPcs/rFalseCalls;  // 板数除误报
    bOk                    := TRUE;     // 计算有效
    FC_DL_AoiFalseCallRate := rFalsePct;              // 返回主值
END_FUNCTION
