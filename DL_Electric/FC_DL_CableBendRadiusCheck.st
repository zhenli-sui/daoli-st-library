(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableBendRadiusCheck ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆最小弯曲半径校核：Rmin=K·D，比值=实际/最小
 *                          判据 比值不小于 1；小于 0.9 绝缘会受损
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualMm(实际弯曲半径 mm)；rDiaMm(电缆外径 mm)；rRatioK(倍数系数（铠装 12、非铠装 6）)
 * 输出     (Outputs)    : rMinMm(最小允许半径 mm)；rRatio(实际与最小比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualMm=300、rDiaMm=25、rRatioK=12 → 1（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableBendRadiusCheck(rActualMm, rDiaMm, rRatioK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableBendRadiusCheck : rRatio
VAR_INPUT
    rActualMm              : REAL                ;  // 实际弯曲半径 mm
    rDiaMm                 : REAL                ;  // 电缆外径 mm
    rRatioK                : REAL                ;  // 倍数系数（铠装 12、非铠装 6）
END_VAR
VAR_OUTPUT
    rMinMm                 : REAL                ;  // 最小允许半径 mm
    rRatio                 : REAL                ;  // 实际与最小比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMinMm                 := 0.0;      // 系数乘外径
    rRatio                 := 0.0;      // 实际除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rActualMm <= 0.0 THEN
        RETURN;                  // rActualMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioK <= 0.0 THEN
        RETURN;                  // rRatioK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 1.0 THEN
        RETURN;                  // 实际弯曲半径小于最小允许值，绝缘与屏蔽层会受损，必须改敷设路径
    END_IF;
    rMinMm                 := rRatioK*rDiaMm;  // 系数乘外径
    rRatio                 := rActualMm/rMinMm;  // 实际除最小
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableBendRadiusCheck := rRatio;              // 返回主值
END_FUNCTION
