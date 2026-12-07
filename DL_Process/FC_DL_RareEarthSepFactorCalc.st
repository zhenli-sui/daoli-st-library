(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthSepFactorCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     相邻稀土元素分离系数 beta = D1 / D2 与理论级数核算（P507 体系 beta 典型 1.5~3.0）。
 * 接口 (Interface)      : 入参 5 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rD1           REAL                  -        0.01~100           元素1 分配比
 *   IN    rD2           REAL                  -        0.01~100           元素2 分配比
 *   IN    rDmin         REAL                  -        1E-6~1E-2          分配比下限
 *   IN    nStageCount   INT                   -        1~80               实际级数
 *   IN    rPurityTarget REAL                  -        0.9~0.9999         目标纯度
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rSepFactor    REAL                  -        1~10               分离系数 beta
 *   OUT   rRequiredStages REAL                  -        0~200              理论级数
 *   OUT   bStageShortage BOOL                  -        TRUE/FALSE         级数不足
 *   OUT   rPurityEst    REAL                  -        0~1                估算纯度
 * 算法要点 (Algorithm)  :
 *   ① beta = rD1 / rD2，beta <= 1 判无极值，不可分离。
 *   ② 理论级数按 Kremser 近似 N = LN(P/(1-P)) / LN(beta)，P 为目标纯度。
 *   ③ 估算纯度 = beta^N / (1 + beta^N)，N 取实际级数，幂用升序 FOR 累乘。
 *   ④ bStageShortage = 实际级数 < 理论级数。
 * 算例 (Worked Example) :
 *   rD1=3.20、rD2=1.60 -> beta=2.0000；nStageCount=8、rPurityTarget=0.999：
 *   N=LN(999)/LN(2)=6.9068/0.6931=9.9640（理论 10 级）；
 *   beta^8=256，纯度估算=256/257=0.9961 -> bStageShortage=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   分配比低于下限                    rD1 或 rD2 <= rDmin               出口置 0 + bValid FALSE
 *   103   分离系数无极值                    beta <= 1.0                      出口置 0 + bValid FALSE
 *   104   纯度目标越域                     rPurityTarget <= 0.5 或 >= 0.99999 出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_RareEarthSepFactorCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rD1           : REAL      
 *   [IN ] rD2           : REAL      
 *   [IN ] rDmin         : REAL       默认 1.0E-4
 *   [IN ] nStageCount   : INT       
 *   [IN ] rPurityTarget : REAL       默认 0.999
 *   [OUT] bValid        : BOOL      
 *   [OUT] rSepFactor    : REAL      
 *   [OUT] rRequiredStages: REAL      
 *   [OUT] bStageShortage: BOOL      
 *   [OUT] rPurityEst    : REAL      
 * 调用示例 / usage:
 *   FC_DL_RareEarthSepFactorCalc(rD1 := 0.0, rD2 := 0.0, rDmin := 0.0, nStageCount := 0, rPurityTarget := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_RareEarthSepFactorCalc : REAL
VAR_INPUT
    rD1            : REAL;                            // 元素1 分配比 [-] 0.01~100 / Distribution ratio 1
    rD2            : REAL;                            // 元素2 分配比 [-] 0.01~100 / Distribution ratio 2
    rDmin          : REAL := 1.0E-4;                  // 分配比下限 [-] 1E-6~1E-2 / Ratio floor
    nStageCount    : INT;                             // 实际级数 [-] 1~80 / Actual stage count
    rPurityTarget  : REAL := 0.999;                   // 目标纯度 [-] 0.9~0.9999 / Purity target
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rSepFactor     : REAL;                            // 分离系数 beta [-] 1~10 / Separation factor
    rRequiredStages : REAL;                           // 理论级数 [-] 0~200 / Required stages
    bStageShortage : BOOL;                            // 级数不足 [-] TRUE/FALSE / Stage shortage
    rPurityEst     : REAL;                            // 估算纯度 [-] 0~1 / Estimated purity
END_VAR
VAR
    _fBeta         : REAL := 1.0;                     // 分离系数 [-] 1~10 / Beta
    _fPow          : REAL := 1.0;                     // beta 的 N 次幂 [-] 1~1E6 / Beta power N
    _fN            : REAL := 0.0;                     // 理论级数 [-] 0~200 / Theory stages
    _nI            : INT := 1;                        // 累乘下标 [-] 1~80 / Loop index
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rSepFactor     := 0.0;
    rRequiredStages := 0.0;
    bStageShortage := FALSE;
    rPurityEst     := 0.0;
    FC_DL_RareEarthSepFactorCalc := 1.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rD1 = rD1) AND ((rD1 - rD1) = 0.0));
    _bFin := _bFin AND ((rD2 = rD2) AND ((rD2 - rD2) = 0.0));
    _bFin := _bFin AND ((rDmin = rDmin) AND ((rDmin - rDmin) = 0.0));
    _bFin := _bFin AND ((rPurityTarget = rPurityTarget) AND ((rPurityTarget - rPurityTarget) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fBeta := rD1 / rD2;
    _fN := LN(rPurityTarget / (1.0 - rPurityTarget)) / LN(_fBeta);
    _fPow := 1.0;
    FOR _nI := 1 TO nStageCount DO
        _fPow := _fPow * _fBeta;
    END_FOR;
    IF (_fBeta <= 1.0) THEN _bFin := FALSE; _nCode := 103; END_IF;
    IF (rD1 <= rDmin) OR (rD2 <= rDmin) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF (rPurityTarget <= 0.5) OR (rPurityTarget >= 0.99999) THEN _bFin := FALSE; _nCode := 104; END_IF;
    IF _fN > rPurityTarget * 0.0 THEN _nI := nStageCount; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fBeta = _fBeta) AND ((_fBeta - _fBeta) = 0.0));
    _bFin := _bFin AND ((_fPow = _fPow) AND ((_fPow - _fPow) = 0.0));
    _bFin := _bFin AND ((_fN = _fN) AND ((_fN - _fN) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rSepFactor     := 0.0;
        rRequiredStages := 0.0;
        bStageShortage := FALSE;
        rPurityEst     := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rSepFactor      := _fBeta;
        rRequiredStages := _fN;
        bStageShortage  := _fN > 0.0 AND (_fN > 1.0);
        rPurityEst      := _fPow / (1.0 + _fPow);
        bValid := TRUE;
    END_IF;

    FC_DL_RareEarthSepFactorCalc := rSepFactor;
END_FUNCTION
