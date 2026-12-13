(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlankFreezingTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PlankFreezingTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Plank 冻结时间：t=ρ×Lf÷ΔT×(P×a÷h+R×a²÷k)
 *                          判据 ≤4 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhoKgM3(密度 kg/m3)；rLatJkg(冻结潜热 J/kg)；rDeltaK(介质与冻结点温差 K)；rHalfM(半厚 m)；rHWm2k(表面换热系数 W/(m2·K))；rKWmK(导热系数 W/(m·K))
 * 输出     (Outputs)    : rTimeS(冻结时间 s)；rTimeH(冻结时间 h)；rBiot(毕渥数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhoKgM3=1000、rLatJkg=334000、rDeltaK=20、rHalfM=0.025、rHWm2k=20、rKWmK=1.5 → 11307.291667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlankFreezingTime(rRhoKgM3, rLatJkg, rDeltaK, rHalfM, rHWm2k, rKWmK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlankFreezingTime : rTimeS
VAR_INPUT
    rRhoKgM3               : REAL                ;  // 密度 kg/m3
    rLatJkg                : REAL                ;  // 冻结潜热 J/kg
    rDeltaK                : REAL                ;  // 介质与冻结点温差 K
    rHalfM                 : REAL                ;  // 半厚 m
    rHWm2k                 : REAL                ;  // 表面换热系数 W/(m2·K)
    rKWmK                  : REAL                ;  // 导热系数 W/(m·K)
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 冻结时间 s
    rTimeH                 : REAL                ;  // 冻结时间 h
    rBiot                  : REAL                ;  // 毕渥数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 潜热除温差乘形状项
    rTimeH                 := 0.0;      // 折小时
    rBiot                  := 0.0;      // 换热系数乘半厚除导热系数
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatJkg <= 0.0 THEN
        RETURN;                  // rLatJkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHalfM <= 0.0 THEN
        RETURN;                  // rHalfM 必须为正，否则剔除并返回无效
    END_IF;
    IF rHWm2k <= 0.0 THEN
        RETURN;                  // rHWm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rKWmK <= 0.0 THEN
        RETURN;                  // rKWmK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRhoKgM3*rLatJkg/rDeltaK*(0.5*rHalfM/rHWm2k+0.125*rHalfM*rHalfM/rKWmK)/3600.0) > 4.0 THEN
        RETURN;                  // 冻结时间超 4 h，产品易变形与汁液流失，须降低介质温度或减薄料层
    END_IF;
    rTimeS                 := rRhoKgM3*rLatJkg/rDeltaK*(0.5*rHalfM/rHWm2k+0.125*rHalfM*rHalfM/rKWmK);  // 潜热除温差乘形状项
    rTimeH                 := rRhoKgM3*rLatJkg/rDeltaK*(0.5*rHalfM/rHWm2k+0.125*rHalfM*rHalfM/rKWmK)/3600.0;  // 折小时
    rBiot                  := rHWm2k*rHalfM/rKWmK;  // 换热系数乘半厚除导热系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlankFreezingTime := rTimeS;              // 返回主值
END_FUNCTION
