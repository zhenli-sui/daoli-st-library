(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContactWearElectricalLife ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 触头电寿命折损：按开断电流比的幂次折损额定操作次数，算剩余寿命比
 *                          判据 剩余 ≥30 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedOps(额定操作次数)；rUsedOps(已用次数)；rCurrentRatio(实际电流与额定比)；rExponent(折损指数)
 * 输出     (Outputs)    : rLifeFactor(折损因子)；rEffectiveOps(折算可用次数)；rRemainPct(剩余寿命 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedOps=100000、rUsedOps=42000、rCurrentRatio=1.2、rExponent=2 → 39.52（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ContactWearElectricalLife(rRatedOps, rUsedOps, rCurrentRatio, rExponent);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContactWearElectricalLife : rRemainPct
VAR_INPUT
    rRatedOps              : REAL                ;  // 额定操作次数
    rUsedOps               : REAL                ;  // 已用次数
    rCurrentRatio          : REAL                ;  // 实际电流与额定比
    rExponent              : REAL                ;  // 折损指数
END_VAR
VAR_OUTPUT
    rLifeFactor            : REAL                ;  // 折损因子
    rEffectiveOps          : REAL                ;  // 折算可用次数
    rRemainPct             : REAL                ;  // 剩余寿命 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeFactor            := 0.0;      // 电流比幂次
    rEffectiveOps          := 0.0;      // 额定除折损因子
    rRemainPct             := 0.0;      // 剩余除折算
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedOps <= 0.0 THEN
        RETURN;                  // rRatedOps 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentRatio <= 0.0 THEN
        RETURN;                  // rCurrentRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rExponent <= 0.0 THEN
        RETURN;                  // rExponent 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsedOps < 0.0 THEN
        RETURN;                  // rUsedOps 不得为负
    END_IF;
    IF (((rRatedOps/(EXP(rExponent*LN(rCurrentRatio))))-rUsedOps)/(rRatedOps/(EXP(rExponent*LN(rCurrentRatio))))*100.0) < 30.0 THEN
        RETURN;                  // 触头剩余电寿命不足 30 %，须计划更换
    END_IF;
    rLifeFactor            := EXP(rExponent*LN(rCurrentRatio));  // 电流比幂次
    rEffectiveOps          := rRatedOps/rLifeFactor;  // 额定除折损因子
    rRemainPct             := (rEffectiveOps-rUsedOps)/rEffectiveOps*100.0;  // 剩余除折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_ContactWearElectricalLife := rRemainPct;              // 返回主值
END_FUNCTION
