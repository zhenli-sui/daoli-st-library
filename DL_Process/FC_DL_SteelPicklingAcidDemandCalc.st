(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelPicklingAcidDemandCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   酸洗盐酸消耗：按带钢宽度/速度/双面氧化皮量/铁含量算铁溶解速率，
 *   Fe+2HCl 化学计量折 100% HCl 与商品酸体积流量，并算槽液 Fe2+ 累积速率判换酸时点。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 酸洗段酸耗化学计量（Fe+2HCl->FeCl2+H2）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求宽度/速度/浓度/槽容>0；Fe2+ 上限 110 g/L 判换酸
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rWidthMm         : REAL                       ｜ 带钢宽度 mm
// [IN  ] rSpeedMpm        : REAL                       ｜ 机组速度 m/min
// [IN  ] rScaleGsm        : REAL                       ｜ 氧化皮面密度 g/m2
// [IN  ] rFeFrac          : REAL                       ｜ 氧化皮中铁质量占比
// [IN  ] rAcidPct         : REAL                       ｜ 盐酸质量浓度 %
// [IN  ] rTankM3          : REAL                       ｜ 酸槽有效容积 m3
// [IN  ] rFe2Now          : REAL                       ｜ 当前 Fe2+ 浓度 g/L
// [OUT ] rFeRate          : REAL                       ｜ 铁溶解速率 kg/min
// [OUT ] rHclRate         : REAL                       ｜ 100% HCl 需求 kg/min
// [OUT ] rCommLph         : REAL                       ｜ 商品酸补加 L/h（密度按 1.16）
// [OUT ] rFe2Gpl          : REAL                       ｜ Fe2+ 累积速率 g/(L*h)
// [OUT ] rHourLeft        : REAL                       ｜ 距 Fe2+ 上限的小时数
// [OUT ] iTier            : INT                        ｜ 0 正常 1 Fe2+ 偏高 2 需换酸 9 非法
// 计算口径 / formula: Fe_rate=w*v*2*gsm*feFrac/1e6 (kg/min)；HCl=1.306*Fe_rate；商品=HCl/(conc)
// 调用示例 / usage:
//   (* 1250 mm x 180 m/min，氧化皮 12 g/m2，铁占比 0.72 -> Fe 3.89 kg/min，HCl 5.08 kg/min *)
//   FC_DL_SteelPicklingAcidDemandCalc(1250.0, 180.0, 12.0, 0.72, 18.0, 30.0, 60.0,
//       rFe, rHcl, rComm, rFe2, rLeft, iTier);
//   (* Fe 3.89 kg/min，HCl 5.08 kg/min，Fe2+ 累积 7.78 g/(L*h)，余 6.4 h -> iTier=2 需换酸 *)
// 扫描周期 / scan:  1 min 周期（酸浓在线分析仪刷新率），Fe2+ 只做增量累积不回溯
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelPicklingAcidDemandCalc : BOOL
VAR_INPUT
    rWidthMm         : REAL                      ;  // 带钢宽度 mm / strip width
    rSpeedMpm        : REAL                      ;  // 机组速度 m/min / line speed
    rScaleGsm        : REAL                      ;  // 氧化皮面密度 g/m2 / scale weight
    rFeFrac          : REAL                      ;  // 氧化皮中铁质量占比 / iron fraction
    rAcidPct         : REAL                      ;  // 盐酸质量浓度 % / acid concentration
    rTankM3          : REAL                      ;  // 酸槽有效容积 m3 / tank volume
    rFe2Now          : REAL                      ;  // 当前 Fe2+ 浓度 g/L / current Fe2+
END_VAR
VAR_OUTPUT
    rFeRate          : REAL                      ;  // 铁溶解速率 kg/min / iron rate
    rHclRate         : REAL                      ;  // 100% HCl 需求 kg/min / HCl demand
    rCommLph         : REAL                      ;  // 商品酸补加 L/h（密度按 1.16） / make-up flow
    rFe2Gpl          : REAL                      ;  // Fe2+ 累积速率 g/(L*h) / Fe2+ build-up
    rHourLeft        : REAL                      ;  // 距 Fe2+ 上限的小时数 / hours to limit
    iTier            : INT                       ;  // 0 正常 1 Fe2+ 偏高 2 需换酸 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rWidthMm > 0.0) AND (rSpeedMpm > 0.0) AND (rAcidPct > 0.0) AND (rTankM3 > 0.0);
rFeRate := 0.0;
rHclRate := 0.0;
rCommLph := 0.0;
rFe2Gpl := 0.0;
rHourLeft := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rFeRate := rWidthMm * rSpeedMpm * 2.0 * rScaleGsm * rFeFrac / 1000000.0;
    rHclRate := rFeRate * 1.306;
    rCommLph := rHclRate * 60.0 / (rAcidPct / 100.0) / 1.16;
    (* Fe -> Fe2+ 质量比 1.0（55.85 -> 55.85），g/(L*h) = kg/min*1000*60/(m3*1000) *)
    rFe2Gpl := rFeRate * 60.0 / rTankM3;
    IF rFe2Gpl > 0.01 THEN
        rHourLeft := (110.0 - rFe2Now) / rFe2Gpl;
        IF rHourLeft < 0.0 THEN
            rHourLeft := 0.0;
        END_IF;
    ELSE
        rHourLeft := 9999.0;
    END_IF;
    IF rHourLeft < 8.0 THEN
        iTier := 2;
    ELSIF rHourLeft < 24.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
