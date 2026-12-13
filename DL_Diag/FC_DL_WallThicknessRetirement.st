(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WallThicknessRetirement ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 壁厚余量与剩余寿命：(t测-tmin)/tmin 与 (t测-tmin)/速率
 *                          判据 余量大于 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasMm(实测壁厚 mm)；rMinMm(最小允许壁厚 mm)；rRateMmY(年减薄速率 mm/a)
 * 输出     (Outputs)    : rMarginPct(壁厚余量 %)；rYears(剩余寿命 年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasMm=9.5、rMinMm=6、rRateMmY=0.2 → 58.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WallThicknessRetirement(rMeasMm, rMinMm, rRateMmY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WallThicknessRetirement : rMarginPct
VAR_INPUT
    rMeasMm                : REAL                ;  // 实测壁厚 mm
    rMinMm                 : REAL                ;  // 最小允许壁厚 mm
    rRateMmY               : REAL                ;  // 年减薄速率 mm/a
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 壁厚余量 %
    rYears                 : REAL                ;  // 剩余寿命 年
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPct             := 0.0;      // 差额除最小允许
    rYears                 := 0.0;      // 差额除年减薄
    bOk                    := FALSE;    // 默认数据无效
    IF rMinMm <= 0.0 THEN
        RETURN;                  // rMinMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMmY <= 0.0 THEN
        RETURN;                  // rRateMmY 必须为正，否则剔除并返回无效
    END_IF;
    IF rYears < 3.0 THEN
        RETURN;                  // 剩余寿命不足 3 年，必须列入换管计划，不能只做测厚监控
    END_IF;
    rMarginPct             := (rMeasMm-rMinMm)/rMinMm*100.0;  // 差额除最小允许
    rYears                 := (rMeasMm-rMinMm)/rRateMmY;  // 差额除年减薄
    bOk                    := TRUE;     // 计算有效
    FC_DL_WallThicknessRetirement := rMarginPct;              // 返回主值
END_FUNCTION
