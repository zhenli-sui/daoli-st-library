(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmThresholdDriftLearn
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·报警治理
 * 功能 (Function)       :
 *   报警阈值漂移自学习（EWMA 均值 + EWMA 方差，逐周期递推）：
 *      基线 e←λ·x+(1−λ)·e；方差 v←λ(x−e)²+(1−λ)·v；带宽 = e±K·sqrt(v)。
 *      与"固定阈值"相比，自适应带能把季节性工况漂移吸收进基线，但同时必须防"基线追着故障跑"：
 *      λ 取 0.02~0.10，且预热周期不足（nLearn<30）时只输出基线、不给报警结论。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 采样值、上周期 EWMA 均值/方差、λ、K、已学习周期数
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSample          : REAL                       ｜ 本周期采样值
// [IN  ] fPrevEwma        : REAL                       ｜ 上周期 EWMA 均值
// [IN  ] fPrevVar         : REAL                       ｜ 上周期 EWMA 方差
// [IN  ] fLambda          : REAL                       ｜ 平滑系数 λ（0.02~0.1）
// [IN  ] fKSigma          : REAL                       ｜ 带宽倍数 K
// [IN  ] nLearnCycles     : int                        ｜ 已学习周期数
// [OUT ] fEwma            : REAL                       ｜ 更新后 EWMA 均值
// [OUT ] fSigma           : REAL                       ｜ 更新后标准差
// [OUT ] fHiLimit         : REAL                       ｜ 上报警带
// [OUT ] fLoLimit         : REAL                       ｜ 下报警带
// [OUT ] bOutOfBand       : BOOL                       ｜ 越带（需确认，不算报警）
// [OUT ] bWarmup          : BOOL                       ｜ 预热不足（n<30）
// [LOC ] nLam             : REAL                       ｜ 钳位后的 λ
// [LOC ] nDev             : REAL                       ｜ 采样偏差
// [LOC ] nVar             : REAL                       ｜ 方差中间量
// 计算口径 / formula: e'=λx+(1−λ)e；v'=λ(x−e')²+(1−λ)v；band=e'±K√v'；n<30 只学习不判
// 调用示例 / usage:
//   bOk := FC_DL_AlarmThresholdDriftLearn(fSample := 112.0, fPrevEwma := 100.0,
//           fPrevVar := 4.0, fLambda := 0.05, fKSigma := 3.0, nLearnCycles := 120,
//           fEwma => fE, fSigma => fSd, fHiLimit => fHi, bOutOfBand => bO);
//   // 期望输出: fE=100.600 fSd=3.209 fHi=110.227 bO=True
// 扫描周期 / scan:  随报警事件或每班一次；纯函数，输入上一周期递推量，可放 500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmThresholdDriftLearn : BOOL
VAR_INPUT
    fSample          : REAL                      ;  // 本周期采样值 / Current sample
    fPrevEwma        : REAL                      ;  // 上周期 EWMA 均值 / Previous EWMA mean
    fPrevVar         : REAL                      ;  // 上周期 EWMA 方差 / Previous EWMA variance
    fLambda          : REAL                      ;  // 平滑系数 λ（0.02~0.1） / Smoothing factor
    fKSigma          : REAL                      ;  // 带宽倍数 K / Band multiplier
    nLearnCycles     : int                       ;  // 已学习周期数 / Learned cycle count
END_VAR
VAR_OUTPUT
    fEwma            : REAL                      ;  // 更新后 EWMA 均值 / Updated EWMA
    fSigma           : REAL                      ;  // 更新后标准差 / Updated sigma
    fHiLimit         : REAL                      ;  // 上报警带 / Upper band
    fLoLimit         : REAL                      ;  // 下报警带 / Lower band
    bOutOfBand       : BOOL                      ;  // 越带（需确认，不算报警） / Out of band
    bWarmup          : BOOL                      ;  // 预热不足（n<30） / Warm-up phase
END_VAR
VAR
    nLam             : REAL                      ;  // 钳位后的 λ / Clamped lambda
    nDev             : REAL                      ;  // 采样偏差 / Sample deviation
    nVar             : REAL                      ;  // 方差中间量 / Variance term
END_VAR

nLam := fLambda;
IF nLam <= 0.0 THEN nLam := 0.05; END_IF;
IF nLam > 0.5 THEN nLam := 0.5; END_IF;

fEwma := nLam * fSample + (1.0 - nLam) * fPrevEwma;

nDev := fSample - fEwma;
nVar := nLam * nDev * nDev + (1.0 - nLam) * fPrevVar;
IF nVar < 0.0 THEN nVar := 0.0; END_IF;
fSigma := SQRT(nVar);

fHiLimit := fEwma + fKSigma * fSigma;
fLoLimit := fEwma - fKSigma * fSigma;

bWarmup := nLearnCycles < 30;
bOutOfBand := (bWarmup = FALSE)
              AND ((fSample > fHiLimit) OR (fSample < fLoLimit));

FC_DL_AlarmThresholdDriftLearn := bOutOfBand = FALSE;

END_FUNCTION
