(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelCcmShellThicknessCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   凝固坯壳厚度平方根定律 d=k*sqrt(t)：由结晶器长度与拉速算出坯壳停留时间，
 *   得出口坯壳厚度；同时反算满足最小安全厚度所允许的最高拉速。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 9 章凝固平方根定律
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求长度/拉速/k>0；k 缺省低碳钢 24 mm/min^0.5
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rMoldLenM        : REAL                       ｜ 结晶器有效长度 m
// [IN  ] rSpeedMpm        : REAL                       ｜ 拉速 m/min
// [IN  ] rKshell          : REAL                       ｜ 凝固系数 mm/min^0.5
// [IN  ] rDminMm          : REAL                       ｜ 最小安全坯壳 mm
// [OUT ] rShellMm         : REAL                       ｜ 出口坯壳厚度 mm
// [OUT ] rTimeMin         : REAL                       ｜ 坯壳停留时间 min
// [OUT ] rVmax            : REAL                       ｜ 允许最高拉速 m/min
// [OUT ] iTier            : INT                        ｜ 0 安全 1 坯壳不足 9 非法
// [LOC ] rTmin            : REAL                       ｜ 最小坯壳对应时间 min
// 计算口径 / formula: t=Len/v (min)；d=k*sqrt(t)；v_max=Len/(d_min/k)^2
// 调用示例 / usage:
//   (* 结晶器 0.8 m，拉速 1.2 m/min -> 停留 0.667 min，坯壳 19.6 mm > 12 mm *)
//   FC_DL_SteelCcmShellThicknessCalc(0.8, 1.2, 24.0, 12.0, rD, rT, rVmax, iTier);
// 扫描周期 / scan:  拉速变化后 1 个控制周期（200 ms）刷新，不做坯壳生长历史积分
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelCcmShellThicknessCalc : BOOL
VAR_INPUT
    rMoldLenM        : REAL                      ;  // 结晶器有效长度 m / mould length
    rSpeedMpm        : REAL                      ;  // 拉速 m/min / casting speed
    rKshell          : REAL                      ;  // 凝固系数 mm/min^0.5 / solidification coeff
    rDminMm          : REAL                      ;  // 最小安全坯壳 mm / min shell
END_VAR
VAR_OUTPUT
    rShellMm         : REAL                      ;  // 出口坯壳厚度 mm / shell thickness
    rTimeMin         : REAL                      ;  // 坯壳停留时间 min / residence time
    rVmax            : REAL                      ;  // 允许最高拉速 m/min / max speed
    iTier            : INT                       ;  // 0 安全 1 坯壳不足 9 非法 / tier
END_VAR
VAR
    rTmin            : REAL                      ;  // 最小坯壳对应时间 min / min time
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rMoldLenM > 0.0) AND (rSpeedMpm > 0.0) AND (rKshell > 0.0) AND (rDminMm > 0.0);
rShellMm := 0.0;
rTimeMin := 0.0;
rVmax := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rTimeMin := rMoldLenM / rSpeedMpm;
    rShellMm := rKshell * SQRT(rTimeMin);
    rTmin := (rDminMm / rKshell) * (rDminMm / rKshell);
    IF rTmin > 0.0 THEN
        rVmax := rMoldLenM / rTmin;
    END_IF;
    IF rShellMm < rDminMm THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
