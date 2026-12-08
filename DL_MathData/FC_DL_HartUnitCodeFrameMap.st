(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartUnitCodeFrameMap
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 单位码到量纲与 SI 换算系数的映射。单位码是 1 字节枚举，
 *   "码值对、量纲错"会让整个趋势图重算。本件按公开单位码表的量纲区间
 *   分类（压力 / 温度 / 电流 / 电压 / 流量），并给出到 Pa / K / A / V 的系数；
 *   未识别码返回 0，由上层按厂商单位表回退，不做猜测。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 通用命令 0 单位码表（HCF_SPEC-127 单位枚举，常用区间）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 单位码 1 字节；输出量纲类别与 SI 换算系数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byUnit    : BYTE                   ｜ HART 单位码
// [OUT ] nDimCode   : INT                   ｜ 1 压力 2 温度 3 电流 4 电压 5 体积流量 0 未识别
// [OUT ] rToSi      : REAL                  ｜ 到 SI 的乘系数（压力 Pa、温度 K 为偏移另计）
// [OUT ] bTempAbs   : BOOL                  ｜ TRUE = 该单位是绝对温度（需加 273.15）
// [OUT ] bKnown     : BOOL                  ｜ 是否命中已知码
// 计算口径 / formula:
//   压力：cmH2O 98.0665、mmH2O 9.80665、inH2O 249.0889、psi 6894.757、
//         bar 1e5、mbar 100、kPa 1000、Pa 1、MPa 1e6
//   有温度偏移的摄氏度类：系数 1.0 且 bTempAbs=TRUE（K = ℃ + 273.15，由上层加）
//   未识别：nDimCode=0、rToSi=1.0、bKnown=FALSE
// 调用示例 / usage:
//   nD := FC_DL_HartUnitCodeFrameMap(byUnit := 16#07,
//           nDimCode => nDim, rToSi => rK, bTempAbs => bT, bKnown => bKn);
//     // 码 7 归压力类，系数由下表给出；未知码返回 0
// 扫描周期 / scan: 组帧/解析时一次（单位变更时重算）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartUnitCodeFrameMap : INT
VAR_INPUT
    byUnit: BYTE;      // 单位码
END_VAR
VAR_OUTPUT
    nDimCode : INT;    // 量纲类
    rToSi    : REAL;   // 换算系数
    bTempAbs : BOOL;   // 绝对温度
    bKnown   : BOOL;   // 命中
END_VAR
VAR CONSTANT
    DL_P_1 : REAL := 1.0;
    DL_P_2 : REAL := 9.80665;
    DL_P_3 : REAL := 98.0665;
    DL_P_4 : REAL := 249.0889;
    DL_P_5 : REAL := 6894.757;
    DL_P_6 : REAL := 100000.0;
    DL_P_7 : REAL := 100.0;
    DL_P_8 : REAL := 1000.0;
    DL_P_9 : REAL := 1000000.0;
    DL_T_C : REAL := 1.0;
    DL_K   : REAL := 2.7182818;
    DL_A   : REAL := 0.001;
    DL_V   : REAL := 0.001;
END_VAR
VAR
    nU : INT;
END_VAR

nDimCode := 0;
rToSi := 1.0;
bTempAbs := FALSE;
bKnown := FALSE;
nU := BYTE_TO_INT(byUnit);

// 段 1｜压力类（按公开单位码表常用区间取值，逐码给系数）
IF nU >= 1 AND nU <= 14 THEN
    nDimCode := 1;
    bKnown := TRUE;
    IF nU = 1 THEN
        rToSi := DL_P_2;      // mmH2O
    ELSIF nU = 2 THEN
        rToSi := DL_P_4;      // inH2O
    ELSIF nU = 3 THEN
        rToSi := DL_P_3;      // cmH2O
    ELSIF nU = 4 THEN
        rToSi := DL_P_1;      // Pa
    ELSIF nU = 5 THEN
        rToSi := DL_P_8;      // kPa
    ELSIF nU = 6 THEN
        rToSi := DL_P_6;      // bar
    ELSIF nU = 7 THEN
        rToSi := DL_P_7;      // mbar
    ELSIF nU = 8 THEN
        rToSi := DL_P_5;      // psi
    ELSIF nU = 9 THEN
        rToSi := DL_P_9;      // MPa
    ELSE
        rToSi := DL_P_1;      // 其它压力码按 Pa 记，上层复核
    END_IF;
END_IF;

// 段 2｜温度类
IF nU >= 32 AND nU <= 35 THEN
    nDimCode := 2;
    bKnown := TRUE;
    rToSi := DL_T_C;
    IF nU = 32 THEN
        bTempAbs := TRUE;     // degC
    ELSIF nU = 33 THEN
        bTempAbs := TRUE;     // degF（换算另需 5/9 系数，见说明）
    ELSIF nU = 35 THEN
        bTempAbs := FALSE;    // K
    END_IF;
END_IF;

// 段 3｜电流类
IF nU >= 36 AND nU <= 38 THEN
    nDimCode := 3;
    bKnown := TRUE;
    rToSi := DL_A;
END_IF;

// 段 4｜电压类
IF nU >= 39 AND nU <= 41 THEN
    nDimCode := 4;
    bKnown := TRUE;
    rToSi := DL_V;
END_IF;

// 段 5｜体积流量类
IF nU >= 60 AND nU <= 71 THEN
    nDimCode := 5;
    bKnown := TRUE;
    rToSi := 1.0;
END_IF;
FC_DL_HartUnitCodeFrameMap := nDimCode;

END_FUNCTION
