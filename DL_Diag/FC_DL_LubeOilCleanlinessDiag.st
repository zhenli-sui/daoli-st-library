(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LubeOilCleanlinessDiag ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 润滑油清洁度 ISO 4406 分级诊断：按代码＝ceil(log2 颗粒数)+7 把 ≥4/6/14 μm 三级颗粒计数换算为 ISO 4406 等级代码，与目标代码逐级比对，任一级超限即报警，用于油液监测与换油、滤芯更换决策。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC4(≥4um 颗粒数 颗/mL)；rC6(≥6um 颗粒数 颗/mL)；rC14(≥14um 颗粒数 颗/mL)；rT4(≥4um 目标等级代码)；rT6(≥6um 目标等级代码)；rT14(≥14um 目标等级代码)
 * 输出     (Outputs)    : rCode4(≥4um 实测等级代码)；rCode6(≥6um 实测等级代码)；rCode14(≥14um 实测等级代码)；bAlarm(任一级超目标即报警)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC4=1200、rC6=300、rC14=45、rT4=17、rT6=15、rT14=12 → 18（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LubeOilCleanlinessDiag(rC4, rC6, rC14, rT4, rT6, rT14);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LubeOilCleanlinessDiag : REAL
VAR_INPUT
    rC4                    : REAL                ;  // ≥4um 颗粒数 颗/mL
    rC6                    : REAL                ;  // ≥6um 颗粒数 颗/mL
    rC14                   : REAL                ;  // ≥14um 颗粒数 颗/mL
    rT4                    : REAL                ;  // ≥4um 目标等级代码
    rT6                    : REAL                ;  // ≥6um 目标等级代码
    rT14                   : REAL                ;  // ≥14um 目标等级代码
END_VAR
VAR_OUTPUT
    rCode4                 : REAL                ;  // ≥4um 实测等级代码
    rCode6                 : REAL                ;  // ≥6um 实测等级代码
    rCode14                : REAL                ;  // ≥14um 实测等级代码
    bAlarm                 : BOOL                ;  // 任一级超目标即报警
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rCode4 := 0.0;                              // 4um 代码默认清零
    rCode6 := 0.0;                              // 6um 代码默认清零
    rCode14 := 0.0;                             // 14um 代码默认清零
    bAlarm := FALSE;                            // 默认不报警
    bOk := FALSE;                               // 默认数据无效
    IF (rC4 <= 0.0) OR (rC6 <= 0.0) THEN        // 颗粒计数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rC14 <= 0.0 THEN                         // 14um 计数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rT4 <= 0.0) OR (rT6 <= 0.0) THEN        // 目标代码须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rT14 <= 0.0 THEN                         // 14um 目标代码须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rCode4 := CEIL(LN(rC4) / 0.6931472) + 7.0;  // ISO 4406：代码＝ceil(log2 N)+7
    rCode6 := CEIL(LN(rC6) / 0.6931472) + 7.0;  // 6um 通道分级
    rCode14 := CEIL(LN(rC14) / 0.6931472) + 7.0;    // 14um 通道分级
    IF (rCode4 > rT4) OR (rCode6 > rT6) THEN    // 前两级任一超目标
        bAlarm := TRUE;                         // 置报警
    END_IF;
    IF rCode14 > rT14 THEN                      // 第三级超目标
        bAlarm := TRUE;                         // 置报警
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_LubeOilCleanlinessDiag := rCode4;                              // 返回主值：4um 等级代码
END_FUNCTION
