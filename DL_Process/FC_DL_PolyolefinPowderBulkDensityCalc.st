(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolyolefinPowderBulkDensityCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   聚烯烃粉料堆积密度与空隙率核算。
 *   由料筒内粉料质量与堆积体积算出堆积密度，
 *   再由真密度算出空隙率，用于料仓输送与流化判断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据堆积密度 ρb = m/V 与空隙率 ε = 1 - ρb/ρt 的粉体学定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 粉料质量 0..10000 g；堆积体积 0..20000 cm3；真密度 0.5..3 g/cm3
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rMassG            : REAL ｜ 粉料质量 g
// [IN] rBulkVolCm3       : REAL ｜ 堆积体积 cm3
// [IN] rTrueDensity      : REAL ｜ 真密度 g/cm3
// [OUT] rBulkDensity      : REAL ｜ 堆积密度 g/cm3
// [OUT] rVoidPct          : REAL ｜ 空隙率 %
// [OUT] bFluidOk          : BOOL ｜ 适合流化输送
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: ρb=m/V；ε=(1-ρb/ρt)*100
// 调用示例 / usage:
//   rRho := FC_DL_PolyolefinPowderBulkDensityCalc(420.0, 1000.0, 0.95, rVoid, bFluid, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PolyolefinPowderBulkDensityCalc : REAL
VAR_INPUT
    rMassG       : REAL   ; // 粉料质量 g
    rBulkVolCm3  : REAL   ; // 堆积体积 cm3
    rTrueDensity : REAL   ; // 真密度 g/cm3

END_VAR
VAR_OUTPUT
    rBulkDensity : REAL   ; // 堆积密度 g/cm3
    rVoidPct     : REAL   ; // 空隙率 %
    bFluidOk     : BOOL   ; // 适合流化输送
    bOk          : BOOL   ; // 参数合法

END_VAR
        rBulkDensity := 0.0;
        rVoidPct := 0.0;
        bFluidOk := FALSE;
        bOk := FALSE;
        IF (rBulkVolCm3 <= 0.0) OR (rMassG <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rTrueDensity <= 0.0) OR (rTrueDensity > 3.0) THEN
            RETURN;
        END_IF;
        rBulkDensity := rMassG / rBulkVolCm3;
        (* 堆积密度不可能超过真密度，否则说明称量或体积录错 *)
        IF rBulkDensity > rTrueDensity THEN
            rBulkDensity := 0.0;
            RETURN;
        END_IF;
        rVoidPct := (1.0 - rBulkDensity / rTrueDensity) * 100.0;
        (* 空隙率 40~70 % 视为可流化区间 *)
        bFluidOk := (rVoidPct >= 40.0) AND (rVoidPct <= 70.0);
        bOk := TRUE;
        FC_DL_PolyolefinPowderBulkDensityCalc := rBulkDensity;
END_FUNCTION
