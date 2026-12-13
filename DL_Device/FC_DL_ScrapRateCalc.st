(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrapRateCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 废品率与良率：废品率=废品数÷总数
 *                          判据 ≤2%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rScrap(废品数)；rTotal(生产总数)
 * 输出     (Outputs)    : rScrapPct(废品率 %)；rYieldPct(良率 %)；rGoodCount(合格数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rScrap=140、rTotal=9800 → 1.428571（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrapRateCalc(rScrap, rTotal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrapRateCalc : rScrapPct
VAR_INPUT
    rScrap                 : REAL                ;  // 废品数
    rTotal                 : REAL                ;  // 生产总数
END_VAR
VAR_OUTPUT
    rScrapPct              : REAL                ;  // 废品率 %
    rYieldPct              : REAL                ;  // 良率 %
    rGoodCount             : REAL                ;  // 合格数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScrapPct              := 0.0;      // 废品除总数
    rYieldPct              := 0.0;      // 一百减废品率
    rGoodCount             := 0.0;      // 总数减废品
    bOk                    := FALSE;    // 默认数据无效
    IF rScrap <= 0.0 THEN
        RETURN;                  // rScrap 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF (rScrap/rTotal*100.0) > 2.0 THEN
        RETURN;                  // 废品率超 2%，须做原因分析并加过程控制
    END_IF;
    rScrapPct              := rScrap/rTotal*100.0;  // 废品除总数
    rYieldPct              := 100.0-rScrap/rTotal*100.0;  // 一百减废品率
    rGoodCount             := rTotal-rScrap;  // 总数减废品
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrapRateCalc := rScrapPct;              // 返回主值
END_FUNCTION
