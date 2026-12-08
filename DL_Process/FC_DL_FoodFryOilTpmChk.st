(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodFryOilTpmChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   煎炸油极性组分（TPM）判定与剩余可用时间估算。
 *   国标限值 27%（GB 2716 煎炸过程用油），工程上常按 24% 提前换油。
 *   按近期 TPM 上升速率外推到限值，得到剩余可用小时——
 *   比「到点就换」更省油，也比「看颜色」更可追溯。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 2716 植物油中极性组分限值与煎炸油 TPM 趋势管理惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : TPM 0..100 %；上升速率 0..10 %/h；限值 20..30 %
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTpmPct            : REAL   ｜ 当前极性组分 %
// [IN  ] rRisePctPerHour    : REAL   ｜ 近期上升速率 %/h
// [IN  ] rLimitPct          : REAL   ｜ 换油限值 %
// [OUT ] rRemainHour        : REAL   ｜ 预计剩余可用小时
// [OUT ] nGrade             : INT    ｜ 0 正常/1 接近限值/2 超限
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: remain = (limit - tpm)/rise；grade by gap
// 调用示例 / usage:
//   bOk := FC_DL_FoodFryOilTpmChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodFryOilTpmChk : BOOL
VAR_INPUT
    rTpmPct        : REAL   ;  // 当前极性组分 %
    rRisePctPerHour : REAL   ;  // 近期上升速率 %/h
    rLimitPct      : REAL   ;  // 换油限值 %

END_VAR
VAR_OUTPUT
    rRemainHour    : REAL   ;  // 预计剩余可用小时
    nGrade         : INT    ;  // 0 正常/1 接近限值/2 超限
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rGap           : REAL   ;  // 距限值余量
END_VAR
VAR CONSTANT
    DL_NEAR_MARGIN       : REAL   := 3.0        ;  // 接近限值的余量 %
    DL_EPS               : REAL   := 0.0001     ;  // 速率保护下限

END_VAR
    bOk := FALSE;
    rRemainHour := 0.0;
    nGrade := 0;

    IF (rTpmPct < 0.0) OR (rTpmPct > 100.0) THEN
        RETURN;
    END_IF;
    IF (rLimitPct < 20.0) OR (rLimitPct > 30.0) THEN
        RETURN;
    END_IF;
    IF rRisePctPerHour < 0.0 THEN
        RETURN;
    END_IF;

    rGap := rLimitPct - rTpmPct;

    // 已超限：剩余时间置零，直接判超限
    IF rGap <= 0.0 THEN
        rRemainHour := 0.0;
        nGrade := 2;
        bOk := TRUE;
        FC_DL_FoodFryOilTpmChk := bOk;
        RETURN;
    END_IF;

    // 上升速率近零时无法外推，给一个足够大的剩余时间并标"正常"
    IF rRisePctPerHour < DL_EPS THEN
        rRemainHour := 9999.0;
    ELSE
        rRemainHour := rGap / rRisePctPerHour;
    END_IF;

    // 余量小于 3 个百分点判"接近限值"，此时应安排换油窗口
    IF rGap < DL_NEAR_MARGIN THEN
        nGrade := 1;
    ELSE
        nGrade := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_FoodFryOilTpmChk := bOk;
END_FUNCTION
