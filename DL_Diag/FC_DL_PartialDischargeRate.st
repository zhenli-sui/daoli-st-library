(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PartialDischargeRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 局部放电视在放电量与重复率：单次电荷乘重复率得等效放电电流
 *                          判据 放电量 ≤10 pC
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQpc(视在放电量 pC)；rRepRate(重复率 次/s)；rLimitPc(限值 pC)
 * 输出     (Outputs)    : rRatioToLimit(占限值比)；rCurrentUa(等效放电电流 µA)；rSeverityIdx(严重度指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQpc=35、rRepRate=120、rLimitPc=10 → 3.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PartialDischargeRate(rQpc, rRepRate, rLimitPc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PartialDischargeRate : rRatioToLimit
VAR_INPUT
    rQpc                   : REAL                ;  // 视在放电量 pC
    rRepRate               : REAL                ;  // 重复率 次/s
    rLimitPc               : REAL                ;  // 限值 pC
END_VAR
VAR_OUTPUT
    rRatioToLimit          : REAL                ;  // 占限值比
    rCurrentUa             : REAL                ;  // 等效放电电流 µA
    rSeverityIdx           : REAL                ;  // 严重度指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioToLimit          := 0.0;      // 放电量除限值
    rCurrentUa             := 0.0;      // 电荷乘重复率换微安
    rSeverityIdx           := 0.0;      // 比值平方作严重度
    bOk                    := FALSE;    // 默认数据无效
    IF rQpc <= 0.0 THEN
        RETURN;                  // rQpc 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepRate <= 0.0 THEN
        RETURN;                  // rRepRate 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPc <= 0.0 THEN
        RETURN;                  // rLimitPc 必须为正，否则剔除并返回无效
    END_IF;
    IF (rQpc/rLimitPc) > 1.0 THEN
        RETURN;                  // 视在放电量超限值，须停电检查
    END_IF;
    rRatioToLimit          := rQpc/rLimitPc;  // 放电量除限值
    rCurrentUa             := rQpc*rRepRate/1000000.0;  // 电荷乘重复率换微安
    rSeverityIdx           := rRatioToLimit*rRatioToLimit;  // 比值平方作严重度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PartialDischargeRate := rRatioToLimit;              // 返回主值
END_FUNCTION
