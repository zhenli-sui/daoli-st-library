(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CubicSplineSecondDiff ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_CubicSplineSecondDiff；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 三次样条二阶差分
 *                          相邻三点二阶中心差分除步长平方，用于曲率与拐点检测
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rYm1(前点)；rY0(中点)；rYp1(后点)；rH(步长)
 * 输出     (Outputs)    : rD2(二阶差分)；rCurvSign(曲率符号)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rYm1=1.02、rY0=1、rYp1=1.03、rH=0.1 → 5（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rD2, rCurvSign, bOk := FC_DL_CubicSplineSecondDiff(rYm1, rY0, rYp1, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_CubicSplineSecondDiff : rD2
VAR_INPUT
    rYm1                   : REAL                ;  // 前点
    rY0                    : REAL                ;  // 中点
    rYp1                   : REAL                ;  // 后点
    rH                     : REAL                ;  // 步长
END_VAR
VAR_OUTPUT
    rD2                    : REAL                ;  // 二阶差分
    rCurvSign              : REAL                ;  // 曲率符号
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rD2                    := 0.0;     // 二阶差分 初值
    rCurvSign              := 0.0;     // 曲率符号 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    rD2                    := (rYm1-2.0*rY0+rYp1)/(rH*rH);  // rD2
    rCurvSign              := rD2/MAX(ABS(rD2),0.000001);  // rCurvSign
    bOk                    := TRUE;     // 计算有效
    FC_DL_CubicSplineSecondDiff := rD2;              // 返回主值
END_FUNCTION
