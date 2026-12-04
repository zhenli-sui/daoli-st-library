(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpWriteEchoVerify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   写类响应回显核对：fc 5/6/15/16 的响应把请求的「起始地址 + 数量/值」原样回显，
 *   不回显实际写入内容，因此回显一致只是必要条件，不是成功证据。
 *   ① fc 5 的第 2 个回显字段是线圈值，合法取值只有 16#FF00（ON）与 16#0000（OFF），
 *      很多从站回 16#0001 也照收——下发 ON 却关着，现场极难查；本件必须报 bNonCanonical；
 *   ② fc 6 的第 2 个回显字段是写入值，必须逐位相等（含符号位处理：按无符号比）；
 *   ③ fc 15/16 的第 2 个字段是数量，不是值，两者比对口径不同，不能共用一套判断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 6.5/6.6/6.11/6.12 节（写类请求与响应回显）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 回显字段按无符号 16 位比较，0..65535
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nFunc      : INT  ｜ 5/6/15/16
// [IN ] nReqAddr   : DINT ｜ 请求起始地址/线圈地址 0..65535
// [IN ] nReqArg    : DINT ｜ 请求第 2 字段：fc5=线圈值 0/16#FF00，fc6=写入值，fc15/16=数量
// [IN ] nEchoAddr  : DINT ｜ 响应回显的第 1 字段
// [IN ] nEchoArg   : DINT ｜ 响应回显的第 2 字段
// [OUT] bAddrOk    : BOOL ｜ 起始地址一致
// [OUT] bArgOk     : BOOL ｜ 第 2 字段一致
// [OUT] bNonCanonical : BOOL ｜ fc5 回显值非 16#FF00/16#0000
// [OUT] bOk        : BOOL ｜ 回显完全一致且规范
// [OUT] bBad       : BOOL ｜ 功能码不支持或入参越界
// [RET] 可用       : BOOL（非 bBad）
// 计算口径 / formula: fc5: 判 (echo=16#FF00) 或 (echo=16#0000)；fc6/15/16: echo = req
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpWriteEchoVerify(nFunc := 6, nReqAddr := 100, nReqArg := 1234,
//            nEchoAddr := 100, nEchoArg := 1234, bAddrOk => bA, bArgOk => bG,
//            bNonCanonical => bNc, bOk => bV, bBad => bB);
// 扫描周期 / scan:  每收到写类响应调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpWriteEchoVerify : BOOL
VAR_INPUT
    nFunc     : INT;    // 功能码 / Function code
    nReqAddr  : DINT;   // 请求地址 / Request address
    nReqArg   : DINT;   // 请求第 2 字段 / Request second field
    nEchoAddr : DINT;   // 回显地址 / Echo address
    nEchoArg  : DINT;   // 回显第 2 字段 / Echo second field
END_VAR
VAR_OUTPUT
    bAddrOk       : BOOL;   // 地址一致 / Address ok
    bArgOk        : BOOL;   // 第 2 字段一致 / Arg ok
    bNonCanonical : BOOL;   // fc5 非规范回显 / Non canonical coil value
    bOk           : BOOL;   // 整体通过 / All ok
    bBad          : BOOL;   // 非法调用 / Bad call
END_VAR
VAR CONSTANT
    DL_COIL_ON  : DINT := 65280;   // 16#FF00
    DL_COIL_OFF : DINT := 0;       // 16#0000
END_VAR

FC_DL_ModbusTcpWriteEchoVerify := FALSE;
bAddrOk := FALSE; bArgOk := FALSE; bNonCanonical := FALSE; bOk := FALSE; bBad := FALSE;

// 段 1｜只接受写类四码
IF (nFunc <> 5) AND (nFunc <> 6) AND (nFunc <> 15) AND (nFunc <> 16) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nReqAddr < 0) OR (nReqAddr > 65535) OR (nEchoAddr < 0) OR (nEchoAddr > 65535) OR
   (nReqArg < 0) OR (nReqArg > 65535) OR (nEchoArg < 0) OR (nEchoArg > 65535) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜起始地址回显必须逐位相同
bAddrOk := (nReqAddr = nEchoAddr);

// 段 3｜第 2 字段按功能码分别定口径
IF nFunc = 5 THEN
    // 线圈：合法回显只有 FF00 / 0000；请求值本身若不合规也在这里暴露
    IF (nEchoArg = DL_COIL_ON) OR (nEchoArg = DL_COIL_OFF) THEN
        bNonCanonical := FALSE;
        bArgOk := (nEchoArg = nReqArg);
    ELSE
        bNonCanonical := TRUE;
        bArgOk := FALSE;
    END_IF;
ELSE
    // 6：写入值；15/16：数量——均按相等判
    bNonCanonical := FALSE;
    bArgOk := (nEchoArg = nReqArg);
END_IF;

bOk := bAddrOk AND bArgOk AND NOT bNonCanonical;
FC_DL_ModbusTcpWriteEchoVerify := TRUE;
END_FUNCTION
