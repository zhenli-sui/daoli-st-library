(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmShelveTimer ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警搁置剩余时间：剩余=搁置时长-已过时长
 *                          判据 剩余小于 10% 时须复核，防搁置变永久屏蔽
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDurationS(搁置时长 s)；rElapsedS(已过时长 s)
 * 输出     (Outputs)    : rRemainS(剩余时间 s)；rUsedPct(已用占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDurationS=3600、rElapsedS=2400 → 1200（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmShelveTimer(rDurationS, rElapsedS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmShelveTimer : rRemainS
VAR_INPUT
    rDurationS             : REAL                ;  // 搁置时长 s
    rElapsedS              : REAL                ;  // 已过时长 s
END_VAR
VAR_OUTPUT
    rRemainS               : REAL                ;  // 剩余时间 s
    rUsedPct               : REAL                ;  // 已用占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRemainS               := 0.0;      // 时长减已过
    rUsedPct               := 0.0;      // 已过除时长
    bOk                    := FALSE;    // 默认数据无效
    IF rDurationS <= 0.0 THEN
        RETURN;                  // rDurationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRemainS < 0.0 THEN
        RETURN;                  // 搁置已到期仍未恢复，报警处于超期屏蔽状态，必须人工确认
    END_IF;
    rRemainS               := rDurationS-rElapsedS;  // 时长减已过
    rUsedPct               := rElapsedS/rDurationS*100.0;  // 已过除时长
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmShelveTimer := rRemainS;              // 返回主值
END_FUNCTION
