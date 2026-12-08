(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagMotorWindingRiseLimit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   电机绕组温升限值与余量计算（按绝缘等级）。
 *   限值：B 级 80 K、F 级 105 K、H 级 125 K（电阻法，环境 40℃ 基准）。
 *   温升 = 绕组温度 − 冷却介质温度；余量 = 限值 − 温升。
 *   余量转负即超限；余量小于 10 K 判「接近限值」，此时不应再提负载。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 755 旋转电机定额与性能、IEC 60034-1 温升限值表（电阻法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 绝缘等级 1=B/2=F/3=H；温度 −40..300℃；输出限值、余量、等级
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nInsulClass        : INT    ｜ 1 B 级 / 2 F 级 / 3 H 级
// [IN  ] rWindingC          : REAL   ｜ 绕组温度 ℃
// [IN  ] rAmbientC          : REAL   ｜ 冷却介质温度 ℃
// [OUT ] rLimitK            : REAL   ｜ 温升限值 K
// [OUT ] rRiseK             : REAL   ｜ 实测温升 K
// [OUT ] rMarginK           : REAL   ｜ 余量 K
// [OUT ] nGrade             : INT    ｜ 0 正常/1 接近限值/2 超限
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: rise = Tw - Tamb；margin = limit - rise；grade 2 if margin<0, 1 if margin<10
// 调用示例 / usage:
//   bOk := FC_DL_DiagMotorWindingRiseLimit(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagMotorWindingRiseLimit : BOOL
VAR_INPUT
    nInsulClass    : INT    ;  // 1 B 级 / 2 F 级 / 3 H 级
    rWindingC      : REAL   ;  // 绕组温度 ℃
    rAmbientC      : REAL   ;  // 冷却介质温度 ℃

END_VAR
VAR_OUTPUT
    rLimitK        : REAL   ;  // 温升限值 K
    rRiseK         : REAL   ;  // 实测温升 K
    rMarginK       : REAL   ;  // 余量 K
    nGrade         : INT    ;  // 0 正常/1 接近限值/2 超限
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_RISE_B            : REAL   := 80.0       ;  // B 级限值 K
    DL_RISE_F            : REAL   := 105.0      ;  // F 级限值 K
    DL_RISE_H            : REAL   := 125.0      ;  // H 级限值 K
    DL_MARGIN_NEAR       : REAL   := 10.0       ;  // 接近限值的余量阈值 K

END_VAR
    bOk := FALSE;
    rLimitK := 0.0;
    rRiseK := 0.0;
    rMarginK := 0.0;
    nGrade := 0;

    // 绝缘等级查表，未知等级拒绝（不同等级差 20~45 K，不能猜）
    CASE nInsulClass OF
        1: rLimitK := DL_RISE_B;
        2: rLimitK := DL_RISE_F;
        3: rLimitK := DL_RISE_H;
    ELSE
        RETURN;
    END_CASE;

    // 温度域检查：负温度或异常高值多为传感器故障
    IF (rWindingC < -40.0) OR (rWindingC > 300.0) THEN
        RETURN;
    END_IF;
    IF (rAmbientC < -40.0) OR (rAmbientC > 100.0) THEN
        RETURN;
    END_IF;

    rRiseK := rWindingC - rAmbientC;
    rMarginK := rLimitK - rRiseK;

    // 三级判定：超限优先，其次接近限值
    IF rMarginK < 0.0 THEN
        nGrade := 2;
    ELSIF rMarginK < DL_MARGIN_NEAR THEN
        nGrade := 1;
    ELSE
        nGrade := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagMotorWindingRiseLimit := bOk;
END_FUNCTION
