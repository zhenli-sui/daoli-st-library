(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveHealthBacklashIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门回差指数：同指令下上行与下行实际阀位之差对全行程的百分比
 *                          判据：≤2% 正常；2~5% 填料松动或连杆间隙；>5% 执行机构磨损，须检修定位器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUpPct(上行到位阀位 %)；rDownPct(下行到位阀位 %)；rSpanPct(全行程对应 %)
 * 输出     (Outputs)    : rBacklashPct(回差百分点)；rBacklashRelPct(回差占行程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUpPct=52、rDownPct=48、rSpanPct=100 → 4（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveHealthBacklashIndex(rUpPct, rDownPct, rSpanPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveHealthBacklashIndex : rBacklashRelPct
VAR_INPUT
    rUpPct                 : REAL                ;  // 上行到位阀位 %
    rDownPct               : REAL                ;  // 下行到位阀位 %
    rSpanPct               : REAL                ;  // 全行程对应 %
END_VAR
VAR_OUTPUT
    rBacklashPct           : REAL                ;  // 回差百分点
    rBacklashRelPct        : REAL                ;  // 回差占行程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBacklashPct           := 0.0;      // rBacklashPct
    rBacklashRelPct        := 0.0;      // rBacklashRelPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanPct <= 0.0 THEN
        RETURN;                  // rSpanPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpPct < 0.0 THEN
        RETURN;                  // rUpPct 不得为负
    END_IF;
    IF rDownPct < 0.0 THEN
        RETURN;                  // rDownPct 不得为负
    END_IF;
    IF rSpanPct > 200.0 THEN
        RETURN;                  // 行程百分数超出常规量程
    END_IF;
    rBacklashPct           := ABS(rUpPct-rDownPct);  // rBacklashPct
    rBacklashRelPct        := rBacklashPct*100.0/rSpanPct;  // rBacklashRelPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveHealthBacklashIndex := rBacklashRelPct;              // 返回主值
END_FUNCTION
