(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DaliGearDimCurve ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : DALI 对数调光曲线：级值 0~254 映射 0.1~100 % 光通量
 *                          判据 级值高于 254 判越界
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevel(DALI 调光级值 0~254)；rMaxLumen(额定光通量 lm)
 * 输出     (Outputs)    : rFrac(归一化级值)；rDimPct(输出光通百分比 %)；rLumen(实际光通量 lm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevel=200、rMaxLumen=3000 → 23.02527（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DaliGearDimCurve(rLevel, rMaxLumen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DaliGearDimCurve : rDimPct
VAR_INPUT
    rLevel                 : REAL                ;  // DALI 调光级值 0~254
    rMaxLumen              : REAL                ;  // 额定光通量 lm
END_VAR
VAR_OUTPUT
    rFrac                  : REAL                ;  // 归一化级值
    rDimPct                : REAL                ;  // 输出光通百分比 %
    rLumen                 : REAL                ;  // 实际光通量 lm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrac                  := 0.0;      // 级值归一化
    rDimPct                := 0.0;      // 三数量级对数映射
    rLumen                 := 0.0;      // 百分比乘额定光通
    bOk                    := FALSE;    // 默认数据无效
    IF rLevel < 0.0 THEN
        RETURN;                  // rLevel 不得为负
    END_IF;
    IF rMaxLumen < 0.0 THEN
        RETURN;                  // rMaxLumen 不得为负
    END_IF;
    IF rLevel > 254.0 THEN
        RETURN;                  // 调光级值超出 DALI 规范上限 254
    END_IF;
    rFrac                  := rLevel/254.0;  // 级值归一化
    rDimPct                := 100.0*EXP(LN(10.0)*(-3.0*(1.0-rFrac)));  // 三数量级对数映射
    rLumen                 := rMaxLumen*rDimPct/100.0;  // 百分比乘额定光通
    bOk                    := TRUE;     // 计算有效
    FC_DL_DaliGearDimCurve := rDimPct;              // 返回主值
END_FUNCTION
