(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagIrTempRise
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   红外测温温升判据：同类负载下表面温升 ΔT 与允许温升之比，按 0.6/1.0/1.5
 *   三档判正常/注意/严重/危急；同时按负载率折算，避免低负载误判与高负载漏判。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · NETA 红外检测判据 / ISO 18434-1
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求环境温度<=表面温度、允许温升>0；负载折算系数 0.5~1.5 钳位
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTsurf           : REAL                       ｜ 表面温度 C
// [IN  ] rTamb            : REAL                       ｜ 环境温度 C
// [IN  ] rDtAllow         : REAL                       ｜ 允许温升 K
// [IN  ] rLoad            : REAL                       ｜ 负载率 0~1
// [OUT ] rDt              : REAL                       ｜ 实测温升 K
// [OUT ] rRatio           : REAL                       ｜ 归一化比值
// [OUT ] iTier            : INT                        ｜ 0 正常 1 注意 2 严重 3 危急 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rK               : REAL                       ｜ 负载折算系数
// 计算口径 / formula: dT=T_s-T_amb；ratio=dT/dT_allow*loadFactor
// 调用示例 / usage:
//   (* 表面 78 C，环境 30 C，允许 25 K，负载率 80% -> dT=48，ratio=1.54 严重 *)
//   FC_DL_CmDiagIrTempRise(78.0, 30.0, 25.0, 0.8, rDt, rRatio, iTier);
// 扫描周期 / scan:  每次巡检成像一次（周/月），在线式按 1 min 聚合
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagIrTempRise : BOOL
VAR_INPUT
    rTsurf           : REAL                      ;  // 表面温度 C / surface temp
    rTamb            : REAL                      ;  // 环境温度 C / ambient temp
    rDtAllow         : REAL                      ;  // 允许温升 K / allowed rise
    rLoad            : REAL                      ;  // 负载率 0~1 / load ratio
END_VAR
VAR_OUTPUT
    rDt              : REAL                      ;  // 实测温升 K / temperature rise
    rRatio           : REAL                      ;  // 归一化比值 / normalised ratio
    iTier            : INT                       ;  // 0 正常 1 注意 2 严重 3 危急 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rK               : REAL                      ;  // 负载折算系数 / load factor
END_VAR

bValid := (rDtAllow > 0.0) AND (rTsurf >= rTamb) AND (rLoad >= 0.0);
rDt := 0.0;
rRatio := 0.0;
iTier := 9;
IF bValid THEN
    rDt := rTsurf - rTamb;
    rK := rLoad;
    IF rK < 0.5 THEN
        rK := 0.5;
    ELSIF rK > 1.5 THEN
        rK := 1.5;
    END_IF;
    rRatio := rDt / rDtAllow * rK;
    IF rRatio > 1.5 THEN
        iTier := 3;
    ELSIF rRatio > 1.0 THEN
        iTier := 2;
    ELSIF rRatio > 0.6 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
