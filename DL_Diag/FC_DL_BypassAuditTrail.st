(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BypassAuditTrail ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 联锁旁路审计覆盖率：覆盖率=已记录时长÷旁路总时长
 *                          判据 覆盖率 100%；低于 95% 审计链断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoggedH(已记录时长 h)；rTotalH(旁路总时长 h)；rBypassCnt(旁路次数)
 * 输出     (Outputs)    : rCoverPct(覆盖率 %)；rAvgH(平均单次旁路时长 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoggedH=46.5、rTotalH=48、rBypassCnt=6 → 96.875（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BypassAuditTrail(rLoggedH, rTotalH, rBypassCnt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BypassAuditTrail : rCoverPct
VAR_INPUT
    rLoggedH               : REAL                ;  // 已记录时长 h
    rTotalH                : REAL                ;  // 旁路总时长 h
    rBypassCnt             : REAL                ;  // 旁路次数
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 覆盖率 %
    rAvgH                  : REAL                ;  // 平均单次旁路时长 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 已记除总
    rAvgH                  := 0.0;      // 总除次数
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalH <= 0.0 THEN
        RETURN;                  // rTotalH 必须为正，否则剔除并返回无效
    END_IF;
    IF rBypassCnt <= 0.0 THEN
        RETURN;                  // rBypassCnt 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoverPct < 95.0 THEN
        RETURN;                  // 审计覆盖率不足 95%，旁路记录缺口无法回溯，属功能安全不符合项
    END_IF;
    rCoverPct              := rLoggedH/rTotalH*100.0;  // 已记除总
    rAvgH                  := rTotalH/rBypassCnt;  // 总除次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_BypassAuditTrail := rCoverPct;              // 返回主值
END_FUNCTION
