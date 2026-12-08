(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpFrameFcsCalc
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（PROFIBUS DP（电报帧与 SAP））
 * 功能 (Function)       :
 *   PROFIBUS DP 电报帧 FCS（帧校验序列）计算：把 DA、SA、FC 与数据域
 *   全部字节累加后取模 256。数据域一般 1~244 字节，跨平台不做变长数组形参，
 *   改由上层逐字节累加后以 byDataSum 传入（模 256 后传入结果一致）。
 *   现场最常见的错帧是"FCS 差 1"——多是数据域少算或多算了一个字节。

 * 溯源 (Origin)         : 道莅自研 · 依据 PROFIBUS DP 电报帧格式（IEC 61158 Type 3 / PI 规范 帧校验序列 FCS）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : DA/SA/FC 与数据域和；输出 FCS 与实测比对
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byDa      : BYTE                   ｜ 目的地址
// [IN  ] bySa      : BYTE                   ｜ 源地址
// [IN  ] byFc      : BYTE                   ｜ 功能码
// [IN  ] byDataSum : BYTE                   ｜ 数据域逐字节累加后模 256 的结果
// [IN  ] byRxFcs   : BYTE                   ｜ 收到的 FCS
// [OUT ] byFcs     : BYTE                   ｜ 计算出的 FCS
// [OUT ] bMatch    : BOOL                   ｜ TRUE = 与收到一致
// 计算口径 / formula:
//   byFcs = (byDa + bySa + byFc + byDataSum) mod 256
//   ST 中 BYTE 加法会按字节回绕，故先转 INT 累加再取模 256 转回 BYTE
// 调用示例 / usage:
//   bOk := FC_DL_DpFrameFcsCalc(byDa := 16#05, bySa := 16#02, byFc := 16#49,
//           byDataSum := 16#30, byRxFcs := 16#80,
//           byFcs => byF, bMatch => bOk);
//     // 5+2+73+48 = 128 = 0x80，一致
// 扫描周期 / scan: 每收/发一帧电报时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpFrameFcsCalc : INT
VAR_INPUT
    byDa      : BYTE;  // 目的地址
    bySa      : BYTE;  // 源地址
    byFc      : BYTE;  // 功能码
    byDataSum : BYTE;  // 数据域和
    byRxFcs   : BYTE;  // 收到 FCS
END_VAR
VAR_OUTPUT
    byFcs : BYTE;      // 计算 FCS
    bMatch: BOOL;      // 一致
END_VAR
VAR CONSTANT
    DL_256 : INT := 256;
END_VAR
VAR
    nSum : INT;
END_VAR

byFcs := 16#00;
bMatch := FALSE;

// 段 1｜累加并取模 256
nSum := BYTE_TO_INT(byDa) + BYTE_TO_INT(bySa) + BYTE_TO_INT(byFc) + BYTE_TO_INT(byDataSum);
nSum := nSum - (nSum / DL_256) * DL_256;
IF nSum < 0 THEN
    nSum := nSum + DL_256;
END_IF;
byFcs := INT_TO_BYTE(nSum);

// 段 2｜比对
IF byFcs = byRxFcs THEN
    bMatch := TRUE;
END_IF;
FC_DL_DpFrameFcsCalc := BYTE_TO_INT(byFcs);

END_FUNCTION
