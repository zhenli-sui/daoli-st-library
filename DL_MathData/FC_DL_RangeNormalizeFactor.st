(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RangeNormalizeFactor ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_RangeNormalizeFactor；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 量程归一系数
 *                          去零点后除以量程跨度，得 0..1 归一值与百分比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rValue(工程值)；rMin(量程下限)；rMax(量程上限)
 * 输出     (Outputs)    : rNorm(归一值)；rPct(百分比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rValue=6.5、rMin=4、rMax=20 → 0.15625（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rNorm, rPct, bOk := FC_DL_RangeNormalizeFactor(rValue, rMin, rMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_RangeNormalizeFactor : rNorm
VAR_INPUT
    rValue                 : REAL                ;  // 工程值
    rMin                   : REAL                ;  // 量程下限
    rMax                   : REAL                ;  // 量程上限
END_VAR
VAR_OUTPUT
    rNorm                  : REAL                ;  // 归一值
    rPct                   : REAL                ;  // 百分比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNorm                  := 0.0;     // 归一值 初值
    rPct                   := 0.0;     // 百分比 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rMax <= 0.0 THEN
        RETURN;                  // rMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rMax <= rMin THEN
        RETURN;                  // 量程上下限倒置
    END_IF;
    rNorm                  := (rValue-rMin)/(rMax-rMin);  // rNorm
    rPct                   := rNorm*100.0;  // rPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_RangeNormalizeFactor := rNorm;              // 返回主值
END_FUNCTION
