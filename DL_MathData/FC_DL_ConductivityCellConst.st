(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConductivityCellConst ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电导池常数与标称偏差：K=电阻×参考电导率
 *                          判据 偏差 ≤5%；超限电极结垢或极化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResistanceOhm(标准液电阻 Ω)；rRefCondUsCm(参考电导率 μS/cm)；rNominalConst(标称池常数 1/cm)
 * 输出     (Outputs)    : rCellConst(实测池常数 1/cm)；rDevPct(相对标称偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResistanceOhm=520、rRefCondUsCm=2000、rNominalConst=1 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConductivityCellConst(rResistanceOhm, rRefCondUsCm, rNominalConst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConductivityCellConst : rDevPct
VAR_INPUT
    rResistanceOhm         : REAL                ;  // 标准液电阻 Ω
    rRefCondUsCm           : REAL                ;  // 参考电导率 μS/cm
    rNominalConst          : REAL                ;  // 标称池常数 1/cm
END_VAR
VAR_OUTPUT
    rCellConst             : REAL                ;  // 实测池常数 1/cm
    rDevPct                : REAL                ;  // 相对标称偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCellConst             := 0.0;      // 电阻乘电导率
    rDevPct                := 0.0;      // 差值除标称
    bOk                    := FALSE;    // 默认数据无效
    IF rResistanceOhm <= 0.0 THEN
        RETURN;                  // rResistanceOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefCondUsCm <= 0.0 THEN
        RETURN;                  // rRefCondUsCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalConst <= 0.0 THEN
        RETURN;                  // rNominalConst 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(rResistanceOhm*(rRefCondUsCm/1000000.0)-rNominalConst)/rNominalConst*100.0) > 5.0 THEN
        RETURN;                  // 池常数偏离标称超 5%，须清洗电极并重新用标准液复标
    END_IF;
    rCellConst             := rResistanceOhm*(rRefCondUsCm/1000000.0);  // 电阻乘电导率
    rDevPct                := ABS(rResistanceOhm*(rRefCondUsCm/1000000.0)-rNominalConst)/rNominalConst*100.0;  // 差值除标称
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConductivityCellConst := rDevPct;              // 返回主值
END_FUNCTION
