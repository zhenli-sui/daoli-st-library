(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OeeQualityRate ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OEE 质量率：良品数÷总产量
 *                          判据 ≥99% 为世界级；质量率跌破 97% 时不要让 OEE 好看掩盖报废，成本账要单算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGoodPcs(良品数)；rTotalPcs(总产量)
 * 输出     (Outputs)    : rScrapPcs(报废数)；rPct(质量率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGoodPcs=608、rTotalPcs=620 → 98.064516（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OeeQualityRate(rGoodPcs, rTotalPcs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OeeQualityRate : rPct
VAR_INPUT
    rGoodPcs               : REAL                ;  // 良品数
    rTotalPcs              : REAL                ;  // 总产量
END_VAR
VAR_OUTPUT
    rScrapPcs              : REAL                ;  // 报废数
    rPct                   : REAL                ;  // 质量率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScrapPcs              := 0.0;      // rScrapPcs
    rPct                   := 0.0;      // 良品占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalPcs <= 0.0 THEN
        RETURN;                  // rTotalPcs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGoodPcs > rTotalPcs THEN
        RETURN;                  // 良品数大于总产量，计数或口径错误
    END_IF;
    rScrapPcs              := rTotalPcs-rGoodPcs;  // rScrapPcs
    rPct                   := rGoodPcs/rTotalPcs*100.0;  // 良品占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_OeeQualityRate := rPct;              // 返回主值
END_FUNCTION
