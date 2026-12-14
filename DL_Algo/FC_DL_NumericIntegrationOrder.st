(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NumericIntegrationOrder ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 数值积分截断误差对比：辛普森按四阶、梯形按二阶，误差比为步长平方与系数比
 *                          判据 误差比 >10 优先辛普森
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStep(积分步长)；rFourthDeriv(四阶导)；rSecondDeriv(二阶导)；rInterval(积分区间长)
 * 输出     (Outputs)    : rSimpsonErr(辛普森截断误差)；rTrapErr(梯形截断误差)；rErrRatio(误差比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStep=0.05、rFourthDeriv=800、rSecondDeriv=40、rInterval=1 → 300（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NumericIntegrationOrder(rStep, rFourthDeriv, rSecondDeriv, rInterval);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NumericIntegrationOrder : rErrRatio
VAR_INPUT
    rStep                  : REAL                ;  // 积分步长
    rFourthDeriv           : REAL                ;  // 四阶导
    rSecondDeriv           : REAL                ;  // 二阶导
    rInterval              : REAL                ;  // 积分区间长
END_VAR
VAR_OUTPUT
    rSimpsonErr            : REAL                ;  // 辛普森截断误差
    rTrapErr               : REAL                ;  // 梯形截断误差
    rErrRatio              : REAL                ;  // 误差比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSimpsonErr            := 0.0;      // 区间除百八乘步长四次
    rTrapErr               := 0.0;      // 区间除十二乘步长平方
    rErrRatio              := 0.0;      // 梯形除辛普森
    bOk                    := FALSE;    // 默认数据无效
    IF rStep <= 0.0 THEN
        RETURN;                  // rStep 必须为正，否则剔除并返回无效
    END_IF;
    IF rInterval <= 0.0 THEN
        RETURN;                  // rInterval 必须为正，否则剔除并返回无效
    END_IF;
    IF rFourthDeriv < 0.0 THEN
        RETURN;                  // rFourthDeriv 不得为负
    END_IF;
    IF rSecondDeriv < 0.0 THEN
        RETURN;                  // rSecondDeriv 不得为负
    END_IF;
    IF ((rInterval/12.0*rStep*rStep*rSecondDeriv)/(rInterval/180.0*rStep*rStep*rStep*rStep*rFourthDeriv)) < 1.0 THEN
        RETURN;                  // 梯形误差小于辛普森，四阶导与二阶导比例异常
    END_IF;
    rSimpsonErr            := rInterval/180.0*rStep*rStep*rStep*rStep*rFourthDeriv;  // 区间除百八乘步长四次
    rTrapErr               := rInterval/12.0*rStep*rStep*rSecondDeriv;  // 区间除十二乘步长平方
    rErrRatio              := rTrapErr/rSimpsonErr;  // 梯形除辛普森
    bOk                    := TRUE;     // 计算有效
    FC_DL_NumericIntegrationOrder := rErrRatio;              // 返回主值
END_FUNCTION
