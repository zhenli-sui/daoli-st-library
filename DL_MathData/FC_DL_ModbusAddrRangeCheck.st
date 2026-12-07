(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusAddrRangeCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 站表地址区间合法性校验：数量域越界、起始越界、尾端越过从站
 *                         容量、与另一条站表项区间重叠，一次给出结果码。用于配置装载
 *                         期把「读 2000 个寄存器」「两条表读同一片地址」这类错误挡在
 *                         上线之前，而不是等运行时返回异常码 02/03 再去猜。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 6 章「数量域 1..2000、单次读寄存器
 *                         ≤125」与第 7 章异常码 02（非法数据地址）/03（非法数据值）的
 *                         触发条件；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         纯整数比较与加减，零厂商方言。
 * 接口约定 (Contract)   : 只判定不修改入参；另一条站表项可留空（nOtherQty=0 表示无对照项）。
 *                         nLimit 为从站该区可用字数（由设备手册给定，不是协议上限）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nStart      : INT ｜ 待校验区间起始偏移（PDU 内 0 基）
// [IN   ] nQty        : INT ｜ 待校验区间字数，须 1..125（单帧读寄存器上限）
// [IN   ] nLimit      : INT ｜ 从站该区可用总字数（设备手册给定量程，如 10000）
// [IN   ] nOtherStart : INT ｜ 对照区间起始偏移（已有站表项）
// [IN   ] nOtherQty   : INT ｜ 对照区间字数；0 = 无对照项，跳过重叠检查
// [OUT  ] nEnd        : INT ｜ 待校验区间末偏移（start + qty - 1），便于日志打印
// [RET  ] 结果码      : INT ｜ 0 通过 / 1 数量越界 / 2 起始非法 / 3 尾端越过容量
//                              4 与对照区间重叠 / -1 入参自相矛盾（limit ≤ 0）
// 计算口径 / formula: 先查 nQty∈[1,125] 与 nStart≥0，再查 start+qty ≤ limit，
//   最后用区间交叠判据 start ≤ otherEnd AND otherStart ≤ end 判重叠
// 调用示例 / usage: nRc := FC_DL_ModbusAddrRangeCheck(nStart := 100, nQty := 20,
//   nLimit := 500, nOtherStart := 115, nOtherQty := 10, nEnd => nE);   // 返回 4（重叠）
// 扫描周期 / scan:  FUNCTION 无内部状态；配置装载期逐条调用，结果码非 0 即拒绝该站表项
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusAddrRangeCheck : INT
VAR_INPUT
    nStart      : INT;
    nQty        : INT;
    nLimit      : INT;
    nOtherStart : INT;
    nOtherQty   : INT;
END_VAR
VAR_OUTPUT
    nEnd : INT;
END_VAR
VAR
    nOtherEnd : INT;
END_VAR

FC_DL_ModbusAddrRangeCheck := -1;
nEnd := -1;

IF nLimit <= 0 THEN
    RETURN;                                      (* 容量配置缺失：无法判定 *)
END_IF;

IF (nQty < 1) OR (nQty > 125) THEN
    FC_DL_ModbusAddrRangeCheck := 1;
    RETURN;
END_IF;

IF nStart < 0 THEN
    FC_DL_ModbusAddrRangeCheck := 2;
    RETURN;
END_IF;

nEnd := nStart + nQty - 1;
IF nEnd >= nLimit THEN
    FC_DL_ModbusAddrRangeCheck := 3;             (* 尾端越过从站容量 *)
    RETURN;
END_IF;

IF nOtherQty > 0 THEN
    nOtherEnd := nOtherStart + nOtherQty - 1;
    IF (nStart <= nOtherEnd) AND (nOtherStart <= nEnd) THEN
        FC_DL_ModbusAddrRangeCheck := 4;
        RETURN;
    END_IF;
END_IF;

FC_DL_ModbusAddrRangeCheck := 0;

END_FUNCTION
