(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowerlinkPrcFrameSeqCheck
 * 类型 (Type)           : FC（通信：POWERLINK 异步阶段 PRq/PRes 帧序校验）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·实时以太网
 * 功能 (Function)       : 异步阶段是"请求-应答"式：主站发 PRq、从站回 PRes，两者
 *                         的序列号与事务号必须严格对应。若序列号跳号说明丢帧，
 *                         事务号错位说明应答错配——后者会把 A 节点的数据当成
 *                         B 节点的用，是最危险的静默错误。本函数做三重核对。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EPSG DS 301 异步阶段
 *                         请求应答配对规则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 返回码 0 正常 / 1 跳号丢帧 / 2 事务错配 / 3 节点不符。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nReqSeq   : INT ｜ 请求序列号
// [IN ] nResSeq   : INT ｜ 应答序列号
// [IN ] nReqTxn   : INT ｜ 请求事务号
// [IN ] nResTxn   : INT ｜ 应答事务号
// [IN ] nReqNode  : INT ｜ 请求目标节点
// [IN ] nResNode  : INT ｜ 应答源节点
// [OUT] nCode     : INT ｜ 校验码（0 正常）
// 调用示例 / usage: nC := FC_DL_PowerlinkPrcFrameSeqCheck(11, 12, 4, 4, 17, 17, nCode);
// 扫描周期 / scan:   每对请求应答调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_PowerlinkPrcFrameSeqCheck : INT
VAR_INPUT
    nReqSeq  : INT;
    nResSeq  : INT;
    nReqTxn  : INT;
    nResTxn  : INT;
    nReqNode : INT;
    nResNode : INT;
END_VAR
VAR_OUTPUT
    nCode : INT;
END_VAR
VAR
    nExpect : INT;
END_VAR

nCode := 0;

// 序列号必须连续（模 256 回绕）
nExpect := (nReqSeq + 1) MOD 256;
IF nResSeq <> nExpect THEN
    nCode := 1;
END_IF

// 事务号必须一致（事务号不一致说明应答来自上一个请求）
IF (nCode = 0) AND (nResTxn <> nReqTxn) THEN
    nCode := 2;
END_IF

// 节点号必须回应请求的目标节点
IF (nCode = 0) AND (nResNode <> nReqNode) THEN
    nCode := 3;
END_IF

FC_DL_PowerlinkPrcFrameSeqCheck := nCode;
END_FUNCTION
