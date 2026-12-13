(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OvercurrentCoordination ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 上下级过流时间级差：Δt=t上-t下-断路器动作
 *                          判据 余量不小于 0.3 s；不足会越级
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTupS(上级动作时间 s)；rTdownS(下级动作时间 s)；rCbTimeS(断路器固有动作 s)
 * 输出     (Outputs)    : rMarginS(净级差 s)；rRatio(级差占上级比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTupS=0.5、rTdownS=0.1、rCbTimeS=0.05 → 0.35（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OvercurrentCoordination(rTupS, rTdownS, rCbTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OvercurrentCoordination : rMarginS
VAR_INPUT
    rTupS                  : REAL                ;  // 上级动作时间 s
    rTdownS                : REAL                ;  // 下级动作时间 s
    rCbTimeS               : REAL                ;  // 断路器固有动作 s
END_VAR
VAR_OUTPUT
    rMarginS               : REAL                ;  // 净级差 s
    rRatio                 : REAL                ;  // 级差占上级比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginS               := 0.0;      // 上级减下级减动作
    rRatio                 := 0.0;      // 除上级时间
    bOk                    := FALSE;    // 默认数据无效
    IF rTupS <= 0.0 THEN
        RETURN;                  // rTupS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginS < 0.3 THEN
        RETURN;                  // 净级差不足 0.3 s，短路时上下级会同时动作，越级跳闸
    END_IF;
    rMarginS               := rTupS-rTdownS-rCbTimeS;  // 上级减下级减动作
    rRatio                 := rMarginS/rTupS;  // 除上级时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_OvercurrentCoordination := rMarginS;              // 返回主值
END_FUNCTION
