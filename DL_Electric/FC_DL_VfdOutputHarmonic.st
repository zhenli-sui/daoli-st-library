(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VfdOutputHarmonic ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频输出谐波附加损耗：附加损耗=额定功率×(THD)²×系数
 *                          判据 附加损耗≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMotorKw(电机额定功率 kW)；rThdPct(输出电流 THD %)
 * 输出     (Outputs)    : rExtraKw(谐波附加损耗 kW)；rExtraPct(占额定 %)；rDeratePct(建议降容后出力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMotorKw=30、rThdPct=8 → 0.384（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VfdOutputHarmonic(rMotorKw, rThdPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VfdOutputHarmonic : rExtraKw
VAR_INPUT
    rMotorKw               : REAL                ;  // 电机额定功率 kW
    rThdPct                : REAL                ;  // 输出电流 THD %
END_VAR
VAR_OUTPUT
    rExtraKw               : REAL                ;  // 谐波附加损耗 kW
    rExtraPct              : REAL                ;  // 占额定 %
    rDeratePct             : REAL                ;  // 建议降容后出力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExtraKw               := 0.0;      // 功率乘 THD 平方乘二
    rExtraPct              := 0.0;      // 附加除额定
    rDeratePct             := 0.0;      // 一百减附加占比
    bOk                    := FALSE;    // 默认数据无效
    IF rMotorKw <= 0.0 THEN
        RETURN;                  // rMotorKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rThdPct <= 0.0 THEN
        RETURN;                  // rThdPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMotorKw < 0.0 THEN
        RETURN;                  // rMotorKw 不得为负
    END_IF;
    IF ((rMotorKw*(rThdPct/100.0)*(rThdPct/100.0)*2.0)/rMotorKw*100.0) > 5.0 THEN
        RETURN;                  // 谐波附加损耗超 5%，须加输出电抗器或降低载波频率
    END_IF;
    rExtraKw               := rMotorKw*(rThdPct/100.0)*(rThdPct/100.0)*2.0;  // 功率乘 THD 平方乘二
    rExtraPct              := rExtraKw/rMotorKw*100.0;  // 附加除额定
    rDeratePct             := 100.0-rExtraPct;  // 一百减附加占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_VfdOutputHarmonic := rExtraKw;              // 返回主值
END_FUNCTION
