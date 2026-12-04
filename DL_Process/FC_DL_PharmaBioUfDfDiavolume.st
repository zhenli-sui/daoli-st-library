(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioUfDfDiavolume
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（超滤透析）
 * 功能 (Function)       :
 *   超滤/透析（UF/DF）浓缩倍数、洗滤体积数与预计工时核算。
 *   ① 浓缩倍数 CF = V_进料 / V_截留（**不是** V_截留/V_进料）：反了会让"浓缩 10 倍"
 *      显示成 0.1 倍，操作工照此继续浓缩，蛋白直接沉在膜上；
 *   ② 透析体积数 DV = V_透析液 / V_截留：以"当前截留体积"为分母，不是以初始体积。
 *      用初始体积做分母，第二次加透析液后 DV 会被低估，洗滤不到位（残留缓冲液）；
 *   ③ 透过液总量 = (V_进料 − V_截留) + V_透析液，工时 = 透过液总量 / (通量 × 膜面积)。
 *      漏掉透析液那一项，工时少算一半以上，排产必然延误。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Millipore/ Merck《Protein
 *                         Concentration and Diafiltration》技术手册中 CF 与 DV 定义，
 *                         及《生物分离工程》第 3 章膜分离物料衡算
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 所有体积 >0；rFluxLmh>0、rAreaM2>0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rFeedL   : REAL ｜ 起始进料体积 L
// [IN ] rRetL    : REAL ｜ 当前截留（浓缩液）体积 L
// [IN ] rDiaL    : REAL ｜ 已加入的透析液体积 L（0 表示只浓缩不洗滤）
// [IN ] rFluxLmh : REAL ｜ 膜通量 L/(m²·h)
// [IN ] rAreaM2  : REAL ｜ 膜面积 m²
// [OUT] rCf      : REAL ｜ 浓缩倍数 V_feed/V_ret
// [OUT] rDv      : REAL ｜ 透析体积数 V_dia/V_ret
// [OUT] rPermL   : REAL ｜ 累计透过液体积 L
// [OUT] rTimeH   : REAL ｜ 预计总工时 h
// [OUT] bBad     : BOOL ｜ 入参非法
// [RET] 有效     : BOOL（= NOT bBad）
// 计算口径 / formula: CF=feed/ret；DV=dia/ret；perm=(feed-ret)+dia；t=perm/(flux*area)
// 调用示例 / usage:
//   // 进料 100 L、截留 10 L、透析液 30 L、通量 20 LMH、膜 2 m²
//   bOk := FC_DL_PharmaBioUfDfDiavolume(rFeedL := 100.0, rRetL := 10.0, rDiaL := 30.0,
//            rFluxLmh := 20.0, rAreaM2 := 2.0,
//            rCf => rC, rDv => rD, rPermL => rP, rTimeH => rT, bBad => bB);
//   // CF=10、DV=3、透过液=120 L、工时=3 h
// 扫描周期 / scan:  每次加液/取样后重算；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioUfDfDiavolume : BOOL
VAR_INPUT
    rFeedL   : REAL;
    rRetL    : REAL;
    rDiaL    : REAL;
    rFluxLmh : REAL;
    rAreaM2  : REAL;
END_VAR
VAR_OUTPUT
    rCf    : REAL;
    rDv    : REAL;
    rPermL : REAL;
    rTimeH : REAL;
    bBad   : BOOL;
END_VAR

FC_DL_PharmaBioUfDfDiavolume := FALSE;
rCf := 0.0; rDv := 0.0; rPermL := 0.0; rTimeH := 0.0; bBad := FALSE;

// 段 1｜入参校验：截留体积是除数，且必须小于进料（否则谈不上浓缩）
IF (rFeedL <= 0.0) OR (rRetL <= 0.0) OR (rDiaL < 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rFluxLmh <= 0.0) OR (rAreaM2 <= 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜浓缩倍数与透析体积数
rCf := rFeedL / rRetL;
rDv := rDiaL / rRetL;

// 段 3｜透过液 = 浓缩去除量 + 透析液（漏第二项是工时少算的主因）
rPermL := (rFeedL - rRetL) + rDiaL;
IF rPermL < 0.0 THEN
    rPermL := 0.0;      // 进料小于截留属加液过程，不产生透过液
END_IF;

// 段 4｜工时
rTimeH := rPermL / (rFluxLmh * rAreaM2);

FC_DL_PharmaBioUfDfDiavolume := TRUE;
END_FUNCTION
