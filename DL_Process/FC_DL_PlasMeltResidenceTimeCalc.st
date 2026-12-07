(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasMeltResidenceTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   熔体在料筒内的平均停留时间：料筒存量/单模射出量 = 停留模数，乘周期得分钟数；
 *   按材料热稳定窗口（PC 5 min / PVC 3 min / PP 10 min）判热降解与黑点风险。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 4 章料筒停留时间与热降解
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求料筒量/射出量/周期>0；停留模数<2 判计量不稳
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBarrelCm3       : REAL                       ｜ 料筒有效存量 cm3
// [IN  ] rShotCm3         : REAL                       ｜ 单模射出体积 cm3
// [IN  ] rCycleS          : REAL                       ｜ 成型周期 s
// [IN  ] rLimitMin        : REAL                       ｜ 材料允许停留时间 min
// [OUT ] rShots           : REAL                       ｜ 停留模数
// [OUT ] rTresMin         : REAL                       ｜ 平均停留时间 min
// [OUT ] iTier            : INT                        ｜ 0 正常 1 停留过短 2 热降解 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: n_shots=V_barrel/shot；t_res=n_shots*cycle/60
// 调用示例 / usage:
//   (* 料筒 500 cm3 / 射出 120 cm3 = 4.17 模，周期 20 s -> 停留 1.39 min，正常 *)
//   FC_DL_PlasMeltResidenceTimeCalc(500.0, 120.0, 20.0, 5.0, rShots, rTres, iTier);
// 扫描周期 / scan:  每模一次（周期结束沿），料筒存量按机台规格常数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasMeltResidenceTimeCalc : BOOL
VAR_INPUT
    rBarrelCm3       : REAL                      ;  // 料筒有效存量 cm3 / barrel capacity
    rShotCm3         : REAL                      ;  // 单模射出体积 cm3 / shot volume
    rCycleS          : REAL                      ;  // 成型周期 s / cycle time
    rLimitMin        : REAL                      ;  // 材料允许停留时间 min / residence limit
END_VAR
VAR_OUTPUT
    rShots           : REAL                      ;  // 停留模数 / shots in barrel
    rTresMin         : REAL                      ;  // 平均停留时间 min / residence time
    iTier            : INT                       ;  // 0 正常 1 停留过短 2 热降解 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := (rBarrelCm3 > 0.0) AND (rShotCm3 > 0.0) AND (rCycleS > 0.0) AND (rLimitMin > 0.0);
rShots := 0.0;
rTresMin := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rShots := rBarrelCm3 / rShotCm3;
    rTresMin := rShots * rCycleS / 60.0;
    IF rShots < 2.0 THEN
        iTier := 1;
    ELSIF rTresMin > rLimitMin THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
