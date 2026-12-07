(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriGreenhouseVpd
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·温室 VPD
 * 功能 (Function)       :
 *   温室饱和水汽压差（VPD）：用 Magnus 式算饱和水汽压，再扣实际水汽压。
 *     es = 0.6108 × exp(17.27T/(T+237.3))   [kPa]
 *     VPD = es × (1 − RH/100)
 *   为什么用 VPD 而不是相对湿度：RH 随温度变化，同一天 60% RH 在清晨和正午对应的
 *   蒸腾驱动力差 3 倍；VPD 才是作物蒸腾与病害（灰霉/霜霉）风险的直接指标。
 *     VPD > 1.5 kPa 蒸腾过强（气孔关闭、萎蔫）；< 0.4 kPa 结露风险高，必须加温或除湿。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算环境指标，不控设备；T/RH 越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTempC        : REAL                     ｜ 空气温度 ℃（−20..60）
// [IN  ] fRhPct        : REAL                     ｜ 相对湿度 %（1..100）
// [OUT ] fSvpKpa       : REAL                     ｜ 饱和水汽压 kPa
// [OUT ] fVpdKpa       : REAL                     ｜ 水汽压差 kPa
// [OUT ] bTooDry       : BOOL                     ｜ VPD 高于 1.5 kPa
// [OUT ] bCondenseRisk : BOOL                     ｜ VPD 低于 0.4 kPa
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: es = 0.6108·exp(17.27T/(T+237.3))；VPD = es·(1−RH/100)
// 调用示例 / usage:
//   bOk := FC_DL_AgriGreenhouseVpd(fTempC := 26.0, fRhPct := 65.0, fSvpKpa => fS,
//            fVpdKpa => fV, bTooDry => bD, bCondenseRisk => bC, bOk => bV2);
//   // es = 0.6108×exp(17.27×26/263.3) = 3.36 kPa；VPD = 3.36×0.35 = 1.18 kPa
// 扫描周期 / scan:  每 1~5 min 随温湿度传感器刷新；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriGreenhouseVpd : BOOL
VAR_INPUT
    fTempC         : REAL;
    fRhPct         : REAL;
END_VAR
VAR_OUTPUT
    fSvpKpa        : REAL;
    fVpdKpa        : REAL;
    bTooDry        : BOOL;
    bCondenseRisk  : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fDen           : REAL;
END_VAR
bOk := FALSE; fSvpKpa := 0.0; fVpdKpa := 0.0; bTooDry := FALSE; bCondenseRisk := FALSE;
IF (fTempC < -20.0) OR (fTempC > 60.0) OR (fRhPct < 1.0) OR (fRhPct > 100.0) THEN
    FC_DL_AgriGreenhouseVpd := FALSE;
    RETURN;
END_IF;

// 段 1｜Magnus 式：分母在 −20 ℃ 以上恒正，无需额外除零判断
fDen := fTempC + 237.3;
fSvpKpa := 0.6108 * EXP((17.27 * fTempC) / fDen);

// 段 2｜扣实际水汽压
fVpdKpa := fSvpKpa * (1.0 - fRhPct / 100.0);
IF fVpdKpa < 0.0 THEN fVpdKpa := 0.0; END_IF;

// 段 3｜双向阈值
bTooDry := fVpdKpa > 1.5;
bCondenseRisk := fVpdKpa < 0.4;
bOk := TRUE;
FC_DL_AgriGreenhouseVpd := bOk;
END_FUNCTION
