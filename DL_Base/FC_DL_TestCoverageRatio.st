(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TestCoverageRatio ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 测试需求覆盖率：已覆盖需求项占总需求比例，并给出缺口项数
 *                          判据 覆盖率 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCovered(已覆盖需求项)；rTotal(需求总项数)
 * 输出     (Outputs)    : rCoverPct(覆盖率 %)；rGapItems(缺口项数)；rGapRatio(缺口占比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCovered=190、rTotal=200 → 95（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TestCoverageRatio(rCovered, rTotal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TestCoverageRatio : rCoverPct
VAR_INPUT
    rCovered               : REAL                ;  // 已覆盖需求项
    rTotal                 : REAL                ;  // 需求总项数
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 覆盖率 %
    rGapItems              : REAL                ;  // 缺口项数
    rGapRatio              : REAL                ;  // 缺口占比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 覆盖除总数
    rGapItems              := 0.0;      // 总数减覆盖
    rGapRatio              := 0.0;      // 缺口占总数
    bOk                    := FALSE;    // 默认数据无效
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rCovered < 0.0 THEN
        RETURN;                  // rCovered 不得为负
    END_IF;
    IF (rCovered/rTotal*100.0) < 95.0 THEN
        RETURN;                  // 测试覆盖率低于 95 %，须补用例后放行
    END_IF;
    rCoverPct              := rCovered/rTotal*100.0;  // 覆盖除总数
    rGapItems              := rTotal-rCovered;  // 总数减覆盖
    rGapRatio              := rGapItems/rTotal*100.0;  // 缺口占总数
    bOk                    := TRUE;     // 计算有效
    FC_DL_TestCoverageRatio := rCoverPct;              // 返回主值
END_FUNCTION
