(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsShuttleTierHandoff
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   四向穿梭车"换层交接"握手判定：车辆必须停在提升机承载区内、提升机在目标层平层、
 *   二者通信心跳正常且无第二台车争用，才允许平台锁定并交接。
 *   换层是本类系统最易出"半高坠落"的环节，所以判据全部做成与逻辑，缺一项即拒。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 立体库搬运设备交接要求、穿梭车（Shuttle）厂商通用作业规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 承载区在位、平层到位、心跳、占用请求与锁定反馈均为布尔
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bVehOnDeck  : BOOL                  ｜ 车在提升机承载区
// [IN  ] bAlignDone   : BOOL                  ｜ 提升机平层完成
// [IN  ] bHeartOk     : BOOL                  ｜ 车载通信心跳正常
// [IN  ] bDeckFree    : BOOL                  ｜ 承载区无第二台车
// [IN  ] bLevelLocked : BOOL                  ｜ 目标层巷道已被本车占用
// [IN  ] bTargetValid : BOOL                  ｜ 目标层在服务范围内
// [OUT ] nHandoffStep : INT                   ｜ 0 拒 1 就绪 2 已锁定可移载
// [OUT ] nBlockReason : INT                   ｜ 拒绝码 0 无 1 未在位 2 未平层 3 心跳 4 争用 5 越界
// 计算口径 / formula:
//   全部前置真 → 2（可移载）；全前真但未锁 → 1；任一假 → 0 并给首个不满足项码
// 调用示例 / usage:
//   nS := FC_DL_AsrsShuttleTierHandoff(bVehOnDeck := TRUE, bAlignDone := TRUE,
//           bHeartOk := TRUE, bDeckFree := TRUE, bLevelLocked := FALSE,
//           bTargetValid := TRUE, nHandoffStep => nStep, nBlockReason => nWhy);
//     // 前置全真、未锁定 → nStep=1
// 扫描周期 / scan: 每 50 ms（交接窗口内加密到 20 ms）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsShuttleTierHandoff : REAL
VAR_INPUT
    bVehOnDeck  : BOOL;   // 车在承载区
    bAlignDone  : BOOL;   // 平层完成
    bHeartOk    : BOOL;   // 心跳正常
    bDeckFree   : BOOL;   // 承载区空闲
    bLevelLocked: BOOL;   // 目标层已锁定
    bTargetValid: BOOL;   // 目标层有效
END_VAR
VAR_OUTPUT
    nHandoffStep : INT;   // 0/1/2
    nBlockReason : INT;   // 拒绝码
END_VAR

nHandoffStep := 0;
nBlockReason := 0;

IF NOT bTargetValid THEN
    nBlockReason := 5;
ELSIF NOT bVehOnDeck THEN
    nBlockReason := 1;
ELSIF NOT bAlignDone THEN
    nBlockReason := 2;
ELSIF NOT bHeartOk THEN
    nBlockReason := 3;
ELSIF NOT bDeckFree THEN
    nBlockReason := 4;
END_IF;

IF nBlockReason = 0 THEN
    IF bLevelLocked THEN
        nHandoffStep := 2;
    ELSE
        nHandoffStep := 1;
    END_IF;
END_IF;
FC_DL_AsrsShuttleTierHandoff := INT_TO_REAL(nHandoffStep);

END_FUNCTION
