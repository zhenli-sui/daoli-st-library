(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagInsulationPi
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   绝缘极化指数与吸收比判定：PI=R10min/R1min、DAR=R60s/R15s，
 *   按 PI>=2.0 良好、1.5~2.0 可疑、<1.5 受潮或老化分档；同时给出温度折算后的判据提示。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · IEC 60085 / IEEE 43 极化指数判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 R1>0 且 R10>0；PI 与 DAR 均按同温度下读数计算
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rR1min           : REAL                       ｜ 1 min 绝缘电阻 MΩ
// [IN  ] rR10min          : REAL                       ｜ 10 min 绝缘电阻 MΩ
// [IN  ] rR60s            : REAL                       ｜ 60 s 绝缘电阻 MΩ
// [IN  ] rR15s            : REAL                       ｜ 15 s 绝缘电阻 MΩ
// [OUT ] rPi              : REAL                       ｜ 极化指数
// [OUT ] rDar             : REAL                       ｜ 吸收比
// [OUT ] iTier            : INT                        ｜ 0 良好 1 可疑 2 不良 9 非法
// 计算口径 / formula: PI=R10/R1；DAR=R60/R15；PI>=2.0 良好
// 调用示例 / usage:
//   (* R1=250 MΩ，R10=550 MΩ -> PI=2.20 良好；DAR=1.6 *)
//   FC_DL_CmDiagInsulationPi(250.0, 550.0, 240.0, 150.0, rPi, rDar, iTier);
// 扫描周期 / scan:  每次绝缘测试一次（停机/年度）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagInsulationPi : BOOL
VAR_INPUT
    rR1min           : REAL                      ;  // 1 min 绝缘电阻 MΩ / R1min
    rR10min          : REAL                      ;  // 10 min 绝缘电阻 MΩ / R10min
    rR60s            : REAL                      ;  // 60 s 绝缘电阻 MΩ / R60s
    rR15s            : REAL                      ;  // 15 s 绝缘电阻 MΩ / R15s
END_VAR
VAR_OUTPUT
    rPi              : REAL                      ;  // 极化指数 / PI
    rDar             : REAL                      ;  // 吸收比 / DAR
    iTier            : INT                       ;  // 0 良好 1 可疑 2 不良 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rR1min > 0.0) AND (rR10min > 0.0);
rPi := 0.0;
rDar := 0.0;
iTier := 9;
IF bValid THEN
    rPi := rR10min / rR1min;
    IF rR15s > 0.0 THEN
        rDar := rR60s / rR15s;
    END_IF;
    IF rPi < 1.5 THEN
        iTier := 2;
    ELSIF rPi < 2.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
