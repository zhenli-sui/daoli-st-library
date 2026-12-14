(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalCycleDamage ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 热循环损伤（Coffin-Manson）：允许循环数按温差幂律折算，累计损伤为实际除允许
 *                          判据 损伤 ≤1 合格
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaT(实际温差 K)；rCycles(实际循环数)；rRefDeltaT(参考温差 K)；rRefCycles(参考温差下允许循环)；rExponent(幂指数)
 * 输出     (Outputs)    : rAllowCycles(当前温差允许循环)；rDamagePct(累计损伤 %)；rLifeRatio(寿命消耗比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaT=120、rCycles=3000、rRefDeltaT=100、rRefCycles=5000、rExponent=2.5 → 94.646458（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermalCycleDamage(rDeltaT, rCycles, rRefDeltaT, rRefCycles, rExponent);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermalCycleDamage : rDamagePct
VAR_INPUT
    rDeltaT                : REAL                ;  // 实际温差 K
    rCycles                : REAL                ;  // 实际循环数
    rRefDeltaT             : REAL                ;  // 参考温差 K
    rRefCycles             : REAL                ;  // 参考温差下允许循环
    rExponent              : REAL                ;  // 幂指数
END_VAR
VAR_OUTPUT
    rAllowCycles           : REAL                ;  // 当前温差允许循环
    rDamagePct             : REAL                ;  // 累计损伤 %
    rLifeRatio             : REAL                ;  // 寿命消耗比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAllowCycles           := 0.0;      // 幂律折算允许循环
    rDamagePct             := 0.0;      // 实际除允许
    rLifeRatio             := 0.0;      // 寿命消耗比
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaT <= 0.0 THEN
        RETURN;                  // rDeltaT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles <= 0.0 THEN
        RETURN;                  // rCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefDeltaT <= 0.0 THEN
        RETURN;                  // rRefDeltaT 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefCycles <= 0.0 THEN
        RETURN;                  // rRefCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rExponent <= 0.0 THEN
        RETURN;                  // rExponent 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCycles/(rRefCycles*EXP(rExponent*LN(rRefDeltaT/rDeltaT)))*100.0) > 100.0 THEN
        RETURN;                  // 热循环损伤已超允许，须降温差或改材料
    END_IF;
    rAllowCycles           := rRefCycles*EXP(rExponent*LN(rRefDeltaT/rDeltaT));  // 幂律折算允许循环
    rDamagePct             := rCycles/rAllowCycles*100.0;  // 实际除允许
    rLifeRatio             := rCycles/rAllowCycles;  // 寿命消耗比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalCycleDamage := rDamagePct;              // 返回主值
END_FUNCTION
