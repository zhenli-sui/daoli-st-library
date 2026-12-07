(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasShotCapacityWindow
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   射出量能力窗口校核：实际射出量占机台最大射出量比例，按 20%~80% 工程窗口判
 *   欠射（计量精度差、停留时间长）与超射（塑化不足、保压不稳）。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 4 章机台选型窗口
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求两者>0；窗口 0.20~0.80
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rShotG           : REAL                       ｜ 实际射出量 g
// [IN  ] rMaxShotG        : REAL                       ｜ 机台最大射出量 g
// [OUT ] rUtil            : REAL                       ｜ 利用率
// [OUT ] rSlotG           : REAL                       ｜ 距窗口上限余量 g
// [OUT ] iTier            : INT                        ｜ 0 正常 1 欠射 2 超射 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: util=shot/max_shot
// 调用示例 / usage:
//   (* 85 g / 210 g -> 0.405，正常 *)
//   FC_DL_PlasShotCapacityWindow(85.0, 210.0, rUtil, rSlotG, iTier);
// 扫描周期 / scan:  换模时一次，量产中 1 min 复算一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasShotCapacityWindow : BOOL
VAR_INPUT
    rShotG           : REAL                      ;  // 实际射出量 g / shot weight
    rMaxShotG        : REAL                      ;  // 机台最大射出量 g / max shot
END_VAR
VAR_OUTPUT
    rUtil            : REAL                      ;  // 利用率 / utilisation
    rSlotG           : REAL                      ;  // 距窗口上限余量 g / headroom
    iTier            : INT                       ;  // 0 正常 1 欠射 2 超射 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := (rShotG > 0.0) AND (rMaxShotG > 0.0);
rUtil := 0.0;
rSlotG := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rUtil := rShotG / rMaxShotG;
    rSlotG := 0.8 * rMaxShotG - rShotG;
    IF rUtil < 0.20 THEN
        iTier := 1;
    ELSIF rUtil > 0.80 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
