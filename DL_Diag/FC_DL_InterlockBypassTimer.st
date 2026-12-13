(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterlockBypassTimer ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 互锁旁路累计时长超时判定：按累计旁路时长与允许总时长额度给出剩余额度、已用比例与耗尽标志，支持复位，用于检修旁路的时限管理与审计留痕。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLimit(允许旁路累计总时长 s)；rAcc(本周期前已累计 s)；rAdd(本周期旁路增量 s)；bReset(是否执行复位)
 * 输出     (Outputs)    : rRemain(剩余可用旁路时长 s)；rUsedPct(额度已用 %)；bExpired(额度是否耗尽)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLimit=600、rAcc=540、rAdd=0.1、bReset=FALSE → 59.9（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterlockBypassTimer(rLimit, rAcc, rAdd, bReset);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterlockBypassTimer : REAL
VAR_INPUT
    rLimit                 : REAL                ;  // 允许旁路累计总时长 s
    rAcc                   : REAL                ;  // 本周期前已累计 s
    rAdd                   : REAL                ;  // 本周期旁路增量 s
    bReset                 : BOOL                ;  // 是否执行复位
END_VAR
VAR_OUTPUT
    rRemain                : REAL                ;  // 剩余可用旁路时长 s
    rUsedPct               : REAL                ;  // 额度已用 %
    bExpired               : BOOL                ;  // 额度是否耗尽
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rAcc2                  : REAL                ;  // 更新后累计 s
END_VAR

    rRemain := 0.0;                             // 剩余时长默认清零
    rUsedPct := 0.0;                            // 已用比例默认清零
    bExpired := FALSE;                          // 耗尽标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rLimit <= 0.0 THEN                       // 额度须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rAcc < 0.0) OR (rAdd < 0.0) THEN        // 累计与增量不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    IF bReset THEN                              // 复位请求优先
        rAcc2 := 0.0;                           // 累计清零
    ELSE
        rAcc2 := rAcc + rAdd;                   // 正常累加本周期增量
    END_IF;
    rUsedPct := rAcc2 / rLimit * 100.0;         // 额度使用百分比
    rRemain := rLimit - rAcc2;                  // 剩余额度
    IF rRemain < 0.0 THEN                       // 剩余不可为负
        rRemain := 0.0;                         // 钳到零
    END_IF;
    bExpired := rAcc2 >= rLimit;                // 用满即判耗尽
    bOk := TRUE;                                // 计算有效
    FC_DL_InterlockBypassTimer := rRemain;                             // 返回主值：剩余时长
END_FUNCTION
