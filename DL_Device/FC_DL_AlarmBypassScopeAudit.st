(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmBypassScopeAudit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·旁路治理
 * 功能 (Function)       :
 *   旁路（bypass/shelve）作用域审计：每条旁路带一个 16 位区域掩码，安全相关区域另给一个掩码，
 *   两者按位与非零即判“该旁路掩盖了安全报警”。这不是重复 InterlockBypassAudit：
 *   那一件查联锁旁路的审批与时限，本件只回答“这条旁路盖到了不该盖的区域没有”。
 *   按位与非零是唯一的判定式；不要用区域编号比较，区域是集合不是序号。
 *   输出 nUnsafe 与首条违规序号，便于直接定位到具体旁路条目。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；IEC 61511-1 第 11.3 节（旁路与维护 override 的管理）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 掩码按位与判定；nCnt 越界返回 FALSE；掩码为 0 视为不覆盖任何区域
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCnt          : INT                      ｜ 旁路条数（1..16）
// [IN  ] aAreaMask     : ARRAY[0..15] OF WORD     ｜ 各条旁路覆盖的区域掩码（bit0..15）
// [IN  ] wSafetyMask   : WORD                     ｜ 安全相关区域掩码
// [OUT ] nUnsafe       : INT                      ｜ 覆盖了安全区域的旁路条数
// [OUT ] nFirstIdx     : INT                      ｜ 首条违规序号（0 基；无则 -1）
// [OUT ] bUnsafe       : BOOL                     ｜ 存在违规旁路
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: unsafe_i = (aAreaMask[i] AND wSafetyMask) <> 0
// 调用示例 / usage:
//   bOk := FC_DL_AlarmBypassScopeAudit(nCnt := 5, aAreaMask := aMask, wSafetyMask := 16#000C,
//            nUnsafe => nU, nFirstIdx => nI, bUnsafe => bU, bOk => bV);
//   // 区域 2/3 为安全区（16#000C），第 4 条掩码 16#0006 → 命中 bit2 → nUnsafe=1, nFirstIdx=3
// 扫描周期 / scan:  旁路申请时与每班巡检各调一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmBypassScopeAudit : BOOL
VAR_INPUT
    nCnt           : INT;
    aAreaMask      : ARRAY[0..15] OF WORD;
    wSafetyMask    : WORD;
END_VAR
VAR_OUTPUT
    nUnsafe        : INT;
    nFirstIdx      : INT;
    bUnsafe        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    wHit           : WORD;
END_VAR
bOk := FALSE; nUnsafe := 0; nFirstIdx := -1; bUnsafe := FALSE;
IF (nCnt < 1) OR (nCnt > 16) THEN
    FC_DL_AlarmBypassScopeAudit := FALSE;
    RETURN;
END_IF;

FOR i := 0 TO nCnt - 1 DO
    wHit := aAreaMask[i] AND wSafetyMask;
    IF wHit <> 16#0000 THEN
        nUnsafe := nUnsafe + 1;
        IF nFirstIdx < 0 THEN
            nFirstIdx := i;
        END_IF;
    END_IF;
END_FOR;

bUnsafe := (nUnsafe > 0);
bOk := TRUE;
FC_DL_AlarmBypassScopeAudit := bOk;
END_FUNCTION
