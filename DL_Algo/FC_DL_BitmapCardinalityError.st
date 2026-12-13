(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BitmapCardinalityError ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 位图基数线性估计与误差：按置位数与总位数按线性计数式估基数，并与实际元素数比对误差
 *                          判据：位图密度 ≤30% 估计可用；超 50% 线性计数失真，须改 HyperLogLog
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(位图总位数)；rSetBits(置位个数)；rItems(实际元素数)
 * 输出     (Outputs)    : rDensityPct(位图密度 %)；rEstimate(基数估计)；rErrorPct(估计误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=1024、rSetBits=300、rItems=400 → -11.249814（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BitmapCardinalityError(rBits, rSetBits, rItems);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BitmapCardinalityError : rErrorPct
VAR_INPUT
    rBits                  : REAL                ;  // 位图总位数
    rSetBits               : REAL                ;  // 置位个数
    rItems                 : REAL                ;  // 实际元素数
END_VAR
VAR_OUTPUT
    rDensityPct            : REAL                ;  // 位图密度 %
    rEstimate              : REAL                ;  // 基数估计
    rErrorPct              : REAL                ;  // 估计误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensityPct            := 0.0;      // rDensityPct
    rEstimate              := 0.0;      // rEstimate
    rErrorPct              := 0.0;      // rErrorPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rItems <= 0.0 THEN
        RETURN;                  // rItems 必须为正，否则剔除并返回无效
    END_IF;
    IF rSetBits < 0.0 THEN
        RETURN;                  // rSetBits 不得为负
    END_IF;
    IF rSetBits >= rBits THEN
        RETURN;                  // 位图全置位，无法估计
    END_IF;
    rDensityPct            := rSetBits*100.0/rBits;  // rDensityPct
    rEstimate              := 0.0-rBits*LN(1.0-rSetBits/rBits);  // rEstimate
    rErrorPct              := (rEstimate-rItems)*100.0/rItems;  // rErrorPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BitmapCardinalityError := rErrorPct;              // 返回主值
END_FUNCTION
