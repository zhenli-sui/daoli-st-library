(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindIcingRiskCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   叶片结冰风险指数：低温窗口、高湿、风速三因子相乘，输出 0~3 级与建议动作。
 *   结冰的代价不是少发一点，而是叶片质量分布改变引起的不平衡载荷，以及冰块抛掷的
 *   安全半径——所以判据必须「宁可早停」。温度窗口取 -8~+2 degC：更低是干冷不易结冰，
 *   更高则过冷条件不成立。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（冷气候附录、湍流与切变）、IEC 61400-12-1:2017（站点标定与风切变）、GB/T 19963.1-2021 风电场接入电力系统技术规定（一次调频、有功控制）、GB/T 18451.2 功率特性、《风电场工程技术手册》机位与测风章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做场站级工艺量计算
 * 接口约定 (Contract)   : 工程量一律 REAL 并在注释标单位；风速 m/s、功率 kW、温度 degC；
 *                         输出越界钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   temp_factor  ：-8 ~ +2 degC 内为 1，向两侧 4 K 线性衰减到 0
//   humid_factor ：RH >= 85% 为 1，70~85% 线性，<70% 为 0
//   wind_factor  ：v 在 3~15 m/s 为 1（起转但不至于吹散过冷水滴）
//   index = temp · humid · wind（0~1）；>=0.6 判 3 级停机、>=0.4 判 2 级降载
// 调用示例 / usage:
//   rIdx := FC_DL_WindIcingRiskCalc(rAmbientC := -3.0, rRelHumidityPct := 92.0,
//           rWindSpeed := 8.0, rIndex => rI, nLevel => nLv, bSuggestStop => bStop);
// 扫描周期 / 1 s（场站级统计任务；10 min 平均由调用方窗口给出）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindIcingRiskCalc : REAL
VAR_INPUT
    rAmbientC       : REAL;   // 环境温度 [degC] / ambient temperature
    rRelHumidityPct : REAL;   // 相对湿度 [%] / relative humidity
    rWindSpeed      : REAL;   // 轮毂风速 [m/s] / hub wind speed
END_VAR
VAR_OUTPUT
    rIndex       : REAL;   // 风险指数 [0..1] / risk index
    nLevel       : INT;    // 0 无 1 轻 2 中 3 重 / level
    bSuggestStop : BOOL;   // 建议停机 / suggest stop
END_VAR
VAR CONSTANT
    DL_TLO  : REAL := -8.0;    // 窗口下沿 [degC]
    DL_THI  : REAL := 2.0;     // 窗口上沿 [degC]
    DL_TSPN : REAL := 4.0;     // 单侧过渡带宽 [K]
    DL_RHHI : REAL := 85.0;    // 湿度上沿 [%]
    DL_RHLO : REAL := 70.0;    // 湿度下沿 [%]
    DL_VLO  : REAL := 3.0;     // 风速下沿 [m/s]
    DL_VHI  : REAL := 15.0;    // 风速上沿 [m/s]
    DL_100  : REAL := 100.0;
END_VAR
VAR
    rTf : REAL;   // 温度因子
    rHf : REAL;   // 湿度因子
    rWf : REAL;   // 风速因子
END_VAR

// 段 1｜预置
rIndex := 0.0;
nLevel := 0;
bSuggestStop := FALSE;
rTf := 0.0;
rHf := 0.0;
rWf := 0.0;

// 段 2｜温度因子（窗口内 1，两侧线性衰减）
IF (rAmbientC >= DL_TLO) AND (rAmbientC <= DL_THI) THEN
    rTf := 1.0;
ELSIF (rAmbientC > DL_THI) AND (rAmbientC < DL_THI + DL_TSPN) THEN
    rTf := (DL_THI + DL_TSPN - rAmbientC) / DL_TSPN;
ELSIF (rAmbientC < DL_TLO) AND (rAmbientC > DL_TLO - DL_TSPN) THEN
    rTf := (rAmbientC - (DL_TLO - DL_TSPN)) / DL_TSPN;
END_IF;

// 段 3｜湿度因子
IF rRelHumidityPct >= DL_RHHI THEN
    rHf := 1.0;
ELSIF rRelHumidityPct > DL_RHLO THEN
    rHf := (rRelHumidityPct - DL_RHLO) / (DL_RHHI - DL_RHLO);
END_IF;

// 段 4｜风速因子（低于起转或高于吹散风速都不易附着）
IF (rWindSpeed >= DL_VLO) AND (rWindSpeed <= DL_VHI) THEN
    rWf := 1.0;
END_IF;

// 段 5｜合成与分级
rIndex := rTf * rHf * rWf;
IF rIndex >= 0.6 THEN
    nLevel := 3;
    bSuggestStop := TRUE;
ELSIF rIndex >= 0.4 THEN
    nLevel := 2;    // 降载运行 + 加密振动监视
ELSIF rIndex >= 0.15 THEN
    nLevel := 1;
END_IF;
FC_DL_WindIcingRiskCalc := rIndex;
END_FUNCTION
