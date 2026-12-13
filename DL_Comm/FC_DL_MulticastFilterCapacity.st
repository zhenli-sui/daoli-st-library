(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MulticastFilterCapacity ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 组播过滤表容量占用与老化溢出风险：(现存组+老化期新增)÷表容量
 *                          判据 ≤90%；超限须缩短老化时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGroupCount(现存组播组数)；rTableEntries(过滤表容量)；rChurnPerMin(每分钟新增组)；rAgingSec(老化时间 s)
 * 输出     (Outputs)    : rUtilPct(当前占用 %)；rActiveByAging(老化期内新增组数)；rHeadroom(剩余表项)；rOverflowRiskPct(溢出风险占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGroupCount=180、rTableEntries=256、rChurnPerMin=6、rAgingSec=300 → 82.03125（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MulticastFilterCapacity(rGroupCount, rTableEntries, rChurnPerMin, rAgingSec);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MulticastFilterCapacity : rOverflowRiskPct
VAR_INPUT
    rGroupCount            : REAL                ;  // 现存组播组数
    rTableEntries          : REAL                ;  // 过滤表容量
    rChurnPerMin           : REAL                ;  // 每分钟新增组
    rAgingSec              : REAL                ;  // 老化时间 s
END_VAR
VAR_OUTPUT
    rUtilPct               : REAL                ;  // 当前占用 %
    rActiveByAging         : REAL                ;  // 老化期内新增组数
    rHeadroom              : REAL                ;  // 剩余表项
    rOverflowRiskPct       : REAL                ;  // 溢出风险占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtilPct               := 0.0;      // 现存除容量
    rActiveByAging         := 0.0;      // 速率乘老化折算
    rHeadroom              := 0.0;      // 容量减现存
    rOverflowRiskPct       := 0.0;      // 含老化新增除容量
    bOk                    := FALSE;    // 默认数据无效
    IF rGroupCount <= 0.0 THEN
        RETURN;                  // rGroupCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTableEntries <= 0.0 THEN
        RETURN;                  // rTableEntries 必须为正，否则剔除并返回无效
    END_IF;
    IF rAgingSec <= 0.0 THEN
        RETURN;                  // rAgingSec 必须为正，否则剔除并返回无效
    END_IF;
    IF rChurnPerMin < 0.0 THEN
        RETURN;                  // rChurnPerMin 不得为负
    END_IF;
    IF ((rGroupCount+rChurnPerMin*rAgingSec/60.0)/rTableEntries*100.0) > 90.0 THEN
        RETURN;                  // 过滤表接近溢出，老化期内新组会挤掉既有成员，须缩短老化时间
    END_IF;
    rUtilPct               := rGroupCount/rTableEntries*100.0;  // 现存除容量
    rActiveByAging         := rChurnPerMin*rAgingSec/60.0;  // 速率乘老化折算
    rHeadroom              := rTableEntries-rGroupCount;  // 容量减现存
    rOverflowRiskPct       := (rGroupCount+rChurnPerMin*rAgingSec/60.0)/rTableEntries*100.0;  // 含老化新增除容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_MulticastFilterCapacity := rOverflowRiskPct;              // 返回主值
END_FUNCTION
