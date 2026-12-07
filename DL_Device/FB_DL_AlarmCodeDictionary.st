(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmCodeDictionary
 * 类型 (Type)           : FB（16 项查表，无跨周期记忆）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 故障码字典查表：把设备/驱动器返回的整数故障码翻译成「等级 +
 *                         文本索引」。设备族多、码表不统一时，把码表按设备类型装进不同
 *                         实例即可，不必为每台设备写一套 IF 链。文本本体留在 HMI 语言表里，
 *                         本块只给索引，避免程序内塞长字符串。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 7 章「报警类与优先级
 *                         分派」、IEC 61131-3 第 3 版数组查表语义，以及现场驱动器手册
 *                         「故障码—原因—处置」表的分级惯例（info/warn/fault/critical）；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         纯整数比较，不用字符串函数，零厂商方言。
 * 接口约定 (Contract)   : 码表由调用方在初始化期装入（aTblCode/aTblLevel/aTblText），本块
 *                         只读不写；nTblSize 超出 0..16 时按 16 截断。查不到时 nLevel=3
 *                         （未知级）且 nTextIdx=-1、bFound=FALSE，禁止把未知码静默当正常。
 *                         码表内重复码以「先出现者」为准，便于基表在前、覆写在后的组表习惯。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL  ｜ 使能；FALSE 时输出 bFound=FALSE，不查表
// [IN   ] nCode     : INT   ｜ 待查故障码（与 SOE 记录同一编号体系）
// [IN   ] nTblSize  : INT   ｜ 码表有效条目数，0..16
// [IN   ] aTblCode  : ARRAY[0..15] OF INT ｜ 码表：故障码
// [IN   ] aTblLevel : ARRAY[0..15] OF INT ｜ 码表：等级 0 提示 1 警告 2 故障 3 严重
// [IN   ] aTblText  : ARRAY[0..15] OF INT ｜ 码表：文本索引（对应 HMI 语言表条目号）
// [OUT  ] nLevel    : INT   ｜ 命中等级 0..3；未命中为 3（按最严重处理，安全侧）
// [OUT  ] nTextIdx  : INT   ｜ 命中文本索引；未命中为 -1
// [OUT  ] bFound    : BOOL  ｜ TRUE = 码表中有此码
// 查表口径 / rule: 线性顺序扫描 0..nTblSize-1，首个相等即返回；命中后不再扫描，
//   因此同码多义时以索引小者为准（基表置于前部即可获得期望优先级）
// 调用示例 / usage: fbDict(bEn := TRUE, nCode := nDrvFault, nTblSize := 12,
//   aTblCode := aDrvCode, aTblLevel := aDrvLevel, aTblText := aDrvText);
//   sMsg := aLangText[fbDict.nTextIdx];   // 索引 -1 时按「未知故障」分支处理
// 扫描周期 / scan:  每扫描调用一次；码不变时可只在码变化时调用以节省扫描时间
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmCodeDictionary
VAR_INPUT
    bEn       : BOOL;
    nCode     : INT;
    nTblSize  : INT;
    aTblCode  : ARRAY[0..15] OF INT;
    aTblLevel : ARRAY[0..15] OF INT;
    aTblText  : ARRAY[0..15] OF INT;
END_VAR
VAR_OUTPUT
    nLevel   : INT;
    nTextIdx : INT;
    bFound   : BOOL;
END_VAR
VAR
    i   : INT;
    nN  : INT;
END_VAR

nLevel := 3;
nTextIdx := -1;
bFound := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

nN := nTblSize;
IF nN < 0 THEN
    nN := 0;
ELSIF nN > 16 THEN
    nN := 16;
END_IF;

FOR i := 0 TO 15 DO
    IF i >= nN THEN
        EXIT;
    END_IF;
    IF aTblCode[i] = nCode THEN
        nLevel := aTblLevel[i];
        nTextIdx := aTblText[i];
        bFound := TRUE;
        EXIT;
    END_IF;
END_FOR;

END_FUNCTION_BLOCK
