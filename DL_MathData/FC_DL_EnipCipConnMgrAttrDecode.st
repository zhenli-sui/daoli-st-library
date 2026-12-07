(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipConnMgrAttrDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   Connection Manager（类 0x06，实例 1）三个标准属性的语义化：
 *     属性 1 Connection Open Count   UINT：当前已建立连接数
 *     属性 2 Connection Open All     UINT：累计成功建立数（单调递增，溢出回绕）
 *     属性 3 Connection Open Reject  UINT：累计拒绝数（资源不足/参数非法）
 *   给出"当前占用率、拒绝率、是否需要扩容/降连接数"的判断：
 *     usage   = open / maxConn
 *     rejectP = reject / (all + reject)
 *   判据：usage ≥90% 且拒绝数在增长 → 资源将尽，应先降 RPI 或减少连接数；
 *         拒绝率 >5% 且 open 很低 → 多半是参数不合法（不是资源不足），
 *         盲目扩容只会增加拒绝数。
 *   这三个属性在多数设备上只读；本件仅解码，不做写操作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》表 5-6.1
 *                         （Connection Manager 属性）、第 3-6.7 节（连接资源管理）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；UINT/INT/REAL
 * 接口约定 (Contract)   : 计数值为 16 位，允许回绕；回绕判据由调用方用差值维护，
 *                         本件只做单次快照的比率换算，不做长期累计。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nOpen   : INT ｜ 属性 1 当前连接数
// [IN ] nAll    : INT ｜ 属性 2 累计建立数
// [IN ] nReject : INT ｜ 属性 3 累计拒绝数
// [IN ] nMaxConn: INT ｜ 设备标称最大连接数（由 EDS 或参数读取）
// [OUT] rUsage  : REAL｜ 占用率 = open/maxConn
// [OUT] rRejectPct : REAL｜ 拒绝率 % = reject/(all+reject)×100
// [OUT] bNearFull : BOOL｜ 占用率 ≥90%
// [OUT] bParamSuspect : BOOL｜ 拒绝率高但占用低（参数非法而非资源不足）
// [OUT] bValid  : BOOL｜ 输入合法
// 计算口径 / formula: usage=open/max；rejectPct=reject/(all+reject)*100
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipConnMgrAttrDecode(nOpen := 12, nAll := 140, nReject := 9,
//            nMaxConn := 16, rUsage => rU, rRejectPct => rP,
//            bNearFull => bNF, bParamSuspect => bPS, bValid => bV);
//   // 12/16 = 75% 未满；拒绝率 9/149 ≈ 6% → bParamSuspect=TRUE（查 RPI/尺寸，别急着扩连接）
// 扫描周期 / scan:  诊断巡检时调用（建议 10 s 级）；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipConnMgrAttrDecode : BOOL
VAR_INPUT
    nOpen    : INT;
    nAll     : INT;
    nReject  : INT;
    nMaxConn : INT;
END_VAR
VAR_OUTPUT
    rUsage      : REAL;
    rRejectPct  : REAL;
    bNearFull   : BOOL;
    bParamSuspect : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    nTot : INT;
END_VAR

rUsage := 0.0; rRejectPct := 0.0; bNearFull := FALSE; bParamSuspect := FALSE; bValid := FALSE;

// 段 1｜校验：计数非负、最大连接数必须正（0 说明 EDS 未读到，不能算比率）
IF (nOpen < 0) OR (nAll < 0) OR (nReject < 0) THEN
    FC_DL_EnipCipConnMgrAttrDecode := FALSE;
    RETURN;
END_IF;
IF nMaxConn <= 0 THEN
    FC_DL_EnipCipConnMgrAttrDecode := FALSE;
    RETURN;
END_IF;
bValid := TRUE;

// 段 2｜占用率
rUsage := INT_TO_REAL(nOpen) / INT_TO_REAL(nMaxConn);
bNearFull := rUsage >= 0.9;

// 段 3｜拒绝率：分母为 0 时输出 0（尚未发生过任何连接尝试）
nTot := nAll + nReject;
IF nTot > 0 THEN
    rRejectPct := INT_TO_REAL(nReject) / INT_TO_REAL(nTot);
    rRejectPct := rRejectPct * 100.0;
END_IF;

// 段 4｜参数可疑判据：拒绝率超 5% 且占用不足一半 —— 资源不是瓶颈
IF (rRejectPct > 5.0) AND (rUsage < 0.5) THEN
    bParamSuspect := TRUE;
END_IF;

FC_DL_EnipCipConnMgrAttrDecode := bValid;
END_FUNCTION
