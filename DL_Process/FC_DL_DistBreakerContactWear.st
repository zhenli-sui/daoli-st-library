(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistBreakerContactWear
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·断路器维护
 * 功能 (Function)       :
 *   断路器触头电磨损：按累计 ΣI²t 占额定允通量的比例算磨损。
 *   为什么用 ΣI²t 而不是开断次数：开断 20 kA 一次的电磨损相当于开断 2 kA 一百次，
 *   按次数计会让频繁切小电流的断路器提前报废、让偶尔切大电流的漏检。
 *   额定允通量按 Icu²×t_rated 折算，不同壳架不同，由调用方给。
 *   磨损 >80% 提示安排检修，>100% 判必须更换——两级分开，因为检修窗口要提前排。
 *   剩余开断能力按“还能开断几次额定电流”给，比百分比更贴近检修决策。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；GB 14048.2（低压断路器）、DL/T 596（电力设备预防性试验）、GB/T 11022（高压开关设备通用技术）、电寿命 ΣI²t 判据（制造厂技术条件）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；额定允通量非正或次数为负返回 FALSE；磨损上限钳到 200%
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nOps          : INT                      ｜ 累计开断次数（分闸记录条数）
// [IN  ] aI2t_kA2s     : ARRAY[0..7] OF REAL      ｜ 各次开断的 I²t（kA²·s）
// [IN  ] fRatedI2t     : REAL                     ｜ 额定允通 I²t（kA²·s），由制造厂给
// [OUT ] fWearPct      : REAL                     ｜ 电磨损 %
// [OUT ] fSumI2t       : REAL                     ｜ 累计 I²t kA²·s
// [OUT ] nRemainOps    : INT                      ｜ 剩余能量当量 kA²·s（按 1 kA 基准即次数）
// [OUT ] bService      : BOOL                     ｜ 磨损 ≥80%（安排检修）
// [OUT ] bReplace      : BOOL                     ｜ 磨损 ≥100%（必须更换）
// 计算口径 / formula: ΣI²t=Σai；wear=ΣI²t/rated×100；remain=floor((rated−Σ)/Ie²)
// 调用示例 / usage:
//   bOk := FC_DL_DistBreakerContactWear(nOps := 6, aI2t_kA2s := aT,
//            fRatedI2t := 1200.0, fWearPct => fW, fSumI2t => fS,
//            nRemainOps => nR, bService => bSvc, bReplace => bR);
//   // 6 次开断 I²t = [40, 25, 300, 18, 12, 22] 合计 417 → 磨损 34.8%
//   // 剩余当量 783（@1 kA）；折 20 kA 只够 1 次 → 该断路器已不宜再承担短路开断
// 扫描周期 / scan:  每次分闸后累加一次，或每班核算；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistBreakerContactWear : BOOL
VAR_INPUT
    nOps           : INT;
    aI2t_kA2s      : ARRAY[0..7] OF REAL;
    fRatedI2t      : REAL;
END_VAR
VAR_OUTPUT
    fWearPct       : REAL;
    fSumI2t        : REAL;
    nRemainOps     : INT;
    bService       : BOOL;
    bReplace       : BOOL;
END_VAR
VAR
    i              : INT;
    fSum           : REAL;
    fW             : REAL;
    nR             : INT;
END_VAR
FC_DL_DistBreakerContactWear := FALSE;
fWearPct := 0.0; fSumI2t := 0.0; nRemainOps := 0; bService := FALSE; bReplace := FALSE;

// 段 1｜输入域
IF (nOps < 1) OR (nOps > 8) THEN
    RETURN;
END_IF;
IF fRatedI2t <= 0.0 THEN
    RETURN;
END_IF;

// 段 2｜累计 I²t
fSum := 0.0;
FOR i := 0 TO nOps - 1 DO
    IF aI2t_kA2s[i] < 0.0 THEN
        RETURN;
    END_IF;
    fSum := fSum + aI2t_kA2s[i];
END_FOR;
fSumI2t := fSum;

// 段 3｜磨损百分比
fW := fSum / fRatedI2t * 100.0;
IF fW > 200.0 THEN
    fW := 200.0;
END_IF;
fWearPct := fW;

// 段 4｜剩余开断次数（按额定电流 1 kA 基准折算，Ie² = 1）
nR := REAL_TO_INT((fRatedI2t - fSum));
IF nR < 0 THEN
    nR := 0;
END_IF;
IF nR > 32000 THEN
    nR := 32000;
END_IF;
nRemainOps := nR;

// 段 5｜两级阈值：检修 / 更换
IF fW >= 80.0 THEN
    bService := TRUE;
END_IF;
IF fW >= 100.0 THEN
    bReplace := TRUE;
END_IF;
FC_DL_DistBreakerContactWear := TRUE;
END_FUNCTION
