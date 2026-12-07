(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagDuvalTriangleZone
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   DGA 杜瓦尔三角简化分区：以 CH4/C2H4/C2H2 三者归一化百分比按工程判据分入
 *   PD/T1/T2/T3/D1/D2 六区，判局部放电、热故障温区与放电强度；不做完整三角多边形插值。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · IEEE C57.104 / IEC 60599 杜瓦尔三角（简化判据）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求三者之和>0；输出为归一化百分比，输入单位任意但需同单位
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCH4             : REAL                       ｜ 甲烷
// [IN  ] rC2H4            : REAL                       ｜ 乙烯
// [IN  ] rC2H2            : REAL                       ｜ 乙炔
// [OUT ] rPch4            : REAL                       ｜ CH4 百分比
// [OUT ] rPc2h4           : REAL                       ｜ C2H4 百分比
// [OUT ] rPc2h2           : REAL                       ｜ C2H2 百分比
// [OUT ] iZone            : INT                        ｜ 0 无效 1 PD 2 T1 3 T2 4 T3 5 D1 6 D2
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rSum             : REAL                       ｜ 三气体之和
// 计算口径 / formula: p_i=g_i/sum*100；按 C2H2 与 C2H4 阈值分档
// 调用示例 / usage:
//   (* CH4=40，C2H4=45，C2H2=15 -> 归一 40/45/15，C2H2>13 且 C2H4>23 -> D2 *)
//   FC_DL_CmDiagDuvalTriangleZone(40.0, 45.0, 15.0, rP1, rP2, rP3, iZone);
// 扫描周期 / scan:  每次油色谱分析一次（离线或在线 4 h）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagDuvalTriangleZone : BOOL
VAR_INPUT
    rCH4             : REAL                      ;  // 甲烷 / methane
    rC2H4            : REAL                      ;  // 乙烯 / ethylene
    rC2H2            : REAL                      ;  // 乙炔 / acetylene
END_VAR
VAR_OUTPUT
    rPch4            : REAL                      ;  // CH4 百分比 / CH4 pct
    rPc2h4           : REAL                      ;  // C2H4 百分比 / C2H4 pct
    rPc2h2           : REAL                      ;  // C2H2 百分比 / C2H2 pct
    iZone            : INT                       ;  // 0 无效 1 PD 2 T1 3 T2 4 T3 5 D1 6 D2 / zone
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rSum             : REAL                      ;  // 三气体之和 / sum
END_VAR

rPch4 := 0.0;
rPc2h4 := 0.0;
rPc2h2 := 0.0;
iZone := 0;
IF (rCH4 >= 0.0) AND (rC2H4 >= 0.0) AND (rC2H2 >= 0.0) AND ((rCH4 + rC2H4 + rC2H2) > 0.0) THEN
    rSum := rCH4 + rC2H4 + rC2H2;
    rPch4 := rCH4 / rSum * 100.0;
    rPc2h4 := rC2H4 / rSum * 100.0;
    rPc2h2 := rC2H2 / rSum * 100.0;
    IF (rPc2h2 >= 13.0) AND (rPc2h4 >= 23.0) THEN
        iZone := 6;
    ELSIF (rPc2h2 >= 4.0) AND (rPch4 >= 30.0) THEN
        iZone := 5;
    ELSIF rPc2h2 >= 4.0 THEN
        iZone := 4;
    ELSIF rPc2h4 >= 80.0 THEN
        iZone := 4;
    ELSIF rPc2h4 >= 50.0 THEN
        iZone := 3;
    ELSIF rPch4 >= 80.0 THEN
        iZone := 1;
    ELSE
        iZone := 2;
    END_IF;
END_IF;

END_FUNCTION
