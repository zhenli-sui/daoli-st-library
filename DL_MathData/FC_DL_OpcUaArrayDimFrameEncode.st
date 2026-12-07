(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaArrayDimFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 编码数组的"维度说明"段：先 Int32 维度个数，再逐维 Int32
 *                         长度。这一段只描述形状，不含元素。两个工程陷阱：① 维度数
 *                         上限是 32，多于 32 对端直接拒收；② 各维乘积是元素总数，
 *                         超过 Int32 上限时必须报错而不是回绕——回绕后的总数会
 *                         比实际小，接收端按小数量解析，多出来的元素被当作后续
 *                         字段读，帧就整体错位了。本件用 64 位中间量核算乘积。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§5.2.2.16
 *                         数组维度编码与 §5.1.4 长度限制独立实现；未复制任何源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nDimCount 0 表示空数组（只写 4 字节 0）；任一元长为 0 或负
 *                         置 bBad；乘积超 2,147,483,647 置 bProductOverflow 且不写出。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aDims       : ARRAY[0..7] OF DINT ｜ 各维长度（本件最多 8 维，够用）
// [IN   ] nDimCount   : INT ｜ 维度个数 0..8
// [IN_OUT] aOut       : ARRAY[0..63] OF BYTE ｜ 输出段
// [OUT  ] nFrameLen   : INT ｜ 写出字节数 = 4 + 4*nDimCount
// [OUT  ] nTotalElems : DINT｜ 元素总数（溢出时为 0）
// [OUT  ] bProductOverflow : BOOL ｜ 乘积超 Int32
// [OUT  ] bBad        : BOOL ｜ 维度数或元长非法
// [RET  ] 写出字节数  : INT
// 计算口径 / formula: len = 4 + 4*dim；total = Π dim_i（64 位中间量核算）
// 调用示例 / usage: aDims[0] := 3; aDims[1] := 8; n := FC_DL_OpcUaArrayDimFrameEncode(
//   aDims := aDims, nDimCount := 2, aOut := aBuf, nFrameLen => nLen,
//   nTotalElems => nTot, bProductOverflow => bOv, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；编数组型 Variant 时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；LINT 中间量，跨平台一致
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaArrayDimFrameEncode : INT
VAR_INPUT
    aDims     : ARRAY[0..7] OF DINT;
    nDimCount : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nFrameLen        : INT;
    nTotalElems      : DINT;
    bProductOverflow : BOOL;
    bBad             : BOOL;
END_VAR
VAR
    i     : INT;
    k     : INT;
    nV    : DINT;
    nProd : LINT;
END_VAR

FC_DL_OpcUaArrayDimFrameEncode := 0;
nFrameLen := 0;
nTotalElems := 0;
bProductOverflow := FALSE;
bBad := FALSE;

IF (nDimCount < 0) OR (nDimCount > 8) THEN
    bBad := TRUE;
    RETURN;
END_IF;

nProd := 1;
FOR i := 0 TO nDimCount - 1 DO
    IF aDims[i] <= 0 THEN
        bBad := TRUE;
        RETURN;
    END_IF;
    nProd := nProd * DINT_TO_LINT(aDims[i]);
END_FOR;

IF nProd > 2147483647 THEN
    bProductOverflow := TRUE;
    RETURN;
END_IF;
nTotalElems := LINT_TO_DINT(nProd);

// 维度个数
aOut[0] := INT_TO_BYTE(nDimCount AND 16#FF);
aOut[1] := 16#00;
aOut[2] := 16#00;
aOut[3] := 16#00;

// 逐维长度，256 进制拆字节
FOR i := 0 TO nDimCount - 1 DO
    nV := aDims[i];
    FOR k := 0 TO 3 DO
        aOut[4 + i * 4 + k] := DINT_TO_BYTE(nV MOD 256);
        nV := nV / 256;
    END_FOR;
END_FOR;

nFrameLen := 4 + 4 * nDimCount;
FC_DL_OpcUaArrayDimFrameEncode := nFrameLen;
END_FUNCTION
