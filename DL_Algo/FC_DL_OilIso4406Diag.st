(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilIso4406Diag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   油液颗粒污染度 ISO 4406 编码：≥4/≥6/≥14 µm 三档粒子数（个/mL）各自按 2 倍递增
 *      区间落到编码值，取最高码作为整体等级。计算用 log2 直接推区间——ISO 表每一码
 *      是上一码的下限翻倍，故 code = ceil(log2(计数/0.01))，与查表等价但不用维护 28 行
 *      常量表。取最高码而不是平均，是因为油里的失效主导项永远是最大颗粒。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入三档粒子计数（个/mL）、目标等级；输出三档编码、最差编码与超标判定
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCnt4          : DINT                     ｜ ≥4 µm 计数 个/mL
// [IN  ] nCnt6          : DINT                     ｜ ≥6 µm 计数 个/mL
// [IN  ] nCnt14         : DINT                     ｜ ≥14 µm 计数 个/mL
// [IN  ] nTarget        : INT                      ｜ 目标等级码
// [OUT ] nCode4         : INT                      ｜ ≥4 µm 编码
// [OUT ] nCode6         : INT                      ｜ ≥6 µm 编码
// [OUT ] nCode14        : INT                      ｜ ≥14 µm 编码
// [OUT ] nWorst         : INT                      ｜ 最差编码
// [OUT ] bOverTarget    : BOOL                     ｜ 超目标等级
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fC             : REAL                     ｜ 计数转实数
// [LOC ] nC             : INT                      ｜ 编码中间量
// [LOC ] k              : INT                      ｜ 档循环
// 计算口径 / formula:
//   code = ceil(log2(计数/0.01))，钳到 1..28；计数为 0 时编码 0；超标 = 最差码 > 目标码
// 调用示例 / usage:
//   r := FC_DL_OilIso4406Diag(nCnt4 := 2500, nCnt6 := 640, nCnt14 := 80,
//                nTarget := 18, nCode4 => 18, nCode6 => 16,
//                nCode14 => 13, nWorst => 18, bOverTarget => FALSE,
//                bOk => TRUE);
//   // 编码 18/16/13，最差 18 等于目标 18 判未超标 → nCode4=18；nCode6=16；nCode14=13；nWorst=18；bOverTarget=FALSE；bOk=TRUE
// 扫描周期 / scan:  每次油样检测后调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OilIso4406Diag : BOOL
VAR_INPUT
    nCnt4          : DINT                      ;  // ≥4 µm 计数 个/mL / Count 4
    nCnt6          : DINT                      ;  // ≥6 µm 计数 个/mL / Count 6
    nCnt14         : DINT                      ;  // ≥14 µm 计数 个/mL / Count 14
    nTarget        : INT                       ;  // 目标等级码 / Target code
END_VAR
VAR_OUTPUT
    nCode4         : INT                       ;  // ≥4 µm 编码 / Code 4
    nCode6         : INT                       ;  // ≥6 µm 编码 / Code 6
    nCode14        : INT                       ;  // ≥14 µm 编码 / Code 14
    nWorst         : INT                       ;  // 最差编码 / Worst code
    bOverTarget    : BOOL                      ;  // 超目标等级 / Over target
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fC             : REAL                      ;  // 计数转实数 / Count real
    nC             : INT                       ;  // 编码中间量 / Code scratch
    k              : INT                       ;  // 档循环 / Loop
END_VAR
VAR CONSTANT
    DL_VB_ISO_BASE            : REAL     := 0.01             ;  // 编码基准 个/mL / Base
    DL_VB_ISO_LN2             : REAL     := 0.693147         ;  // ln2 / ln2
    DL_VB_ISO_MAX             : INT      := 28               ;  // 最大编码 / Code max
END_VAR
(* 段 0：出口预置 *)
FC_DL_OilIso4406Diag := FALSE;
nCode4 := 0; nCode6 := 0; nCode14 := 0; nWorst := 0; bOverTarget := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF (nCnt4 < 0) OR (nCnt6 < 0) OR (nCnt14 < 0) THEN RETURN; END_IF;
IF (nTarget < 0) OR (nTarget > DL_VB_ISO_MAX) THEN RETURN; END_IF;

(* 段 2：≥4 µm *)
IF nCnt4 > 0 THEN
    fC := DINT_TO_REAL(nCnt4) / DL_VB_ISO_BASE;
    nC := REAL_TO_INT(LN(fC) / DL_VB_ISO_LN2);
    IF INT_TO_REAL(nC) < LN(fC) / DL_VB_ISO_LN2 THEN nC := nC + 1; END_IF;
    IF nC < 1 THEN nC := 1; END_IF;
    IF nC > DL_VB_ISO_MAX THEN nC := DL_VB_ISO_MAX; END_IF;
    nCode4 := nC;
END_IF;

(* 段 3：≥6 µm *)
IF nCnt6 > 0 THEN
    fC := DINT_TO_REAL(nCnt6) / DL_VB_ISO_BASE;
    nC := REAL_TO_INT(LN(fC) / DL_VB_ISO_LN2);
    IF INT_TO_REAL(nC) < LN(fC) / DL_VB_ISO_LN2 THEN nC := nC + 1; END_IF;
    IF nC < 1 THEN nC := 1; END_IF;
    IF nC > DL_VB_ISO_MAX THEN nC := DL_VB_ISO_MAX; END_IF;
    nCode6 := nC;
END_IF;

(* 段 4：≥14 µm *)
IF nCnt14 > 0 THEN
    fC := DINT_TO_REAL(nCnt14) / DL_VB_ISO_BASE;
    nC := REAL_TO_INT(LN(fC) / DL_VB_ISO_LN2);
    IF INT_TO_REAL(nC) < LN(fC) / DL_VB_ISO_LN2 THEN nC := nC + 1; END_IF;
    IF nC < 1 THEN nC := 1; END_IF;
    IF nC > DL_VB_ISO_MAX THEN nC := DL_VB_ISO_MAX; END_IF;
    nCode14 := nC;
END_IF;

(* 段 5：取最差码 *)
nWorst := nCode4;
IF nCode6 > nWorst THEN nWorst := nCode6; END_IF;
IF nCode14 > nWorst THEN nWorst := nCode14; END_IF;

bOverTarget := nWorst > nTarget;
bOk := TRUE;
FC_DL_OilIso4406Diag := bOverTarget;
END_FUNCTION
