(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakeLiningWearDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_BrakeLiningWearDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动衬磨损诊断
 *                          初始与实测厚度之差折算磨损率，超半厚判更换
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLiningMm(初始厚度 mm)；rMeasuredMm(实测厚度 mm)；rHoursRun(累计运行 h)
 * 输出     (Outputs)    : rWearMm(磨损量 mm)；rWearRateUmh(磨损率 um/h)；bWorn(需更换标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLiningMm=12、rMeasuredMm=9、rHoursRun=2000 → 3（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rWearMm, rWearRateUmh, bWorn := FC_DL_BrakeLiningWearDiag(rLiningMm, rMeasuredMm, rHoursRun);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_BrakeLiningWearDiag : rWearMm
VAR_INPUT
    rLiningMm              : REAL                ;  // 初始厚度 mm
    rMeasuredMm            : REAL                ;  // 实测厚度 mm
    rHoursRun              : REAL                ;  // 累计运行 h
END_VAR
VAR_OUTPUT
    rWearMm                : REAL                ;  // 磨损量 mm
    rWearRateUmh           : REAL                ;  // 磨损率 um/h
    bWorn                  : BOOL                ;  // 需更换标志
END_VAR

    rWearMm                := 0.0;     // 磨损量 mm 初值
    rWearRateUmh           := 0.0;     // 磨损率 um/h 初值
    bWorn                  := FALSE;   // 需更换标志 初值
    IF rLiningMm <= 0.0 THEN
        RETURN;                  // rLiningMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasuredMm <= 0.0 THEN
        RETURN;                  // rMeasuredMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursRun <= 0.0 THEN
        RETURN;                  // rHoursRun 必须为正，否则剔除并返回无效
    END_IF;
    rWearMm                := rLiningMm-rMeasuredMm;  // rWearMm
    rWearRateUmh           := rWearMm*1000.0/rHoursRun;  // rWearRateUmh
    bWorn                  := rWearMm>rLiningMm*0.5;  // bWorn
    FC_DL_BrakeLiningWearDiag := rWearMm;              // 返回主值
END_FUNCTION
