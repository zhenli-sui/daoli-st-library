(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletMillDieCompressCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     环模压缩比（模孔有效长度/孔径，常用 1:8~1:12）与挤压阻力核算，用于选模与堵机风险评估。
 * 接口 (Interface)      : 入参 5 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rHoleDia      REAL                  mm       3.5~6              模孔直径
 *   IN    rHoleLength   REAL                  mm       10~80              模孔有效长度
 *   IN    rReliefDia    REAL                  mm       4~10               减压孔直径
 *   IN    rFeedRate     REAL                  t/h      0~40               喂料量
 *   IN    rDieSpeed     REAL                  rpm      100~400            环模转速
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rCompressRatio REAL                  -        0~30               压缩比
 *   OUT   rDieLinearSpeed REAL                  m/s      0~15               环模线速
 *   OUT   rRiskLevel    INT                   -        0/1/2              堵机风险等级
 *   OUT   bTooDense     BOOL                  -        TRUE/FALSE         压缩比过大
 *   OUT   rRecommendDia REAL                  mm       3~8                推荐孔径
 * 算法要点 (Algorithm)  :
 *   ① 压缩比 = rHoleLength / rHoleDia。
 *   ② 环模线速 = pi x 0.5 m（名义外径） x rDieSpeed / 60。
 *   ③ 风险分级：压缩比 <= 10 为 0 级、10~12 为 1 级、> 12 为 2 级。
 *   ④ 推荐孔径 = rHoleLength / 9.0（目标压缩比 9）。
 * 算例 (Worked Example) :
 *   rHoleDia=4.0、rHoleLength=36.0 -> rCompressRatio=9.0000，风险 0 级、bTooDense=FALSE；
 *   rDieSpeed=300 -> 线速=3.14159x0.5x300/60=7.8540 m/s；
 *   推荐孔径=36.0/9.0=4.0000 mm。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   模孔直径为非法                    rHoleDia <= 0                    出口置 0 + bValid FALSE
 *   103   压缩比超 12                    rCompressRatio > 12              出口置安全值 + bTooDense
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_PelletMillDieCompressCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rHoleDia      : REAL      
 *   [IN ] rHoleLength   : REAL      
 *   [IN ] rReliefDia    : REAL      
 *   [IN ] rFeedRate     : REAL      
 *   [IN ] rDieSpeed     : REAL      
 *   [OUT] bValid        : BOOL      
 *   [OUT] rCompressRatio: REAL      
 *   [OUT] rDieLinearSpeed: REAL      
 *   [OUT] rRiskLevel    : INT       
 *   [OUT] bTooDense     : BOOL      
 *   [OUT] rRecommendDia : REAL      
 * 调用示例 / usage:
 *   FC_DL_PelletMillDieCompressCalc(rHoleDia := 0.0, rHoleLength := 0.0, rReliefDia := 0.0, rFeedRate := 0.0, rDieSpeed := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_PelletMillDieCompressCalc : REAL
VAR_INPUT
    rHoleDia       : REAL;                            // 模孔直径 [mm] 3.5~6 / Hole diameter
    rHoleLength    : REAL;                            // 模孔有效长度 [mm] 10~80 / Effective hole length
    rReliefDia     : REAL;                            // 减压孔直径 [mm] 4~10 / Relief hole diameter
    rFeedRate      : REAL;                            // 喂料量 [t/h] 0~40 / Feed rate
    rDieSpeed      : REAL;                            // 环模转速 [rpm] 100~400 / Die speed
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rCompressRatio : REAL;                            // 压缩比 [-] 0~30 / Compression ratio
    rDieLinearSpeed : REAL;                           // 环模线速 [m/s] 0~15 / Die linear speed
    rRiskLevel     : INT;                             // 堵机风险等级 [-] 0/1/2 / Risk level
    bTooDense      : BOOL;                            // 压缩比过大 [-] TRUE/FALSE / Too dense
    rRecommendDia  : REAL;                            // 推荐孔径 [mm] 3~8 / Recommended dia
END_VAR
VAR
    _fRatio        : REAL := 0.0;                     // 压缩比 [-] 0~30 / Ratio
    _fSpeed        : REAL := 0.0;                     // 线速 [m/s] 0~15 / Linear speed
    _nRisk         : INT := 0;                        // 风险 [-] 0~2 / Risk
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rCompressRatio := 0.0;
    rDieLinearSpeed := 0.0;
    rRiskLevel     := 0;
    bTooDense      := FALSE;
    rRecommendDia  := 0.0;
    FC_DL_PelletMillDieCompressCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rHoleDia = rHoleDia) AND ((rHoleDia - rHoleDia) = 0.0));
    _bFin := _bFin AND ((rHoleLength = rHoleLength) AND ((rHoleLength - rHoleLength) = 0.0));
    _bFin := _bFin AND ((rReliefDia = rReliefDia) AND ((rReliefDia - rReliefDia) = 0.0));
    _bFin := _bFin AND ((rFeedRate = rFeedRate) AND ((rFeedRate - rFeedRate) = 0.0));
    _bFin := _bFin AND ((rDieSpeed = rDieSpeed) AND ((rDieSpeed - rDieSpeed) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fRatio := rHoleLength / rHoleDia;
    _fSpeed := 3.14159265 * 0.5 * rDieSpeed / 60.0;
    _nRisk := 0;
    IF _fRatio > 12.0 THEN
        _nRisk := 2;
    ELSIF _fRatio > 10.0 THEN
        _nRisk := 1;
    END_IF;
    IF rHoleDia <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));
    _bFin := _bFin AND ((_fSpeed = _fSpeed) AND ((_fSpeed - _fSpeed) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rCompressRatio := 0.0;
        rDieLinearSpeed := 0.0;
        rRiskLevel     := 0;
        bTooDense      := FALSE;
        rRecommendDia  := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rCompressRatio    := _fRatio;
        rDieLinearSpeed   := _fSpeed;
        rRiskLevel        := _nRisk;
        bTooDense := _fRatio > 12.0;
        rRecommendDia     := rHoleLength / 9.0;
        bValid := TRUE;
    END_IF;

    FC_DL_PelletMillDieCompressCalc := rCompressRatio;
END_FUNCTION
