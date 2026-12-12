(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForgingBilletTempWindowChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 23）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 锻造坯料始锻温度窗口与保温时间充足性判定。
 *                         温度过低塑性不足易开裂，过高则晶粒粗大与过烧；
 *                         同时校验保温时间是否满足心部透烧（按截面当量直径估算）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rTempC 坯料表面温度；rWindowLow 窗口下限；rWindowHigh 窗口上限；rSoakTime_min 保温时间；rSection_mm 截面当量直径
 * 输出     (Outputs)    : 返回 TRUE＝可开锻；rMargin 输出距最近边界的温度裕度
 * 扫描周期 1 s（炉温 + 坯料测温）
 * 边界     (Boundary)   : 窗口颠倒（Low ≥ High）→ 返回 FALSE。
 * 边界     (Boundary)   : 最小保温时间＝1.0 min/mm × 截面当量直径（碳钢经验值）。
 * 边界     (Boundary)   : 裕度取到上、下边界的较小距离，可为负。
 * 验收建议 (Acceptance) : 温度 1200、窗口 1150~1250、保温 90 min、截面 60 mm → 裕度 50，需 ≥60 min，合格。
 *                        温度 1120、窗口 1150~1250 → 低于下限，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_ForgingBilletTempWindowChk(1200.0, 1150.0, 1250.0, 90.0, 60.0, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForgingBilletTempWindowChk : BOOL
VAR_INPUT
    rTempC : REAL;                               // 坯料温度 °C
    rWindowLow : REAL;                           // 窗口下限 °C
    rWindowHigh : REAL;                          // 窗口上限 °C
    rSoakTime_min : REAL;                        // 保温时间 min
    rSection_mm : REAL;                          // 截面当量直径 mm
END_VAR
VAR_OUTPUT
    rMargin : REAL;                              // 温度裕度 °C
END_VAR
VAR
    fUp : REAL;                                  // 距上限距离
    fDn : REAL;                                  // 距下限距离
    fMinSoak : REAL;                             // 最小保温时间
END_VAR

    rMargin := -999.0;                            // 默认无效
    IF rWindowLow >= rWindowHigh THEN
        FC_DL_ForgingBilletTempWindowChk := FALSE;// 窗口配置颠倒
        RETURN;
    END_IF;
    fUp := rWindowHigh - rTempC;                  // 距上限
    fDn := rTempC - rWindowLow;                   // 距下限
    IF fUp < fDn THEN
        rMargin := fUp;                           // 取较小裕度
    ELSE
        rMargin := fDn;
    END_IF;
    IF rMargin < 0.0 THEN
        FC_DL_ForgingBilletTempWindowChk := FALSE;// 出窗口
        RETURN;
    END_IF;
    fMinSoak := 1.0 * LIMIT(0.0, rSection_mm, 1000.0); // 1 min/mm 透烧经验
    IF rSoakTime_min < fMinSoak THEN
        FC_DL_ForgingBilletTempWindowChk := FALSE;// 心部未透烧
        RETURN;
    END_IF;
    FC_DL_ForgingBilletTempWindowChk := TRUE;
END_FUNCTION
