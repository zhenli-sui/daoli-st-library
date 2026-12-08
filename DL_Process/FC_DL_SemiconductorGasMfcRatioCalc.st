(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorGasMfcRatioCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·特气配比
 * 功能 (Function)       :
 *   特气配比换算：把工艺配方里的体积百分比换成 MFC 设定流量。
 *     set = total × ratio/100
 *   为什么必须回算占满量程比例：MFC 在 <2% 量程时线性度崩坏（误差 >5% FS），
 *   占满量程比低于 5% 应换小量程表，否则配比失真会直接改变刻蚀选择比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输出为设定值，不含闭环；量程比 <5% 时 bOk=FALSE 提示换表
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTotalSccm     : REAL                     ｜ 总流量 sccm（1..20000）
// [IN  ] fRatioPct      : REAL                     ｜ 该气体占比 %（0..100）
// [IN  ] fMfcFullSccm   : REAL                     ｜ MFC 满量程 sccm（1..20000）
// [OUT ] fSetSccm       : REAL                     ｜ 设定流量 sccm
// [OUT ] fPctOfFull     : REAL                     ｜ 占满量程 %
// [OUT ] bOk            : BOOL                     ｜ 量程比合理（≥5%）
// [LOC ] fR             : REAL                     ｜ 限幅占比
// 计算口径 / formula:
//   set = total·ratio/100；pctFull = set/full×100
// 调用示例 / usage:
//   r := FC_DL_SemiconductorGasMfcRatioCalc(fTotalSccm := 500.0, fRatioPct := 12.0, fMfcFullSccm := 200.0,
//                fSetSccm => 60.0, fPctOfFull => 30.0, bOk => TRUE);
//   // 总 500 sccm、占 12%、满量程 200 → 设定 60 sccm（30% FS），合格 → fSetSccm=60.0；fPctOfFull=30.0；bOk=TRUE
// 扫描周期 / scan:  事件触发（配方切换时）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorGasMfcRatioCalc : BOOL
VAR_INPUT
    fTotalSccm     : REAL                      ;  // 总流量 sccm（1..20000） / total flow
    fRatioPct      : REAL                      ;  // 该气体占比 %（0..100） / ratio
    fMfcFullSccm   : REAL                      ;  // MFC 满量程 sccm（1..20000） / MFC full scale
END_VAR
VAR_OUTPUT
    fSetSccm       : REAL                      ;  // 设定流量 sccm / setpoint
    fPctOfFull     : REAL                      ;  // 占满量程 % / percent of full scale
    bOk            : BOOL                      ;  // 量程比合理（≥5%） / range ratio ok
END_VAR
VAR
    fR             : REAL                      ;  // 限幅占比 / clamped ratio
END_VAR
VAR CONSTANT
    MIN_PCT_FS                : REAL     := 5.0              ;  // 最小占量程比 % / min percent FS
END_VAR
fR := fRatioPct;
IF fR < 0.0 THEN fR := 0.0; END_IF;
IF fR > 100.0 THEN fR := 100.0; END_IF;

fSetSccm := fTotalSccm * fR / 100.0;

IF fMfcFullSccm > 0.0 THEN
    fPctOfFull := fSetSccm / fMfcFullSccm * 100.0;
ELSE
    fPctOfFull := 0.0;
END_IF;

bOk := (fPctOfFull >= 5.0) AND (fPctOfFull <= 100.0);

FC_DL_SemiconductorGasMfcRatioCalc := bOk;
END_FUNCTION
