(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagFerrographWearIndex
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   铁谱磨损烈度指数 Is=(AL+AH)^2：大颗粒 AL 与小颗粒 AH 浓度之和取平方，
 *   放大异常大颗粒的权重；按 1000/5000 双阈值判正常/异常磨损/严重磨损（切削磨损特征）。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · 分析式铁谱磨损烈度指数（ISO 13381-1 附录）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求两浓度>=0 且不同时为 0；指数单位无量纲
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rAL              : REAL                       ｜ 大颗粒浓度 AL
// [IN  ] rAH              : REAL                       ｜ 小颗粒浓度 AH
// [OUT ] rIs              : REAL                       ｜ 磨损烈度指数
// [OUT ] rRatio           : REAL                       ｜ AL/AH
// [OUT ] iTier            : INT                        ｜ 0 正常 1 异常 2 严重 9 非法
// 计算口径 / formula: Is=(AL+AH)^2；AL/AH 比>0.5 判大颗粒主导（切削/剥落）
// 调用示例 / usage:
//   (* AL=15，AH=40 -> Is=3025，注意级；AL/AH=0.375 小颗粒主导（正常滑动） *)
//   FC_DL_CmDiagFerrographWearIndex(15.0, 40.0, rIs, rRatio, iTier);
// 扫描周期 / scan:  每次铁谱分析（通常 500 h 或 2000 h）一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagFerrographWearIndex : BOOL
VAR_INPUT
    rAL              : REAL                      ;  // 大颗粒浓度 AL / large particles
    rAH              : REAL                      ;  // 小颗粒浓度 AH / small particles
END_VAR
VAR_OUTPUT
    rIs              : REAL                      ;  // 磨损烈度指数 / severity index
    rRatio           : REAL                      ;  // AL/AH / particle ratio
    iTier            : INT                       ;  // 0 正常 1 异常 2 严重 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rAL >= 0.0) AND (rAH >= 0.0) AND ((rAL + rAH) > 0.0);
rIs := 0.0;
rRatio := 0.0;
iTier := 9;
IF bValid THEN
    rIs := (rAL + rAH) * (rAL + rAH);
    IF rAH > 0.0 THEN
        rRatio := rAL / rAH;
    END_IF;
    IF rIs > 5000.0 THEN
        iTier := 2;
    ELSIF rIs > 1000.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
