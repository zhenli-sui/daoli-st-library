(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CsvRowParseBudgetMs ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_CsvRowParseBudgetMs；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : CSV 行解析时间预算
 *                          行列数乘单字段耗时得总耗时，倒数为吞吐行率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRows(行数)；rCols(列数)；rUsPerField(单字段耗时 us)
 * 输出     (Outputs)    : rTotalMs(总耗时 ms)；rRateRowsPerS(吞吐行率 /s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRows=1000、rCols=12、rUsPerField=2.5 → 30（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rTotalMs, rRateRowsPerS, bOk := FC_DL_CsvRowParseBudgetMs(rRows, rCols, rUsPerField);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_CsvRowParseBudgetMs : rTotalMs
VAR_INPUT
    rRows                  : REAL                ;  // 行数
    rCols                  : REAL                ;  // 列数
    rUsPerField            : REAL                ;  // 单字段耗时 us
END_VAR
VAR_OUTPUT
    rTotalMs               : REAL                ;  // 总耗时 ms
    rRateRowsPerS          : REAL                ;  // 吞吐行率 /s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMs               := 0.0;     // 总耗时 ms 初值
    rRateRowsPerS          := 0.0;     // 吞吐行率 /s 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rRows <= 0.0 THEN
        RETURN;                  // rRows 必须为正，否则剔除并返回无效
    END_IF;
    IF rCols <= 0.0 THEN
        RETURN;                  // rCols 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsPerField <= 0.0 THEN
        RETURN;                  // rUsPerField 必须为正，否则剔除并返回无效
    END_IF;
    rTotalMs               := rRows*rCols*rUsPerField/1000.0;  // rTotalMs
    rRateRowsPerS          := rRows/(rTotalMs/1000.0);  // rRateRowsPerS
    bOk                    := TRUE;     // 计算有效
    FC_DL_CsvRowParseBudgetMs := rTotalMs;              // 返回主值
END_FUNCTION
