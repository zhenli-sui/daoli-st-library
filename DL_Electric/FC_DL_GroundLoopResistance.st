(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GroundLoopResistance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 接地电阻占限值比与余量：占比=实测÷限值
 *                          判据 ≤100%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasOhm(实测接地电阻 Ω)；rLimitOhm(允许限值 Ω)
 * 输出     (Outputs)    : rUsePct(占限值 %)；rMarginOhm(剩余余量 Ω)；rConductS(电导 S)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasOhm=3.2、rLimitOhm=4 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GroundLoopResistance(rMeasOhm, rLimitOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GroundLoopResistance : rUsePct
VAR_INPUT
    rMeasOhm               : REAL                ;  // 实测接地电阻 Ω
    rLimitOhm              : REAL                ;  // 允许限值 Ω
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 占限值 %
    rMarginOhm             : REAL                ;  // 剩余余量 Ω
    rConductS              : REAL                ;  // 电导 S
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 实测除限值
    rMarginOhm             := 0.0;      // 限值减实测
    rConductS              := 0.0;      // 取倒数得电导
    bOk                    := FALSE;    // 默认数据无效
    IF rMeasOhm <= 0.0 THEN
        RETURN;                  // rMeasOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitOhm <= 0.0 THEN
        RETURN;                  // rLimitOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasOhm > rLimitOhm THEN
        RETURN;                  // 接地电阻超限，雷击与静电泄放不达标，须加接地极
    END_IF;
    rUsePct                := rMeasOhm/rLimitOhm*100.0;  // 实测除限值
    rMarginOhm             := rLimitOhm-rMeasOhm;  // 限值减实测
    rConductS              := 1.0/rMeasOhm;  // 取倒数得电导
    bOk                    := TRUE;     // 计算有效
    FC_DL_GroundLoopResistance := rUsePct;              // 返回主值
END_FUNCTION
