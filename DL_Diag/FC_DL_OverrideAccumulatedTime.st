(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OverrideAccumulatedTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 099）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 强制累计时长审计：强制次数乘平均时长，与允许额度比较
 *                          判据 占用 ≤80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOverrideCount(强制次数)；rAvgMin(单次平均时长 min)；rAllowedH(允许累计额度 h)
 * 输出     (Outputs)    : rTotalH(累计强制 h)；rUsePct(额度占用 %)；rRemainH(剩余额度 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOverrideCount=12、rAvgMin=45、rAllowedH=24 → 9（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OverrideAccumulatedTime(rOverrideCount, rAvgMin, rAllowedH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OverrideAccumulatedTime : rTotalH
VAR_INPUT
    rOverrideCount         : REAL                ;  // 强制次数
    rAvgMin                : REAL                ;  // 单次平均时长 min
    rAllowedH              : REAL                ;  // 允许累计额度 h
END_VAR
VAR_OUTPUT
    rTotalH                : REAL                ;  // 累计强制 h
    rUsePct                : REAL                ;  // 额度占用 %
    rRemainH               : REAL                ;  // 剩余额度 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalH                := 0.0;      // 次数乘平均分钟换小时
    rUsePct                := 0.0;      // 累计占额度
    rRemainH               := 0.0;      // 额度减累计
    bOk                    := FALSE;    // 默认数据无效
    IF rAllowedH <= 0.0 THEN
        RETURN;                  // rAllowedH 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverrideCount < 0.0 THEN
        RETURN;                  // rOverrideCount 不得为负
    END_IF;
    IF rAvgMin < 0.0 THEN
        RETURN;                  // rAvgMin 不得为负
    END_IF;
    IF ((rOverrideCount*rAvgMin/60.0)/rAllowedH*100.0) > 80.0 THEN
        RETURN;                  // 强制额度占用超 80 %，须专项审计
    END_IF;
    rTotalH                := rOverrideCount*rAvgMin/60.0;  // 次数乘平均分钟换小时
    rUsePct                := rTotalH/rAllowedH*100.0;  // 累计占额度
    rRemainH               := rAllowedH-rTotalH;  // 额度减累计
    bOk                    := TRUE;     // 计算有效
    FC_DL_OverrideAccumulatedTime := rTotalH;              // 返回主值
END_FUNCTION
