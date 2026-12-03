(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645FreezeTimeFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   冻结点时间数据项解码：4 字节 BCD，格式 MMDDhhmm（月日时分）。用作结算与
 *   需量冻结的时标。校验点是月 1~12、日 1~31、时 0~23、分 0~59——表计时钟乱了
 *   常表现为「日=0 或时=24」，此时该批冻结数据不能参与结算。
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
//   b0=分 b1=时 b2=日 b3=月（低位在前，每字节 BCD）
//   范围：月 1..12、日 1..31、时 0..23、分 0..59；越界置 bValid=FALSE
// 调用示例 / usage:
//   bOk := FC_DL_Dlt645FreezeTimeFrameDecode(nB0 := 16#30, nB1 := 16#23,
//          nB2 := 16#15, nB3 := 16#12, nMonth => nM, nDay => nD, nHour => nH,
//          nMinute => nMi, bValid => bV);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645FreezeTimeFrameDecode : BOOL
VAR_INPUT
    nB0 : INT;   // 分 [BCD 0..255]
    nB1 : INT;   // 时 [BCD 0..255]
    nB2 : INT;   // 日 [BCD 0..255]
    nB3 : INT;   // 月 [BCD 0..255]
END_VAR
VAR_OUTPUT
    nMonth  : INT;
    nDay    : INT;
    nHour   : INT;
    nMinute : INT;
    bValid  : BOOL;
END_VAR

// 段 1｜预置
nMonth := 0;
nDay := 0;
nHour := 0;
nMinute := 0;
bValid := FALSE;

// 段 2｜BCD 闸（每字节高半字节须为 0~9）
IF (nB0 < 0) OR (nB0 > 153) OR (nB1 > 153) OR (nB2 > 153) OR (nB3 > 153) THEN
    RETURN;    (* 0x99 = 153，超过即非 BCD *)
END_IF;

// 段 3｜位值分解
nMinute := (nB0 / 16) * 10 + (nB0 MOD 16);
nHour   := (nB1 / 16) * 10 + (nB1 MOD 16);
nDay    := (nB2 / 16) * 10 + (nB2 MOD 16);
nMonth  := (nB3 / 16) * 10 + (nB3 MOD 16);

// 段 4｜范围校验
IF (nMonth < 1) OR (nMonth > 12) THEN
    RETURN;
END_IF;
IF (nDay < 1) OR (nDay > 31) THEN
    RETURN;
END_IF;
IF (nHour > 23) OR (nMinute > 59) THEN
    RETURN;
END_IF;
bValid := TRUE;
FC_DL_Dlt645FreezeTimeFrameDecode := bValid;
END_FUNCTION
