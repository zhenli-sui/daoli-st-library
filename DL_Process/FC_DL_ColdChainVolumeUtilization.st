(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainVolumeUtilization
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   三个利用率要分开看：货位利用率（用了多少货位）、体积利用率（货物体积占库容）、
 *      有效容积率（满配货位能装多少）。只看第一个会误判——冷库常见"货位满了但体积
 *      只用了 25 %"，原因是货位按整托盘定容而实际堆高不到一半。三个数一起看才知道
 *      该加货位还是该改堆垛方式。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入货位总数/占用数、单货位容积、库房容积；输出货位利用率、体积利用率、有效容积率
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPositions     : INT                      ｜ 货位总数
// [IN  ] nUsed          : INT                      ｜ 占用货位
// [IN  ] fSlotVolM3     : REAL                     ｜ 单货位容积 m³
// [IN  ] fRoomVolM3     : REAL                     ｜ 库房容积 m³
// [OUT ] fPosUtilPct    : REAL                     ｜ 货位利用率 %
// [OUT ] fVolUtilPct    : REAL                     ｜ 体积利用率 %
// [OUT ] fRoomEffPct    : REAL                     ｜ 有效容积率 %
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fUsedVol       : REAL                     ｜ 占用体积
// 计算口径 / formula:
//   货位利用率 = 占用/总数；体积利用率 = 占用×单货位容积/库容；有效容积率 = 总数×单货位容积/库容
// 调用示例 / usage:
//   r := FC_DL_ColdChainVolumeUtilization(nPositions := 800, nUsed := 610, fSlotVolM3 := 1.6,
//                fRoomVolM3 := 4200.0, fPosUtilPct => 76.25, fVolUtilPct => 23.2381,
//                fRoomEffPct => 30.4762, bOk => TRUE);
//   // 货位 76.3 %、体积 23.2 %、有效容积 30.5 %（满配也只能装三成） → fPosUtilPct=76.25；fVolUtilPct=23.2381；fRoomEffPct=30.4762；bOk=TRUE
// 扫描周期 / scan:  每日库容盘点时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainVolumeUtilization : BOOL
VAR_INPUT
    nPositions     : INT                       ;  // 货位总数 / Positions
    nUsed          : INT                       ;  // 占用货位 / Used
    fSlotVolM3     : REAL                      ;  // 单货位容积 m³ / Slot volume
    fRoomVolM3     : REAL                      ;  // 库房容积 m³ / Room volume
END_VAR
VAR_OUTPUT
    fPosUtilPct    : REAL                      ;  // 货位利用率 % / Position util
    fVolUtilPct    : REAL                      ;  // 体积利用率 % / Volume util
    fRoomEffPct    : REAL                      ;  // 有效容积率 % / Room efficiency
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fUsedVol       : REAL                      ;  // 占用体积 / Used volume
END_VAR
VAR CONSTANT
    DL_CC_POS_MAX             : INT      := 20000            ;  // 货位上限 / Pos cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainVolumeUtilization := FALSE;
fPosUtilPct := 0.0; fVolUtilPct := 0.0; fRoomEffPct := 0.0; bOk := FALSE;

(* 段 1：域闸（占用不得超总数，否则是盘点错） *)
IF (nPositions <= 0) OR (nPositions > DL_CC_POS_MAX) THEN RETURN; END_IF;
IF nUsed < 0 THEN RETURN; END_IF;
IF nUsed > nPositions THEN RETURN; END_IF;
IF fSlotVolM3 <= 0.0 THEN RETURN; END_IF;
IF fRoomVolM3 <= 0.0 THEN RETURN; END_IF;

(* 段 2：三个利用率 *)
fUsedVol := INT_TO_REAL(nUsed) * fSlotVolM3;
fPosUtilPct := INT_TO_REAL(nUsed) / INT_TO_REAL(nPositions) * 100.0;
fVolUtilPct := fUsedVol / fRoomVolM3 * 100.0;
fRoomEffPct := INT_TO_REAL(nPositions) * fSlotVolM3 / fRoomVolM3 * 100.0;

bOk := TRUE;
FC_DL_ColdChainVolumeUtilization := bOk;
END_FUNCTION
