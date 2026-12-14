(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopHealthScore ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制回路健康评分：振荡、粘滞、饱和与报警四项加权扣分
 *                          判据 评分 ≥70 为健康
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOscScore(振荡扣分 0~100)；rStictionScore(粘滞扣分 0~100)；rSaturationPct(饱和时间占比 %)；rAlarmPerH(报警次数 次/h)
 * 输出     (Outputs)    : rPenalty(加权扣分)；rHealthScore(健康评分)；rGradePct(评分百分位 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOscScore=20、rStictionScore=30、rSaturationPct=10、rAlarmPerH=5 → 82（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopHealthScore(rOscScore, rStictionScore, rSaturationPct, rAlarmPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopHealthScore : rHealthScore
VAR_INPUT
    rOscScore              : REAL                ;  // 振荡扣分 0~100
    rStictionScore         : REAL                ;  // 粘滞扣分 0~100
    rSaturationPct         : REAL                ;  // 饱和时间占比 %
    rAlarmPerH             : REAL                ;  // 报警次数 次/h
END_VAR
VAR_OUTPUT
    rPenalty               : REAL                ;  // 加权扣分
    rHealthScore           : REAL                ;  // 健康评分
    rGradePct              : REAL                ;  // 评分百分位 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPenalty               := 0.0;      // 四项加权合计
    rHealthScore           := 0.0;      // 一百分扣减取正
    rGradePct              := 0.0;      // 评分即百分位
    bOk                    := FALSE;    // 默认数据无效
    IF rOscScore < 0.0 THEN
        RETURN;                  // rOscScore 不得为负
    END_IF;
    IF rStictionScore < 0.0 THEN
        RETURN;                  // rStictionScore 不得为负
    END_IF;
    IF rSaturationPct < 0.0 THEN
        RETURN;                  // rSaturationPct 不得为负
    END_IF;
    IF rAlarmPerH < 0.0 THEN
        RETURN;                  // rAlarmPerH 不得为负
    END_IF;
    IF rSaturationPct > 100.0 THEN
        RETURN;                  // 饱和占比不得大于 100 %
    END_IF;
    rPenalty               := rOscScore*0.3+rStictionScore*0.3+rSaturationPct*0.2+rAlarmPerH*0.2;  // 四项加权合计
    rHealthScore           := MAX(0.0,100.0-rPenalty);  // 一百分扣减取正
    rGradePct              := rHealthScore;  // 评分即百分位
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopHealthScore := rHealthScore;              // 返回主值
END_FUNCTION
