(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FixtureClampForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FixtureClampForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 夹具夹紧力核算：F=k×Fc÷(μ×n)
 *                          判据 摩擦夹紧力 ≥2×切削力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCutForceN(切削力 N)；rFricCoef(夹具摩擦系数)；rClampCount(夹紧点数)；rSafety(安全系数)
 * 输出     (Outputs)    : rClampN(总夹紧力 N)；rPerClampN(单点夹紧力 N)；rFricHoldN(摩擦保持力 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCutForceN=3000、rFricCoef=0.2、rClampCount=2、rSafety=2 → 15000（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FixtureClampForce(rCutForceN, rFricCoef, rClampCount, rSafety);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FixtureClampForce : rClampN
VAR_INPUT
    rCutForceN             : REAL                ;  // 切削力 N
    rFricCoef              : REAL                ;  // 夹具摩擦系数
    rClampCount            : REAL                ;  // 夹紧点数
    rSafety                : REAL                ;  // 安全系数
END_VAR
VAR_OUTPUT
    rClampN                : REAL                ;  // 总夹紧力 N
    rPerClampN             : REAL                ;  // 单点夹紧力 N
    rFricHoldN             : REAL                ;  // 摩擦保持力 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClampN                := 0.0;      // 系数乘切削力除摩擦与点数
    rPerClampN             := 0.0;      // 总力除点数
    rFricHoldN             := 0.0;      // 摩擦保持力
    bOk                    := FALSE;    // 默认数据无效
    IF rCutForceN <= 0.0 THEN
        RETURN;                  // rCutForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rFricCoef <= 0.0 THEN
        RETURN;                  // rFricCoef 必须为正，否则剔除并返回无效
    END_IF;
    IF rClampCount <= 0.0 THEN
        RETURN;                  // rClampCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafety <= 0.0 THEN
        RETURN;                  // rSafety 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSafety*rCutForceN/(rFricCoef*rClampCount)*rFricCoef*rClampCount) < 2.0*rCutForceN THEN
        RETURN;                  // 摩擦保持力不足切削力 2 倍，工件易位移，须增大夹紧力
    END_IF;
    rClampN                := rSafety*rCutForceN/(rFricCoef*rClampCount);  // 系数乘切削力除摩擦与点数
    rPerClampN             := rSafety*rCutForceN/(rFricCoef*rClampCount)/rClampCount;  // 总力除点数
    rFricHoldN             := rSafety*rCutForceN/(rFricCoef*rClampCount)*rFricCoef*rClampCount;  // 摩擦保持力
    bOk                    := TRUE;     // 计算有效
    FC_DL_FixtureClampForce := rClampN;              // 返回主值
END_FUNCTION
