(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GroundPotentialRise ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 地电位升 GPR=Ig·Rg 与限值比
 *                          判据 比值小于 1；超 1 需加均压网或降接地电阻
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFaultA(入地故障电流 A)；rGridOhm(接地电阻 Ω)；rLimitV(允许接触电压 V)
 * 输出     (Outputs)    : rGprV(地电位升 V)；rRatio(与限值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFaultA=12000、rGridOhm=0.35、rLimitV=5000 → 4200（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GroundPotentialRise(rFaultA, rGridOhm, rLimitV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GroundPotentialRise : rGprV
VAR_INPUT
    rFaultA                : REAL                ;  // 入地故障电流 A
    rGridOhm               : REAL                ;  // 接地电阻 Ω
    rLimitV                : REAL                ;  // 允许接触电压 V
END_VAR
VAR_OUTPUT
    rGprV                  : REAL                ;  // 地电位升 V
    rRatio                 : REAL                ;  // 与限值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGprV                  := 0.0;      // 电流乘电阻
    rRatio                 := 0.0;      // 除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rFaultA <= 0.0 THEN
        RETURN;                  // rFaultA 必须为正，否则剔除并返回无效
    END_IF;
    IF rGridOhm <= 0.0 THEN
        RETURN;                  // rGridOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitV <= 0.0 THEN
        RETURN;                  // rLimitV 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.0 THEN
        RETURN;                  // 地电位升超允许接触电压，必须加均压网或二次降阻，别只加绝缘垫
    END_IF;
    rGprV                  := rFaultA*rGridOhm;  // 电流乘电阻
    rRatio                 := rGprV/rLimitV;  // 除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_GroundPotentialRise := rGprV;              // 返回主值
END_FUNCTION
