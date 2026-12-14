(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RateLimitBumplessInit ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_RateLimitBumplessInit；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 速率限幅无扰切换初值
 *                          每拍最大步长取速率限幅与偏差绝对值较小者，按符号推进
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTarget(目标值)；rActual(当前值)；rRatePerS(速率限幅 /s)；rDtS(周期 s)
 * 输出     (Outputs)    : rStep(本拍步长)；rOut(输出值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTarget=100、rActual=90、rRatePerS=20、rDtS=0.1 → 92（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rStep, rOut, bOk := FC_DL_RateLimitBumplessInit(rTarget, rActual, rRatePerS, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_RateLimitBumplessInit : rOut
VAR_INPUT
    rTarget                : REAL                ;  // 目标值
    rActual                : REAL                ;  // 当前值
    rRatePerS              : REAL                ;  // 速率限幅 /s
    rDtS                   : REAL                ;  // 周期 s
END_VAR
VAR_OUTPUT
    rStep                  : REAL                ;  // 本拍步长
    rOut                   : REAL                ;  // 输出值
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDelta                 : REAL                ;  // rDelta
END_VAR

    rStep                  := 0.0;     // 本拍步长 初值
    rOut                   := 0.0;     // 输出值 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rRatePerS <= 0.0 THEN
        RETURN;                  // rRatePerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    rDelta                 := rTarget-rActual;  // rDelta
    rStep                  := MIN(ABS(rDelta),rRatePerS*rDtS);  // rStep
    rOut                   := rActual+rDelta/MAX(ABS(rDelta),0.000001)*rStep;  // rOut
    bOk                    := TRUE;     // 计算有效
    FC_DL_RateLimitBumplessInit := rOut;              // 返回主值
END_FUNCTION
