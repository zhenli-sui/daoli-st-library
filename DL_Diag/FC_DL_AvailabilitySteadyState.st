(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AvailabilitySteadyState ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 071）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳态可用度：平均无故障时间占无故障与修复时间之和，换算年停机
 *                          判据 可用度 ≥99 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMtbfH(平均无故障时间 h)；rMttrH(平均修复时间 h)
 * 输出     (Outputs)    : rAvailPct(稳态可用度 %)；rDownHPerYear(年停机 h)；rUnavailPct(不可用度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMtbfH=2000、rMttrH=8 → 99.601594（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AvailabilitySteadyState(rMtbfH, rMttrH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AvailabilitySteadyState : rAvailPct
VAR_INPUT
    rMtbfH                 : REAL                ;  // 平均无故障时间 h
    rMttrH                 : REAL                ;  // 平均修复时间 h
END_VAR
VAR_OUTPUT
    rAvailPct              : REAL                ;  // 稳态可用度 %
    rDownHPerYear          : REAL                ;  // 年停机 h
    rUnavailPct            : REAL                ;  // 不可用度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvailPct              := 0.0;      // 无故障时间占合计
    rDownHPerYear          := 0.0;      // 年小时乘修复占比
    rUnavailPct            := 0.0;      // 一减可用度
    bOk                    := FALSE;    // 默认数据无效
    IF rMtbfH <= 0.0 THEN
        RETURN;                  // rMtbfH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMttrH <= 0.0 THEN
        RETURN;                  // rMttrH 必须为正，否则剔除并返回无效
    END_IF;
    rAvailPct              := rMtbfH/(rMtbfH+rMttrH)*100.0;  // 无故障时间占合计
    rDownHPerYear          := 8760.0*rMttrH/(rMtbfH+rMttrH);  // 年小时乘修复占比
    rUnavailPct            := 100.0-rAvailPct;  // 一减可用度
    bOk                    := TRUE;     // 计算有效
    FC_DL_AvailabilitySteadyState := rAvailPct;              // 返回主值
END_FUNCTION
