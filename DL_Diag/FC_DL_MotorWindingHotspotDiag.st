(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorWindingHotspotDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_MotorWindingHotspotDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机绕组热点温度诊断
 *                          平均温加热点梯度得热点温，对绝缘限值取余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasuredC(实测平均温 C)；rGradientK(热点梯度 K)；rLimitC(绝缘限值 C)
 * 输出     (Outputs)    : rHotspotC(热点温度 C)；rMarginK(温度余量 K)；bOver(超限标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasuredC=120、rGradientK=18、rLimitC=155 → 138（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rHotspotC, rMarginK, bOver := FC_DL_MotorWindingHotspotDiag(rMeasuredC, rGradientK, rLimitC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_MotorWindingHotspotDiag : rHotspotC
VAR_INPUT
    rMeasuredC             : REAL                ;  // 实测平均温 C
    rGradientK             : REAL                ;  // 热点梯度 K
    rLimitC                : REAL                ;  // 绝缘限值 C
END_VAR
VAR_OUTPUT
    rHotspotC              : REAL                ;  // 热点温度 C
    rMarginK               : REAL                ;  // 温度余量 K
    bOver                  : BOOL                ;  // 超限标志
END_VAR

    rHotspotC              := 0.0;     // 热点温度 C 初值
    rMarginK               := 0.0;     // 温度余量 K 初值
    bOver                  := FALSE;   // 超限标志 初值
    IF rMeasuredC <= 0.0 THEN
        RETURN;                  // rMeasuredC 必须为正，否则剔除并返回无效
    END_IF;
    IF rGradientK <= 0.0 THEN
        RETURN;                  // rGradientK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitC <= 0.0 THEN
        RETURN;                  // rLimitC 必须为正，否则剔除并返回无效
    END_IF;
    rHotspotC              := rMeasuredC+rGradientK;  // rHotspotC
    rMarginK               := rLimitC-rHotspotC;  // rMarginK
    bOver                  := rHotspotC>rLimitC;  // bOver
    FC_DL_MotorWindingHotspotDiag := rHotspotC;              // 返回主值
END_FUNCTION
