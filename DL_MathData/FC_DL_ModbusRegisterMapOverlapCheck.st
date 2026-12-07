(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegisterMapOverlapCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·点表校验
 * 功能 (Function)       :
 *   校验 Modbus 点表：地址块之间是否重叠、覆盖范围内是否有空洞。
 *   现场两类错都直接导致数据错位而不是通信报错，最难查：
 *     ① 重叠：两个块抢同一寄存器，后写的块把前一个块的值覆盖，
 *        表现为"A 点跟着 B 点动"，工艺上完全说不通；
 *     ② 空洞：点表声称 0..99 全采，实际 40..43 未定义，那些地址读回的是
 *        从站未实现区的 0 或异常 0x02，趋势图上是一段持续为 0 的死线，
 *        容易被当成"设备没运行"。
 *   本件按 O(n²) 两两比对（n ≤ 32，最坏 496 次比较，单周期开销可接受），
 *   不做排序——点表顺序本身是人工维护信息，排序会破坏可追溯性。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6 章（地址空间与数量上限）及点表工程惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 只读入参；块数 > 32 时截断并置 bTruncated 提示
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aStart : ARRAY[0..31] OF INT ｜ 各块起始地址（0..65535）
// [IN ] aLen   : ARRAY[0..31] OF INT ｜ 各块长度（寄存器个数，≥1）
// [IN ] nBlocks: INT ｜ 有效块数 0..32
// [OUT] bOverlap : BOOL｜ 存在重叠
// [OUT] nPairs   : INT ｜ 重叠块对数
// [OUT] nFirstA  : INT ｜ 首个冲突块下标（无则 -1）
// [OUT] nFirstB  : INT ｜ 与之冲突的另一块下标（无则 -1）
// [OUT] nHoleRegs: INT ｜ 覆盖区间内的空洞寄存器个数
// [OUT] nLowAddr : INT ｜ 最低起始地址（无块时为 0）
// [OUT] nHighAddr: INT ｜ 最高结束地址（含）
// [OUT] bDense   : BOOL｜ 无重叠且无空洞
// [OUT] bTruncated : BOOL｜ 块数超过 32 被截断
// 计算口径 / formula: 块 i=[s, s+l-1]；重叠判据 s1<=e2 且 s2<=e1；
//                     空洞 = (总跨度寄存器数) − (各块长度之和)
// 调用示例 / usage:
//   bOk := FC_DL_ModbusRegisterMapOverlapCheck(aStart := aS, aLen := aL, nBlocks := 12,
//            bOverlap => bOv, nPairs => nP, nFirstA => nFa, nFirstB => nFb,
//            nHoleRegs => nHole, nLowAddr => nLo, nHighAddr => nHi,
//            bDense => bDe, bTruncated => bTr);
//   IF bOv THEN 报"点表重叠 块#nFa 与 块#nFb"; END_IF
// 扫描周期 / scan:  配置装载时调用一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusRegisterMapOverlapCheck : BOOL
VAR_INPUT
    aStart  : ARRAY[0..31] OF INT;
    aLen    : ARRAY[0..31] OF INT;
    nBlocks : INT;
END_VAR
VAR_OUTPUT
    bOverlap   : BOOL;
    nPairs     : INT;
    nFirstA    : INT;
    nFirstB    : INT;
    nHoleRegs  : INT;
    nLowAddr   : INT;
    nHighAddr  : INT;
    bDense     : BOOL;
    bTruncated : BOOL;
END_VAR
VAR
    nN     : INT;
    i      : INT;
    j      : INT;
    nS1    : INT;
    nE1    : INT;
    nS2    : INT;
    nE2    : INT;
    nSumLen : INT;
    nSpan  : INT;
    nValid : INT;
END_VAR

bOverlap   := FALSE;
nPairs     := 0;
nFirstA    := -1;
nFirstB    := -1;
nHoleRegs  := 0;
nLowAddr   := 0;
nHighAddr  := 0;
bDense     := FALSE;
bTruncated := FALSE;

// 段 1｜块数收敛：负数按 0，超过 32 截断（数组定长，不透传变长）
nN := nBlocks;
IF nN < 0 THEN
    nN := 0;
END_IF;
IF nN > 32 THEN
    nN := 32;
    bTruncated := TRUE;
END_IF;
IF nN = 0 THEN
    FC_DL_ModbusRegisterMapOverlapCheck := FALSE;
    RETURN;
END_IF;

// 段 2｜有效块筛选与跨度：长度 <1 的块视为无效，不计入跨度（否则空洞统计失真）
nValid := 0;
nSumLen := 0;
nLowAddr := 65535;
nHighAddr := 0;
FOR i := 0 TO 31 DO
    IF i < nN THEN
        IF aLen[i] >= 1 THEN
            nValid := nValid + 1;
            nSumLen := nSumLen + aLen[i];
            IF aStart[i] < nLowAddr THEN
                nLowAddr := aStart[i];
            END_IF;
            IF (aStart[i] + aLen[i] - 1) > nHighAddr THEN
                nHighAddr := aStart[i] + aLen[i] - 1;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

IF nValid = 0 THEN
    nLowAddr := 0;
    nHighAddr := 0;
    FC_DL_ModbusRegisterMapOverlapCheck := FALSE;
    RETURN;
END_IF;

// 段 3｜两两重叠：闭区间相交判据（端点相接不算重叠）
FOR i := 0 TO 31 DO
    IF i < nN THEN
        IF aLen[i] >= 1 THEN
            nS1 := aStart[i];
            nE1 := aStart[i] + aLen[i] - 1;
            FOR j := 0 TO 31 DO
                IF (j < nN) AND (j > i) THEN
                    IF aLen[j] >= 1 THEN
                        nS2 := aStart[j];
                        nE2 := aStart[j] + aLen[j] - 1;
                        IF (nS1 <= nE2) AND (nS2 <= nE1) THEN
                            nPairs := nPairs + 1;
                            IF nFirstA < 0 THEN
                                nFirstA := i;
                                nFirstB := j;
                            END_IF;
                        END_IF;
                    END_IF;
                END_IF;
            END_FOR;
        END_IF;
    END_IF;
END_FOR;
bOverlap := (nPairs > 0);

// 段 4｜空洞：跨度减去长度和；重叠会把差值算成负，故先判重叠再算空洞
nSpan := nHighAddr - nLowAddr + 1;
IF bOverlap THEN
    nHoleRegs := 0;                    // 重叠时"空洞"无意义，避免给出误导性数字
    bDense := FALSE;
ELSE
    nHoleRegs := nSpan - nSumLen;
    IF nHoleRegs < 0 THEN
        nHoleRegs := 0;                // 理论不可达，防御
    END_IF;
    bDense := (nHoleRegs = 0);
END_IF;

FC_DL_ModbusRegisterMapOverlapCheck := bDense;
END_FUNCTION
