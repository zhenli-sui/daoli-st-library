(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagBatterySoh
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   蓄电池 SOH 双口径估算：容量口径 SOH_C=C/C0 与内阻口径 SOH_R=R0/R 取小，
 *   按 0.8 判更换、0.9 判关注；内阻口径先到说明极板硫化/连接劣化，容量口径先到说明活性物质衰减。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · IEEE 1188 阀控铅酸维护、内阻法 SOH 工程判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 C0/R0/C/R 均>0；取两口径较小值作为综合 SOH
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rC0Ah            : REAL                       ｜ 额定容量 Ah
// [IN  ] rCAh             : REAL                       ｜ 实测容量 Ah
// [IN  ] rR0Mohm          : REAL                       ｜ 初始内阻 mΩ
// [IN  ] rRMohm           : REAL                       ｜ 当前内阻 mΩ
// [OUT ] rSohC            : REAL                       ｜ 容量口径 SOH
// [OUT ] rSohR            : REAL                       ｜ 内阻口径 SOH
// [OUT ] rSoh             : REAL                       ｜ 综合 SOH
// [OUT ] iTier            : INT                        ｜ 0 良好 1 关注 2 更换 9 非法
// 计算口径 / formula: SOH=min(C/C0, R0/R)；<0.8 更换
// 调用示例 / usage:
//   (* 容量 85/100=0.85，内阻 1.8/2.4=0.75 -> SOH=0.75 更换，内阻口径先到 *)
//   FC_DL_CmDiagBatterySoh(100.0, 85.0, 1.8, 2.4, rSohC, rSohR, rSoh, iTier);
// 扫描周期 / scan:  每次容量核对放电或内阻巡检一次（月度）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagBatterySoh : BOOL
VAR_INPUT
    rC0Ah            : REAL                      ;  // 额定容量 Ah / rated capacity
    rCAh             : REAL                      ;  // 实测容量 Ah / measured capacity
    rR0Mohm          : REAL                      ;  // 初始内阻 mΩ / initial resistance
    rRMohm           : REAL                      ;  // 当前内阻 mΩ / current resistance
END_VAR
VAR_OUTPUT
    rSohC            : REAL                      ;  // 容量口径 SOH / capacity SOH
    rSohR            : REAL                      ;  // 内阻口径 SOH / resistance SOH
    rSoh             : REAL                      ;  // 综合 SOH / combined SOH
    iTier            : INT                       ;  // 0 良好 1 关注 2 更换 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rC0Ah > 0.0) AND (rR0Mohm > 0.0) AND (rRMohm > 0.0) AND (rCAh >= 0.0);
rSohC := 0.0;
rSohR := 0.0;
rSoh := 0.0;
iTier := 9;
IF bValid THEN
    rSohC := rCAh / rC0Ah;
    rSohR := rR0Mohm / rRMohm;
    rSoh := rSohC;
    IF rSohR < rSohC THEN
        rSoh := rSohR;
    END_IF;
    IF rSoh < 0.80 THEN
        iTier := 2;
    ELSIF rSoh < 0.90 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
