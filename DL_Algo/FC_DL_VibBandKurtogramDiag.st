(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibBandKurtogramDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   峭度选带（kurtogram 简化判读）：对预先分好的若干频带各自算时域峭度，取峭度最大
 *      且显著高于次高者的带作为解调带。为什么要"且显著"：两个带峭度接近时，选带结果
 *      会随采集窗口在两者间跳变，包络谱跟着跳，趋势图变成锯齿。所以本件同时要求
 *      绝对门槛（≥4）与相对门槛（≥1.5 倍次高），不满足就明确返回"不判"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入各频带峭度、带数；输出最佳带号、最佳/次高峭度与脉冲性判定
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBandKurt      : ARRAY[0..5] OF REAL      ｜ 各带峭度
// [IN  ] nBands         : INT                      ｜ 带数 2..6
// [OUT ] nBestBand      : INT                      ｜ 最佳带号 0 基
// [OUT ] fBestKurt      : REAL                     ｜ 最佳带峭度
// [OUT ] fSecondKurt    : REAL                     ｜ 次高峭度
// [OUT ] bImpulsive     : BOOL                     ｜ 存在脉冲带
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] k              : INT                      ｜ 带循环
// [LOC ] v              : REAL                     ｜ 当前值
// 计算口径 / formula:
//   取峭度最大带；bImpulsive = 最佳 ≥ 4.0 且 最佳 ≥ 1.5×次高
// 调用示例 / usage:
//   r := FC_DL_VibBandKurtogramDiag(aBandKurt := [2.1, 3.4, 7.2, 2.8, 0.0, 0.0], nBands := 4, nBestBand => 2,
//                fBestKurt => 7.2, fSecondKurt => 3.4, bImpulsive => TRUE,
//                bOk => TRUE);
//   // 第 2 带峭度 7.2，次高 3.4，7.2 ≥ 1.5×3.4 且 ≥4 → 判存在脉冲带 → nBestBand=2；fBestKurt=7.2；fSecondKurt=3.4；bImpulsive=TRUE；bOk=TRUE
// 扫描周期 / scan:  每次采集后按频带表调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibBandKurtogramDiag : BOOL
VAR_INPUT
    aBandKurt      : ARRAY[0..5] OF REAL       ;  // 各带峭度 / Band kurtosis
    nBands         : INT                       ;  // 带数 2..6 / Bands
END_VAR
VAR_OUTPUT
    nBestBand      : INT                       ;  // 最佳带号 0 基 / Best band
    fBestKurt      : REAL                      ;  // 最佳带峭度 / Best kurt
    fSecondKurt    : REAL                      ;  // 次高峭度 / Second kurt
    bImpulsive     : BOOL                      ;  // 存在脉冲带 / Impulsive
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    k              : INT                       ;  // 带循环 / Loop
    v              : REAL                      ;  // 当前值 / Value
END_VAR
VAR CONSTANT
    DL_VB_KURT_MIN            : REAL     := 4.0              ;  // 峭度绝对门槛 / Kurt min
    DL_VB_KURT_RATIO          : REAL     := 1.5              ;  // 相对门槛倍数 / Kurt ratio
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibBandKurtogramDiag := FALSE;
nBestBand := 0; fBestKurt := 0.0; fSecondKurt := 0.0; bImpulsive := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF (nBands < 2) OR (nBands > 6) THEN RETURN; END_IF;

(* 段 2：逐带取最大与次大 *)
FOR k := 0 TO nBands - 1 DO
    v := aBandKurt[k];
    IF v < 0.0 THEN RETURN; END_IF;
    IF v > fBestKurt THEN
        fSecondKurt := fBestKurt;
        fBestKurt := v;
        nBestBand := k;
    ELSIF v > fSecondKurt THEN
        fSecondKurt := v;
    END_IF;
END_FOR;

(* 段 3：脉冲带判定（绝对 + 相对双门槛） *)
bImpulsive := (fBestKurt >= DL_VB_KURT_MIN) AND (fBestKurt >= fSecondKurt * DL_VB_KURT_RATIO);

bOk := TRUE;
FC_DL_VibBandKurtogramDiag := bImpulsive;
END_FUNCTION
