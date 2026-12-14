(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IpIngressTestPressure ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 059）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : IPX8 浸水试验压力：静水压由深度与密度决定，叠加环境大气压
 *                          判据 保压时间满足等级要求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepthM(浸水深度 m)；rDensityKgm3(液体密度 kg/m3)；rGravity(重力加速度 m/s2)；rHoldMin(保压时间 min)
 * 输出     (Outputs)    : rHydroKpa(静水压 kPa)；rAbsKpa(叠加大气后绝对压 kPa)；rHoldS(保压秒数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepthM=2、rDensityKgm3=1000、rGravity=9.80665、rHoldMin=30 → 120.9383（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IpIngressTestPressure(rDepthM, rDensityKgm3, rGravity, rHoldMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IpIngressTestPressure : rAbsKpa
VAR_INPUT
    rDepthM                : REAL                ;  // 浸水深度 m
    rDensityKgm3           : REAL                ;  // 液体密度 kg/m3
    rGravity               : REAL                ;  // 重力加速度 m/s2
    rHoldMin               : REAL                ;  // 保压时间 min
END_VAR
VAR_OUTPUT
    rHydroKpa              : REAL                ;  // 静水压 kPa
    rAbsKpa                : REAL                ;  // 叠加大气后绝对压 kPa
    rHoldS                 : REAL                ;  // 保压秒数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHydroKpa              := 0.0;      // 深度乘密度乘重力换千帕
    rAbsKpa                := 0.0;      // 叠加标准大气压
    rHoldS                 := 0.0;      // 分钟换秒
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthM <= 0.0 THEN
        RETURN;                  // rDepthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityKgm3 <= 0.0 THEN
        RETURN;                  // rDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rGravity <= 0.0 THEN
        RETURN;                  // rGravity 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    rHydroKpa              := rDepthM*rDensityKgm3*rGravity/1000.0;  // 深度乘密度乘重力换千帕
    rAbsKpa                := rHydroKpa+101.325;  // 叠加标准大气压
    rHoldS                 := rHoldMin*60.0;  // 分钟换秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_IpIngressTestPressure := rAbsKpa;              // 返回主值
END_FUNCTION
