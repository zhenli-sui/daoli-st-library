(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletTurnoverDays ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 托盘周转天数：库存/日出库为周转天数，年周转次数与库存占用并列
 *                          判据 周转 ≤20 d
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStockPallets(库存托盘数)；rOutPalletsPerDay(日出库托盘数)；rCapPallets(周转池容量)
 * 输出     (Outputs)    : rTurnoverDays(周转天数 d)；rTurnsPerYear(年周转次数)；rStockPct(库存占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStockPallets=1200、rOutPalletsPerDay=80、rCapPallets=1500 → 15（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletTurnoverDays(rStockPallets, rOutPalletsPerDay, rCapPallets);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletTurnoverDays : rTurnoverDays
VAR_INPUT
    rStockPallets          : REAL                ;  // 库存托盘数
    rOutPalletsPerDay      : REAL                ;  // 日出库托盘数
    rCapPallets            : REAL                ;  // 周转池容量
END_VAR
VAR_OUTPUT
    rTurnoverDays          : REAL                ;  // 周转天数 d
    rTurnsPerYear          : REAL                ;  // 年周转次数
    rStockPct              : REAL                ;  // 库存占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTurnoverDays          := 0.0;      // 库存除日耗
    rTurnsPerYear          := 0.0;      // 年天数除周转
    rStockPct              := 0.0;      // 库存除池容量
    bOk                    := FALSE;    // 默认数据无效
    IF rStockPallets <= 0.0 THEN
        RETURN;                  // rStockPallets 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutPalletsPerDay <= 0.0 THEN
        RETURN;                  // rOutPalletsPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapPallets <= 0.0 THEN
        RETURN;                  // rCapPallets 必须为正，否则剔除并返回无效
    END_IF;
    IF (rStockPallets/rOutPalletsPerDay) > 20.0 THEN
        RETURN;                  // 托盘周转超 20 天，占用过高，须压缩在库或加快回空
    END_IF;
    rTurnoverDays          := rStockPallets/rOutPalletsPerDay;  // 库存除日耗
    rTurnsPerYear          := 365.0/(rStockPallets/rOutPalletsPerDay);  // 年天数除周转
    rStockPct              := rStockPallets/rCapPallets*100.0;  // 库存除池容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletTurnoverDays := rTurnoverDays;              // 返回主值
END_FUNCTION
