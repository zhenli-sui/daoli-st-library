(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagTransformerLoadGuide
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   变压器负载导则：热点温度推算与绝缘老化率（6 K 加倍法则）。
 *   热点温度 = 顶层油温 + 铜油温差梯度 × K²，K 为负载系数。
 *   老化率 = 2^((热点−98)/6)，98℃ 为额定寿命基准点。
 *   输出老化率与等效寿命损耗，供决定是否限负荷。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60076-7 负载导则热点温度模型与绝缘老化 6 K 加倍规则、GB/T 1094.7
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 负载系数 0..2；顶层油温 −20..150℃；梯度 0..60 K
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rLoadFactor        : REAL   ｜ 负载系数 K（额定=1）
// [IN  ] rTopOilC           : REAL   ｜ 顶层油温 ℃
// [IN  ] rGradRatedK        : REAL   ｜ 额定铜油温差梯度 K
// [OUT ] rHotSpotC          : REAL   ｜ 热点温度 ℃
// [OUT ] rAgingRate         : REAL   ｜ 相对老化率（1=额定寿命）
// [OUT ] rLifeLossPerHour   : REAL   ｜ 每小时寿命损耗 小时
// [OUT ] nGrade             : INT    ｜ 0 正常/1 注意/2 过载
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: hotspot = topoil + grad*K^2；x=(hotspot-98)/6；aging = 2^x（整数部分累乘、小数部分线性插值）
// 调用示例 / usage:
//   bOk := FC_DL_DiagTransformerLoadGuide(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagTransformerLoadGuide : BOOL
VAR_INPUT
    rLoadFactor    : REAL   ;  // 负载系数 K（额定=1）
    rTopOilC       : REAL   ;  // 顶层油温 ℃
    rGradRatedK    : REAL   ;  // 额定铜油温差梯度 K

END_VAR
VAR_OUTPUT
    rHotSpotC      : REAL   ;  // 热点温度 ℃
    rAgingRate     : REAL   ;  // 相对老化率（1=额定寿命）
    rLifeLossPerHour : REAL   ;  // 每小时寿命损耗 小时
    nGrade         : INT    ;  // 0 正常/1 注意/2 过载
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rK2            : REAL   ;  // 负载系数平方
    rX             : REAL   ;  // 指数（热点-98)/6
    nInt           : INT    ;  // 指数整数部分
    rFrac          : REAL   ;  // 指数小数部分
    rPow           : REAL   ;  // 2 的幂
    bNeg           : BOOL   ;  // 指数为负
    i              : INT    ;  // 循环
END_VAR
VAR CONSTANT
    DL_HS_REF_C          : REAL   := 98.0       ;  // 额定寿命基准热点温度 ℃
    DL_DOUBLE_K          : REAL   := 6.0        ;  // 老化率加倍温升 K
    DL_GRADE1_C          : REAL   := 120.0      ;  // 注意阈值 ℃
    DL_GRADE2_C          : REAL   := 140.0      ;  // 过载阈值 ℃
    DL_POW_BASE          : REAL   := 2.0        ;  // 老化率基数
    DL_EXP_LIM           : REAL   := 8.0        ;  // 指数钳位（2^8=256 倍）

END_VAR
    bOk := FALSE;
    rHotSpotC := 0.0;
    rAgingRate := 0.0;
    rLifeLossPerHour := 0.0;
    nGrade := 0;

    // 负载系数与梯度域检查：K 超过 2 已属严重过载，模型不再适用
    IF (rLoadFactor < 0.0) OR (rLoadFactor > 2.0) THEN
        RETURN;
    END_IF;
    IF (rGradRatedK < 0.0) OR (rGradRatedK > 60.0) THEN
        RETURN;
    END_IF;

    // 热点温度：铜油温差随负载平方增长
    rK2 := rLoadFactor * rLoadFactor;
    rHotSpotC := rTopOilC + rGradRatedK * rK2;

    // 老化指数 x = (热点 - 98)/6，钳位到 ±8（2^8=256 倍），超出已无工程意义
    rX := (rHotSpotC - DL_HS_REF_C) / DL_DOUBLE_K;
    bNeg := FALSE;
    IF rX < 0.0 THEN
        bNeg := TRUE;
        rX := -rX;
    END_IF;
    IF rX > DL_EXP_LIM THEN
        rX := DL_EXP_LIM;
    END_IF;

    // 2^x 的整数部分用累乘，避免依赖 ** 或 EXP/LN 的平台差异
    nInt := REAL_TO_INT(rX);
    rFrac := rX - INT_TO_REAL(nInt);
    rPow := 1.0;
    FOR i := 1 TO nInt DO
        rPow := rPow * DL_POW_BASE;
    END_FOR;

    // 小数部分线性插值：2^f ≈ 1 + f（f∈[0,1)，最大偏差约 6%，方向单调不反）
    rPow := rPow * (1.0 + rFrac);

    // 指数为负时取倒数，得到 2^x（x<0 表示低于基准温度，老化变慢）
    IF bNeg THEN
        rPow := 1.0 / rPow;
    END_IF;

    rAgingRate := rPow;
    rLifeLossPerHour := rAgingRate;

    // 分级按热点温度绝对值，比按负载系数更贴近绝缘实际承受
    IF rHotSpotC >= DL_GRADE2_C THEN
        nGrade := 2;
    ELSIF rHotSpotC >= DL_GRADE1_C THEN
        nGrade := 1;
    ELSE
        nGrade := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagTransformerLoadGuide := bOk;
END_FUNCTION
