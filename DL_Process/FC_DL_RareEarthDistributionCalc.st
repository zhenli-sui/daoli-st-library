(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthDistributionCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     单级分配比 D 与萃取率 E 计算，E = D / (D + Va/Vo)，并给出有机相饱和度评价。
 * 接口 (Interface)      : 入参 5 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rOrgConc      REAL                  g/L      0~60               有机相金属浓度
 *   IN    rAqConc       REAL                  g/L      0.01~300           水相金属浓度
 *   IN    rOrgVol       REAL                  L        0.1~50             有机相体积
 *   IN    rAqVol        REAL                  L        0.1~50             水相体积
 *   IN    rSatConc      REAL                  g/L      10~60              有机相饱和浓度
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rDistRatio    REAL                  -        0~1000             分配比 D
 *   OUT   rExtractPct   REAL                  %        0~100              萃取率 E
 *   OUT   rSatRatio     REAL                  -        0~2                饱和度
 *   OUT   bOverSaturated BOOL                  -        TRUE/FALSE         过饱和
 * 算法要点 (Algorithm)  :
 *   ① D = rOrgConc / rAqConc。
 *   ② E = D / (D + rAqVol / rOrgVol) x 100%。
 *   ③ 饱和度 = rOrgConc / rSatConc，> 1.0 判过饱和并告警。
 * 算例 (Worked Example) :
 *   rOrgConc=18.0 g/L、rAqConc=6.0 g/L -> D=3.0000；rOrgVol=1.0 L、rAqVol=0.5 L：
 *   Va/Vo=0.5，E=3.0/(3.0+0.5)x100=85.7143%；饱和度=18.0/30.0=0.6000，未过饱和。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   水相浓度低于下限                   rAqConc <= 0                     出口置 0 + bValid FALSE
 *   103   体积或饱和浓度越域                  rOrgVol <= 0 或 rAqVol <= 0 或 rSatConc <= 0 出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_RareEarthDistributionCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rOrgConc      : REAL      
 *   [IN ] rAqConc       : REAL      
 *   [IN ] rOrgVol       : REAL       默认 1.0
 *   [IN ] rAqVol        : REAL       默认 1.0
 *   [IN ] rSatConc      : REAL       默认 30.0
 *   [OUT] bValid        : BOOL      
 *   [OUT] rDistRatio    : REAL      
 *   [OUT] rExtractPct   : REAL      
 *   [OUT] rSatRatio     : REAL      
 *   [OUT] bOverSaturated: BOOL      
 * 调用示例 / usage:
 *   FC_DL_RareEarthDistributionCalc(rOrgConc := 0.0, rAqConc := 0.0, rOrgVol := 0.0, rAqVol := 0.0, rSatConc := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_RareEarthDistributionCalc : REAL
VAR_INPUT
    rOrgConc       : REAL;                            // 有机相金属浓度 [g/L] 0~60 / Organic metal conc
    rAqConc        : REAL;                            // 水相金属浓度 [g/L] 0.01~300 / Aqueous metal conc
    rOrgVol        : REAL := 1.0;                     // 有机相体积 [L] 0.1~50 / Organic volume
    rAqVol         : REAL := 1.0;                     // 水相体积 [L] 0.1~50 / Aqueous volume
    rSatConc       : REAL := 30.0;                    // 有机相饱和浓度 [g/L] 10~60 / Saturated conc
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rDistRatio     : REAL;                            // 分配比 D [-] 0~1000 / Distribution ratio
    rExtractPct    : REAL;                            // 萃取率 E [%] 0~100 / Extraction pct
    rSatRatio      : REAL;                            // 饱和度 [-] 0~2 / Saturation ratio
    bOverSaturated : BOOL;                            // 过饱和 [-] TRUE/FALSE / Over saturated
END_VAR
VAR
    _fD            : REAL := 0.0;                     // 分配比 [-] 0~1000 / Distribution
    _fE            : REAL := 0.0;                     // 萃取率 [%] 0~100 / Extraction
    _fSat          : REAL := 0.0;                     // 饱和度 [-] 0~2 / Saturation
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rDistRatio     := 0.0;
    rExtractPct    := 0.0;
    rSatRatio      := 0.0;
    bOverSaturated := FALSE;
    FC_DL_RareEarthDistributionCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rOrgConc = rOrgConc) AND ((rOrgConc - rOrgConc) = 0.0));
    _bFin := _bFin AND ((rAqConc = rAqConc) AND ((rAqConc - rAqConc) = 0.0));
    _bFin := _bFin AND ((rOrgVol = rOrgVol) AND ((rOrgVol - rOrgVol) = 0.0));
    _bFin := _bFin AND ((rAqVol = rAqVol) AND ((rAqVol - rAqVol) = 0.0));
    _bFin := _bFin AND ((rSatConc = rSatConc) AND ((rSatConc - rSatConc) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fD := rOrgConc / rAqConc;
    _fE := _fD / (_fD + rAqVol / rOrgVol) * 100.0;
    _fSat := rOrgConc / rSatConc;
    IF rAqConc <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF (rOrgVol <= 0.0) OR (rAqVol <= 0.0) OR (rSatConc <= 0.0) THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fD = _fD) AND ((_fD - _fD) = 0.0));
    _bFin := _bFin AND ((_fE = _fE) AND ((_fE - _fE) = 0.0));
    _bFin := _bFin AND ((_fSat = _fSat) AND ((_fSat - _fSat) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rDistRatio     := 0.0;
        rExtractPct    := 0.0;
        rSatRatio      := 0.0;
        bOverSaturated := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rDistRatio    := _fD;
        rExtractPct   := _fE;
        rSatRatio     := _fSat;
        bOverSaturated := _fSat > 1.0;
        bValid := TRUE;
    END_IF;

    FC_DL_RareEarthDistributionCalc := rDistRatio;
END_FUNCTION
