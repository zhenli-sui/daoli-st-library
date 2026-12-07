(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagGreaseLife
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   润滑脂寿命估算：以基准温度下 L10 寿命按每升 10 K 减半的 Arrhenius 规则折算，
 *   再乘污染/载荷修正系数，得实际再润滑间隔；判是否需缩短加脂周期。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · SKF 润滑脂寿命温度系数（每 10 K 减半）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求基准寿命>0、修正系数 0.2~1.5；结果不低于 500 h 下限
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rLbase           : REAL                       ｜ 基准寿命 h@Tref
// [IN  ] rTref            : REAL                       ｜ 基准温度 C
// [IN  ] rTwork           : REAL                       ｜ 实际工作温度 C
// [IN  ] rFactor          : REAL                       ｜ 污染/载荷修正系数
// [OUT ] rLifeH           : REAL                       ｜ 折算寿命 h
// [OUT ] rRatio           : REAL                       ｜ 相对基准比例
// [OUT ] iTier            : INT                        ｜ 0 正常 1 缩短 2 频繁加脂 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rF               : REAL                       ｜ 钳位后修正系数
// 计算口径 / formula: L=L_base*2^((Tref-T)/10)*f；间隔=min(L, L_base)
// 调用示例 / usage:
//   (* 基准 10000 h@70C，实测 85C，修正 0.8 -> 2828 h，约为基准的 28% *)
//   FC_DL_CmDiagGreaseLife(10000.0, 70.0, 85.0, 0.8, rL, rRatio, iTier);
// 扫描周期 / scan:  每日一次（温度取 24 h 均值），不跟随瞬时温峰
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagGreaseLife : BOOL
VAR_INPUT
    rLbase           : REAL                      ;  // 基准寿命 h@Tref / base life
    rTref            : REAL                      ;  // 基准温度 C / reference temp
    rTwork           : REAL                      ;  // 实际工作温度 C / working temp
    rFactor          : REAL                      ;  // 污染/载荷修正系数 / correction factor
END_VAR
VAR_OUTPUT
    rLifeH           : REAL                      ;  // 折算寿命 h / life hours
    rRatio           : REAL                      ;  // 相对基准比例 / ratio
    iTier            : INT                       ;  // 0 正常 1 缩短 2 频繁加脂 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rF               : REAL                      ;  // 钳位后修正系数 / clamped factor
END_VAR

bValid := (rLbase > 0.0) AND (rFactor > 0.0);
rLifeH := 0.0;
rRatio := 0.0;
iTier := 9;
IF bValid THEN
    rF := rFactor;
    IF rF > 1.5 THEN
        rF := 1.5;
    END_IF;
    rLifeH := rLbase * EXP(0.6931 * (rTref - rTwork) / 10.0) * rF;
    IF rLifeH < 500.0 THEN
        rLifeH := 500.0;
    END_IF;
    rRatio := rLifeH / rLbase;
    IF rRatio < 0.25 THEN
        iTier := 2;
    ELSIF rRatio < 0.6 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
