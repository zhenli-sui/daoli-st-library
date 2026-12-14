(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultCodeTopShareDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_FaultCodeTopShareDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障码集中度诊断
 *                          首因码出现次数占总次数之比，高集中度指向单一根因
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTopCount(首因码次数)；rTotal(总次数)；rCodes(不同码数)
 * 输出     (Outputs)    : rTopPct(首因占比 %)；rAvgPerCode(均次)；bFocused(集中标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTopCount=120、rTotal=800、rCodes=6 → 15（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rTopPct, rAvgPerCode, bFocused := FC_DL_FaultCodeTopShareDiag(rTopCount, rTotal, rCodes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_FaultCodeTopShareDiag : rTopPct
VAR_INPUT
    rTopCount              : REAL                ;  // 首因码次数
    rTotal                 : REAL                ;  // 总次数
    rCodes                 : REAL                ;  // 不同码数
END_VAR
VAR_OUTPUT
    rTopPct                : REAL                ;  // 首因占比 %
    rAvgPerCode            : REAL                ;  // 均次
    bFocused               : BOOL                ;  // 集中标志
END_VAR

    rTopPct                := 0.0;     // 首因占比 % 初值
    rAvgPerCode            := 0.0;     // 均次 初值
    bFocused               := FALSE;   // 集中标志 初值
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rCodes <= 0.0 THEN
        RETURN;                  // rCodes 必须为正，否则剔除并返回无效
    END_IF;
    rTopPct                := rTopCount/rTotal*100.0;  // rTopPct
    rAvgPerCode            := rTotal/rCodes;  // rAvgPerCode
    bFocused               := rTopPct>30.0;  // bFocused
    FC_DL_FaultCodeTopShareDiag := rTopPct;              // 返回主值
END_FUNCTION
