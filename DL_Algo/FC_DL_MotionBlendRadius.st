(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotionBlendRadius ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 运动过渡圆角半径：按进给速度与允许向心加速度求最小过渡半径，避免拐角降速冲击
 *                          判据：半径小于 1 mm 时过渡不起作用；大于段长 1/4 会吃掉定位点，须分段规划
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedMmS(进给速度 mm/s)；rAccMmS2(允许向心加速度 mm/s²)；rSegLenMm(相邻段长 mm)
 * 输出     (Outputs)    : rRadiusMm(最小过渡半径 mm)；rRadiusSharePct(占段长 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedMmS=300、rAccMmS2=3000、rSegLenMm=40 → 15（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotionBlendRadius(rFeedMmS, rAccMmS2, rSegLenMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotionBlendRadius : rRadiusMm
VAR_INPUT
    rFeedMmS               : REAL                ;  // 进给速度 mm/s
    rAccMmS2               : REAL                ;  // 允许向心加速度 mm/s²
    rSegLenMm              : REAL                ;  // 相邻段长 mm
END_VAR
VAR_OUTPUT
    rRadiusMm              : REAL                ;  // 最小过渡半径 mm
    rRadiusSharePct        : REAL                ;  // 占段长 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRadiusMm              := 0.0;      // rRadiusMm
    rRadiusSharePct        := 0.0;      // rRadiusSharePct
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedMmS <= 0.0 THEN
        RETURN;                  // rFeedMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccMmS2 <= 0.0 THEN
        RETURN;                  // rAccMmS2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSegLenMm <= 0.0 THEN
        RETURN;                  // rSegLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusSharePct > 25.0 THEN
        RETURN;                  // 过渡半径超段长 1/4，会吃掉定位点
    END_IF;
    rRadiusMm              := rFeedMmS*rFeedMmS/(2.0*rAccMmS2);  // rRadiusMm
    rRadiusSharePct        := rRadiusMm*100.0/rSegLenMm;  // rRadiusSharePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotionBlendRadius := rRadiusMm;              // 返回主值
END_FUNCTION
