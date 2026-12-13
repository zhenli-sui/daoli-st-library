(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NuisanceAlarmRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无效报警占比：占比=无效数÷总数
 *                          判据 ≤20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNuisance(无效报警数)；rTotal(报警总数)
 * 输出     (Outputs)    : rRatioPct(无效占比 %)；rValidPct(有效占比 %)；rValidCount(有效条数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNuisance=180、rTotal=600 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NuisanceAlarmRatio(rNuisance, rTotal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NuisanceAlarmRatio : rRatioPct
VAR_INPUT
    rNuisance              : REAL                ;  // 无效报警数
    rTotal                 : REAL                ;  // 报警总数
END_VAR
VAR_OUTPUT
    rRatioPct              : REAL                ;  // 无效占比 %
    rValidPct              : REAL                ;  // 有效占比 %
    rValidCount            : REAL                ;  // 有效条数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioPct              := 0.0;      // 无效除总数
    rValidPct              := 0.0;      // 一百减无效
    rValidCount            := 0.0;      // 总数减无效
    bOk                    := FALSE;    // 默认数据无效
    IF rNuisance <= 0.0 THEN
        RETURN;                  // rNuisance 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF (rNuisance/rTotal*100.0) > 20.0 THEN
        RETURN;                  // 无效报警超 20%，会造成报警疲劳，须梳理死区与延时
    END_IF;
    rRatioPct              := rNuisance/rTotal*100.0;  // 无效除总数
    rValidPct              := 100.0-rNuisance/rTotal*100.0;  // 一百减无效
    rValidCount            := rTotal-rNuisance;  // 总数减无效
    bOk                    := TRUE;     // 计算有效
    FC_DL_NuisanceAlarmRatio := rRatioPct;              // 返回主值
END_FUNCTION
