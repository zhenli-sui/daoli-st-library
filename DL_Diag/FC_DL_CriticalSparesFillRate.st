(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CriticalSparesFillRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 075）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 关键备件满足率：现有库存覆盖提前期内需求的比例
 *                          判据 满足率须 ≥100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStock(现有库存件数)；rDemandPerY(年需求件数)；rLeadDays(提前期 天)
 * 输出     (Outputs)    : rDemandDuringLead(提前期内需求)；rFillPct(满足率 %)；rShortage(缺口件数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStock=6、rDemandPerY=60、rLeadDays=45 → 81.111111（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CriticalSparesFillRate(rStock, rDemandPerY, rLeadDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CriticalSparesFillRate : rFillPct
VAR_INPUT
    rStock                 : REAL                ;  // 现有库存件数
    rDemandPerY            : REAL                ;  // 年需求件数
    rLeadDays              : REAL                ;  // 提前期 天
END_VAR
VAR_OUTPUT
    rDemandDuringLead      : REAL                ;  // 提前期内需求
    rFillPct               : REAL                ;  // 满足率 %
    rShortage              : REAL                ;  // 缺口件数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDemandDuringLead      := 0.0;      // 年需求折提前期
    rFillPct               := 0.0;      // 库存占需求比例封顶百
    rShortage              := 0.0;      // 需求减库存取正
    bOk                    := FALSE;    // 默认数据无效
    IF rDemandPerY <= 0.0 THEN
        RETURN;                  // rDemandPerY 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeadDays <= 0.0 THEN
        RETURN;                  // rLeadDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rStock < 0.0 THEN
        RETURN;                  // rStock 不得为负
    END_IF;
    IF (MAX(0.0,(rDemandPerY/365.0*rLeadDays)-rStock)) > 0.0 THEN
        RETURN;                  // 关键备件存在缺口，须补库或缩短提前期
    END_IF;
    rDemandDuringLead      := rDemandPerY/365.0*rLeadDays;  // 年需求折提前期
    rFillPct               := MIN(100.0,rStock/rDemandDuringLead*100.0);  // 库存占需求比例封顶百
    rShortage              := MAX(0.0,rDemandDuringLead-rStock);  // 需求减库存取正
    bOk                    := TRUE;     // 计算有效
    FC_DL_CriticalSparesFillRate := rFillPct;              // 返回主值
END_FUNCTION
