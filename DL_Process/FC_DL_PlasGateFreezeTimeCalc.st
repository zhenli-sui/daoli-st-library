(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasGateFreezeTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   浇口冻结时间：按一维非稳态导热（半厚平方 / pi^2 alpha x 对数项）估算浇口封冻时刻，
 *   与设定保压时间比对，判保压不足（倒流、重量波动）与保压过长（周期浪费）。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 8 章保压与浇口冻结
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求厚度/alpha>0 且熔温>模温>顶出温度；冻结时间按 1.0 倍判足
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rGateTmm         : REAL                       ｜ 浇口厚度 mm
// [IN  ] rAlpha           : REAL                       ｜ 热扩散率 mm2/s
// [IN  ] rMeltC           : REAL                       ｜ 熔体温度 C
// [IN  ] rMoldC           : REAL                       ｜ 模温 C
// [IN  ] rEjectC          : REAL                       ｜ 顶出温度 C
// [IN  ] rHoldS           : REAL                       ｜ 设定保压时间 s
// [OUT ] rTfreeze         : REAL                       ｜ 浇口冻结时间 s
// [OUT ] rRatio           : REAL                       ｜ 保压/冻结
// [OUT ] iTier            : INT                        ｜ 0 合适 1 不足 2 过长 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rArg             : REAL                       ｜ 对数项自变量
// [LOC ] rS               : REAL                       ｜ 半厚 mm
// 计算口径 / formula: t=s^2/(pi^2*alpha)*ln(4/pi*(Tm-Tw)/(Te-Tw))，s 为半厚
// 调用示例 / usage:
//   (* 浇口厚 1.5 mm（半厚 0.75），alpha=0.09 mm2/s，230/60/120 -> 冻结 0.81 s（保压 1.5 s 为 1.85 倍，落在合适带） *)
//   FC_DL_PlasGateFreezeTimeCalc(1.5, 0.09, 230.0, 60.0, 120.0, 1.5, rTf, rRatio, iTier);
// 扫描周期 / scan:  换模时一次；保压时间设定变更时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasGateFreezeTimeCalc : BOOL
VAR_INPUT
    rGateTmm         : REAL                      ;  // 浇口厚度 mm / gate thickness
    rAlpha           : REAL                      ;  // 热扩散率 mm2/s / thermal diffusivity
    rMeltC           : REAL                      ;  // 熔体温度 C / melt temp
    rMoldC           : REAL                      ;  // 模温 C / mold temp
    rEjectC          : REAL                      ;  // 顶出温度 C / eject temp
    rHoldS           : REAL                      ;  // 设定保压时间 s / hold time
END_VAR
VAR_OUTPUT
    rTfreeze         : REAL                      ;  // 浇口冻结时间 s / freeze time
    rRatio           : REAL                      ;  // 保压/冻结 / ratio
    iTier            : INT                       ;  // 0 合适 1 不足 2 过长 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rArg             : REAL                      ;  // 对数项自变量 / log argument
    rS               : REAL                      ;  // 半厚 mm / half wall
END_VAR

bValid := (rGateTmm > 0.0) AND (rAlpha > 0.0) AND (rMeltC > rMoldC) AND (rEjectC > rMoldC);
rTfreeze := 0.0;
rRatio := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rArg := 4.0 / 3.14159 * (rMeltC - rMoldC) / (rEjectC - rMoldC);
    IF rArg > 1.001 THEN
        rS := rGateTmm / 2.0;
        rTfreeze := rS * rS / (3.14159 * 3.14159 * rAlpha) * LN(rArg);
        IF rTfreeze > 0.0 THEN
            rRatio := rHoldS / rTfreeze;
        END_IF;
        IF rRatio < 1.0 THEN
            iTier := 1;
        ELSIF rRatio > 2.5 THEN
            iTier := 2;
        ELSE
            iTier := 0;
            bOK := TRUE;
        END_IF;
    END_IF;
END_IF;

END_FUNCTION
