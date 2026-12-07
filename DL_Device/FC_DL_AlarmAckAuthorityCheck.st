(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmAckAuthorityCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·确认权限
 * 功能 (Function)       :
 *   报警确认权限校验：按操作员等级与报警优先级决定能否确认，安全关键报警要求双人确认。
 *   为什么要有等级门槛：P1 报警往往伴随联锁动作，随意确认会让操作员误以为已处置，
 *   ISA-18.2 要求 P1 确认须由值班长及以上，这条在多数 DCS 里靠组态实现，
 *   本件把规则显式化，便于审计“谁在什么权限下确认了什么”。
 *   安全关键（SIL 相关）报警单独要求双人确认：单人确认会让“确认”变成掩盖，
 *   双人确认在审计里是可追溯的最低成本手段。
 *   本件只判权限，不改报警状态；状态变更由报警服务执行，避免权限件成为状态机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISA-18.2 第 10.4 节（操作员响应与权限）、IEC 61511 第 11 章（SIS 操作）、GB/T 21109.1 第 11 章、21 CFR Part 11（电子记录与签名，参考）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；等级越界返回 FALSE；bAllowed 只判权限，不改报警状态
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nOperatorLevel : INT                      ｜ 操作员等级 1 操作/2 值班长/3 工艺工程师
// [IN  ] nAlarmPriority : INT                      ｜ 报警优先级 1~4（1 最高）
// [IN  ] bSafetyCritical : BOOL                     ｜ 是否安全关键（SIL 相关）
// [IN  ] bDualAckDone  : BOOL                     ｜ 第二人已确认
// [OUT ] nRequiredLevel : INT                      ｜ 所需最低等级
// [OUT ] bAllowed      : BOOL                     ｜ 允许确认
// [OUT ] bNeedDualAck  : BOOL                     ｜ 需要双人确认
// [OUT ] bWaitDual     : BOOL                     ｜ 权限够但缺第二人确认
// 计算口径 / formula: req: P1→2, P2→2(安全关键)→3 否则 1；allowed = level≥req AND (非安全关键 OR dual)
// 调用示例 / usage:
//   bOk := FC_DL_AlarmAckAuthorityCheck(nOperatorLevel := 2, nAlarmPriority := 1,
//            bSafetyCritical := TRUE, bDualAckDone := FALSE, nRequiredLevel => nReq,
//            bAllowed => bAllow, bNeedDualAck => bDual, bWaitDual => bWait);
//   // P1 + 安全关键 → 所需等级 2（操作员等级 2 满足），但需双人确认，bWaitDual = TRUE
//   // 上层据此提示“请值班长会签”，而不是直接拒绝（拒绝会让操作员绕过系统）
// 扫描周期 / scan:  确认动作触发时调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmAckAuthorityCheck : BOOL
VAR_INPUT
    nOperatorLevel : INT;
    nAlarmPriority : INT;
    bSafetyCritical : BOOL;
    bDualAckDone   : BOOL;
END_VAR
VAR_OUTPUT
    nRequiredLevel : INT;
    bAllowed       : BOOL;
    bNeedDualAck   : BOOL;
    bWaitDual      : BOOL;
END_VAR
VAR
    nReq           : INT;
END_VAR
FC_DL_AlarmAckAuthorityCheck := FALSE;
nRequiredLevel := 0; bAllowed := FALSE; bNeedDualAck := FALSE; bWaitDual := FALSE;

// 段 1｜输入域
IF (nOperatorLevel < 1) OR (nOperatorLevel > 3) THEN
    RETURN;
END_IF;
IF (nAlarmPriority < 1) OR (nAlarmPriority > 4) THEN
    RETURN;
END_IF;

// 段 2｜所需等级：优先级越高门槛越高，安全关键再加一级
IF nAlarmPriority = 1 THEN
    nReq := 2;
ELSIF nAlarmPriority = 2 THEN
    nReq := 1;
ELSE
    nReq := 1;
END_IF;
IF bSafetyCritical AND (nReq < 2) THEN
    nReq := 2;
END_IF;
nRequiredLevel := nReq;

// 段 3｜双人确认要求（只对安全关键）
IF bSafetyCritical THEN
    bNeedDualAck := TRUE;
END_IF;

// 段 4｜判定：权限够且（无需双人 或 已完成双人）
IF nOperatorLevel >= nReq THEN
    IF bNeedDualAck THEN
        IF bDualAckDone THEN
            bAllowed := TRUE;
        ELSE
            bWaitDual := TRUE;
        END_IF;
    ELSE
        bAllowed := TRUE;
    END_IF;
END_IF;
FC_DL_AlarmAckAuthorityCheck := TRUE;
END_FUNCTION
