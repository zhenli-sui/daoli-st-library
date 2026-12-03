(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645DataIdFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   数据标识 DI（4 字节）分解：DI0 低 4 位为数据项组、高 4 位为费率数；DI1 标示
 *   相线与测量点；DI2/DI3 为扩展。抄表侧最常见的错是「读总电量却拿费率 2 的值」，
 *   根源就是费率和数据项看反了——这两者在同一字节里，只看整字容易糊。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 645-2007 多功能电能表通信协议（帧格式第 4.1 节、地址域 4.2 节、控制码 4.3 节、数据标识 4.4 节、数据域 A3 处理与小数位 4.5 节、异常应答 4.6 节、前导字节与波特率 4.7 节）；DL/T 645-1997 兼容说明；JJG 596 电子式电能表检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   tariff = DI0 / 16（0 表示总和）；item_group = DI0 MOD 16
//   phase  = DI1 MOD 8（0 三相/1 A/2 B/3 C）；point = DI1 / 8
// 调用示例 / usage:
//   nGrp := FC_DL_Dlt645DataIdFrameDecode(nDi0 := 16#10, nDi1 := 16#00,
//          nTariff => nTf, nItemGroup => nGr, nPhase => nPh, bTotalTariff => bTt);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645DataIdFrameDecode : INT
VAR_INPUT
    nDi0 : INT;   // 数据标识最低字节 [0..255]
    nDi1 : INT;   // 数据标识次低字节 [0..255]
END_VAR
VAR_OUTPUT
    nTariff     : INT;    // 费率数 [0..15]，0 为总和
    nItemGroup  : INT;    // 数据项组 [0..15]
    nPhase      : INT;    // 相线 [0..7]
    nPoint      : INT;    // 测量点号 [0..31]
    bTotalTariff: BOOL;   // 是否总费率
    bValid      : BOOL;   // 入参合法
END_VAR

// 段 1｜预置
nTariff := 0;
nItemGroup := 0;
nPhase := 0;
nPoint := 0;
bTotalTariff := FALSE;
bValid := FALSE;

// 段 2｜范围闸
IF (nDi0 < 0) OR (nDi0 > 255) OR (nDi1 < 0) OR (nDi1 > 255) THEN
    RETURN;
END_IF;

// 段 3｜分解
nTariff := nDi0 / 16;
nItemGroup := nDi0 MOD 16;
nPhase := nDi1 MOD 8;
nPoint := nDi1 / 8;
bTotalTariff := (nTariff = 0);
bValid := TRUE;
FC_DL_Dlt645DataIdFrameDecode := nItemGroup;
END_FUNCTION
