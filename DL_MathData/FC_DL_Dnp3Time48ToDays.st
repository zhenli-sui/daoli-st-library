(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3Time48ToDays
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 48 位时间戳解码：自 1970-01-01 UTC 起的毫秒数，6 字节小端。
 *   48 位最大约 8.9e12 ms，远超 32 位有符号上限（2.1e9，约 24.8 天），
 *   直接用 DINT 累加必然溢出——这是 2038 问题在协议层的翻版。
 *   本件改用 LINT 中间量，输出拆成"天数 + 当日毫秒"，两个都在 DINT 范围内，
 *   上层换算成年月日只需常规日历算法，不必依赖 64 位运算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.6 节（时间戳格式与字节序）、
 *                         第 4.6.1 节（48 位同步时间）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 输入 6 字节小端；输出 nDay 为自 1970-01-01 起的天数，nMsOfDay 为当日毫秒 [0,86399999]
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   aBuf 时间戳字节（定长 6，aBuf[1] 为最低字节）
// 计算口径 / formula:
//   ms = Σ b[k]·256^(k-1)；nDay = ms / 86400000；nMsOfDay = ms MOD 86400000
//   86400000 = 24·3600·1000，漏乘 1000 会把日期算到 1970 年附近
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3Time48ToDays(aBuf := aT, nDay => nD, nMsOfDay => nMs,
//           nHour => nH, nMin => nM, nSec => nS, bNotSet => bNS);
//   // 全 0 表示"未同步"，此时 bNotSet=TRUE，上层不应把它当 1970-01-01 处理
// 扫描周期 / 每解析一个时间戳一次
// 运行环境 / env: IEC 61131-3 标准 ST；内部使用 LINT，目标须支持 64 位整数
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3Time48ToDays : BOOL
VAR_INPUT
    aBuf : ARRAY[1..6] OF BYTE;
END_VAR
VAR_OUTPUT
    nDay     : DINT;
    nMsOfDay : DINT;
    nHour    : INT;
    nMin     : INT;
    nSec     : INT;
    bNotSet  : BOOL;   // 48 位全 0 = 未同步
    bOk      : BOOL;
END_VAR
VAR
    liMs  : LINT;
    nI    : INT;
    liPow : LINT;
    nSum  : DINT;
END_VAR

nDay := 0;
nMsOfDay := 0;
nHour := 0;
nMin := 0;
nSec := 0;
bNotSet := FALSE;
bOk := FALSE;

// 段 1｜全零判"未同步"：协议约定 0 表示时间无效，不是 1970-01-01
nSum := 0;
FOR nI := 1 TO 6 DO
    nSum := nSum + BYTE_TO_INT(aBuf[nI]);
END_FOR;
IF nSum = 0 THEN
    bNotSet := TRUE;
    bOk := FALSE;
ELSE
    // 段 2｜按 256 幂累加（用 LINT，DINT 在 2.1e9 处溢出＝24.8 天）
    liMs := 0;
    liPow := 1;
    FOR nI := 1 TO 6 DO
        liMs := liMs + BYTE_TO_LINT(aBuf[nI]) * liPow;
        liPow := liPow * 256;
    END_FOR;

    nDay := LINT_TO_DINT(liMs / 86400000);
    nMsOfDay := LINT_TO_DINT(liMs MOD 86400000);

    // 段 3｜当日时分秒（便于直接显示与 SOE 排序核对）
    nHour := nMsOfDay / 3600000;
    nMin := (nMsOfDay / 60000) MOD 60;
    nSec := (nMsOfDay / 1000) MOD 60;
    IF nHour > 23 THEN
        nHour := 23;
    END_IF;
    bOk := TRUE;
END_IF;

FC_DL_Dnp3Time48ToDays := bOk;
END_FUNCTION
