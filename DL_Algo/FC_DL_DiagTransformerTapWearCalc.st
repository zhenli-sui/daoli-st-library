(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagTransformerTapWearCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   有载分接开关触头磨损与剩余操作次数估算。
 *   每次切换的触头磨损量与开断电流相关（电流越大弧蚀越重），按 I² 近似加权。
 *   剩余寿命 = (额定操作次数 − 已操作次数×加权系数) / 额定次数。
 *   输出剩余比例与建议：低于 20% 应安排检修，低于 5% 应限制调压次数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据有载分接开关检修导则中触头电寿命按开断电流加权统计的惯例做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 已操作 0..1000000；额定 1000..1000000；电流比 0..2；输出剩余与建议
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nOperationsDone    : DINT   ｜ 累计操作次数
// [IN  ] nRatedOps          : DINT   ｜ 额定电寿命次数
// [IN  ] rCurrentRatio      : REAL   ｜ 平均开断电流/额定电流 比
// [OUT ] rWearEquiv         : REAL   ｜ 等效磨损次数
// [OUT ] rRemainPct         : REAL   ｜ 剩余寿命 %
// [OUT ] nAdvice            : INT    ｜ 0 正常/1 计划检修/2 限制调压
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: weight = ratio^2；wear = done*weight；remain = (rated-wear)/rated*100
// 调用示例 / usage:
//   bOk := FC_DL_DiagTransformerTapWearCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagTransformerTapWearCalc : BOOL
VAR_INPUT
    nOperationsDone : DINT   ;  // 累计操作次数
    nRatedOps      : DINT   ;  // 额定电寿命次数
    rCurrentRatio  : REAL   ;  // 平均开断电流/额定电流 比

END_VAR
VAR_OUTPUT
    rWearEquiv     : REAL   ;  // 等效磨损次数
    rRemainPct     : REAL   ;  // 剩余寿命 %
    nAdvice        : INT    ;  // 0 正常/1 计划检修/2 限制调压
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rWeight        : REAL   ;  // 电流加权系数
END_VAR
VAR CONSTANT
    DL_ADV1              : REAL   := 20.0       ;  // 计划检修阈值 %
    DL_ADV2              : REAL   := 5.0        ;  // 限制调压阈值 %
    DL_MAX_RATIO         : REAL   := 2.0        ;  // 电流比上限

END_VAR
    bOk := FALSE;
    rWearEquiv := 0.0;
    rRemainPct := 0.0;
    nAdvice := 0;

    IF (nRatedOps < 1000) OR (nRatedOps > 1000000) THEN
        RETURN;
    END_IF;
    IF (nOperationsDone < 0) THEN
        RETURN;
    END_IF;
    IF (rCurrentRatio < 0.0) OR (rCurrentRatio > DL_MAX_RATIO) THEN
        RETURN;
    END_IF;

    // 弧蚀按电流平方加权：开断电流翻倍，触头磨损约四倍
    rWeight := rCurrentRatio * rCurrentRatio;
    rWearEquiv := DINT_TO_REAL(nOperationsDone) * rWeight;

    // 剩余比例按额定次数归一
    rRemainPct := (DINT_TO_REAL(nRatedOps) - rWearEquiv) / DINT_TO_REAL(nRatedOps) * 100.0;

    // 负剩余说明已超寿命，按 0 处理并给最高建议
    IF rRemainPct < 0.0 THEN
        rRemainPct := 0.0;
    END_IF;

    IF rRemainPct <= DL_ADV2 THEN
        nAdvice := 2;
    ELSIF rRemainPct <= DL_ADV1 THEN
        nAdvice := 1;
    ELSE
        nAdvice := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagTransformerTapWearCalc := bOk;
END_FUNCTION
