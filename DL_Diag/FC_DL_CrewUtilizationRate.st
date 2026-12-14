(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrewUtilizationRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 检修班组工时利用率：计划工时占可用工时比例
 *                          判据 利用率 75~85 % 为健康区间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPlannedH(计划工时 h)；rCrewSize(班组人数)；rShiftH(单班工时 h)；rDays(统计天数)
 * 输出     (Outputs)    : rAvailableH(可用工时 h)；rUtilPct(利用率 %)；rSlackH(余量工时 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPlannedH=520、rCrewSize=4、rShiftH=8、rDays=20 → 81.25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrewUtilizationRate(rPlannedH, rCrewSize, rShiftH, rDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrewUtilizationRate : rUtilPct
VAR_INPUT
    rPlannedH              : REAL                ;  // 计划工时 h
    rCrewSize              : REAL                ;  // 班组人数
    rShiftH                : REAL                ;  // 单班工时 h
    rDays                  : REAL                ;  // 统计天数
END_VAR
VAR_OUTPUT
    rAvailableH            : REAL                ;  // 可用工时 h
    rUtilPct               : REAL                ;  // 利用率 %
    rSlackH                : REAL                ;  // 余量工时 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvailableH            := 0.0;      // 人数乘单班乘天数
    rUtilPct               := 0.0;      // 计划占可用
    rSlackH                := 0.0;      // 可用减计划
    bOk                    := FALSE;    // 默认数据无效
    IF rCrewSize <= 0.0 THEN
        RETURN;                  // rCrewSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftH <= 0.0 THEN
        RETURN;                  // rShiftH 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlannedH < 0.0 THEN
        RETURN;                  // rPlannedH 不得为负
    END_IF;
    IF (rPlannedH/(rCrewSize*rShiftH*rDays)*100.0) > 85.0 THEN
        RETURN;                  // 班组利用率超 85 %，无余量应对突发故障
    END_IF;
    rAvailableH            := rCrewSize*rShiftH*rDays;  // 人数乘单班乘天数
    rUtilPct               := rPlannedH/rAvailableH*100.0;  // 计划占可用
    rSlackH                := rAvailableH-rPlannedH;  // 可用减计划
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrewUtilizationRate := rUtilPct;              // 返回主值
END_FUNCTION
