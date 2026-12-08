(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McAtcArmInterlock
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   换刀臂动作互锁许可：主轴松刀到位、刀库静止、主轴转速为零、防护门闭合、
 *   无第二把刀换刀请求，五项全真才允许换刀臂旋转。任一项不满足即输出拒绝码，
 *   不靠上层"应该没问题"的默认假设。

 * 溯源 (Origin)         : 道莅自研 · 依据 机床安全防护通用要求（GB 5226.1 机械电气安全）换刀机构互锁条款
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 五项布尔输入；输出许可与拒绝码
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bUnclampDone : BOOL                 ｜ 主轴松刀到位
// [IN  ] bMagStill    : BOOL                 ｜ 刀库静止
// [IN  ] bSpindleZero : BOOL                 ｜ 主轴转速为零
// [IN  ] bDoorClosed  : BOOL                 ｜ 防护门闭合
// [IN  ] bNoReq2      : BOOL                 ｜ 无第二路换刀请求
// [OUT ] bPermit      : BOOL                 ｜ TRUE = 允许换刀臂动作
// [OUT ] nDenyCode    : INT                  ｜ 拒绝码 0 许可 1 未松刀 2 刀库动 3 主轴转 4 门开 5 冲突
// 计算口径 / formula:
//   与逻辑；拒绝码取首个不满足项（自检用，便于现场定位）
// 调用示例 / usage:
//   bOk := FC_DL_McAtcArmInterlock(bUnclampDone := TRUE, bMagStill := TRUE,
//           bSpindleZero := FALSE, bDoorClosed := TRUE, bNoReq2 := TRUE,
//           bPermit => bP, nDenyCode => nWhy);
//     // 主轴仍在转 → bPermit=FALSE, 拒绝码 3
// 扫描周期 / scan: 每次换刀请求及换刀臂动作前（20 ms）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McAtcArmInterlock : REAL
VAR_INPUT
    bUnclampDone : BOOL;   // 松刀到位
    bMagStill    : BOOL;   // 刀库静止
    bSpindleZero : BOOL;   // 主轴零速
    bDoorClosed  : BOOL;   // 门关闭
    bNoReq2      : BOOL;   // 无冲突请求
END_VAR
VAR_OUTPUT
    bPermit      : BOOL;   // 许可
    nDenyCode    : INT;    // 拒绝码
END_VAR

bPermit := FALSE;
nDenyCode := 0;

IF NOT bUnclampDone THEN
    nDenyCode := 1;
ELSIF NOT bMagStill THEN
    nDenyCode := 2;
ELSIF NOT bSpindleZero THEN
    nDenyCode := 3;
ELSIF NOT bDoorClosed THEN
    nDenyCode := 4;
ELSIF NOT bNoReq2 THEN
    nDenyCode := 5;
END_IF;

IF nDenyCode = 0 THEN
    bPermit := TRUE;
END_IF;
FC_DL_McAtcArmInterlock := BOOL_TO_REAL(bPermit);

END_FUNCTION
