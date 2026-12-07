(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PortSpreaderTwistLockSeq
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（吊具旋锁时序）
 * 功能 (Function)       :
 *   吊具四角旋锁开闭时序联锁：必须"四角全开到位"才允许起升，"四角全闭到位"才允许脱开；
 *   中间态（部分到位）是最危险的状态——现场事故多数不是漏锁，而是"三锁一开"被判成已锁。
 * 溯源 (Origin)         : 道莅自研 · 依据 <集装箱吊具安全操作规程> 第 4 节旋锁联锁 与 GB/T 3811 起重机安全规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 输入为四角到位开关与起升/脱开指令；输出开闭许可与超时计时
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   bLockFL/FR/RL/RR   四角旋锁"已闭"到位信号
//   bOpenFL/FR/RL/RR   四角旋锁"已开"到位信号
//   bCmdLift           外部允许起升指令
//   bCmdRelease        外部允许脱开（放箱后）指令
//   rTimeoutS          单次动作超时 [s]
//   rDtS               周期 [s]
// 计算口径 / formula:
//   全闭 = AND(四角闭到位)；全开 = AND(四角开到位)
//   中间态 = 既非全闭也非全开 → 立即禁起升、禁脱开，并计时
//   超时 → 判机械卡滞，锁存至 bReset
// 调用示例 / usage:
//   fbLock( bCmdLift := bWantLift, bCmdRelease := bWantRel, rTimeoutS := 8.0, rDtS := 0.05 );
//   bMayLift := fbLock.bLiftAllow;   bMayRelease := fbLock.bReleaseAllow;
// 扫描周期 / 每 50 ms
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PortSpreaderTwistLockSeq
VAR_INPUT
    bLockFL    : BOOL;
    bLockFR    : BOOL;
    bLockRL    : BOOL;
    bLockRR    : BOOL;
    bOpenFL    : BOOL;
    bOpenFR    : BOOL;
    bOpenRL    : BOOL;
    bOpenRR    : BOOL;
    bCmdLift   : BOOL;
    bCmdRelease: BOOL;
    bReset     : BOOL;
    rTimeoutS  : REAL;
    rDtS       : REAL;
END_VAR
VAR_OUTPUT
    bLiftAllow   : BOOL;  // TRUE = 允许起升
    bReleaseAllow: BOOL;  // TRUE = 允许脱开
    nLockCount   : INT;   // 已闭角数 0~4
    rMidStateS   : REAL;  // 中间态持续 [s]
    bStuckLatch  : BOOL;  // 超时锁存
END_VAR
VAR CONSTANT
    DL_4    : INT  := 4;
    DL_ZERO : REAL := 0.0001;
END_VAR

// 段 1｜四角计数
nLockCount := 0;
IF bLockFL THEN nLockCount := nLockCount + 1; END_IF;
IF bLockFR THEN nLockCount := nLockCount + 1; END_IF;
IF bLockRL THEN nLockCount := nLockCount + 1; END_IF;
IF bLockRR THEN nLockCount := nLockCount + 1; END_IF;

// 段 2｜全开/全闭判定（必须四角同时成立，不接受三取二）
bReleaseAllow := bOpenFL AND bOpenFR AND bOpenRL AND bOpenRR AND bCmdRelease AND (NOT bStuckLatch);
bLiftAllow := (nLockCount = DL_4) AND bCmdLift AND (NOT bStuckLatch);

// 段 3｜中间态计时
IF (nLockCount > 0) AND (nLockCount < DL_4) THEN
    IF rDtS > DL_ZERO THEN
        rMidStateS := rMidStateS + rDtS;
    END_IF;
ELSE
    rMidStateS := 0.0;
END_IF;

// 段 4｜超时锁存与复位
IF (rTimeoutS > DL_ZERO) AND (rMidStateS >= rTimeoutS) THEN
    bStuckLatch := TRUE;
END_IF;
IF bReset THEN
    bStuckLatch := FALSE;
    rMidStateS := 0.0;
END_IF;
END_FUNCTION_BLOCK
