(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultCodeDictVerify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·故障码字典
 * 功能 (Function)       :
 *   故障码字典完整性校验：重复码、段内空洞、越界码、是否升序。字典里一个重复码
 *   会让 HMI 随机显示两种解释；一个空洞会让本该报的故障落成"未知码"。这些
 *   问题在编译期发现不了，只能在加载字典时校验。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 第 2 版
 *                         附录 B（诊断信息组织）与 ISA-18.2 第 6.4 节报警码管理
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 空洞按"段内未出现的码值个数"计，不逐码列举
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aCode[1..16] : 字典码值（应为升序）
//   nLen      : 有效项数 [1..16]
//   nSegLo/nSegHi : 声明码段 [0..32767]
// 计算口径 / formula:
//   dup = Σ(n-1 次与前项相等)；gap = (segHi-segLo+1) - 去重后码数 - 段外码数
// 调用示例 / usage:
//   bOk := FC_FaultCodeDictVerify(aCode := aC, nLen := 12, nSegLo := 100,
//           nSegHi := 199, nDup => nD, nGap => nG, bAscending => bAsc);
// 扫描周期 / 字典加载时一次（启动期）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FaultCodeDictVerify : BOOL
VAR_INPUT
    aCode  : ARRAY[1..16] OF INT;
    nLen   : INT;
    nSegLo : INT;
    nSegHi : INT;
END_VAR
VAR_OUTPUT
    nDup       : INT;    // 重复码个数
    nGap       : INT;    // 段内空洞个数
    nOutOfSeg  : INT;    // 段外码个数
    bAscending : BOOL;   // 严格升序（无重复）
    bValid     : BOOL;   // 无重复、无越界（空洞允许，仅提示）
END_VAR
VAR
    i : INT;
    j : INT;
    nSpan : DINT;
    nInSeg : INT;
    nUnique : INT;
    bDupSeen : BOOL;
END_VAR

// 段 1｜预置
nDup := 0;
nGap := 0;
nOutOfSeg := 0;
bAscending := TRUE;
bValid := FALSE;

// 段 2｜守卫
IF (nLen < 1) OR (nLen > 16) THEN
    FC_DL_FaultCodeDictVerify := FALSE;
    RETURN;
END_IF;
IF (nSegLo < 0) OR (nSegHi < nSegLo) OR (nSegHi > 32767) THEN
    FC_DL_FaultCodeDictVerify := FALSE;
    RETURN;
END_IF;

// 段 3｜重复与升序
FOR i := 2 TO nLen DO
    IF aCode[i] <= aCode[i - 1] THEN
        bAscending := FALSE;
        IF aCode[i] = aCode[i - 1] THEN
            nDup := nDup + 1;
        END_IF;
    END_IF;
END_FOR;

// 段 4｜段内 / 段外与去重计数
nInSeg := 0;
FOR i := 1 TO nLen DO
    IF (aCode[i] < nSegLo) OR (aCode[i] > nSegHi) THEN
        nOutOfSeg := nOutOfSeg + 1;
    ELSE
        nInSeg := nInSeg + 1;
    END_IF;
END_FOR;
nUnique := nInSeg;
FOR i := 1 TO nLen DO
    bDupSeen := FALSE;
    FOR j := 1 TO i - 1 DO
        IF (aCode[j] = aCode[i]) AND ((aCode[i] >= nSegLo) AND (aCode[i] <= nSegHi)) THEN
            bDupSeen := TRUE;
        END_IF;
    END_FOR;
    IF bDupSeen THEN
        nUnique := nUnique - 1;
    END_IF;
END_FOR;

// 段 5｜空洞
nSpan := nSegHi - nSegLo + 1;
IF nUnique >= 0 THEN
    nGap := DINT_TO_INT(nSpan) - nUnique;
    IF nGap < 0 THEN
        nGap := 0;
    END_IF;
END_IF;

IF (nDup = 0) AND (nOutOfSeg = 0) THEN
    bValid := TRUE;
END_IF;
FC_DL_FaultCodeDictVerify := TRUE;
END_FUNCTION
