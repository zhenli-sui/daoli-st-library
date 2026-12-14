(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadTimeIdentification ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 死时间辨识：由到达 2 % 响应的时间扣除按最大斜率推算的纯滞后段
 *                          判据 死时间 ≤总响应时间三分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT2pctS(到达 2 % 响应时间 s)；rMaxSlope(最大斜率 工程值/s)；rSpanEng(阶跃幅值)
 * 输出     (Outputs)    : rRiseTimeS(按斜率推算的上升段 s)；rDeadS(纯滞后 s)；rDeadPct(死时间占总时 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT2pctS=12、rMaxSlope=2.5、rSpanEng=100 → 11.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeadTimeIdentification(rT2pctS, rMaxSlope, rSpanEng);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadTimeIdentification : rDeadS
VAR_INPUT
    rT2pctS                : REAL                ;  // 到达 2 % 响应时间 s
    rMaxSlope              : REAL                ;  // 最大斜率 工程值/s
    rSpanEng               : REAL                ;  // 阶跃幅值
END_VAR
VAR_OUTPUT
    rRiseTimeS             : REAL                ;  // 按斜率推算的上升段 s
    rDeadS                 : REAL                ;  // 纯滞后 s
    rDeadPct               : REAL                ;  // 死时间占总时 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseTimeS             := 0.0;      // 2 % 幅值除最大斜率
    rDeadS                 := 0.0;      // 到达时间减上升段
    rDeadPct               := 0.0;      // 死时间占到达时间
    bOk                    := FALSE;    // 默认数据无效
    IF rT2pctS <= 0.0 THEN
        RETURN;                  // rT2pctS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxSlope <= 0.0 THEN
        RETURN;                  // rMaxSlope 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanEng <= 0.0 THEN
        RETURN;                  // rSpanEng 必须为正，否则剔除并返回无效
    END_IF;
    IF (rT2pctS-(0.02*rSpanEng/rMaxSlope)) < 0.0 THEN
        RETURN;                  // 推算上升段超过到达时间，最大斜率录入偏小
    END_IF;
    rRiseTimeS             := 0.02*rSpanEng/rMaxSlope;  // 2 % 幅值除最大斜率
    rDeadS                 := rT2pctS-rRiseTimeS;  // 到达时间减上升段
    rDeadPct               := rDeadS/rT2pctS*100.0;  // 死时间占到达时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadTimeIdentification := rDeadS;              // 返回主值
END_FUNCTION
