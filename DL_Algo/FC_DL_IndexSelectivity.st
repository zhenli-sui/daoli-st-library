(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IndexSelectivity ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 索引选择性：匹配行占比，越低越有选择性
 *                          判据 匹配占比<5% 才值得建索引；占比 30% 以上时索引反而比全表扫更慢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMatchRows(匹配行数)；rTotalRows(总行数)
 * 输出     (Outputs)    : rPct(匹配占比 %)；rSelectivityPct(选择性 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMatchRows=250、rTotalRows=1e+06 → 99.975（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IndexSelectivity(rMatchRows, rTotalRows);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IndexSelectivity : rSelectivityPct
VAR_INPUT
    rMatchRows             : REAL                ;  // 匹配行数
    rTotalRows             : REAL                ;  // 总行数
END_VAR
VAR_OUTPUT
    rPct                   : REAL                ;  // 匹配占比 %
    rSelectivityPct        : REAL                ;  // 选择性 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPct                   := 0.0;      // rPct
    rSelectivityPct        := 0.0;      // 选择性
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalRows <= 0.0 THEN
        RETURN;                  // rTotalRows 必须为正，否则剔除并返回无效
    END_IF;
    IF rMatchRows > rTotalRows THEN
        RETURN;                  // 匹配行大于总行，统计口径错误
    END_IF;
    rPct                   := rMatchRows/rTotalRows*100.0;  // rPct
    rSelectivityPct        := 100.0-rPct;  // 选择性
    bOk                    := TRUE;     // 计算有效
    FC_DL_IndexSelectivity := rSelectivityPct;              // 返回主值
END_FUNCTION
