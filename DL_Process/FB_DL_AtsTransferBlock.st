(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AtsTransferBlock
 * 类型 (Type)           : FB（备自投闭锁条件汇集与原因编码）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 把「人为分闸、保护动作、发电供电、试验位置、二次重合、
 *                         双源失压、同期失败、开关故障」等闭锁条件汇成一个位掩码，
 *                         并给出优先级最高的那条原因。
 *                         现场价值：备自投该动没动，事后只能看到一个「未启动」；
 *                         有原因编码就能直接说「因为检修把手在试验位」。这是事故
 *                         分析里最省时间的一个字段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 5153（厂用电备用电源
 *                         自动投入装置的闭锁条件）与 IEC 60947-6-1（ATSE 使用类别
 *                         与闭锁要求）条文独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯逻辑。
 * 接口约定 (Contract)   : 位定义 1 人为分闸 / 2 保护动作 / 4 发电供电 / 8 试验位置 /
 *                         16 二次重合闭锁 / 32 双源失压 / 64 同期失败 / 128 开关故障。
 *                         优先级：开关故障 > 保护动作 > 人为分闸 > 试验位置 > 双源失压
 *                         > 同期失败 > 二次重合 > 发电供电。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn            : BOOL ｜ 使能
// [IN   ] bManualOpen    : BOOL ｜ 人为分闸（检修/操作）
// [IN   ] bProtectionOp  : BOOL ｜ 保护动作（过流/速断等）
// [IN   ] bGenMode       : BOOL ｜ 由发电机供电（避免反送电）
// [IN   ] bTestMode      : BOOL ｜ 试验位置/检修把手
// [IN   ] bSecondAttempt : BOOL ｜ 已发生一次重合（闭锁再投）
// [IN   ] bDualLoss      : BOOL ｜ 双源同时失压
// [IN   ] bSyncFail      : BOOL ｜ 准同期不满足
// [IN   ] bBrkFault      : BOOL ｜ 开关本体故障（拒动/位置异常）
// [OUT  ] bBlocked   : BOOL ｜ 存在任一闭锁
// [OUT  ] nBlockCode : INT ｜ 闭锁原因位掩码（0 = 无闭锁）
// [OUT  ] nTopReason : INT ｜ 最高优先级原因位值（1/2/4/8/16/32/64/128，0 = 无）
// [OUT  ] nBlockCount: INT ｜ 闭锁条件个数
// [OUT  ] bAllClear  : BOOL ｜ 全部条件正常，允许备自投
// 计算口径 / formula: 位或累加；mTop 按优先级顺序首次命中即定
// 调用示例 / usage: fbBlk(bEn := TRUE, bManualOpen := bManual, bProtectionOp := bProt,
//   bGenMode := bGen, bTestMode := bTest, bSecondAttempt := bSec,
//   bDualLoss := bBothDead, bSyncFail := NOT bSync, bBrkFault := bBrkErr);
//   IF fbBlk.bBlocked THEN 在 HMI 显示 fbBlk.nTopReason 对应文本 END_IF
// 扫描周期 / scan:    保护任务每周期调用（20~50 ms）；纯组合逻辑无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AtsTransferBlock
VAR_INPUT
    bEn            : BOOL;
    bManualOpen    : BOOL;
    bProtectionOp  : BOOL;
    bGenMode       : BOOL;
    bTestMode      : BOOL;
    bSecondAttempt : BOOL;
    bDualLoss      : BOOL;
    bSyncFail      : BOOL;
    bBrkFault      : BOOL;
END_VAR
VAR_OUTPUT
    bBlocked    : BOOL;
    nBlockCode  : INT;
    nTopReason  : INT;
    nBlockCount : INT;
    bAllClear   : BOOL;
END_VAR
VAR
    nCode : INT;
    nCnt  : INT;
END_VAR

nBlockCode := 0;
nTopReason := 0;
nBlockCount := 0;
bBlocked := FALSE;
bAllClear := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

nCode := 0;
nCnt := 0;

IF bManualOpen THEN
    nCode := nCode OR 1;
    nCnt := nCnt + 1;
END_IF;
IF bProtectionOp THEN
    nCode := nCode OR 2;
    nCnt := nCnt + 1;
END_IF;
IF bGenMode THEN
    nCode := nCode OR 4;
    nCnt := nCnt + 1;
END_IF;
IF bTestMode THEN
    nCode := nCode OR 8;
    nCnt := nCnt + 1;
END_IF;
IF bSecondAttempt THEN
    nCode := nCode OR 16;
    nCnt := nCnt + 1;
END_IF;
IF bDualLoss THEN
    nCode := nCode OR 32;
    nCnt := nCnt + 1;
END_IF;
IF bSyncFail THEN
    nCode := nCode OR 64;
    nCnt := nCnt + 1;
END_IF;
IF bBrkFault THEN
    nCode := nCode OR 128;
    nCnt := nCnt + 1;
END_IF;

nBlockCode := nCode;
nBlockCount := nCnt;
bBlocked := (nCode <> 0);
bAllClear := (nCode = 0);

(* 按优先级取首因：开关故障 > 保护 > 人为 > 试验 > 双源失压 > 同期 > 重合 > 发电 *)
IF bBrkFault THEN
    nTopReason := 128;
ELSIF bProtectionOp THEN
    nTopReason := 2;
ELSIF bManualOpen THEN
    nTopReason := 1;
ELSIF bTestMode THEN
    nTopReason := 8;
ELSIF bDualLoss THEN
    nTopReason := 32;
ELSIF bSyncFail THEN
    nTopReason := 64;
ELSIF bSecondAttempt THEN
    nTopReason := 16;
ELSIF bGenMode THEN
    nTopReason := 4;
ELSE
    nTopReason := 0;
END_IF;

END_FUNCTION_BLOCK
