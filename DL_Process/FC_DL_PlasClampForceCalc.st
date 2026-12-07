(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasClampForceCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   注塑锁模力需求：型腔压力 x 单腔投影面积 x 腔数 / 10（kN），乘安全系数后与机台
 *   额定锁模力比对，判锁模不足（飞边）与过度锁模（排气不良、模具变形）。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 5 章锁模力计算
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求压力/面积>0、腔数>=1；利用率窗口 0.55~0.85
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCavityMpa       : REAL                       ｜ 型腔压力 MPa
// [IN  ] rAreaCm2         : REAL                       ｜ 单腔投影面积 cm2
// [IN  ] iCavities        : INT                        ｜ 腔数
// [IN  ] rSafety          : REAL                       ｜ 安全系数 1.1~1.2
// [IN  ] rMachineKn       : REAL                       ｜ 机台额定锁模力 kN
// [OUT ] rNeedKn          : REAL                       ｜ 需求锁模力 kN
// [OUT ] rUtil            : REAL                       ｜ 利用率
// [OUT ] iTier            : INT                        ｜ 0 正常 1 不足 2 过度 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: F_kN=p_MPa*A_cm2*n/10*k；util=F/F_machine
// 调用示例 / usage:
//   (* 60 MPa，45 cm2，4 腔，k=1.15 -> 需求 1242 kN；机台 1600 kN -> 利用率 0.78 正常 *)
//   FC_DL_PlasClampForceCalc(60.0, 45.0, 4, 1.15, 1600.0, rF, rUtil, iTier);
// 扫描周期 / scan:  换模/换工艺参数时一次，1 s 周期只做比对不重算模具常数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasClampForceCalc : BOOL
VAR_INPUT
    rCavityMpa       : REAL                      ;  // 型腔压力 MPa / cavity pressure
    rAreaCm2         : REAL                      ;  // 单腔投影面积 cm2 / projected area
    iCavities        : INT                       ;  // 腔数 / cavity count
    rSafety          : REAL                      ;  // 安全系数 1.1~1.2 / safety factor
    rMachineKn       : REAL                      ;  // 机台额定锁模力 kN / machine clamp
END_VAR
VAR_OUTPUT
    rNeedKn          : REAL                      ;  // 需求锁模力 kN / required force
    rUtil            : REAL                      ;  // 利用率 / utilisation
    iTier            : INT                       ;  // 0 正常 1 不足 2 过度 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / inputs valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := (rCavityMpa > 0.0) AND (rAreaCm2 > 0.0) AND (iCavities >= 1) AND (rMachineKn > 0.0);
rNeedKn := 0.0;
rUtil := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rNeedKn := rCavityMpa * rAreaCm2 * INT_TO_REAL(iCavities) / 10.0 * rSafety;
    rUtil := rNeedKn / rMachineKn;
    IF rUtil > 0.85 THEN
        iTier := 1;
    ELSIF rUtil < 0.55 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
