(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodAsepticPressureCascade
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·无菌
 * 功能 (Function)       :
 *   无菌区四级压差级联判定：从无菌区到非洁净区必须逐级递减且每级差不小于下限。
 *   只判“正压”不够——两级同时掉压时差值仍可能为正，但气流已经反向，
 *   所以判据是相邻级差（aPress[i] − aPress[i+1] ≥ fMinDelta），不是绝对压差。
 *   另给 bAbsOk 判无菌区绝对正压（相对室外 ≥ 10 Pa），两个判据独立输出，
 *   因为绝对正压失效（门被吸开）与级联失效（交叉污染）是两类风险。
 *   最差级号用于定位是哪一级先掉，便于直接指到房间号。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB 50457（医药工业洁净厂房）、ISO 14644-4（洁净室设计）、EHEDG Doc.8（无菌灌装）、GB 12693 第 5 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；输入数组固定 4 级，压差 <−200 Pa 视为表计故障返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aPress_pa     : ARRAY[0..3] OF REAL      ｜ 四级压差 Pa（0 无菌区最高）
// [IN  ] fMinDelta_pa  : REAL                     ｜ 相邻级最小压差 Pa（典型 5.0）
// [IN  ] fMinAbs_pa    : REAL                     ｜ 无菌区绝对正压下限 Pa（典型 10.0）
// [OUT ] fMinGap_pa    : REAL                     ｜ 最小相邻级差 Pa
// [OUT ] nWorstLevel   : INT                      ｜ 最小级差所在级号 0..2（无违例为 −1）
// [OUT ] nViol         : INT                      ｜ 违例级数
// [OUT ] bAbsOk        : BOOL                     ｜ 无菌区绝对正压达标
// [OUT ] bCascadeOk    : BOOL                     ｜ 级联无违例
// 计算口径 / formula: gap_i = aPress[i]−aPress[i+1]；viol 计数 gap_i < fMinDelta；minGap = min(gap_i)
// 调用示例 / usage:
//   bOk := FC_DL_FoodAsepticPressureCascade(aPress_pa := aP, fMinDelta_pa := 5.0,
//            fMinAbs_pa := 10.0, fMinGap_pa => fGap, nWorstLevel => nW,
//            nViol => nV, bAbsOk => bAbs, bCascadeOk => bCas);
//   // aP = [35, 28, 26, 2]：gap = [7, 2, 24] → 第 1 级只差 2 Pa < 5 → 违例 1，nWorstLevel = 1
//   // 绝对压差 35 ≥ 10 合格，但级联已破 —— 典型“压力还在、气流已乱”的失效
// 扫描周期 / scan:  每周期调用（1 s 级）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodAsepticPressureCascade : BOOL
VAR_INPUT
    aPress_pa      : ARRAY[0..3] OF REAL;
    fMinDelta_pa   : REAL;
    fMinAbs_pa     : REAL;
END_VAR
VAR_OUTPUT
    fMinGap_pa     : REAL;
    nWorstLevel    : INT;
    nViol          : INT;
    bAbsOk         : BOOL;
    bCascadeOk     : BOOL;
END_VAR
VAR
    i              : INT;
    fGap           : REAL;
    fMin           : REAL;
    nW             : INT;
    nV             : INT;
END_VAR
FC_DL_FoodAsepticPressureCascade := FALSE;
fMinGap_pa := 0.0; nWorstLevel := -1; nViol := 0; bAbsOk := FALSE; bCascadeOk := FALSE;

// 段 1｜输入域：四级压差都要在表计量程内
FOR i := 0 TO 3 DO
    IF (aPress_pa[i] < -200.0) OR (aPress_pa[i] > 500.0) THEN
        RETURN;
    END_IF;
END_FOR;
IF (fMinDelta_pa <= 0.0) OR (fMinAbs_pa < 0.0) THEN
    RETURN;
END_IF;

// 段 2｜相邻级差：判据是级差不是绝对压差
fMin := 1.0E6;
nV := 0;
nW := -1;
FOR i := 0 TO 2 DO
    fGap := aPress_pa[i] - aPress_pa[i + 1];
    IF fGap < fMin THEN
        fMin := fGap;
        nW := i;
    END_IF;
    IF fGap < fMinDelta_pa THEN
        nV := nV + 1;
    END_IF;
END_FOR;
fMinGap_pa := fMin;
nViol := nV;
IF nV > 0 THEN
    nWorstLevel := nW;
END_IF;

// 段 3｜绝对正压独立判：与级联失效是两类风险
IF aPress_pa[0] >= fMinAbs_pa THEN
    bAbsOk := TRUE;
END_IF;
IF nV = 0 THEN
    bCascadeOk := TRUE;
END_IF;
FC_DL_FoodAsepticPressureCascade := TRUE;
END_FUNCTION
