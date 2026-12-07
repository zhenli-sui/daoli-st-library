(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelReheatSoakTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   加热炉均热段时间校核：按 1.1 min/cm 厚度 + 8 min 基础的经验式给出最短均热时间，
 *   用炉长/步进速度算实际停留，判欠烧（心表温差大）与过烧（晶粒粗大、氧化烧损）。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 3 章加热制度
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求厚度/炉长/步进速度>0；过烧阈值 1.6 倍最短时间
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rThickMm         : REAL                       ｜ 坯料厚度 mm
// [IN  ] rFurnaceLenM     : REAL                       ｜ 炉子有效长度 m
// [IN  ] rPaceMpm         : REAL                       ｜ 步进速度 m/min
// [OUT ] rTreq            : REAL                       ｜ 最短均热时间 min
// [OUT ] rTact            : REAL                       ｜ 实际停留时间 min
// [OUT ] rRatio           : REAL                       ｜ 停留/需求 比
// [OUT ] iTier            : INT                        ｜ 0 正常 1 欠烧 2 过烧 9 非法
// 计算口径 / formula: t_req=1.1*thk_cm+8；t_act=Len/pace；ratio=t_act/t_req
// 调用示例 / usage:
//   (* 220 mm，炉长 40 m，步进 1.0 m/min -> 需 32.2 min，实际 40 min，ratio 1.24 正常 *)
//   FC_DL_SteelReheatSoakTimeCalc(220.0, 40.0, 1.0, rTreq, rTact, rRatio, iTier);
// 扫描周期 / scan:  30 s 周期（步进梁动作后刷新），炉长与厚度取当前炉次设定
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelReheatSoakTimeCalc : BOOL
VAR_INPUT
    rThickMm         : REAL                      ;  // 坯料厚度 mm / slab thickness
    rFurnaceLenM     : REAL                      ;  // 炉子有效长度 m / furnace length
    rPaceMpm         : REAL                      ;  // 步进速度 m/min / walking pace
END_VAR
VAR_OUTPUT
    rTreq            : REAL                      ;  // 最短均热时间 min / required time
    rTact            : REAL                      ;  // 实际停留时间 min / actual time
    rRatio           : REAL                      ;  // 停留/需求 比 / ratio
    iTier            : INT                       ;  // 0 正常 1 欠烧 2 过烧 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rThickMm > 0.0) AND (rFurnaceLenM > 0.0) AND (rPaceMpm > 0.0);
rTreq := 0.0;
rTact := 0.0;
rRatio := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rTreq := 1.1 * (rThickMm / 10.0) + 8.0;
    rTact := rFurnaceLenM / rPaceMpm;
    rRatio := rTact / rTreq;
    IF rRatio < 1.0 THEN
        iTier := 1;
    ELSIF rRatio > 1.6 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
