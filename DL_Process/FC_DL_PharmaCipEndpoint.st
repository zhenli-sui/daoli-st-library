(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaCipEndpoint
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   CIP 清洗终点判定：以回流电导率相对基线（进液电导）的倍数、回流温度与
 *   保持时长三条件同时成立为终点。
 *   用电导"回落倍数"而不是"绝对值"：不同厂区水质差异可达 3 倍，绝对值门限
 *   必须逐厂标定；倍数门限与水质无关，直接可移植。
 *   温度条件不可省：低温下电导回落慢，只看电导会延长冲洗，实际是浪费纯化水；
 *   只温度够而电导不降，说明残留未洗净，此时提前结束是最危险的错误。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASME BPE-2022 第 SD 节（CIP/SIP 设计与验收）、EHEDG 指南 第 8 号
 *                         （清洗验证）、GMP 附录 1 第 6 章（设备清洁）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 电导率单位 μS/cm；温度 °C；基线必须是同批进液实测值，不能用经验常数
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rCond       回流电导率 [μS/cm]
//   rCondBase   进液（纯化水）基线电导率 [μS/cm]，须 >0
//   rRatioLimit 终点倍数门限 [-]，典型 1.2（回流不超过进液的 1.2 倍）
//   rTemp       回流温度 [°C]；rTempMin 有效清洗最低温度 [°C]，典型 70
//   rHoldMin    需保持的时长 [min]；rElapsedMin 本阶段已运行时长 [min]
// 计算口径 / formula:
//   ratio = rCond / rCondBase
//   终点 = (ratio <= rRatioLimit) AND (rTemp >= rTempMin) AND (rElapsedMin >= rHoldMin)
//   三个条件缺一不可；任何一个不成立都返回对应原因码
// 调用示例 / usage:
//   bOk := FC_DL_PharmaCipEndpoint(rCond := 1.35, rCondBase := 1.10,
//           rRatioLimit := 1.2, rTemp := 78.0, rTempMin := 70.0,
//           rHoldMin := 10.0, rElapsedMin := 12.0,
//           bRinseDone => bDone, rRatio => rRt, nReason => nRs);
// 扫描周期 / 5 s（CIP 阶段分钟级）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaCipEndpoint : BOOL
VAR_INPUT
    rCond       : REAL;
    rCondBase   : REAL;
    rRatioLimit : REAL;
    rTemp       : REAL;
    rTempMin    : REAL;
    rHoldMin    : REAL;
    rElapsedMin : REAL;
END_VAR
VAR_OUTPUT
    rRatio   : REAL;
    bCondOk  : BOOL;
    bTempOk  : BOOL;
    bHoldOk  : BOOL;
    bRinseDone: BOOL;
    nReason  : INT;   // 0=合格 1=电导未回落 2=温度不足 3=时间不足 4=参数无效
    bValid   : BOOL;
END_VAR

rRatio := 0.0;
bCondOk := FALSE;
bTempOk := FALSE;
bHoldOk := FALSE;
bRinseDone := FALSE;
nReason := 4;
bValid := FALSE;

IF rCondBase > 0.0 THEN
    rRatio := rCond / rCondBase;
    // 段 1｜三条件分别判定，便于定位是哪一项没满足
    bCondOk := (rRatio <= rRatioLimit);
    bTempOk := (rTemp >= rTempMin);
    bHoldOk := (rElapsedMin >= rHoldMin);

    // 段 2｜原因码按"最需要先处理"的顺序给：温度不达标时电导数据不可信
    IF NOT bTempOk THEN
        nReason := 2;
    ELSIF NOT bCondOk THEN
        nReason := 1;
    ELSIF NOT bHoldOk THEN
        nReason := 3;
    ELSE
        nReason := 0;
        bRinseDone := TRUE;
    END_IF;
    bValid := TRUE;
END_IF;

FC_DL_PharmaCipEndpoint := bRinseDone;
END_FUNCTION
