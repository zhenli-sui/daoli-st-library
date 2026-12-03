(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SeqNumberWrapCompare
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 序号回绕比较（serial number arithmetic，RFC 1982 语义）。协议
 *                         序号只有 4/8/12 位，跑到 15 就回绕到 0；直接用 `>` 比较会在回绕
 *                         那一拍把新帧判成旧帧，于是「每隔一段时间丢一帧、且丢的帧号固定」。
 *                         本件把相差超过半个环的值解释为「跨回绕」，给出正确的新旧关系。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 1982 "Serial Number Arithmetic"
 *                         第 3 节（比较需以半个序号空间为界）与 IEC 61131-3 第 3 版整数语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯整数运算。
 * 接口约定 (Contract)   : nMod 为序号空间大小（如 16 / 256 / 4096），必须 ≥2；
 *                         nA、nB 允许超出 [0,nMod) 区间，内部先取模再比较；
 *                         返回 1 = A 比 B 新，0 = 相同，-1 = A 比 B 旧（或不可判定）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nA   : INT ｜ 序号 A（如本周期收到的序号）
// [IN   ] nB   : INT ｜ 序号 B（如上次已处理的序号）
// [IN   ] nMod : INT ｜ 序号空间大小，≥2（16 位序号给 16，8 位给 256）
// [OUT  ] bSame : BOOL ｜ 取模后相等
// [OUT  ] bAmbiguous : BOOL ｜ 差值恰为半个环，无法判定新旧（协议要求不得出现）
// [RET  ] -1 / 0 / 1
// 计算口径 / formula: d = (A - B) MOD nMod；若 d = 0 → 0；d < nMod/2 → 1；
//   d > nMod/2 → -1；d = nMod/2 → 0 并置 bAmbiguous
// 调用示例 / usage: nCmp := FC_DL_SeqNumberWrapCompare(nA := nRxSeq, nB := nLastSeq,
//   nMod := 16, bSame => bS, bAmbiguous => bAmbig); IF nCmp = 1 THEN bNewFrame := TRUE; END_IF
// 扫描周期 / scan:  FUNCTION 无状态；每收到一帧调用一次，nLastSeq 由调用方在接收成功后更新
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SeqNumberWrapCompare : INT
VAR_INPUT
    nA   : INT;
    nB   : INT;
    nMod : INT;
END_VAR
VAR_OUTPUT
    bSame      : BOOL;
    bAmbiguous : BOOL;
END_VAR
VAR
    a    : INT;
    b    : INT;
    d    : INT;
    half : INT;
END_VAR

bSame := FALSE;
bAmbiguous := FALSE;
FC_DL_SeqNumberWrapCompare := 0;

IF nMod < 2 THEN
    bAmbiguous := TRUE;
    RETURN;
END_IF;

(* 先归一到 [0, nMod) *)
a := nA MOD nMod;
IF a < 0 THEN
    a := a + nMod;
END_IF;
b := nB MOD nMod;
IF b < 0 THEN
    b := b + nMod;
END_IF;

IF a = b THEN
    bSame := TRUE;
    FC_DL_SeqNumberWrapCompare := 0;
    RETURN;
END_IF;

d := a - b;
IF d < 0 THEN
    d := d + nMod;
END_IF;

half := nMod / 2;
IF d = half THEN
    bAmbiguous := TRUE;                            (* 半环处新旧不可判 *)
    FC_DL_SeqNumberWrapCompare := 0;
ELSIF d < half THEN
    FC_DL_SeqNumberWrapCompare := 1;               (* A 在 B 之后，跨过回绕也算新 *)
ELSE
    FC_DL_SeqNumberWrapCompare := -1;
END_IF;

END_FUNCTION
