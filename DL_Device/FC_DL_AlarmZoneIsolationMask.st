(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmZoneIsolationMask
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·隔离掩码
 * 功能 (Function)       :
 *   分区隔离掩码校验：隔离请求与安全区掩码按位与，命中安全位则拒绝整条隔离请求。
 *   为什么整条拒绝而不是剔除安全位后放行：剔除后放行会让操作员以为“该区已隔离”，
 *   实际安全报警仍在，下次真报警时操作员会忽略——这比不隔离更危险。
 *   安全位定义由安全评估给出（哪些报警参与联锁），本件只做位运算与判定，不做安全评估。
 *   输出 nBlockedSafety 是被拦下的安全位数，用于审计“有人试图隔离安全报警”。
 *   掩码宽度按 16 位（一个 WORD），够覆盖单条产线的分区数；跨线隔离由上层组合。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISA-18.2 第 11.4 节（旁路与抑制的授权）、IEC 61511 第 11.3 节、GB/T 21109.1 第 11.3 节、GB/T 20438（功能安全）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；掩码 >0xFFFF 返回 FALSE；命中安全位整条拒绝
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nZoneMask     : INT                      ｜ 本次隔离申请覆盖的分区位（bit0..15）
// [IN  ] nSafetyMask   : INT                      ｜ 安全关键分区位（由安全评估给定）
// [IN  ] nActiveMask   : INT                      ｜ 当前已生效的隔离位
// [OUT ] nEffectiveMask : INT                      ｜ 批准生效的隔离位（被拒时为 0）
// [OUT ] nBlockedSafety : INT                      ｜ 被拦下的安全位数
// [OUT ] bUnsafeIsolation : BOOL                     ｜ 申请覆盖了安全位
// [OUT ] bAllowed      : BOOL                     ｜ 整条隔离被批准
// 计算口径 / formula: hit = zone AND safety；allowed = (hit = 0)；effective = zone AND NOT safety
// 调用示例 / usage:
//   bOk := FC_DL_AlarmZoneIsolationMask(nZoneMask := 16#00FF, nSafetyMask := 16#000F,
//            nActiveMask := 16#0000, nEffectiveMask => nEff, nBlockedSafety => nBlk,
//            bUnsafeIsolation => bUnsafe, bAllowed => bAllow);
//   // 申请 0x00FF 覆盖 0x000F 中的 4 个安全位 → 整条拒绝，nEffectiveMask = 0
//   // 若按“剔除安全位”放行，会得到 0x00F0，操作员误以为 0~3 区也已隔离
// 扫描周期 / scan:  隔离请求时调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmZoneIsolationMask : BOOL
VAR_INPUT
    nZoneMask      : INT;
    nSafetyMask    : INT;
    nActiveMask    : INT;
END_VAR
VAR_OUTPUT
    nEffectiveMask : INT;
    nBlockedSafety : INT;
    bUnsafeIsolation : BOOL;
    bAllowed       : BOOL;
END_VAR
VAR
    nHit           : INT;
    nCnt           : INT;
    i              : INT;
    nV             : INT;
END_VAR
FC_DL_AlarmZoneIsolationMask := FALSE;
nEffectiveMask := 0; nBlockedSafety := 0; bUnsafeIsolation := FALSE; bAllowed := FALSE;

// 段 1｜输入域：16 位掩码
IF (nZoneMask < 0) OR (nZoneMask > 65535) THEN
    RETURN;
END_IF;
IF (nSafetyMask < 0) OR (nSafetyMask > 65535) THEN
    RETURN;
END_IF;
IF (nActiveMask < 0) OR (nActiveMask > 65535) THEN
    RETURN;
END_IF;

// 段 2｜命中安全位计数
nHit := nZoneMask AND nSafetyMask;
nCnt := 0;
nV := nHit;
FOR i := 0 TO 15 DO
    IF (nV AND 1) = 1 THEN
        nCnt := nCnt + 1;
    END_IF;
    nV := nV / 2;      // 整数除 2 代替 SHR：SHR 只接受位类型，INT 会报 E062
END_FOR;
nBlockedSafety := nCnt;

// 段 3｜命中即整条拒绝：不剔除后放行，避免“以为隔离了”的错觉
IF nHit <> 0 THEN
    bUnsafeIsolation := TRUE;
    nEffectiveMask := 0;
    FC_DL_AlarmZoneIsolationMask := TRUE;
    RETURN;
END_IF;

// 段 4｜批准：生效位 = 申请位（安全位已保证不命中）
nEffectiveMask := nZoneMask;
bAllowed := TRUE;
FC_DL_AlarmZoneIsolationMask := TRUE;
END_FUNCTION
