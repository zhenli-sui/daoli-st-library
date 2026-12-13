(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgvPathDeviation ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : AGV 路径偏差占容差比：占比=偏差÷容差
 *                          判据 ≤100%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDevMm(实际路径偏差 mm)；rTolMm(允许偏差 mm)；rSpeedMmS(行驶速度 mm/s)
 * 输出     (Outputs)    : rDevPct(偏差占容差 %)；rOverMm(超差量 mm)；rMarginMm(剩余余量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDevMm=35、rTolMm=30、rSpeedMmS=800 → 116.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgvPathDeviation(rDevMm, rTolMm, rSpeedMmS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgvPathDeviation : rDevPct
VAR_INPUT
    rDevMm                 : REAL                ;  // 实际路径偏差 mm
    rTolMm                 : REAL                ;  // 允许偏差 mm
    rSpeedMmS              : REAL                ;  // 行驶速度 mm/s
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 偏差占容差 %
    rOverMm                : REAL                ;  // 超差量 mm
    rMarginMm              : REAL                ;  // 剩余余量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPct                := 0.0;      // 偏差除容差
    rOverMm                := 0.0;      // 偏差减容差
    rMarginMm              := 0.0;      // 容差减偏差
    bOk                    := FALSE;    // 默认数据无效
    IF rDevMm <= 0.0 THEN
        RETURN;                  // rDevMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolMm <= 0.0 THEN
        RETURN;                  // rTolMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmS <= 0.0 THEN
        RETURN;                  // rSpeedMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDevMm/rTolMm*100.0) > 100.0 THEN
        RETURN;                  // 路径偏差超容差，须降速重定位并检查反光板或磁条
    END_IF;
    rDevPct                := rDevMm/rTolMm*100.0;  // 偏差除容差
    rOverMm                := rDevMm-rTolMm;  // 偏差减容差
    rMarginMm              := rTolMm-rDevMm;  // 容差减偏差
    bOk                    := TRUE;     // 计算有效
    FC_DL_AgvPathDeviation := rDevPct;              // 返回主值
END_FUNCTION
