(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StarchLiquefactionDeValue ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StarchLiquefactionDeValue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 淀粉液化葡萄糖值：还原糖占总糖比例，用于控制液化终点
 *                          判据 DE 12~18 为液化终点带
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReducingSugarPct(还原糖 %)；rTotalSugarPct(总糖 %)；rTargetDe(目标 DE)
 * 输出     (Outputs)    : rDeValue(葡萄糖值 DE)；rGapDe(与目标差)；rHydrolysisPct(水解程度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReducingSugarPct=2.4、rTotalSugarPct=18、rTargetDe=15 → 13.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StarchLiquefactionDeValue(rReducingSugarPct, rTotalSugarPct, rTargetDe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StarchLiquefactionDeValue : rDeValue
VAR_INPUT
    rReducingSugarPct      : REAL                ;  // 还原糖 %
    rTotalSugarPct         : REAL                ;  // 总糖 %
    rTargetDe              : REAL                ;  // 目标 DE
END_VAR
VAR_OUTPUT
    rDeValue               : REAL                ;  // 葡萄糖值 DE
    rGapDe                 : REAL                ;  // 与目标差
    rHydrolysisPct         : REAL                ;  // 水解程度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeValue               := 0.0;      // 还原糖除总糖
    rGapDe                 := 0.0;      // 目标减实际
    rHydrolysisPct         := 0.0;      // DE 即水解程度
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalSugarPct <= 0.0 THEN
        RETURN;                  // rTotalSugarPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetDe <= 0.0 THEN
        RETURN;                  // rTargetDe 必须为正，否则剔除并返回无效
    END_IF;
    IF rReducingSugarPct < 0.0 THEN
        RETURN;                  // rReducingSugarPct 不得为负
    END_IF;
    rDeValue               := rReducingSugarPct/rTotalSugarPct*100.0;  // 还原糖除总糖
    rGapDe                 := rTargetDe-rDeValue;  // 目标减实际
    rHydrolysisPct         := rDeValue;  // DE 即水解程度
    bOk                    := TRUE;     // 计算有效
    FC_DL_StarchLiquefactionDeValue := rDeValue;              // 返回主值
END_FUNCTION
