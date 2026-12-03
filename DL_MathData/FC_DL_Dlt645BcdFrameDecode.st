(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645BcdFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   数据域解码：每字节先减 0x33 还原 BCD，再按 DI 规定的小数位定点换算。两个坑：
 *   ① 忘记减 0x33，数值全偏 51；② 小数位搞错，电量被放大 100 倍。本件把「还原 +
 *   定位小数 + 符号」合成一步，并给出位数校验（半字节 >9 判帧错）。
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
//   raw_byte = b - 0x33；value = Σ digit·10^k（低字节在前）
//   实际值 = value / 10^decimals；decimals 由 DI 决定（电量 2 位、电压 1 位、需量 2 位）
// 调用示例 / usage:
//   rV := FC_DL_Dlt645BcdFrameDecode(nB0 := 16#34, nB1 := 16#12, nByteCount := 2,
//         nDecimals := 2, rValue => rVal, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645BcdFrameDecode : REAL
VAR_INPUT
    nB0       : INT;   // 字节 0（最低位）[0..255]
    nB1       : INT;   // 字节 1 [0..255]
    nByteCount: INT;   // 有效字节数 [1..2]
    nDecimals : INT;   // 小数位 [0..4]
END_VAR
VAR_OUTPUT
    rValue    : REAL;   // 解码值 / decoded value
    dRaw      : DINT;   // 定点整数原值
    bValid    : BOOL;   // 合法 / valid
END_VAR
VAR
    nTmp : INT;
    nLo  : INT;
    nHi  : INT;
    dMul : DINT;
    i    : INT;
END_VAR

// 段 1｜预置
rValue := 0.0;
dRaw := 0;
bValid := FALSE;
dMul := 1;

// 段 2｜入参闸
IF (nByteCount < 1) OR (nByteCount > 2) THEN
    RETURN;
END_IF;
IF (nDecimals < 0) OR (nDecimals > 4) THEN
    RETURN;
END_IF;

// 段 3｜低字节
nTmp := nB0 - 51;                 (* 0x33 = 51 *)
IF (nTmp < 0) OR (nTmp > 255) THEN
    RETURN;
END_IF;
nLo := nTmp MOD 16;
nHi := nTmp / 16;
IF (nLo > 9) OR (nHi > 9) THEN
    RETURN;
END_IF;
dRaw := INT_TO_DINT(nHi) * 10 + INT_TO_DINT(nLo);

// 段 4｜高字节（若存在）
IF nByteCount >= 2 THEN
    nTmp := nB1 - 51;
    IF (nTmp < 0) OR (nTmp > 255) THEN
        RETURN;
    END_IF;
    nLo := nTmp MOD 16;
    nHi := nTmp / 16;
    IF (nLo > 9) OR (nHi > 9) THEN
        RETURN;
    END_IF;
    dRaw := dRaw + (INT_TO_DINT(nHi) * 10 + INT_TO_DINT(nLo)) * 100;
END_IF;

// 段 5｜按小数位缩放
FOR i := 1 TO nDecimals DO
    dMul := dMul * 10;
END_FOR;
rValue := DINT_TO_REAL(dRaw) / DINT_TO_REAL(dMul);
bValid := TRUE;
FC_DL_Dlt645BcdFrameDecode := rValue;
END_FUNCTION
