(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagUtWallLife
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   超声测厚剩余寿命：由当前壁厚、最小允许壁厚与实测腐蚀速率算剩余年限，
 *   并按检验周期 1/3 规则给出下次检验日期裕度，判是否需立即计划更换。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · API 570 剩余寿命与检验周期（1/3 规则）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求速率>0、当前厚度>最小厚度；裕度<=0 判到期
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTnow            : REAL                       ｜ 当前壁厚 mm
// [IN  ] rTmin            : REAL                       ｜ 最小允许壁厚 mm
// [IN  ] rRate            : REAL                       ｜ 腐蚀速率 mm/a
// [OUT ] rLifeY           : REAL                       ｜ 剩余寿命 a
// [OUT ] rNextY           : REAL                       ｜ 建议下次检验间隔 a
// [OUT ] iTier            : INT                        ｜ 0 正常 1 临近 2 到期 9 非法
// 计算口径 / formula: life=(t_now-t_min)/rate；next_inspection=min(life/3, 5 a)
// 调用示例 / usage:
//   (* 当前 6.2 mm，最小 4.0 mm，速率 0.35 mm/a -> 余 6.3 a，下次检验 2.1 a *)
//   FC_DL_CmDiagUtWallLife(6.2, 4.0, 0.35, rLife, rNextY, iTier);
// 扫描周期 / scan:  每次测厚（年度/大修）一次；在线监测点按月更新速率
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagUtWallLife : BOOL
VAR_INPUT
    rTnow            : REAL                      ;  // 当前壁厚 mm / current thickness
    rTmin            : REAL                      ;  // 最小允许壁厚 mm / min thickness
    rRate            : REAL                      ;  // 腐蚀速率 mm/a / corrosion rate
END_VAR
VAR_OUTPUT
    rLifeY           : REAL                      ;  // 剩余寿命 a / remaining life
    rNextY           : REAL                      ;  // 建议下次检验间隔 a / next inspection
    iTier            : INT                       ;  // 0 正常 1 临近 2 到期 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rTnow > rTmin) AND (rRate > 0.0);
rLifeY := 0.0;
rNextY := 0.0;
iTier := 9;
IF bValid THEN
    rLifeY := (rTnow - rTmin) / rRate;
    rNextY := rLifeY / 3.0;
    IF rNextY > 5.0 THEN
        rNextY := 5.0;
    END_IF;
    IF rLifeY < 2.0 THEN
        iTier := 2;
    ELSIF rLifeY < 5.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
ELSIF (rRate > 0.0) AND (rTnow <= rTmin) THEN
    rLifeY := 0.0;
    iTier := 2;
END_IF;

END_FUNCTION
