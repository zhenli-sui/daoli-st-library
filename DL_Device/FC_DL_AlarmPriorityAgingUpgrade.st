(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmPriorityAgingUpgrade
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·优先级治理
 * 功能 (Function)       :
 *   长期未处置报警的优先级老化升级：P4 挂 24 h 升 P3、P3 挂 8 h 升 P2、P2 挂 4 h 升 P1。
 *   为什么要有这一条：优先级本应按后果定，但“没人管”本身会放大后果；不升级就永远沉在
 *   低优先级列表里。升级只改显示优先级，不改后果等级，两者必须分开存。
 *   P1 不再升级（已最高），只输出 bStarved 表示 P1 也积压，用于升级值班人力。
 *   升级步进只一级：一次跨两级会让画面突然堆满 P1，反而制造新的洪水。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；ISA-18.2 第 9.3/10.2 节（优先级与响应时限）、EEMUA 191 第 6.3 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : nPri 越界按 4 处理；升级只降数值一级；不改后果等级
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPri          : INT                      ｜ 当前显示优先级 1..4（1 最高）
// [IN  ] fPendingH     : REAL                     ｜ 已挂起小时数
// [OUT ] nPriOut       : INT                      ｜ 升级后优先级
// [OUT ] bUpgraded     : BOOL                     ｜ 本次发生升级
// [OUT ] bStarved      : BOOL                     ｜ P1 且仍超时未处置
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: P4>24h→P3；P3>8h→P2；P2>4h→P1；P1>4h 置 starved
// 调用示例 / usage:
//   bOk := FC_DL_AlarmPriorityAgingUpgrade(nPri := 3, fPendingH := 9.5,
//            nPriOut => nO, bUpgraded => bU, bStarved => bS, bOk => bV);
//   // P3 挂 9.5 h > 8 h → 升为 P2；若再挂 4 h 则升 P1
// 扫描周期 / scan:  每 6 min 巡检一次；纯函数，输入为当前挂起时长
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmPriorityAgingUpgrade : BOOL
VAR_INPUT
    nPri           : INT;
    fPendingH      : REAL;
END_VAR
VAR_OUTPUT
    nPriOut        : INT;
    bUpgraded      : BOOL;
    bStarved       : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; nPriOut := 4; bUpgraded := FALSE; bStarved := FALSE;
IF (fPendingH < 0.0) OR (fPendingH > 10000.0) THEN
    FC_DL_AlarmPriorityAgingUpgrade := FALSE;
    RETURN;
END_IF;

nPriOut := nPri;
IF (nPri < 1) OR (nPri > 4) THEN
    nPriOut := 4;
END_IF;

CASE nPriOut OF
    4:
        IF fPendingH > 24.0 THEN
            nPriOut := 3;
            bUpgraded := TRUE;
        END_IF;
    3:
        IF fPendingH > 8.0 THEN
            nPriOut := 2;
            bUpgraded := TRUE;
        END_IF;
    2:
        IF fPendingH > 4.0 THEN
            nPriOut := 1;
            bUpgraded := TRUE;
        END_IF;
    1:
        IF fPendingH > 4.0 THEN
            bStarved := TRUE;
        END_IF;
    ELSE
        nPriOut := 4;
END_CASE;

bOk := TRUE;
FC_DL_AlarmPriorityAgingUpgrade := bOk;
END_FUNCTION
