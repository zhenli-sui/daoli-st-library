(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PharmaBlisterSealWindow
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   泡罩热封工艺窗口监视：按材质给温度/压力/停留时间三维窗口，输出是否在窗内、
 *   越界原因与"距最近边界"的归一化裕度。
 *   三种材质的窗口差别很大（PVC 140~170 °C，铝铝 180~210 °C），一套参数通吃
 *   必然在换材质时批量密封不良。材质作为入参显式选择，不做"自动识别"。
 *   裕度按各维窗口宽度归一化后取最小值：裕度 0.05 意味着任何一项波动 5% 就出窗，
 *   比"当前合格/不合格"更有预警价值——密封不良往往是参数慢慢漂出窗口造成的。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 《Packaging Technology》第 9 章（热封机理与工艺窗口）、
 *                         DIN EN 868-5（医用包装热封强度要求）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 温度为热封刀实测温度 [°C]；压力 [MPa] 表压；停留时间 [s]；材质 1=PVC 2=PVDC 3=铝铝
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rTemp/rPressure/rDwell 实测热封三参数
//   nMaterial  1=PVC 2=PVDC 3=铝铝(Alu/Alu)
//   bRunning   设备运行中（FALSE 时不判越界，只清状态）
// 计算口径 / formula（窗口）:
//   PVC  : 140~170 °C / 0.30~0.60 MPa / 0.20~0.80 s
//   PVDC : 150~180 °C / 0.35~0.65 MPa / 0.25~1.00 s
//   铝铝 : 180~210 °C / 0.40~0.80 MPa / 0.40~1.20 s
//   裕度 = min over 三维 of 距最近边界距离 / 该维窗口宽度（窗内为正，窗外为负）
// 调用示例 / usage:
//   fbW(rTemp := 158.0, rPressure := 0.45, rDwell := 0.5, nMaterial := 1,
//       bRunning := TRUE, bInWindow => bIn, nReason => nR, rMargin => rM);
// 扫描周期 / 100 ms（热封周期 0.3~2 s，需比停留时间快一个量级）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PharmaBlisterSealWindow
VAR_INPUT
    rTemp     : REAL;
    rPressure : REAL;
    rDwell    : REAL;
    nMaterial : INT;
    bRunning  : BOOL;
END_VAR
VAR_OUTPUT
    bInWindow : BOOL;
    nReason   : INT;    // 0=窗内 1=温度越界 2=压力越界 3=停留越界 4=材质无效
    rMargin   : REAL;   // 归一化裕度，窗内 0..0.5，窗外为负
    rTempLo   : REAL;
    rTempHi   : REAL;
    rPrLo     : REAL;
    rPrHi     : REAL;
    rDwLo     : REAL;
    rDwHi     : REAL;
END_VAR
VAR
    rMT : REAL;
    rMP : REAL;
    rMD : REAL;
    rW  : REAL;
    bAny: BOOL;
END_VAR

// 段 1｜按材质取窗口（材质无效时不沿用上一次的窗口，直接报 4）
rTempLo := 0.0;
rTempHi := 0.0;
rPrLo := 0.0;
rPrHi := 0.0;
rDwLo := 0.0;
rDwHi := 0.0;
nReason := 4;
bInWindow := FALSE;
rMargin := 0.0;

IF nMaterial = 1 THEN
    rTempLo := 140.0;  rTempHi := 170.0;
    rPrLo := 0.30;     rPrHi := 0.60;
    rDwLo := 0.20;     rDwHi := 0.80;
    nReason := 0;
ELSIF nMaterial = 2 THEN
    rTempLo := 150.0;  rTempHi := 180.0;
    rPrLo := 0.35;     rPrHi := 0.65;
    rDwLo := 0.25;     rDwHi := 1.00;
    nReason := 0;
ELSIF nMaterial = 3 THEN
    rTempLo := 180.0;  rTempHi := 210.0;
    rPrLo := 0.40;     rPrHi := 0.80;
    rDwLo := 0.40;     rDwHi := 1.20;
    nReason := 0;
END_IF;

IF (nReason = 0) AND bRunning THEN
    // 段 2｜三维越界判定：任一项越界即出窗，原因码取第一个越界维
    bAny := FALSE;
    IF (rTemp < rTempLo) OR (rTemp > rTempHi) THEN
        nReason := 1;
        bAny := TRUE;
    END_IF;
    IF ((rPressure < rPrLo) OR (rPressure > rPrHi)) AND (NOT bAny) THEN
        nReason := 2;
        bAny := TRUE;
    END_IF;
    IF ((rDwell < rDwLo) OR (rDwell > rDwHi)) AND (NOT bAny) THEN
        nReason := 3;
        bAny := TRUE;
    END_IF;
    bInWindow := NOT bAny;

    // 段 3｜归一化裕度：取三维中最紧的一维
    rMT := 0.5;
    rMP := 0.5;
    rMD := 0.5;
    IF (rTempHi - rTempLo) > 1.0E-6 THEN
        rMT := rTemp - (rTempLo + rTempHi) * 0.5;
        rMT := 0.5 - ABS(rMT) / (rTempHi - rTempLo);
    END_IF;
    IF (rPrHi - rPrLo) > 1.0E-6 THEN
        rMP := rPressure - (rPrLo + rPrHi) * 0.5;
        rMP := 0.5 - ABS(rMP) / (rPrHi - rPrLo);
    END_IF;
    IF (rDwHi - rDwLo) > 1.0E-6 THEN
        rMD := rDwell - (rDwLo + rDwHi) * 0.5;
        rMD := 0.5 - ABS(rMD) / (rDwHi - rDwLo);
    END_IF;
    rW := rMT;
    IF rMP < rW THEN
        rW := rMP;
    END_IF;
    IF rMD < rW THEN
        rW := rMD;
    END_IF;
    rMargin := rW;
END_IF;
END_FUNCTION_BLOCK
