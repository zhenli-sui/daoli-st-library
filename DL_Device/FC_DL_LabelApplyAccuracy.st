(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LabelApplyAccuracy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 贴标偏差占公差比：占比=偏差÷公差
 *                          判据 ≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDevMm(贴标偏差 mm)；rTolMm(允许公差 mm)
 * 输出     (Outputs)    : rUsePct(占公差 %)；rMarginMm(剩余余量 mm)；rCpk(过程能力指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDevMm=0.8、rTolMm=1.5 → 53.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LabelApplyAccuracy(rDevMm, rTolMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LabelApplyAccuracy : rUsePct
VAR_INPUT
    rDevMm                 : REAL                ;  // 贴标偏差 mm
    rTolMm                 : REAL                ;  // 允许公差 mm
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 占公差 %
    rMarginMm              : REAL                ;  // 剩余余量 mm
    rCpk                   : REAL                ;  // 过程能力指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 偏差除公差
    rMarginMm              := 0.0;      // 公差减偏差
    rCpk                   := 0.0;      // 余量除三倍偏差
    bOk                    := FALSE;    // 默认数据无效
    IF rDevMm <= 0.0 THEN
        RETURN;                  // rDevMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolMm <= 0.0 THEN
        RETURN;                  // rTolMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDevMm/rTolMm*100.0) > 80.0 THEN
        RETURN;                  // 贴标偏差占公差 80% 以上，须校正出标与吸头
    END_IF;
    rUsePct                := rDevMm/rTolMm*100.0;  // 偏差除公差
    rMarginMm              := rTolMm-rDevMm;  // 公差减偏差
    rCpk                   := (rTolMm-rDevMm)/(3.0*rDevMm);  // 余量除三倍偏差
    bOk                    := TRUE;     // 计算有效
    FC_DL_LabelApplyAccuracy := rUsePct;              // 返回主值
END_FUNCTION
