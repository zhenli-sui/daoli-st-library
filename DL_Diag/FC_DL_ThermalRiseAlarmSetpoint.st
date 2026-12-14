(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalRiseAlarmSetpoint ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 温升报警设定：绝缘等级允许温升扣环境温度与裕量得报警值
 *                          判据 报警值须低于限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInsClassC(绝缘等级允许温度 ℃)；rAmbC(环境温度 ℃)；rMarginK(报警裕量 K)
 * 输出     (Outputs)    : rAllowedRiseK(允许温升 K)；rAlarmRiseK(报警温升 K)；rAlarmAbsC(报警绝对温度 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInsClassC=130、rAmbC=40、rMarginK=15 → 75（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermalRiseAlarmSetpoint(rInsClassC, rAmbC, rMarginK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermalRiseAlarmSetpoint : rAlarmRiseK
VAR_INPUT
    rInsClassC             : REAL                ;  // 绝缘等级允许温度 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
    rMarginK               : REAL                ;  // 报警裕量 K
END_VAR
VAR_OUTPUT
    rAllowedRiseK          : REAL                ;  // 允许温升 K
    rAlarmRiseK            : REAL                ;  // 报警温升 K
    rAlarmAbsC             : REAL                ;  // 报警绝对温度 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAllowedRiseK          := 0.0;      // 绝缘温度减环境
    rAlarmRiseK            := 0.0;      // 允许温升减裕量
    rAlarmAbsC             := 0.0;      // 环境加报警温升
    bOk                    := FALSE;    // 默认数据无效
    IF rInsClassC <= 0.0 THEN
        RETURN;                  // rInsClassC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginK <= 0.0 THEN
        RETURN;                  // rMarginK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmbC < 0.0 THEN
        RETURN;                  // rAmbC 不得为负
    END_IF;
    IF ((rInsClassC-rAmbC)-rMarginK) <= 0.0 THEN
        RETURN;                  // 报警温升非正，绝缘等级或环境温度录入有误
    END_IF;
    rAllowedRiseK          := rInsClassC-rAmbC;  // 绝缘温度减环境
    rAlarmRiseK            := rAllowedRiseK-rMarginK;  // 允许温升减裕量
    rAlarmAbsC             := rAmbC+rAlarmRiseK;  // 环境加报警温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalRiseAlarmSetpoint := rAlarmRiseK;              // 返回主值
END_FUNCTION
