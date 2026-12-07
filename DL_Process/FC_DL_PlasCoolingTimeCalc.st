(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasCoolingTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   冷却时间估算：一维平板导热解析式，由壁厚半厚、热扩散率与熔体/模具/顶出三温度
 *   算出最短冷却时间，并给出该时间占目标周期的比例，判周期瓶颈。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 9 章冷却时间
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求半厚/alpha>0、熔温>模温>顶出；占比>0.75 判冷却主导
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rWallMm          : REAL                       ｜ 制品壁厚 mm
// [IN  ] rAlpha           : REAL                       ｜ 热扩散率 mm2/s
// [IN  ] rMeltC           : REAL                       ｜ 熔体温度 C
// [IN  ] rMoldC           : REAL                       ｜ 模温 C
// [IN  ] rEjectC          : REAL                       ｜ 顶出温度 C
// [IN  ] rCycleS          : REAL                       ｜ 目标周期 s
// [OUT ] rTcool           : REAL                       ｜ 冷却时间 s
// [OUT ] rShare           : REAL                       ｜ 占周期比例
// [OUT ] iTier            : INT                        ｜ 0 合理 1 冷却主导 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rArg             : REAL                       ｜ 对数项自变量
// [LOC ] rS               : REAL                       ｜ 半厚 mm
// 计算口径 / formula: t=s^2/(pi^2*alpha)*ln(4/pi*(Tm-Tw)/(Te-Tw))
// 调用示例 / usage:
//   (* 2 mm 壁（半厚 1.0），alpha=0.09，230/40/90 -> 冷却 1.78 s，占 20 s 周期 8.9% *)
//   FC_DL_PlasCoolingTimeCalc(2.0, 0.09, 230.0, 40.0, 90.0, 20.0, rTcool, rShare, iTier);
// 扫描周期 / scan:  换模/改壁厚时一次；周期优化时按新模温重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasCoolingTimeCalc : BOOL
VAR_INPUT
    rWallMm          : REAL                      ;  // 制品壁厚 mm / wall thickness
    rAlpha           : REAL                      ;  // 热扩散率 mm2/s / thermal diffusivity
    rMeltC           : REAL                      ;  // 熔体温度 C / melt temp
    rMoldC           : REAL                      ;  // 模温 C / mold temp
    rEjectC          : REAL                      ;  // 顶出温度 C / eject temp
    rCycleS          : REAL                      ;  // 目标周期 s / cycle time
END_VAR
VAR_OUTPUT
    rTcool           : REAL                      ;  // 冷却时间 s / cooling time
    rShare           : REAL                      ;  // 占周期比例 / share
    iTier            : INT                       ;  // 0 合理 1 冷却主导 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rArg             : REAL                      ;  // 对数项自变量 / log argument
    rS               : REAL                      ;  // 半厚 mm / half wall
END_VAR

bValid := (rWallMm > 0.0) AND (rAlpha > 0.0) AND (rMeltC > rMoldC) AND (rEjectC > rMoldC);
rTcool := 0.0;
rShare := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rArg := 4.0 / 3.14159 * (rMeltC - rMoldC) / (rEjectC - rMoldC);
    IF rArg > 1.001 THEN
        rS := rWallMm / 2.0;
        rTcool := rS * rS / (9.8696 * rAlpha) * LN(rArg);
        IF rCycleS > 0.0 THEN
            rShare := rTcool / rCycleS;
        END_IF;
        IF rShare > 0.75 THEN
            iTier := 1;
        ELSE
            iTier := 0;
            bOK := TRUE;
        END_IF;
    END_IF;
END_IF;

END_FUNCTION
